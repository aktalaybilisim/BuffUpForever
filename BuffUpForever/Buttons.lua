local ADDON, ns = ...

-- What is on the screen: your own missing buffs as buttons (nothing around them, hidden while none is missing), your
-- party's as small icons beside each one's party frame, a raid's on one button for each buff with how many miss it, and
-- the hidden button the one key presses. All of them cast on a click: secure buttons. In a fight the game lets none of
-- them change, come or go (only fade), so they stay as they were when it started and are laid out when it ends. A buff
-- that goes in a fight (Ice Barrier) comes among yours as one starts and stays until it ends, with its cooldown; that
-- over, the buffs it gave you show there, big.
local Buttons = {}
ns.Buttons = Buttons

local Core, Parser, T, L, secret = ns.Core, ns.Parser, ns.T, ns.L, ns.secret
local db
local GetTime = GetTime

local SIZE, GAP, EDGE, NAME_H = 36, 5, 2, 12 -- EDGE: room around a bar's buttons (nothing drawn there: the mover's)
local LIST_S, LIST_W, LIST_GAP = 28, 190, 4   -- a list's rows: icon, width, between two
local BIG, SMALL, SMALL_GAP, BESIDE = 52, 22, 4, 7 -- "next first": the next one's icon, the others', what is between them
local PS, PSMALL = 28, 20                     -- a party member's icons: beside the game's party frame, by a raid-style one
local DIM, FAR = 0.35, 0.45                   -- on its unit by now (in a fight); out of reach, or no mana for it
local GREEN, GREY, ORANGE = { 0.4, 1, 0.4 }, { 0.7, 0.7, 0.7 }, { 1, 0.6, 0.2 }
local GOLD, WHITE, PALE = { 1, 0.82, 0 }, { 1, 1, 1 }, { 1, 0.85, 0.54 }
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local mine, group  -- the two bars
local rows = {}    -- [1..4]: the icons beside party1..party4's frame
local Beside = {}  -- where those are; Beside.bar: their box, to move them by
local nextButton   -- what the one key presses
local queued, due = false, 0 -- a new look is on its way; when it comes
local editMode     -- the game's Edit Mode is open
local inFight = false

local function locked() return InCombatLockdown() and true or false end

-- ---------------------------------------------------------------------------------------------
-- The skins. "game": WoW Forever's own slot (the bag bar's frame, else the action bars'), the old quick slot look on a
-- client without it. "cooldown": the icons of the game's own Cooldown Manager.

local COOL = { mask = "UI-HUD-CoolDownManager-Mask", over = "UI-HUD-CoolDownManager-IconOverlay",
	swipe = "Interface\\HUD\\UI-HUD-CoolDownManager-Icon-Swipe" }

local function atlasExists(name)
	if not (C_Texture and C_Texture.GetAtlasInfo) then return false end
	local ok, info = pcall(C_Texture.GetAtlasInfo, name)
	return ok and info ~= nil
end

local function setAtlas(tex, atlas)
	return atlas ~= nil and tex.SetAtlas ~= nil and pcall(tex.SetAtlas, tex, atlas) == true
end

local PARTS = { slot = "UI-HUD-ActionBar-IconFrame-Slot", over = "UI-HUD-ActionBar-IconFrame-Mouseover",
	mask = "UI-HUD-ActionBar-IconFrame-Mask" }
local skin -- { atlas, w, h, dx, dy (shares of the button), slot, over, mask }; false: none

local function copySlotFrame(name)
	local src = _G[name]
	local tex = src and src.GetNormalTexture and src:GetNormalTexture()
	local atlas = tex and tex.GetAtlas and tex:GetAtlas()
	if type(atlas) ~= "string" or atlas == "" then return nil end
	local bw, bh = src:GetSize()
	local w, h = tex:GetSize()
	if not (type(bw) == "number" and bw > 0 and type(bh) == "number" and bh > 0 and type(w) == "number" and w > 0) then return nil end
	if w / bw > 2.5 or w / bw < 0.8 then return nil end
	local dx, dy = 0, 0
	local cx, cy = src:GetCenter()
	local tx, ty = tex:GetCenter()
	if cx and tx then dx, dy = (tx - cx) / bw, (ty - cy) / bh end
	return { atlas = atlas, w = w / bw, h = (h or w) / bh, dx = dx, dy = dy }
end

local function findSkin()
	if skin == nil then
		skin = copySlotFrame("CharacterBag0Slot") or copySlotFrame("MainMenuBarBackpackButton") or false
		if not skin and atlasExists("UI-HUD-ActionBar-IconFrame") then
			skin = { atlas = "UI-HUD-ActionBar-IconFrame", w = 1, h = 1, dx = 0, dy = 0 }
		end
		if skin then
			for k, atlas in pairs(PARTS) do
				if atlasExists(atlas) then skin[k] = atlas end
			end
		end
	end
	return skin or nil
end

local function fontString(parent, object, justify)
	local f = parent:CreateFontString(nil, "OVERLAY")
	f:SetFontObject(object)
	f:SetJustifyH(justify or "LEFT")
	return f
end

-- The skins this client has: { key, its name }
function Buttons.skins()
	local out = { { "game", L("Oyun", "Game") } }
	if atlasExists(COOL.mask) and atlasExists(COOL.over) then out[2] = { "cooldown", "Cooldown" } end
	return out
end
local SKIN = { mine = "skin", group = "groupSkin", party = "partySkin", rescue = "rescueSkin", trinket = "trinketSkin", trinket2 = "trinket2Skin", cure = "cureSkin" }
function Buttons.skinNow(key) -- key: a bar's; each has its own
	local has = Buttons.skins()[2]
	return has and db[SKIN[key]] == has[1] and has[1] or "game"
end

local function newCooldown(b, numbersOnly)
	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints(b.icon)
	if cd.SetDrawEdge then cd:SetDrawEdge(false) end
	if cd.EnableMouse then cd:EnableMouse(false) end
	if numbersOnly then
		if cd.SetDrawSwipe then cd:SetDrawSwipe(false) end
		if cd.SetDrawBling then cd:SetDrawBling(false) end
		if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
	end
	return cd
end

-- The game's countdown numbers, small enough for a small icon (then false when the client does not let us: none there)
local function smallNumbers(cd, small)
	if not cd.numbers then
		if not small then return true end
		local f = cd.GetCountdownFontString and cd:GetCountdownFontString()
		local path, size, flags
		if f and f.GetFont then path, size, flags = f:GetFont() end
		if type(path) ~= "string" or type(size) ~= "number" then return false end
		cd.numbers = { f, path, size, flags }
	end
	local n = cd.numbers
	if cd.small ~= small then
		cd.small = small
		n[1]:SetFont(n[2], small and math.min(n[3], 11) or n[3], n[4])
	end
	return true
end

-- Cut the corners of a texture with the button's mask, or not
local function masked(b, tex, on)
	if (b.cut[tex] or false) == on then return end
	if on then tex:AddMaskTexture(b.mask) else tex:RemoveMaskTexture(b.mask) end
	b.cut[tex] = on
end

-- With PWui Forever: the game's art around an icon follows the player's theme (once for each texture). Never the icon, what
-- lights up under the mouse, a glow, a list's shade or a trinket's ornament (mostly light: dimmed it is a dirty smear, and
-- its color says it is ready).
local function follow(tex)
	if PWui and PWui.Dark then pcall(PWui.Dark, tex, "bars") end
end

-- The textures of a button; b.box is the square its icon fills
local function regions(b)
	b.cut = {}
	b.bg = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b.box)
	b.frame = b:CreateTexture(nil, "OVERLAY", nil, -2)
	b.hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.hl:SetBlendMode("ADD")
	b.hl:SetAllPoints(b.icon)
	follow(b.bg)
	follow(b.frame)
end

-- Puts a skin on them, the icon `size` px. Nothing a fight protects: it may change in one. (b.skin: only once all of it is on;
-- the game may keep us from its own aura frames.)
local function dress(b, size, skinName)
	if b.skin == skinName and b.size == size then return end
	b.skin = nil
	local cool = skinName == "cooldown"
	local s = not cool and not b.plain and findSkin() or nil
	if b.box ~= b then b.box:SetSize(size, size) end

	local mask = cool and COOL.mask or s and s.mask
	if mask and not b.mask and b.CreateMaskTexture then
		b.mask = b:CreateMaskTexture()
		if b.mask then b.mask:SetAllPoints(b.icon) end
	end
	local cut = mask ~= nil and b.mask ~= nil and setAtlas(b.mask, mask)
	if b.mask then
		masked(b, b.icon, cut)
		masked(b, b.hl, cut and cool)
	end
	local c = cut and 0 or 0.07
	b.icon:SetTexCoord(c, 1 - c, c, 1 - c)

	b.bg:ClearAllPoints()
	b.bg:SetShown(not cool)
	if s then
		b.bg:SetAllPoints(b.box)
		if not setAtlas(b.bg, s.slot) then b.bg:SetColorTexture(0.06, 0.05, 0.04, 1) end
	else
		b.bg:SetPoint("TOPLEFT", b.box, "TOPLEFT", -1, 1)
		b.bg:SetPoint("BOTTOMRIGHT", b.box, "BOTTOMRIGHT", 1, -1)
		b.bg:SetColorTexture(0, 0, 0, b.plain and 0.85 or 1)
	end

	b.frame:ClearAllPoints()
	b.frame:SetShown(cool or s ~= nil)
	if cool then -- (its art reaches over the icon by these shares in the game)
		setAtlas(b.frame, COOL.over)
		local dx, dy = math.floor(size * (size >= 50 and 0.18 or 0.2) + 0.5), math.floor(size * (size >= 50 and 0.16 or 0.17) + 0.5)
		b.frame:SetPoint("TOPLEFT", b.box, "TOPLEFT", -dx, dy)
		b.frame:SetPoint("BOTTOMRIGHT", b.box, "BOTTOMRIGHT", dx, -dy)
	elseif s then
		setAtlas(b.frame, s.atlas)
		b.frame:SetPoint("CENTER", b.box, "CENTER", s.dx * size, s.dy * size)
		b.frame:SetSize(s.w * size, s.h * size)
	end

	if cool or b.plain then
		b.hl:SetColorTexture(1, 1, 1, cool and 0.18 or 0.25)
	elseif not (s and setAtlas(b.hl, s.over)) then
		b.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	end

	if b.cd and b.cd.SetSwipeTexture and (cool or b.cd.cool) then
		b.cd.cool = cool
		b.cd:SetSwipeTexture(cool and COOL.swipe or "Interface\\Buttons\\WHITE8X8")
		b.cd:SetSwipeColor(0, 0, 0, 0.7)
	end
	b.skin, b.size = skinName, size
end

-- One of the game's extra action button frames around the icon in place of the skin's (file; nil: the skin's own again). Its
-- art reaches far over the button, and is as wide as ART icons of its own; it takes no clicks.
local ART = 256 / 49
local function ornate(b, file)
	if not file then
		if b.art and b.art:IsShown() then
			b.art:Hide()
			local own = b.skin
			b.skin = nil
			dress(b, b.size, own)
		end
		return
	end
	local wide = b.size * ART
	b.art = b.art or b:CreateTexture(nil, "OVERLAY", nil, -1)
	b.art:SetTexture(file)
	b.art:SetSize(wide, wide / 2)
	b.art:ClearAllPoints()
	b.art:SetPoint("CENTER", b.box, "CENTER", -1.5 * wide / 256, 1.5 * wide / 256) -- (its hole is not quite in the middle)
	b.art:Show()
	if b.mask then
		masked(b, b.icon, false)
		masked(b, b.hl, false)
	end
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.frame:Hide()
	b.bg:Hide()
end

-- An icon in a skin, to look at (the window's choice of one)
function Buttons.sample(parent, size, skinName, icon)
	local b = CreateFrame("Frame", nil, parent)
	b:SetSize(size, size)
	b.box = b
	regions(b)
	b.icon:SetTexture(icon or QUESTION)
	dress(b, size, skinName)
	return b
end

-- Behind a list's words: a shade that runs out to the right, no box
local function shadeOff(t)
	t:SetColorTexture(0, 0, 0, 1)
	if not (CreateColor and t.SetGradient and pcall(t.SetGradient, t, "HORIZONTAL", CreateColor(0, 0, 0, 0.65), CreateColor(0, 0, 0, 0))) then
		t:SetColorTexture(0, 0, 0, 0.4)
	end
end

-- A list's words: the name over what there is to say about it, or in the middle with nothing to say
local function twoLines(b, two)
	if b.two == two then return end
	b.two = two
	b.name:ClearAllPoints()
	if two then b.name:SetPoint("BOTTOMLEFT", b.box, "RIGHT", 9, 0) else b.name:SetPoint("LEFT", b.box, "RIGHT", 9, 0) end
end

-- A name's color. In a list: gold for the one the key casts next, grey for one that cannot be cast now
local function tint(b)
	local c = b.kind == "list" and (b.lit and GOLD or b.weak and GREY) or WHITE
	b.name:SetTextColor(c[1], c[2], c[3])
end

-- What a button is: one of a "row" or a "column", a row of the "list", and where the next one comes first the "big" one
-- and the "small" ones. side: where the big one's name goes ("center": over it). Out of combat.
local ICON = { row = SIZE, column = SIZE, list = LIST_S, big = BIG, small = SMALL }
local function shape(b, kind, side)
	if b.kind == kind and b.side == side then return end
	b.kind, b.side = kind, side
	local list, words = kind == "list", kind == "list" or kind == "big"
	b:SetSize(list and LIST_W or ICON[kind], ICON[kind])
	b.size = nil
	dress(b, ICON[kind], Buttons.skinNow(b.barKey))
	b.strip:SetShown(list)
	-- the word by it (which hand, "Group"): under it in a row, to its right in a column
	b.label:SetShown(kind == "row" or kind == "column")
	b.label:ClearAllPoints()
	b.label:SetJustifyH(kind == "column" and "LEFT" or "CENTER")
	b.label:SetWidth(kind == "column" and 70 or SIZE + GAP)
	if kind == "column" then b.label:SetPoint("LEFT", b, "RIGHT", 5, 0) else b.label:SetPoint("TOP", b, "BOTTOM", 0, -1) end
	-- its name (the big one's can be turned off: put), and in a list what is wrong with it
	b.name:SetShown(words)
	b.state:SetShown(list)
	b.name:ClearAllPoints()
	b.name:SetJustifyH("LEFT")
	b.two = nil
	if list then
		twoLines(b, false)
		b.name:SetWidth(LIST_W - LIST_S - 12)
	else
		if side == "center" then
			b.name:SetJustifyH("CENTER")
			b.name:SetPoint("BOTTOM", b.box, "TOP", 0, 4)
		elseif side == "right" then
			b.name:SetJustifyH("RIGHT")
			b.name:SetPoint("TOPRIGHT", b.box, "TOPLEFT", -BESIDE, -5)
		else
			b.name:SetPoint("TOPLEFT", b.box, "TOPRIGHT", BESIDE, -5)
		end
		b.name:SetWidth(190)
	end
	b.count:SetFontObject(kind == "small" and NumberFontNormalSmall or NumberFontNormal)
	b.count:SetJustifyH(kind == "small" and "CENTER" or "RIGHT")
	b.count:ClearAllPoints()
	if kind == "small" then b.count:SetPoint("BOTTOM", b.box, "BOTTOM", 0, 0) else b.count:SetPoint("BOTTOMRIGHT", b.box, "BOTTOMRIGHT", -2, 2) end
end

-- A button of a bar
local function makeButton(name, parent)
	local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
	b.barKey = parent.barKey
	-- both edges: the game acts on the one its "cast on key down" option picks; our own handlers act on the up one
	b:RegisterForClicks("AnyUp", "AnyDown")
	b.box = CreateFrame("Frame", nil, b)
	b.box:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.box:EnableMouse(false)
	regions(b)
	b.strip = b:CreateTexture(nil, "BACKGROUND", nil, -2) -- a list's
	b.strip:SetPoint("TOPLEFT", b.box, "TOP", 0, 0)
	b.strip:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	shadeOff(b.strip)
	b.cd = newCooldown(b)
	b.time = newCooldown(b, true) -- how long a buff about to end still lasts, in the game's countdown numbers
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints(b)
	over:SetFrameLevel((b:GetFrameLevel() or 1) + 4)
	over:EnableMouse(false)
	b.count = fontString(over, NumberFontNormal, "RIGHT")
	b.key = fontString(over, NumberFontNormalSmall or NumberFontNormal, "RIGHT")
	b.key:SetPoint("TOPRIGHT", b.box, "TOPRIGHT", -2, -3)
	b.label = fontString(over, GameFontHighlightSmall, "CENTER")
	b.name = fontString(over, GameFontHighlight, "LEFT")
	b.state = fontString(over, GameFontHighlightSmall, "LEFT")
	b.state:SetPoint("TOPLEFT", b.box, "RIGHT", 9, -2)
	b.state:SetWidth(LIST_W - LIST_S - 12)
	for _, f in ipairs({ b.label, b.name, b.state }) do if f.SetWordWrap then f:SetWordWrap(false) end end
	shape(b, "row")
	b:SetAttribute("shift-type2", "") -- Shift + right click is ours: it stops tracking
	b:Hide()
	return b
end

-- An icon beside a party frame: like the game's own small buff icons.
local function makeIcon(name)
	local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	b:SetSize(PS, PS)
	b:RegisterForClicks("AnyUp", "AnyDown")
	b.box, b.plain = b, true
	regions(b)
	dress(b, PS, Buttons.skinNow("party"))
	b.small = fontString(b, NumberFontNormalSmall or NumberFontNormal, "CENTER") -- the minutes a buff about to end still lasts
	b.small:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
	b:SetAttribute("shift-type2", "")
	b:Hide()
	return b
end

-- ---------------------------------------------------------------------------------------------
-- What a button does (out of combat only). "*": with any modifier held ("type1" alone is a plain click only, and the
-- one key may be bound with Shift, Ctrl or Alt).

local ATTRS = { "*type1", "*spell1", "*item1", "*macrotext1", "*unit1", "*target-slot1", "*type2", "*spell2", "*unit2", "presses" }

-- A key whose presses each have a macro of their own, in turn: the game's own code for that runs in a fight too, where an
-- addon may change nothing. inTurn: once for a button; setPresses: its macros (out of a fight), from the first one on.
-- "lowonly": no press while its frame "low" is not on the screen (Rescue.lua, watches), but with Alt held ("alt"). "step": this
-- button does what that press of the button "key" does: when it is the key's next one, the key goes on to the one after it.
local TURN = [[
	if self:GetAttribute("lowonly") then
		local low = self:GetFrameRef("low")
		if low and not low:IsVisible() and not (self:GetAttribute("alt") and IsAltKeyDown()) then return false end
	end
	local armed = self:GetAttribute("twice") and self:GetFrameRef("armed")
	if armed then
		if armed:IsShown() then return end
		if not down then
			armed:Show()
			armed:RegisterAutoHide(self:GetAttribute("twice"))
		end
		return false
	end
	local key, step = self:GetFrameRef("key"), self:GetAttribute("step")
	local all = key and step and not down and key:GetAttribute("presses") or 0
	if all > 0 and (key:GetAttribute("press") or 0) % all + 1 == step then key:SetAttribute("press", step) end
	local most = self:GetAttribute("presses") or 0
	if most < 2 then return end
	local n = (self:GetAttribute("press") or 0) % most + 1
	self:SetAttribute("press", n)
	self:SetAttribute("*macrotext1", self:GetAttribute("press" .. n))
]]
local header
local function inTurn(b)
	header = header or CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	local ok, err = pcall(SecureHandlerWrapScript, b, "OnClick", header, TURN)
	if not ok then Core.report("Key", err) end -- (it stays with its first press)
end
local function setPresses(b, list)
	b:SetAttribute("*type1", list[1] and "macro" or nil)
	b:SetAttribute("*macrotext1", list[1])
	for i, macro in ipairs(list) do b:SetAttribute("press" .. i, macro) end
	b:SetAttribute("presses", #list)
	b:SetAttribute("press", 0)
end

local function assign(b, need)
	local sig = need and table.concat({ tostring(need.item), tostring(need.castID or need.cast), tostring(need.on or need.unit), tostring(need.slot),
		tostring(need.other), tostring(need.with), table.concat(need.presses or {}, "|") }, "|") or ""
	if b.sig == sig then return end
	b.sig = sig
	for _, a in ipairs(ATTRS) do b:SetAttribute(a, nil) end
	if not need or need.idle then return end
	if need.presses then -- (the one key in a fight)
		return setPresses(b, need.presses)
	elseif need.with then -- a food and what you drink with it: neither is on the global cooldown, one press uses both
		b:SetAttribute("*type1", "macro")
		b:SetAttribute("*macrotext1", "/use item:" .. need.item .. "\n/use item:" .. need.with)
		return
	elseif need.item then
		b:SetAttribute("*type1", "item")
		b:SetAttribute("*item1", "item:" .. need.item)
		if need.slot then b:SetAttribute("*target-slot1", need.slot) else b:SetAttribute("*unit1", "player") end
		return
	end
	b:SetAttribute("*type1", "spell")
	b:SetAttribute("*spell1", need.castID or need.cast)
	b:SetAttribute("*unit1", need.on or need.unit or "player")
	if need.weapon then b:SetAttribute("*target-slot1", 16) end -- (an imbue, should the game ask which weapon)
	if need.other then
		b:SetAttribute("*type2", "spell")
		b:SetAttribute("*spell2", need.other)
		b:SetAttribute("*unit2", "player")
	end
end

-- Faded: who it is for is out of reach, or you have no mana for it. (In a list only the icon and the name: the words say why.)
local function shade(b, need)
	local weak, list = (need.far or Core.noPower(need)) and true or false, b.kind == "list"
	b.icon:SetDesaturated(weak)
	b.icon:SetAlpha(list and weak and 0.65 or 1)
	b.weak = weak
	if b.name then tint(b) end
	local a = weak and not list and FAR or 1
	if need.guess and ns.Rescue then a = ns.Rescue.solid("player", need.guess, need.guess == "mana" and ns.WATER_AT or ns.MEAL_AT, 0) end -- (the game knows it, we do not)
	if not pcall(b.SetAlpha, b, a) then b:SetAlpha(1) end
	if b.SetMouseMotionEnabled and b.still ~= (need.guess ~= nil) and not locked() then -- (no tooltip over one that may be unseen, and what is under it gets the click too)
		b.still = need.guess ~= nil
		pcall(b.SetMouseMotionEnabled, b, not b.still)
		if b.SetPropagateMouseClicks then pcall(b.SetPropagateMouseClicks, b, b.still) end
	end
end

local function clear(cd)
	if cd.Clear then cd:Clear() else cd:SetCooldown(0, 0) end
end

local function gameNumbers()
	if not GetCVar then return false end
	local ok, v = pcall(GetCVar, "countdownForCooldowns")
	return ok and (v == "1" or v == 1 or v == true)
end

-- The cooldown of what it casts. Hidden from addons in a fight (WoW Forever): the game's duration object instead.
local function showCooldown(b)
	local need = b.need
	if not need or not b.cd then return end
	if need.idle then return clear(b.cd) end
	local start, dur, hidden
	if need.item then start, dur = Core.itemCooldown(need.item, need.worn) else start, dur, hidden = Core.spellCooldown(need.spell) end
	local fits = smallNumbers(b.cd, b.size < SIZE)
	if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(not (fits and gameNumbers())) end
	if hidden then
		local d = Core.spellCooldownDuration(need.spell)
		if d and b.cd.SetCooldownFromDurationObject then pcall(b.cd.SetCooldownFromDurationObject, b.cd, d, true) end
	elseif type(start) == "number" and type(dur) == "number" and start > 0 and dur > 1.6 then
		b.cd:SetCooldown(start, dur)
	else
		clear(b.cd)
	end
end

-- The game's own glow around an action button whose spell lights up, on one of ours (on: true or false). A frame of our own
-- from the game's template: its ActionButtonSpellAlertManager keeps a list the game itself reads, which we would taint.
-- newGlow: out of a fight, before it is needed.
local GAME = 45 -- the button that art is made for
local function newGlow(b)
	local ok, g = false, nil
	if atlasExists("UI-HUD-ActionBar-Proc-Loop-Flipbook") then ok, g = pcall(CreateFrame, "Frame", nil, b, "ActionButtonSpellAlertTemplate") end
	if ok and type(g.ProcLoop) == "table" and type(g.ProcStartAnim) == "table" then
		g:SetScale(SIZE / GAME)
		g:SetSize(GAME * 1.4, GAME * 1.4)
		g.moves = true
	else -- (a client without it: the bright edge of an equipped item's button)
		g = CreateFrame("Frame", nil, b)
		g:SetSize(SIZE * 1.75, SIZE * 1.75)
		local t = g:CreateTexture(nil, "OVERLAY")
		t:SetAllPoints(g)
		t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		t:SetBlendMode("ADD")
		t:SetVertexColor(1, 0.85, 0.3)
	end
	g:SetPoint("CENTER", b.box, "CENTER", 0, 0)
	g:SetFrameLevel((b:GetFrameLevel() or 1) + 3) -- (over the cooldown, under the numbers)
	g:EnableMouse(false)
	g:Hide()
	b.glow = g
end
local function glow(b, on)
	local g = b.glow
	if not g or (g.on or false) == on then return end
	g.on = on
	if g.moves and not on then
		g.ProcStartAnim:Stop()
		g.ProcLoop:Stop()
	end
	g:SetShown(on)
	if g.moves and on then g.ProcStartAnim:Play() end -- (as it ends the template goes on with its loop)
end

-- Which hand it goes on, or that it is the group version
local function labelOf(need)
	if need.group then return L("Grup", "Group") end
	if need.kind == "weapon" and Core.offHandWeapon() then return need.slot == 17 and L("Yan el", "Off hand") or L("Ana el", "Main") end
	return ""
end

-- What a list has to say about one, and its color; "": it is just missing. on: its buff is on you by now (in a fight); nil:
-- not known
local function stateOf(need, on)
	if on or (on == nil and need.combat and inFight) then return "", WHITE end
	if need.far then return L("uzakta", "out of reach"), GREY end
	local left = need.exp and need.exp - GetTime() or 0
	if left > 0 then return Parser.fmtTime(left), ORANGE end
	if Core.noPower(need) then return L("manan yetmiyor", "not enough mana"), GREY end
	if need.party then return "", WHITE end
	if need.pet then return need.b.revive == need.spell and L("pet ölü", "pet is dead") or L("pet yok", "no pet"), PALE end
	if need.lack then return L("çantada yok", "not in bags"), PALE end
	if need.kind == "meal" then return L("can az", "health is low"), PALE end
	if need.kind == "water" then return need.first and L("mana bitti", "mana is gone") or need.low and L("mana az", "mana is low") or L("mana eksik", "mana not full"), PALE end
	if need.slot == 17 then return L("yan elde yok", "not on off hand"), PALE end
	if need.slot or need.weapon then
		return Core.offHandWeapon() and L("ana elde yok", "not on main hand") or L("silahta yok", "not on weapon"), PALE
	end
	return "", WHITE
end

-- Who a row of the group's list is for: the one its click is cast on, one more that misses it, and how many others. (First
-- names: the tooltip has them all.)
local function whoOf(b, need)
	local list = {}
	for _, en in ipairs(b.entries or {}) do
		local first = en.m.unit == need.unit
		if first or (not en.left) == ((need.missing or 0) > 0) then
			local name = Buttons.colored(en.m, true)
			if b.weak then name = name:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "") end
			table.insert(list, first and 1 or #list + 1, name)
		end
	end
	local n = math.min(#list, b.weak and 1 or 2)
	return list[1], (n > 1 and ", " .. list[2] or "") .. (#list > n and " +" .. (#list - n) or "")
end

-- How long the buff about to end still lasts: in the game's numbers on the icon (set again only when its end moves: an
-- aura event comes many times a second), in a list's state, in minutes on a small icon
local function showTime(b)
	local need = b.need
	local ends = need and b.kind ~= "list" and b.kind ~= "small" and need.exp or nil
	if not (ends == b.ends or (ends and b.ends and math.abs(ends - b.ends) < 0.5)) then
		b.ends = ends
		if ends then b.time:SetCooldown(GetTime(), math.max(0.1, ends - GetTime())) else clear(b.time) end
	end
	if not need then return end
	if b.kind == "list" then
		local s, c = stateOf(need, b.on)
		if b.who and c == ORANGE then -- (the time is that one's)
			s, c = b.who .. " |cffff9933" .. s .. "|r" .. b.others, WHITE
		elseif b.who then
			s = b.who .. b.others .. (s ~= "" and " · " .. s or "")
		end
		b.state:SetText(T(s))
		b.state:SetTextColor(c[1], c[2], c[3])
		b.count:SetText((need.number or 0) > 1 and tostring(need.number) or "")
		twoLines(b, s ~= "")
	elseif b.kind == "small" and not need.number then
		b.count:SetText(need.exp and Parser.fmtTime(need.exp - GetTime()):gsub(":%d+$", "m") or "")
	else
		b.count:SetText(need.number and tostring(need.number) or "")
	end
end

-- The one key's name on the button it presses next ("": not this one); in a list that one's name is gold
local function showKey(b, label)
	b.lit = label ~= ""
	b.key:SetText((b.kind == "list" or b.kind == "small") and "" or label)
	tint(b)
end

-- ---------------------------------------------------------------------------------------------
-- Tooltips

local function line(s, c)
	c = c or { 1, 1, 1 }
	GameTooltip:AddLine(T(s), c[1], c[2], c[3], true)
end

local function colored(m, short) -- (short: the first of its names)
	local name = m.me and L("sen", "you") or m.name or m.unit
	if short then name = name:match("^[^ ]+") or name end
	local c = (C_ClassColor and C_ClassColor.GetClassColor and m.class and Core.ask(C_ClassColor.GetClassColor, m.class))
		or (RAID_CLASS_COLORS and m.class and RAID_CLASS_COLORS[m.class])
	if type(c) == "table" and c.r then
		return string.format("|cff%02x%02x%02x%s|r", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5), name)
	end
	return name
end
Buttons.colored = colored

local function lasts(left, was) -- (was: the blessing about to end, when another one comes after it)
	return (was and was .. L(" bitmesine ", " ends in ") or L("Bitmesine ", "Ends in ")) .. Parser.fmtTime(left) .. L(" var", "")
end

-- "Ali: Kings, you: Might": what each paladin you share with gives that class. nil: you share with nobody.
function Buttons.planLine(class)
	local plan, out = Core.blessPlan(class), {}
	for _, p in ipairs(plan and Core.sharers() or {}) do
		local bl = ns.BLESSINGS[plan[p.key] or ""]
		out[#out + 1] = colored(p.m) .. ": " .. (bl and bl.short or L("yok", "none"))
	end
	return #out > 0 and table.concat(out, ", ") or nil
end

-- The same for who a need is for, when they are all of one class
local function sharedLine(need)
	local m, class = need.unit and Core.memberOf(need.unit), nil
	if m then class = m.class end
	for _, en in ipairs(not m and need.entries or {}) do
		if class and class ~= en.class then return end
		class = en.class
	end
	local plan = class and Core.blessPlan(class)
	if not plan or plan[Core.group()[1].key] ~= need.blessing then return end -- (yours is on them from another: you give theirs)
	local s = Buttons.planLine(class)
	if s then line(L("Paladinler: ", "Paladins: ") .. s) end
end

local function footer(need, bar)
	if need.blessing then sharedLine(need) end
	if need.blessing then line(L("Hangi sınıfa hangi blessing: /bu", "Which blessing for each class: /bu"), GREY) end
	if need.kind == "water" then
		line(L("Shift + sağ tık: su kendiliğinden çıkmasın", "Shift + right click: no water by itself"), GREY)
	elseif need.kind == "meal" then
		line(L("Shift + sağ tık: su içerken yemek çıkmasın", "Shift + right click: no food with the water"), GREY)
	elseif need.auto then
		line(L("Shift + sağ tık: yemek kendiliğinden çıkmasın", "Shift + right click: no food by itself"), GREY)
	elseif need.item then
		line(L("Shift + sağ tık: bu eşyayı takip etme", "Shift + right click: stop tracking this item"), GREY)
	elseif need.lack then
		line(L("Shift + sağ tık: bunu takip etme", "Shift + right click: stop tracking this"), GREY)
	else
		line(L("Shift + sağ tık: bu buff'ı takip etme", "Shift + right click: stop tracking this buff"), GREY)
	end
	if bar and not db.locked then line(L("Alt + sürükle: düğmeleri taşı", "Alt + drag: move the buttons"), { 0.5, 0.5, 0.5 }) end
end

local function groupLine(need)
	local s = L("Sol tık: grup buff'ı", "Left click: the group version")
	if need.reagent then s = s .. " (" .. (Core.itemInfo(need.reagent) or "?") .. ": " .. Core.count(need.reagent) .. ")" end
	line(s, GREEN)
end

local function mineTip(b)
	local need = b.need
	if not need then return end
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	GameTooltip:AddLine(need.title or need.cast or need.name or "?", 1, 0.82, 0)
	if need.lack then
		line(L("Çantanda yok", "Not in your bags"))
	elseif need.kind == "water" then
		line(need.first and L("Manan bitti: önce iç, sonra buff'lar", "Your mana is gone: drink first, then the buffs")
			or need.low and L("Manan azaldı: iç", "Your mana is low: drink")
			or need.short and L("Eksik bir buff'a manan yetmiyor: önce iç", "Not enough mana for a missing buff: drink first")
			or L("Manan tam değil: yemekle birlikte iç", "Your mana is not full: drink it as you eat"))
	elseif need.kind == "meal" then
		line(need.alone and L("Canın yarının altında: ye", "Your health is under half: eat") or L("Canın yarının altında: su içerken bunu da ye", "Your health is under half: eat this as you drink"))
	elseif need.combat then
		line(L("Savaşta hep burada, savaş bitene kadar", "Always here in a fight, until it ends"))
	elseif need.left and need.exp then
		line(lasts(need.exp - GetTime(), need.was))
	elseif need.pet then
		line(need.b.revive == need.spell and L("Petin ölü", "Your pet is dead") or L("Petin yok", "You have no pet"))
	elseif need.slot or need.weapon then
		line((need.slot == 17) and L("Yan elinde eksik", "Missing on your off hand") or L("Ana elinde eksik", "Missing on your main hand"))
	else
		line(L("Sende eksik", "Missing on you"))
	end
	if need.idle then
		line(need.name .. L(" için gerekir; reagent satıcısında bulunur", " needs it; reagent vendors sell it"), GREY)
	elseif need.make then
		line(L("Sol tık: yap (", "Left click: make it (") .. need.name .. ")", GREEN)
	elseif need.item then
		line(L("Sol tık: kullan (çantada ", "Left click: use it (") .. Core.count(need.item) .. L(")", " in your bags)"), GREEN)
		if need.with then line((need.drink and L("Yanında yenir: ", "You eat with it: ") or L("Yanında içilir: ", "You drink with it: ")) .. (Core.itemInfo(need.with) or "?"), GREEN) end
	elseif need.group then
		groupLine(need)
	else
		line(need.pet and L("Sol tık: çağır", "Left click: cast it") or L("Sol tık: kendine at", "Left click: cast it on you"), GREEN)
	end
	if need.other then line(L("Sağ tık: ", "Right click: ") .. need.other, GREEN) end
	if Core.noPower(need) then line(L("Manan yetmiyor", "Not enough mana"), ORANGE) end
	footer(need, true)
	GameTooltip:Show()
end

local function partyTip(b)
	local need = b.need
	local m = need and Core.memberOf(b.unit)
	if not m then return end
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	GameTooltip:AddLine(need.cast or need.name or "?", 1, 0.82, 0)
	line((need.left and need.exp) and (colored(m) .. ": " .. lasts(need.exp - GetTime(), need.was)) or (L("Eksik: ", "Missing on: ") .. colored(m)))
	if need.far then
		line(L("Menzil dışında", "Out of reach"), ORANGE)
	elseif need.group then
		groupLine(need)
	else
		line(L("Sol tık: at", "Left click: cast it"), GREEN)
	end
	if Core.noPower(need) then line(L("Manan yetmiyor", "Not enough mana"), ORANGE) end
	footer(need)
	GameTooltip:Show()
end

local function groupTip(b)
	local need = b.need
	if not need then return end
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	GameTooltip:AddLine(need.name or "?", 1, 0.82, 0)
	local missing, ending = {}, {}
	for _, en in ipairs(b.entries or {}) do
		local s = colored(en.m) .. (en.far and L(" (uzakta)", " (out of reach)") or "")
		if en.left then ending[#ending + 1] = s .. " " .. Parser.fmtTime(en.exp - GetTime()) else missing[#missing + 1] = s end
	end
	local function names(title, list)
		if #list == 0 then return end
		local more = #list - 12
		line(title .. " (" .. #list .. "): " .. table.concat(list, ", ", 1, math.min(#list, 12)) .. (more > 0 and " +" .. more or ""))
	end
	names(L("Eksik", "Missing on"), missing)
	names(L("Bitmek üzere", "About to end on"), ending)
	if need.far then
		line(L("Menzilde kimse yok", "Nobody within reach"), ORANGE)
	elseif need.group then
		groupLine(need)
	else
		local m = Core.memberOf(need.on)
		line(L("Sol tık: at (", "Left click: cast it on ") .. (m and colored(m) or "?") .. L(")", ""), GREEN)
	end
	if Core.noPower(need) then line(L("Manan yetmiyor", "Not enough mana"), ORANGE) end
	footer(need, true)
	GameTooltip:Show()
end

-- Shift + right click: that buff or item is not tracked any more.
function Buttons.untrack(need)
	if need.kind == "water" then
		db.water = false
		Core.Print(L("Su artık kendiliğinden çıkmaz (geri: /bu > Eşyalar)", "Water no longer shows by itself (back: /bu > Items)"))
	elseif need.kind == "meal" then
		db.meal = false
		Core.Print(L("Su içerken artık yemek çıkmaz (geri: /bu > Eşyalar)", "No more food with the water (back: /bu > Items)"))
	elseif need.auto then
		db.autoFood = false
		Core.Print(L("Yemek artık kendiliğinden çıkmaz (geri: /bu > Eşyalar)", "Food no longer shows by itself (back: /bu > Items)"))
	elseif need.item then
		Core.Print(L("Artık takip edilmiyor: ", "No longer tracked: ") .. (need.name or "?") .. L(" (geri: /bu > Eşyalar)", " (back: /bu > Items)"))
		Core.removeItem(need.item)
	else
		db.track[need.key] = false
		Core.Print(L("Artık takip edilmiyor: ", "No longer tracked: ") .. (need.b and need.b.label and Core.buffLabel(need.b) or need.name or "?")
			.. L(" (geri: /bu > Buff'lar)", " (back: /bu > Buffs)"))
	end
	GameTooltip:Hide()
	Buttons.queue()
	ns.Window.refresh()
end

local function onClick(b, button, down)
	if b.need and button == "RightButton" and IsShiftKeyDown() and not down and not locked() then Buttons.untrack(b.need) end
end

local function wire(b, tip)
	b.tip = tip
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:HookScript("OnClick", onClick)
	b:SetScript("PreClick", function(self, button) -- (before the cast: the game may refuse it at once)
		if button == "LeftButton" and self.need then Core.tried(self.need, self.unit or self.need.unit) end
	end)
end

-- ---------------------------------------------------------------------------------------------
-- Where the bars are: for this character, and for each of its Edit Mode layouts.

-- The layouts. Each has a place of its own: ENDING is what its key in db.places ends with.
Buttons.LAYOUTS = { "row", "column", "list", "next" }
local ENDING = { row = "", column = "V", list = "L", next = "N" }
function Buttons.layoutName(way)
	return way == "column" and L("Sütun", "Column") or way == "list" and L("Liste", "List") or way == "next" and L("Sıradaki", "Next first")
		or L("Sıra", "Row")
end

-- A bar's first place (until you move it): point and offsets in UIParent's units, and an x in its own. A row and "next
-- first" are over the action bars (there the big one in the middle); a column and a list beside your character (yours
-- left, the group's right), not over it.
local FIRST = {
	mine = { "BOTTOM", 0, 310 }, group = { "BOTTOM", 0, 376 }, mineV = { "CENTER", -190, 0 }, groupV = { "CENTER", 190, 0 },
	mineL = { "CENTER", -200, 0 }, groupL = { "CENTER", 200, 0 }, mineN = { "BOTTOM", 0, 310 }, groupN = { "BOTTOM", 0, 412 },
	trinket = { "BOTTOM", 248, 310 }, trinket2 = { "BOTTOM", 412, 310 }, -- (beside your row, side by side)
	cure = { "BOTTOM", -248, 310 }, -- (on its other side)
}
local SCALE = { mine = "scale", group = "groupScale", party = "partySize", rescue = "rescueSize", trinket = "trinketSize", trinket2 = "trinket2Size", cure = "cureSize" }
local LAYOUT = { mine = "layout", group = "groupLayout", rescue = "rescueWay" } -- (a trinket's bar has one button: no layout,
local ALIGN = { mine = "align", group = "groupAlign", rescue = "rescueSide" } -- no side)
local WHEN = { mine = "when", group = "groupWhen", trinket = "trinketWhen", trinket2 = "trinket2When" } -- (the rescue buttons have their own rule: their tab)
local BUFFS = { mine = true, group = true } -- the bars of missing buffs; the others are Rescue.lua's: a row or a column
local function scaleOf(key) return tonumber(db[SCALE[key]]) or 1 end -- (each bar has its own)
local function barOf(key) return key == "mine" and mine or key == "group" and group or ns.Rescue.bar end
local placeRescue, apart

function Buttons.layoutOf(key)
	local way = db[LAYOUT[key]]
	return ENDING[way] and way or "row"
end
function Buttons.setLayout(key, way)
	if BUFFS[key] then apart(true) end
	db[LAYOUT[key]] = way
	if key == "rescue" then ns.Rescue.touch() end
	Buttons.place() -- (in a fight both wait for its end)
	Buttons.layout()
end

-- The rescue buttons' side: until you choose one, or change yours, as your buffs' buttons
local function rescueSide()
	return db.rescueSide or Buttons.layoutOf("mine") == "list" and "left" or Buttons.alignOf("mine") or "center"
end

-- "Next first": is the big one's name seen at it? A list's always are. (A fight does not stop it: only text comes or goes.)
local NAMES = { mine = "names", group = "groupNames" }
function Buttons.named(key) return db[NAMES[key]] ~= false end
function Buttons.setNamed(key, on)
	db[NAMES[key]] = on and true or false
	for _, b in ipairs(barOf(key).buttons) do
		if b.kind == "big" then b.name:SetShown(Buttons.named(key)) end
	end
	Buttons.queue() -- (what stands over the name comes closer)
end

-- Where a bar's buttons are in its box, and from where a row grows: "left", "center" or "right". A column, a list and a
-- trinket have no such choice: nil.
function Buttons.alignOf(key)
	local way = Buttons.layoutOf(key)
	if not ALIGN[key] or way ~= "row" and way ~= "next" then return nil end
	local side = key == "rescue" and rescueSide() or db[ALIGN[key]]
	return (side == "left" or side == "right") and side or "center"
end

-- "Next first": as wide for one as for many (the big one and five small ones beside it; even: its middle is a whole pixel)
local NEXT_W = 190
-- Where the big one is, from the left end
local function bigAt(side)
	local free = NEXT_W - EDGE * 2 - BIG
	return side == "left" and 0 or side == "right" and free or free / 2
end

local function placeKey(key) return BUFFS[key] and key .. ENDING[Buttons.layoutOf(key)] or key end -- (Rescue.lua's have one for both)
local function firstPlace(key, s)
	if key == "rescue" then -- (over yours: placeRescue)
		local d = ns.Rescue.bar.lemDefault
		return d.point, d.x, d.y
	end
	local f = FIRST[placeKey(key)]
	local off = Buttons.layoutOf(key) == "next" and bigAt("center") - bigAt(Buttons.alignOf(key)) or 0 -- (the big one in the middle)
	return f[1], f[2] / s + off, f[3] / s
end

-- The action bar buttons' size on the screen, as a scale of ours
local function actionScale()
	local b, ui = _G.ActionButton1, UIParent
	if b and b.GetWidth and b.GetEffectiveScale and ui.GetEffectiveScale then
		local ok, w, es, us = pcall(function() return b:GetWidth(), b:GetEffectiveScale(), ui:GetEffectiveScale() end)
		if ok and type(w) == "number" and type(es) == "number" and type(us) == "number" and w > 0 and es > 0 and us > 0 then
			return w * es / us / SIZE
		end
	end
	return 1
end

-- A bar's size as a share of the game's action bar buttons: 50% to 150% in steps of 5%. Your party's icons: as a share of
-- the size that fits their frames.
local function whole(key) return key == "party" and 1 or actionScale() end
function Buttons.share(key)
	return math.floor(scaleOf(key) / whole(key) * 20 + 0.5) / 20
end

function Buttons.setShare(key, share)
	if locked() then return end
	if BUFFS[key] then apart() end
	share = math.max(0.5, math.min(1.5, math.floor((tonumber(share) or 1) * 20 + 0.5) / 20))
	db[SCALE[key]] = share * whole(key)
	Buttons.place()
	Buttons.layout()
end

local function layoutName()
	local lem = ns.LibEditMode
	if not (lem and lem.GetActiveLayoutName) then return nil end
	local ok, name = pcall(lem.GetActiveLayoutName, lem)
	if ok and type(name) == "string" and name ~= "" then return name end
end

local function posOf(key)
	key = placeKey(key)
	local P, layout = db.places, layoutName()
	local of = layout and type(P.layouts) == "table" and P.layouts[layout]
	return type(of) == "table" and of[key] or P[key]
end

local function setPos(key, p, layout)
	key = placeKey(key)
	local P = db.places
	layout = layout or layoutName()
	if layout then
		if type(P.layouts) ~= "table" then P.layouts = {} end
		if type(P.layouts[layout]) ~= "table" then P.layouts[layout] = {} end
		P.layouts[layout][key] = p
	else
		P[key] = p
	end
end

local HANG = { left = "LEFT", center = "", right = "RIGHT" } -- the side of a bar that stays where it is as it grows
local function placeBar(bar)
	local key = bar.barKey
	local s = scaleOf(key)
	bar:SetScale(s)
	bar:ClearAllPoints()
	local p = posOf(key)
	local point, x, y = firstPlace(key, s)
	if type(p) == "table" and p[1] then
		bar:SetPoint(p[1], UIParent, p[2] or p[1], (tonumber(p[3]) or 0) / s, (tonumber(p[4]) or 0) / s)
	else
		bar:SetPoint(point, UIParent, point, x, y)
	end
	local side, now = HANG[Buttons.alignOf(key)], bar:GetPoint() or ""
	if side and side ~= (now:match("LEFT") or now:match("RIGHT") or "") then -- (its first place, or saved with another alignment)
		local box = ns.Snap.box(bar)
		if box then
			local w, h = UIParent:GetSize()
			local at, ax, ay = ns.Snap.anchor(box, w, h, side)
			bar:ClearAllPoints()
			bar:SetPoint(at, UIParent, at, ax / box.k, ay / box.k)
		end
	end
	local d = bar.lemDefault -- (Edit Mode's Reset Position, in the bar's own units)
	if d then d.point, d.x, d.y = point, x, y end
end

-- Each bar is on its own. The rescue buttons are over your buffs' until you put them somewhere; from the first time you move
-- or resize those (or the group's) they have the place and the side they have now, and stay there. onlyMoved: not one more
-- place for them (another layout of yours: they look for room over it).
function apart(onlyMoved)
	local bar = ns.Rescue and ns.Rescue.bar
	if not bar then return end
	local own = posOf("rescue")
	local box = not own and not onlyMoved and ns.Snap.box(bar)
	if not own and not box then return end
	db.rescueSide = rescueSide()
	if own then return end
	local w, h = UIParent:GetSize()
	local point, x, y = ns.Snap.anchor(box, w, h, HANG[Buttons.alignOf("rescue")])
	if bar.up then point, y = "BOTTOM" .. (point:match("LEFT") or point:match("RIGHT") or ""), box.b end -- (more of them: away from yours)
	setPos("rescue", { point, point, x, y, up = bar.up })
end

-- Where a bar is now goes into its place, hung by the side its buttons start from: it grows away from that. p: its place
-- where the game does not tell its box.
local function keep(bar, p, layout, box)
	if bar.barKey == "party" then return Beside.keep(Beside.where(), layout) end
	box = box or ns.Snap.box(bar)
	if box then
		local w, h = UIParent:GetSize()
		local point, x, y = ns.Snap.anchor(box, w, h, HANG[Buttons.alignOf(bar.barKey)])
		p = { point, point, x, y }
	end
	if not p then return end
	if bar.barKey == "rescue" then db.rescueSide = rescueSide() elseif BUFFS[bar.barKey] then apart() end
	setPos(bar.barKey, p, layout)
	if locked() then return end
	if bar.barKey ~= "rescue" then placeBar(bar) end
	placeRescue(bar.barKey == "rescue")
end

-- The box stays where it is (its top, where a layout needs more height), its buttons go to that side of it.
function Buttons.setAlign(key, side)
	if not mine or locked() then return end
	if BUFFS[key] then apart() end
	local bar = barOf(key)
	local box = ns.Snap.box(bar)
	db[ALIGN[key]] = side
	if key == "rescue" and not posOf(key) then return placeRescue(true) end -- (it has no place of its own yet, nor gets one)
	Buttons.layout()
	if box then
		box.b = box.t - (bar:GetHeight() or 0) * box.k
		keep(bar, nil, nil, box)
	else
		Buttons.place()
	end
end

-- 0.1.3 and before had the big one of "next first" at the left end of its box. It is in the middle now, the small ones
-- under it: the box goes to where the big one was. A box you had put in the middle of the screen stays there.
function Buttons.recentre(c)
	local function one(p, s)
		if type(p) ~= "table" or type(p[1]) ~= "string" then return end
		local x, y = tonumber(p[3]) or 0, tonumber(p[4]) or 0
		local side, high = p[1]:find("LEFT") or p[1]:find("RIGHT"), GAP + SMALL
		if side or math.abs(x) > 12 then x = x - 66.5 * s end
		if p[1]:find("BOTTOM") then y = y - high * s elseif not p[1]:find("TOP") then y = y - high / 2 * s end
		p[3], p[4] = x, y
	end
	if type(c.places) ~= "table" then return end
	local all = { c.places }
	for _, of in pairs(type(c.places.layouts) == "table" and c.places.layouts or {}) do all[#all + 1] = of end
	for _, of in ipairs(all) do
		if type(of) == "table" then
			one(of.mineN, tonumber(c.scale) or 1)
			one(of.groupN, tonumber(c.groupScale) or 1)
			for key, name in pairs(ALIGN) do -- a row at a side of the screen grew away from it: it still does
				local at = (c[LAYOUT[key]] or "row") == "row" and type(of[key]) == "table" and tostring(of[key][1]) or ""
				c[name] = c[name] or at:find("LEFT") and "left" or at:find("RIGHT") and "right" or nil
			end
		end
	end
end

-- When a bar shows, as chosen in Edit Mode (which itself always shows it). The one key works all the same.
Buttons.WHEN = { "always", "combat", "peace", "group", "instance" }
function Buttons.whenName(when)
	return when == "combat" and L("Savaşta", "In a fight") or when == "peace" and L("Savaş dışında", "Out of a fight")
		or when == "group" and L("Grupta ve raid'de", "In a group or raid") or when == "instance" and L("Zindanda, raid'de, savaş alanında", "In dungeons, raids, battlegrounds")
		or when == "never" and L("Hiçbir zaman", "Never") or L("Her zaman", "Always")
end
local function nowIs(when)
	if when == "combat" then return inFight end
	if when == "peace" then return not inFight end
	if when == "group" then return Core.ask(IsInGroup) == true end
	if when == "instance" then return (Core.ask(IsInInstance)) == true end
	return when ~= "never"
end

function Buttons.place()
	if not mine or locked() then return end
	placeBar(mine)
	placeBar(group)
	for _, bar in ipairs(ns.Trinkets and ns.Trinkets.bars or {}) do placeBar(bar) end
	if ns.Cures and ns.Cures.bar then placeBar(ns.Cures.bar) end
	placeRescue(true)
	Beside.again()
end

function Buttons.resetPlaces()
	if db then db.places = {} end
	Buttons.place()
end

-- A character's places in an Edit Mode layout, and the table they are in. nil: none.
local function placesIn(c, layout)
	local all = type(c) == "table" and type(c.places) == "table" and c.places.layouts
	local of = type(all) == "table" and all[layout]
	if type(of) == "table" then return of, all end
end

-- Every character's places in layout `from` go to layout `to` (nil: dropped).
local function layoutPlaces(from, to)
	if type(from) ~= "string" then return end
	for _, c in pairs(ns.root.chars) do
		local of, all = placesIn(c, from)
		if of then
			all[from] = nil
			if to then all[to] = of end
		end
	end
end

-- A layout was made: it starts with the places of the one it comes from (source), for every character, or for this one
-- alone when the layout is its own. The library says which one only for a copy: "New Layout", and Save on the game's own
-- Modern, come from the one in use. And it takes the last of the game's list for the new one, where the account's layouts
-- stand before a character's: the new one is what the library's list, still the old one now, does not have. Places that
-- are there already stay as they are.
local function newLayout(source)
	local from = source or layoutName()
	if not from then return end
	if from == LAYOUT_STYLE_MODERN then from = "Modern" elseif from == LAYOUT_STYLE_CLASSIC then from = "Classic" end -- (the library's names for them)
	local old = {}
	for _, l in ipairs(ns.LibEditMode.layoutCache or {}) do old[l.layoutName] = true end
	for _, l in ipairs(C_EditMode.GetLayouts().layouts) do
		if not old[l.layoutName] then
			local own = l.layoutType == (Enum.EditModeLayoutType and Enum.EditModeLayoutType.Character or 2)
			for _, c in pairs(own and { db } or ns.root.chars) do
				local of, all = placesIn(c, from)
				if of and all[l.layoutName] == nil then
					local new = {}
					for k, p in pairs(of) do new[k] = { p[1], p[2], p[3], p[4], up = p.up } end
					all[l.layoutName] = new
				end
			end
		end
	end
end

-- Moving leaves nothing on the screen: hold Alt and a cover over the bar takes the mouse. In the game's Edit Mode the
-- game's own box moves it (LibEditMode); without that the cover does it there, tinted and named. Never in a fight.
local covers = {}
local function said(name) return T(type(name) == "function" and name() or name) end -- (a bar's name)

local function stopMove(bar)
	if not bar.moving then return end
	bar.moving = nil
	bar:StopMovingOrSizing()
	if bar.SetUserPlaced then bar:SetUserPlaced(false) end -- its place is in our own settings
	ns.Snap.finish(bar)
	local p, _, rel, x, y = bar:GetPoint()
	local s = bar:GetScale() or 1
	keep(bar, { p, rel, (x or 0) * s, (y or 0) * s })
	Buttons.updateCovers()
end

function Buttons.updateCovers()
	for _, c in ipairs(covers) do
		local own = editMode and not c.bar.lem
		local on = c.bar.moving or (not (editMode and c.bar.lem) and not locked() and (editMode or (IsAltKeyDown() and not db.locked)))
		c.tint:SetShown(own and true or false)
		c.name:SetText(said(c.said))
		c.name:SetShown(own and true or false)
		c:SetShown(on and true or false)
	end
end

local function buildCover(bar, name)
	local c = CreateFrame("Button", nil, bar)
	c.bar, c.said = bar, name
	c:SetAllPoints(bar)
	c:SetFrameLevel((bar:GetFrameLevel() or 1) + 50)
	c:RegisterForDrag("LeftButton")
	c:SetScript("OnDragStart", function()
		if locked() or (db.locked and not editMode) then return end
		if BUFFS[bar.barKey] then apart() end
		bar:SetMovable(true)
		bar:StartMoving()
		bar.moving = true
		ns.Snap.start(bar)
	end)
	c:SetScript("OnDragStop", function() stopMove(bar) end)
	local hl = c:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(c)
	if not setAtlas(hl, "editmode-actionbar-selected-nineslice-center") then hl:SetColorTexture(1, 0.82, 0.35, 1) end
	hl:SetAlpha(0.3)
	c.tint = c:CreateTexture(nil, "ARTWORK")
	c.tint:SetAllPoints(c)
	if not setAtlas(c.tint, "editmode-actionbar-highlight-nineslice-center") then c.tint:SetColorTexture(0.25, 0.55, 1, 0.3) end
	c.name = fontString(c, GameFontHighlightSmall, "CENTER")
	c.name:SetPoint("CENTER", c, "CENTER", 0, 0)
	c.name:SetText(said(name))
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(said(name), 1, 0.82, 0)
		line(L("Sürükle: taşı", "Drag to move"))
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- Alt let go while the game was not in front (Alt + Tab): the key-up never came
	c:SetScript("OnUpdate", function(self)
		if not bar.moving and (locked() or not (editMode or IsAltKeyDown())) then self:Hide() end
	end)
	c:Hide()
	covers[#covers + 1] = c
	bar.cover = c
end

local function addToEditMode(bar, name)
	local lem = ns.LibEditMode
	if not (lem and lem.AddFrame and lem.SettingType and EditModeManagerFrame) then return end
	local key = bar.barKey
	local trinket = db[key .. "Frame"] ~= nil
	if key ~= "party" then -- (theirs is by a member's frame: Beside.arrange)
		local point, x, y = firstPlace(key, scaleOf(key))
		bar.lemDefault = { point = point, x = x, y = y }
	end
	local ways = {}
	for i, way in ipairs(Buttons.LAYOUTS) do
		if BUFFS[key] or i <= 2 then ways[i] = { text = T(Buttons.layoutName(way)), value = way } end
	end
	local sides = { { text = T(L("Sol", "Left")), value = "left" }, { text = T(L("Orta", "Center")), value = "center" },
		{ text = T(L("Sağ", "Right")), value = "right" } }
	local function times(list, name)
		local out = {}
		for i, when in ipairs(list) do out[i] = { text = T((name or Buttons.whenName)(when)), value = when } end
		return out
	end
	local ok, err = pcall(function()
		lem:AddFrame(bar, function(_, layout, point, x, y)
			if type(point) ~= "string" then return end
			local k, d = bar:GetScale() or 1, bar.lemDefault
			if (key == "rescue" or key == "party") and point == d.point and math.abs(x - d.x) < 0.5 and math.abs(y - d.y) < 0.5 then -- (Reset Position: over yours, by their frames)
				setPos(key, nil, layout)
				db.places[key] = nil
				if key == "party" then return Beside.keep(nil) end
				return placeRescue(true)
			end
			keep(bar, { point, point, (x or 0) * k, (y or 0) * k }, layout)
		end, bar.lemDefault, said(name))
		bar.lem = true
		if type(name) == "function" then lem.frameSelections[bar].system.GetSystemName = function() return said(name) end end
		ns.Snap.attach(lem, bar)
		if key == "party" then -- (they may stand on the party frame: over its box)
			local sel = lem.frameSelections[bar]
			sel:SetFrameLevel((sel:GetFrameLevel() or 1000) + 5)
		end
		if BUFFS[key] then lem.frameSelections[bar]:HookScript("OnDragStart", function() apart() end) end
		local settings = { {
			kind = lem.SettingType.Dropdown,
			name = T(L("Diziliş", "Layout")),
			default = "row",
			values = ways,
			get = function() return Buttons.layoutOf(key) end,
			set = function(_, v)
				Buttons.setLayout(key, v)
				ns.Window.refresh()
			end,
			disabled = locked,
		}, {
			kind = lem.SettingType.Dropdown,
			name = T(L("Hizalama", "Alignment")),
			desc = T(L("Düğmeler kutunun solunda, ortasında ya da sağında durur; sıra o yandan büyür. Başka bir barın yanındaysa ona değen yanı seç.",
				"The buttons are on the left, in the middle or on the right of the box; a row grows from there. Beside another bar choose the side that touches it.")),
			default = "center",
			values = sides,
			get = function() return Buttons.alignOf(key) or "center" end,
			set = function(_, v)
				Buttons.setAlign(key, v)
				C_Timer.After(0, function() pcall(lem.RefreshFrameSettings, lem, bar) end) -- (its X and Y)
			end,
			hidden = function() return Buttons.alignOf(key) == nil end,
			disabled = locked,
		}, {
			kind = lem.SettingType.Dropdown,
			name = T(L("Ne zaman görünsün", "When to show")),
			desc = T(BUFFS[key] and L("Eksik buff düğmeleri. Tek tuş her zaman çalışır.", "The buttons of missing buffs. The one key always works.")
				or L("Bu trinket'in düğmesi. Gizlediğin, Düzen Modu'nda soluk durur.", "This trinket's button. A hidden one is faint in Edit Mode.")),
			default = "always",
			values = trinket and times(ns.TRINKET_WHEN, ns.Trinkets.whenName) or times(Buttons.WHEN),
			get = function() return db[WHEN[key]] end,
			set = function(_, v)
				db[WHEN[key]] = v
				Buttons.queue()
				ns.Window.refresh()
			end,
			disabled = locked,
		}, {
			kind = lem.SettingType.Slider,
			name = T(L("Boyut", "Size")),
			desc = T(key == "party" and L("Parti çerçevesine sığan boyuta göre", "As a share of the size that fits the party frame")
				or L("Oyunun aksiyon barı düğmelerine göre", "As a share of the game's action bar buttons")),
			default = math.floor(1 / whole(key) * 20 + 0.5) * 5,
			minValue = 50,
			maxValue = 150,
			valueStep = 5,
			formatter = function(v)
				v = math.floor((tonumber(v) or 0) + 0.5)
				return L("%" .. v, v .. "%")
			end,
			get = function() return math.floor(Buttons.share(key) * 100 + 0.5) end,
			set = function(_, v) Buttons.setShare(key, (tonumber(v) or 100) / 100) end,
			disabled = locked,
		} }
		if not WHEN[key] then table.remove(settings, 3) end
		if trinket or key == "cure" or key == "party" then -- (one button, or as many as are missing: no layout, no side)
			table.remove(settings, 1)
			table.remove(settings, 1)
		end
		if trinket then
			table.insert(settings, 2, {
				kind = lem.SettingType.Dropdown,
				name = T(L("Çerçeve", "Frame")),
				desc = T(ns.Trinkets.ABOUT),
				default = "random",
				height = 400,
				values = function() return ns.Trinkets.choices() end,
				get = function() return db[key .. "Frame"] end,
				set = function(_, v) ns.Trinkets.setFrame(key, v) end,
				disabled = locked,
			})
		end
		local big = key == "mine" and Buttons.bigName()
		if big then
			table.insert(settings, 4, {
				kind = lem.SettingType.Dropdown,
				name = T(big),
				desc = T(L("Üstündeki kalkanın büyük simgeleri, kalan süresiyle.", "The big icons of the shield on you, with the time left.")),
				default = "always",
				values = times({ "always", "combat", "peace", "never" }),
				get = function() return db.shownWhen end,
				set = function(_, v)
					db.shownWhen = v
					Buttons.queue()
				end,
				disabled = locked,
			})
		end
		if NAMES[key] then
			table.insert(settings, 3, {
				kind = lem.SettingType.Checkbox,
				name = T(L("Adını göster", "Show its name")),
				desc = T(L("Büyük düğmenin adı. Kapalıysa yalnız simgesi durur; adını üstüne gelince okursun.",
					"The name at the big button. Off: only its icon; point at it to read the name.")),
				default = true,
				get = function() return Buttons.named(key) end,
				set = function(_, v)
					Buttons.setNamed(key, v)
					ns.Window.refresh()
				end,
				hidden = function() return Buttons.layoutOf(key) ~= "next" end,
				disabled = locked,
			})
		end
		if key == "group" or key == "party" then
			table.insert(settings, 1, {
				kind = lem.SettingType.Checkbox,
				name = T(L("Partide herkesin yanında", "Party: beside each member")),
				desc = T(L("Açıkken partinde her üyenin eksiği kendi çerçevesinin yanında çıkar; o simgelerin kendi kutusu var, bu bar raid içindir. Kapalıyken partide de bu bar kullanılır: her buff için tek düğme.",
					"On: in a party what each member misses shows beside that one's frame; those icons have a box of their own, and this bar is for a raid. Off: this bar in a party too, one button for each buff.")),
				default = true,
				get = function() return not db.partyOnBar end,
				set = function(_, v)
					db.partyOnBar = not v
					Buttons.layout()
					ns.Window.refresh()
				end,
				disabled = locked,
			})
		end
		local skins = {}
		for i, s in ipairs(Buttons.skins()) do skins[i] = { text = T(s[2]), value = s[1] } end
		if #skins > 1 then
			table.insert(settings, #settings, {
				kind = lem.SettingType.Dropdown,
				name = "Skin",
				desc = T(L("Yalnız bu barın düğmeleri.", "The buttons of this bar only.")),
				default = "game",
				values = skins,
				get = function() return Buttons.skinNow(key) end,
				set = function(_, v)
					Buttons.setSkin(v, key)
					ns.Window.refresh()
				end,
				hidden = function() return not Buttons.skinSeen(key) end,
				disabled = locked,
			})
		end
		lem:AddFrameSettings(bar, settings)
		lem:AddFrameSettingsButtons(bar, { {
			text = T(L("Buff Up Forever ayarları", "Buff Up Forever settings")),
			click = function() ns.Window.toggle((BUFFS[key] or key == "party") and 4 or 6) end,
		} })
	end)
	if not ok then Core.report("Edit Mode", err) end
end

local function hookEditMode()
	local lem = ns.LibEditMode
	if lem and lem.RegisterCallback and EditModeManagerFrame then
		local ok, err = pcall(function()
			lem:RegisterCallback("layout", function() Buttons.place() end)
			lem:RegisterCallback("create", function(_, _, source) newLayout(source) end)
			lem:RegisterCallback("rename", function(old, new) layoutPlaces(old, new) end)
			lem:RegisterCallback("delete", function(name) layoutPlaces(name, nil) end)
			-- The library looks at the number of the layout in use only: a new one may take the number of the last one
			EventRegistry:RegisterFrameEventAndCallback("EDIT_MODE_LAYOUTS_UPDATED", function() C_Timer.After(0, Buttons.place) end, Buttons)
			-- A number typed in its X or Y box: the library would move the bar in a fight too, which the game blocks
			local move = lem.internal.MoveParentToPoint
			lem.internal.MoveParentToPoint = function(...) if not locked() then return move(...) end end
		end)
		if not ok then Core.report("Edit Mode", err) end
	end
	if EventRegistry and EventRegistry.RegisterCallback then
		EventRegistry:RegisterCallback("EditMode.Enter", function()
			editMode = true
			Buttons.updateCovers()
			Buttons.layout() -- (an empty bar shows there too, to be moved)
		end, Buttons)
		EventRegistry:RegisterCallback("EditMode.Exit", function()
			editMode = false
			for _, c in ipairs(covers) do
				stopMove(c.bar)
				for _, g in ipairs({ c.bar.ghosts or false, c.bar.ghost or false }) do if g then g:Hide() end end -- (in a fight too: the layout below waits for its end)
			end
			Buttons.updateCovers()
			Buttons.layout()
		end, Buttons)
	end
end

-- ---------------------------------------------------------------------------------------------
-- The bars

-- Where the next one comes first: the one the key casts now (test), else the list's own first
local function nextFirst(key, list, test)
	if Buttons.layoutOf(key) ~= "next" then return list end
	for i, need in ipairs(list) do
		if i > 1 and test(need) then
			local out = { need }
			for _, other in ipairs(list) do if other ~= need then out[#out + 1] = other end end
			return out
		end
	end
	return list
end

-- Where the i-th of n buttons of a layout is, from the box's corner. "Next first": the small ones stand beside the big one,
-- at its foot; with that in the middle, in a row under it, their middle under its middle.
local function cell(way, i, n, side)
	if way == "column" then return 0, (i - 1) * (SIZE + GAP) end
	if way == "list" then return 0, (i - 1) * (LIST_S + LIST_GAP) end
	if way == "row" then return (i - 1) * (SIZE + GAP), 0 end
	local x = bigAt(side)
	if i == 1 then return x, 0 end
	local along = (i - 2) * (SMALL + SMALL_GAP)
	if side == "left" then return x + BIG + BESIDE + along, BIG - SMALL end
	if side == "right" then return x - BESIDE - SMALL - along, BIG - SMALL end
	return x + (BIG - (n - 1) * (SMALL + SMALL_GAP) + SMALL_GAP) / 2 + along, BIG + GAP
end

-- The buffs a fight spell gives you (Ice Barrier: its shield, and WoW Forever's Frigid Power), big, with the time left, for as
-- long as each lasts: over its button, whose own cooldown is seen once the shield is gone. Your other shields (a ward, Mana
-- Shield) stand beside them. WoW Forever hides your buffs from addons in a fight, but draws the ones an addon names (its aura container; it does
-- not tell us which are on). Elsewhere, on Classic Era, they can be read.
-- Nothing here takes the mouse: a click goes to the button under it.
-- { b = the spell's entry, host =, spots = { a place for each }, arts = { what is drawn there }, read =, castAt =,
--   till = its cooldown ends, sent = { you cast each }, ends = { each is gone by then }, over =, two = may the first two be on?,
--   beside = where the others go (placeShown), dx = }
local shown
local PAIR = 4 -- between the two of them, side by side with their middle on a button's

-- Do the two go over the spell's button, their middle on its middle? (A fight, or where the game hides the buffs: the
-- button is there whether the shield is on you or not.)
local function pairOver(way, list)
	if not shown or not shown.spots[2] or not Core.isForever() or not (inFight or Core.hidden()) then return false end -- (Classic Era: one only)
	if not nowIs(db.shownWhen) then return false end
	return list[1] ~= nil and list[1].key == shown.b.key and (way == "next" or (way ~= "list" and #list == 1))
end

-- "Next first", the shield on you and only a mana gem, a scroll or food missing: the big place stays the shield's, those
-- are small beside it.
local function keepsPlace(way, list)
	if way ~= "next" or not shown or not list[1] or inFight or not nowIs(db.shownWhen) then return false end
	for _, need in ipairs(list) do
		if need.first or not (need.item or need.lack) then return false end
	end
	return Core.find(Core.group()[1], Core.namesOf("show." .. shown.b.key .. 1, shown.b.show[1]), true) ~= nil
end

local function shownNames(i) return Core.namesOf("show." .. shown.b.key .. i, shown.b.show[i]) end

-- Until when each of them may be on you (shown.ends). Where the game hides your buffs nobody tells when a shield breaks; your
-- own cast tells when it is over at the latest (Buttons.castNoted).
local function readEnds()
	if Core.hidden() then return end
	local now = GetTime()
	for i in ipairs(shown.b.show) do
		if now - (shown.sent[i] or 0) >= 1.5 then -- (just cast: it is on its way)
			local e = Core.find(Core.group()[1], shownNames(i), true, true)
			shown.ends[i] = e and type(e.exp) == "number" and e.exp or 0
		end
	end
end

-- "Next first", from the left or the right: the small ones beside the big one make room for the two, and for the others: in
-- a fight for each you know, they cannot move then
local function room()
	readEnds()
	local n = 1
	for i = 3, #shown.b.show do
		local on
		if Core.hidden() or inFight then on = Core.topIndex(shown.b.show[i]) else on = shown.ends[i] > 0 end
		if on then n = n + 1 end
	end
	return (BIG + PAIR) * n
end

local function art(parent)
	local a = CreateFrame("Frame", nil, parent)
	a:SetAllPoints(parent)
	a:EnableMouse(false)
	a.box = a
	regions(a)
	a.cd = newCooldown(a)
	if a.cd.SetReverse then a.cd:SetReverse(true) end -- (darker as it runs out, like the game's own buffs)
	if a.cd.SetDrawBling then a.cd:SetDrawBling(false) end -- (no flash as one ends)
	if a.cd.SetHideCountdownNumbers then a.cd:SetHideCountdownNumbers(false) end
	dress(a, BIG, Buttons.skinNow("mine"))
	return a
end

local function shownEntry()
	local b
	for _, entry in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do if entry.show then b = entry end end
	return b
end
-- The name of their spell; nil: your class has none
function Buttons.bigName()
	local b = shownEntry()
	return b and (Core.spellName(b.spell) or L("Büyük simgeler", "Big icons"))
end

local function buildShown()
	local b = shownEntry()
	if not b then return end
	local host = CreateFrame("Frame", "BuffUpForeverShown", UIParent)
	host:SetSize(BIG * 2 + GAP, BIG)
	host:SetFrameStrata("MEDIUM")
	host:SetFrameLevel((mine:GetFrameLevel() or 1) + 20) -- (over the buttons, under the cover that moves them)
	host:EnableMouse(false)
	host:SetAlpha(0) -- (faded, never hidden: the game's container keeps its auras up to date)
	shown = { b = b, host = host, spots = {}, arts = {}, sent = {}, ends = {} }
	for i, ids in ipairs(b.show) do shown.ends[i] = GetTime() + ids.lasts end -- (a /reload in a fight: they may be on)
	Buttons.shown = shown
	for i = 1, #b.show do
		local spot = CreateFrame("Frame", nil, host)
		spot:SetSize(BIG, BIG)
		spot:SetPoint("LEFT", host, "LEFT", (i - 1) * (BIG + GAP), 0)
		spot:EnableMouse(false)
		shown.spots[i] = spot
	end
	if not Core.isForever() then
		shown.read = true
		return
	end
	local box
	local ok, err = pcall(function()
		box = CreateFrame("AuraContainer", nil, host, "CustomAuraContainerTemplate")
		box:SetAllPoints(host)
		box:SetUnit("player")
		for i, ids in ipairs(b.show) do
			local only = {}
			for _, id in ipairs(ids) do only[id] = true end
			box:AddAuraSlot("buff" .. i, "HELPFUL", { candidateFilters = { includeSpellIDs = only }, initializeFrame = function(f)
				f:SetAllPoints(shown.spots[i]) -- (its own anchors cannot change in a fight: its place's do)
				f:EnableMouse(false)
				local a = art(f)
				f:SetIcon(a.icon)
				f:SetDurationCooldown(a.cd)
				shown.arts[i] = a
			end })
		end
	end)
	if ok and #shown.arts == #b.show then return end
	-- a client without it: what can be read (out of a fight), and what your casts tell
	Core.log("no aura container: " .. tostring(err))
	if box then pcall(box.Hide, box) end
	shown.arts, shown.read = {}, true
end

-- The places of the others beside the two: next to the last of them, or next to the button (the middle, where none is) when
-- neither can be on; one after another, with no hole for one that cannot be on. In a fight with the two in the middle the
-- button's own picture stands in the shield's place under them: when the shield breaks while Frigid Power is still on, all of
-- it is seen there, with its cooldown. seatShown moves all that, in a fight too: nothing a fight protects hangs on it (a
-- client that sees it another way: each has a place of its own from the start).
local function guarded(f) -- (does a fight hold it?)
	local ok, is = pcall(f.IsProtected, f)
	return not ok or is == true
end

local function seatShown()
	local at = shown and shown.beside
	if not at then return end
	readEnds()
	local now = GetTime()
	local two = editMode or now < math.max(shown.ends[1], shown.ends[2])
	shown.two = two
	local fixed = shown.spots[3] and guarded(shown.spots[3])
	local on, n = {}, 0
	for i = 3, #shown.spots do
		if editMode then on[i] = Core.topIndex(shown.b.show[i]) else on[i] = fixed or now < shown.ends[i] end
		if on[i] then n = n + 1 end
	end
	local x = (two or fixed) and at.with or at.middle and at.middle - (math.max(n, 1) * (BIG + PAIR) - PAIR) / 2 or at.without
	for i = 3, #shown.spots do
		local spot = shown.spots[i]
		if spot.x ~= x and not (fixed and locked()) then
			spot.x = x
			spot:ClearAllPoints()
			spot:SetPoint("LEFT", shown.spots[1], "LEFT", x, 0)
		end
		if on[i] then x = x + at.step end
	end
	for _, b in ipairs(mine.buttons) do
		local dx = two and shown.over and b.need and b.need.key == shown.b.key and shown.dx or 0
		if (b.dx or 0) ~= dx and not (locked() and guarded(b.box)) then
			b.dx = dx
			b.box:SetPoint("LEFT", b, "LEFT", dx, 0)
		end
	end
end

-- Their place: at the spell's button when that is the last one (in a fight it is), else after the last one. "Next first"
-- has another one big then: they go to its free side, over it where it is in the middle. With no button on the screen, or
-- over the spell's own (pairOver), they are in the first button's place: their middle on its middle, or from the side
-- the buttons are on.
local function placeShown(way, list)
	if not shown then return end
	local function place(x, y)
		shown.host:SetPoint("TOPLEFT", mine, "TOPLEFT", x, y)
		shown.top = y
	end
	local n, at = math.min(#list, #mine.buttons), nil
	for i = 1, n do if list[i].key == shown.b.key then at = i end end
	local host, one, two = shown.host, shown.spots[1], Core.isForever() and shown.spots[2] or nil
	host:SetScale(mine:GetScale() or 1)
	host:ClearAllPoints()
	if two then two:ClearAllPoints() end
	shown.over = pairOver(way, list)
	local side = Buttons.alignOf("mine") or "center"
	local x0 = way == "next" and bigAt(side) or 0
	shown.dx = side == "center" and (BIG + PAIR) / 2 or 0
	if shown.keeps then n = 0 end
	-- the others' places, from the shield's left edge: the first one's with the two there, and without them; from one to the
	-- next; middle: without them, and with no button, they have their middle there
	local beside = {}
	shown.beside = beside
	if shown.over or (n == 0 and way ~= "list" and two) then
		local first = way == "next" and BIG or SIZE
		local x = side == "left" and 0 or side == "right" and first - BIG or (first + PAIR) / 2
		place(EDGE + x0 + x, -EDGE + (BIG - first) / 2)
		if side == "left" then two:SetPoint("LEFT", one, "RIGHT", PAIR, 0) else two:SetPoint("RIGHT", one, "LEFT", -PAIR, 0) end
		if side == "center" then
			beside.with, beside.without, beside.step = BIG + PAIR, (first + PAIR) / 2, BIG + PAIR
			if not shown.over then beside.middle = -PAIR / 2 end
		else
			local dir = side == "right" and -1 or 1
			beside.with, beside.without, beside.step = dir * 2 * (BIG + PAIR), shown.over and dir * (first + PAIR) or 0, dir * (BIG + PAIR)
		end
		return seatShown()
	end
	if way == "next" then
		local other = n > 0 and at ~= 1
		if other and side == "center" then -- (over its name)
			place(EDGE + x0 + (two and (BIG + PAIR) / 2 or 0), -EDGE + BIG + (Buttons.named("mine") and 20 or GAP))
			if two then two:SetPoint("RIGHT", one, "LEFT", -PAIR, 0) end
			beside.with, beside.step, beside.middle = BIG + PAIR, BIG + PAIR, two and -PAIR / 2 or BIG / 2
			return seatShown()
		end
		local away = side == "right" and 1 or -1
		place(EDGE + x0 + (other and away * (BIG + BESIDE) or 0), -EDGE)
		if two and away == 1 then two:SetPoint("LEFT", one, "RIGHT", BESIDE, 0) elseif two then two:SetPoint("RIGHT", one, "LEFT", -BESIDE, 0) end
		local step = side == "center" and BIG + BESIDE or away * (BIG + BESIDE)
		beside.step = step
		beside.with = side ~= "center" and two and step * 2 or step -- (in the middle Frigid Power is on the other side)
		beside.without = n > 0 and not other and step or 0
		return seatShown()
	end
	if at ~= n then at = nil end
	local x, y = cell(way, at or n + 1, n, side)
	if way == "list" and at then y = y + LIST_S + LIST_GAP end -- (under its row: the row has its name)
	if way == "row" then y = y - (BIG - SIZE) / 2 end
	if n == 0 and way ~= "list" then x = (SIZE - BIG) / 2 end
	place(EDGE + x, -(EDGE + y))
	if two then two:SetPoint("LEFT", one, "RIGHT", GAP, 0) end
	beside.with, beside.without, beside.step = (BIG + GAP) * (two and 2 or 1), at and way ~= "list" and SIZE + GAP or 0, BIG + GAP
	seatShown()
end

-- When the spell's cooldown is over (shown.till: until then the one key goes on behind it). Not the global one, nor a lockout
-- (you were interrupted). Where the numbers are hidden your own cast tells, and the game that it is on none at all.
local function readCooldown(spell)
	local now = GetTime()
	if shown.castAt and now - shown.castAt < 1 then return end -- (the game's word may still be the one before the cast)
	local start, dur, hidden, active = Core.spellCooldown(spell)
	if not hidden then
		shown.till = type(start) == "number" and type(dur) == "number" and dur > shown.b.cooldown / 2 and start + dur or 0
	elseif secret(active) or type(active) ~= "boolean" then
		shown.till = shown.till or 0
	elseif not active then
		shown.till = 0
	elseif not shown.till then
		shown.till = now + shown.b.cooldown -- (a /reload in a battleground: when it began is not known)
	end
end

-- On or not, now. It may change in a fight: nothing here is secure. (Not missing but on you: also where your buttons are
-- off, in a city or an inn.)
local function showShown()
	if not shown then return end
	local spell = db.mine and Core.wanted(shown.b) and Core.buffSpell(shown.b)
	if spell then readCooldown(spell) end
	local quiet = not locked() and Buttons.last and Buttons.last.quiet
	local on = spell and not editMode and (not quiet or quiet == "resting") and nowIs(db.shownWhen)
	shown.host:SetAlpha(on and 1 or 0)
	seatShown()
	for _, b in ipairs(mine.buttons) do -- (the name beside the big one would stick out from under them)
		b.name:SetAlpha(on and shown.over and shown.two and b.need and b.need.key == shown.b.key and 0 or 1)
	end
	if not shown.read then return end
	local me = Core.group()[1]
	for i, ids in ipairs(shown.b.show) do
		local e = on and Core.find(me, shownNames(i), true, true)
		local left = e and Core.leftOf(e)
		local a = shown.arts[i]
		if left and left > 0 and type(e.dur) == "number" and e.dur > 0 then
			if not a then
				a = art(shown.spots[i])
				shown.arts[i] = a
			end
			if a.exp ~= e.exp then
				a.exp = e.exp
				a.icon:SetTexture(e.icon or Core.spellIcon(ids[1]) or QUESTION)
				a.cd:SetCooldown(e.exp - e.dur, e.dur)
			end
			a:Show()
		elseif a then
			a:Hide()
		end
	end
end

-- The skin on them. The game may keep an addon from its own aura frames while it hides the auras: then later.
local function dressShown()
	if not shown then return end
	for _, a in pairs(shown.arts) do pcall(dress, a, BIG, Buttons.skinNow("mine")) end
end

-- In Edit Mode, with nothing missing: where the icons come, to see what one moves. Yours with a shield to show: its icons.
local function ghosts(bar, way, side, on)
	local g = bar.ghosts
	if not on then
		if g then g:Hide() end
		return
	end
	if not g then
		g = CreateFrame("Frame", nil, bar)
		g:SetAllPoints(bar)
		g:SetAlpha(0.75)
		bar.ghosts = g
		for i = 1, math.max(3, bar == mine and shown and #shown.spots or 0) do g[i] = Buttons.sample(g, SIZE, Buttons.skinNow(bar.barKey)) end
	end
	local two = bar == mine and shown and way ~= "list" and db.shownWhen ~= "never" and Core.wanted(shown.b) and Core.buffSpell(shown.b) and shown.spots
	local entries = ns.CLASS_BUFFS[Core.playerClass()] or {}
	for i, b in ipairs(g) do
		local size = two and BIG or way == "list" and LIST_S or way ~= "next" and SIZE or i == 1 and BIG or SMALL
		local id = two and shown.b.show[i] and shown.b.show[i][1] or entries[i] and entries[i].spell
		b:SetSize(size, size)
		dress(b, size, Buttons.skinNow(bar.barKey))
		b.icon:SetTexture(id and Core.spellIcon(id) or QUESTION)
		b:ClearAllPoints()
		if two then
			if two[i] then b:SetAllPoints(two[i]) end
			b:SetShown(two[i] ~= nil and Core.spellIcon(id) ~= nil and (i < 3 or Core.topIndex(shown.b.show[i]) ~= nil))
		else
			local x, y = cell(way, i, 3, side)
			if way ~= "next" then x, y = 0, 0 end -- (its box is for one now)
			b:SetPoint("TOPLEFT", bar, "TOPLEFT", EDGE + x, -(EDGE + y))
			b:SetShown(i == 1 or way == "next" and i <= 3)
		end
	end
	g:Show()
end

-- Where Rescue.lua's bar comes until you move it: over yours, over the group's too where that is in its way; no room there:
-- under yours. Its point and offsets, in its own units; last: is it over? nil: the game does not say where yours is.
local function overMine(bar)
	local function name(key) return Buttons.layoutOf(key) == "next" and Buttons.alignOf(key) == "center" and Buttons.named(key) and 18 or 0 end -- (over the big one)
	local box, other = ns.Snap.box(mine), group:IsShown() and ns.Snap.box(group)
	if not box then return nil end
	local over, under = name("mine"), 0
	if shown and shown.top and Core.wanted(shown.b) and nowIs(db.shownWhen) then -- (the shield's icons stand out over yours, or under it)
		over = math.max(over, shown.top + GAP)
		under = math.max(0, BIG + GAP - shown.top - mine:GetHeight())
	end
	local wide, high = UIParent:GetSize()
	local k, side = bar:GetScale() or 1, Buttons.alignOf("rescue")
	local w, h = bar:GetWidth() * k, bar:GetHeight() * k
	local l = side == "left" and box.l or side == "right" and box.r - w or (box.l + box.r - w) / 2
	l = math.max(0, math.min(l, wide - w))
	local b = box.t + over * box.k
	if other and other.l < l + w and other.r > l and other.b < b + h and other.t > b then b = other.t + name("group") * other.k end
	local up = b + h <= high
	if not up then b = box.b - under * box.k - h end
	local point, x, y = ns.Snap.anchor({ l = l, r = l + w, b = b, t = b + h }, wide, high)
	return point, x / k, y / k, up
end

-- Rescue.lua's bar to its place: over yours until you move it in Edit Mode, whose Reset Position brings it back there. again:
-- also where nothing about it changed (else left alone: you may be dragging it). Out of combat.
function placeRescue(again)
	local bar = ns.Rescue and ns.Rescue.bar
	if not bar or locked() then return end
	local ok, err = pcall(function()
		bar:SetScale(scaleOf("rescue"))
		local own, d = posOf("rescue"), bar.lemDefault
		local point, x, y, up = overMine(bar)
		if point then d.point, d.x, d.y = point, x, y end
		_G.ForeverSnapFrames[bar] = own and true or nil -- (what follows yours is nothing yours may snap to)
		if own then
			up = own.up == true
			if again or bar.hung then placeBar(bar) end
			bar.hung = nil
		else
			local at = point and table.concat({ point, x, y }, " ") or "yours"
			if again or at ~= bar.hung then
				bar:ClearAllPoints()
				if point then bar:SetPoint(point, UIParent, point, x, y) else bar:SetPoint("BOTTOM", mine, "TOP", 0, GAP) end
				bar.hung = at
			end
			up = up ~= false
		end
		if up ~= bar.up then
			bar.up = up
			ns.Rescue.arrange()
		end
	end)
	if not ok then Core.report("Rescue", err) end -- (your buffs' buttons go on without it)
end

-- Is one of the big icons on the screen, or may one be?
local function bigUp()
	if not (shown and db.mine and Core.wanted(shown.b) and Core.buffSpell(shown.b) and nowIs(db.shownWhen)) then return false end
	local now = GetTime()
	for i in ipairs(shown.spots) do if now < (shown.ends[i] or 0) then return true end end
	return editMode and true or false
end

-- The buttons after the first `sure`, on a line of their own under the box and under the big icons, which stand where
-- they would.
local function under(bar, way, side, sure, n)
	local y = math.min((shown.top or 0) - BIG, -bar:GetHeight()) - GAP
	local middle = way == "next" and EDGE + bigAt(side) + BIG / 2 or bar:GetWidth() / 2
	for i = sure + 1, n do
		local b, k = bar.buttons[i], i - sure - 1
		b:ClearAllPoints()
		if way == "column" or way == "list" then
			b:SetPoint("TOPLEFT", bar, "TOPLEFT", EDGE, y - k * (b.size + GAP))
		else
			b:SetPoint("TOPLEFT", bar, "TOPLEFT", middle - ((n - sure) * (b.size + GAP) - GAP) / 2 + k * (b.size + GAP), y)
		end
	end
end

-- The needs on a bar's buttons, in its layout; none, or not the time to show them: hidden. Out of combat.
local function put(bar, list)
	local way, side = Buttons.layoutOf(bar.barKey), Buttons.alignOf(bar.barKey)
	bar.list = list -- (all of it: what a fight starts from)
	if not editMode and not nowIs(db[WHEN[bar.barKey]]) then list = {} end
	-- A food or a water only the game knows the need of (guess) comes last and is as a rule unseen: what is seen must not
	-- stand aside for it. The box and the big icons are placed by the others (the first `sure`).
	local sure = #list
	while sure > 0 and list[sure].guess do sure = sure - 1 end
	local seen = {}
	for i = 1, sure do seen[i] = list[i] end
	local keeps = bar == mine and keepsPlace(way, list)
	if bar == mine and shown then shown.keeps = keeps end
	local aside = bar == mine and way == "next" and side ~= "center" and Core.isForever() and (keeps or pairOver(way, seen))
		and (side == "right" and -1 or 1) * room() or 0
	local all = math.min(sure > 0 and sure or #list, #bar.buttons) + (keeps and 1 or 0)
	local n = 0
	for i, b in ipairs(bar.buttons) do
		local need = list[i]
		b.need, b.on, b.cast = need, nil, nil
		assign(b, need)
		if need then
			n = i
			local big = way == "next" and i == 1 and not keeps
			shape(b, way ~= "next" and way or big and "big" or "small", big and side or nil)
			b:ClearAllPoints()
			local x, y = cell(way, keeps and i + 1 or i, all, side)
			if i > 1 or keeps then x = x + aside end
			b:SetPoint("TOPLEFT", bar, "TOPLEFT", EDGE + x, -(EDGE + y))
			local item = need.item or need.lack
			b.icon:SetTexture((item and select(4, Core.itemInfo(item))) or Core.spellIcon(need.group or need.spell) or QUESTION)
			shade(b, need)
			local label = labelOf(need)
			b.label:SetText(T(label))
			b.label:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
			b.name:SetText(T((need.title or need.cast or need.name or "?") .. (b.kind == "big" and label ~= "" and " |cff66ff66" .. label .. "|r" or "")))
			if b.kind == "big" then b.name:SetShown(Buttons.named(bar.barKey)) end
			showKey(b, "")
			b.who, b.others = nil, nil
			if way == "list" then b.who, b.others = whoOf(b, need) end
			b:Show()
			showCooldown(b)
			showTime(b)
			if GameTooltip:IsOwned(b) then b.tip(b) end
		else
			b.entries, b.unit = nil, nil
			b:Hide()
		end
	end
	if bar == mine then placeShown(way, seen) end
	sure = math.min(sure, n)
	local low = bar == mine and not keeps and n > sure and bigUp() -- (those that may be unseen: under the big icons)
	local cells = math.max(sure > 0 and sure or low and 1 or n, 1)
	if way == "column" then
		bar:SetSize(EDGE * 2 + SIZE, EDGE * 2 + cells * (SIZE + GAP) - GAP)
	elseif way == "list" then
		bar:SetSize(EDGE * 2 + LIST_W, EDGE * 2 + cells * (LIST_S + LIST_GAP) - LIST_GAP)
	elseif way == "next" then
		bar:SetSize(NEXT_W, EDGE * 2 + BIG + (side == "center" and GAP + SMALL or 0))
	else
		bar:SetSize(EDGE * 2 + cells * (SIZE + GAP) - GAP, EDGE * 2 + SIZE + NAME_H)
	end
	if low then under(bar, way, side, sure, n) end
	ghosts(bar, way, side, editMode and sure == 0)
	if n > 0 or (editMode and (bar.lem or bar.cover)) then
		bar:Show()
	else
		stopMove(bar) -- (the last one came while you were dragging: hidden, the drag would never end)
		bar:Hide()
	end
	placeRescue()
end

-- A bar's skin (key; nil: that of all of them), on its buttons now (a fight does not stop it: only textures change). The
-- shield's big icons have yours.
function Buttons.setSkin(name, key)
	for bar, k in pairs(SKIN) do if key == nil or key == bar then db[k] = name end end
	if not mine then return end
	for _, bar in ipairs({ mine, group, Beside.bar }) do
		local now = Buttons.skinNow(bar.barKey)
		for _, b in ipairs(bar.buttons) do dress(b, b.size, now) end
		for _, b in ipairs(bar.ghosts or {}) do dress(b, b.size, now) end
	end
	for _, row in ipairs(rows) do
		for _, b in ipairs(row) do dress(b, b.size, Buttons.skinNow("party")) end
	end
	dressShown()
	if ns.Rescue then ns.Rescue.redress() end
end
-- Is it seen on that bar? (A trinket with one of the game's frames around it shows that instead.)
function Buttons.skinSeen(key) return (db[key .. "Frame"] or "none") == "none" end

-- ---------------------------------------------------------------------------------------------
-- Your party's, beside their frames

local FRAMES = {}
for i = 1, 5 do FRAMES[#FRAMES + 1] = "CompactPartyFrameMember" .. i end
for i = 1, 4 do FRAMES[#FRAMES + 1] = "PartyMemberFrame" .. i end
for i = 1, 40 do FRAMES[#FRAMES + 1] = "CompactRaidFrame" .. i end
for g = 1, 8 do
	for m = 1, 5 do FRAMES[#FRAMES + 1] = "CompactRaidGroup" .. g .. "Member" .. m end
end

local function unitOf(f)
	local u = f.unitToken -- (WoW Forever's party frame: steady; its unit is the pet while in a vehicle)
	if type(u) ~= "string" or secret(u) then u = f.unit end
	if (type(u) ~= "string" or secret(u)) and f.GetAttribute then u = f:GetAttribute("unit") end
	if type(u) == "string" and not secret(u) then return u end
end

local function isFrameOf(f, unit)
	if type(f) ~= "table" or not f.IsVisible then return false end
	local ok, yes = pcall(function()
		if not f:IsVisible() then return false end
		local u = unitOf(f)
		return u ~= nil and (u == unit or Core.ask(UnitIsUnit, u, unit) == true)
	end)
	return ok and yes == true
end

-- The frame of a party member now on the screen: the game's raid-style one, PWui Forever's, or the game's party frame.
-- nil: none (hidden, or another addon's frames): that one's missing buffs go on the group's buttons. Also returns
-- whether it is raid-style, and whether it is PWui's.
function Buttons.frameOf(unit)
	for i = 1, 5 do
		local f = _G[FRAMES[i]]
		if f and isFrameOf(f, unit) then return f, true end
	end
	-- PWui's stand where the game's party frame is, which is still "shown" then, only see-through: so before that one.
	-- (Shown only while in use: not with PWui's setting off, with raid-style frames or in a raid.)
	for i = 1, 4 do
		local f = _G["PWuiForeverParty" .. i]
		if f and isFrameOf(f, unit) then return f, false, true end
	end
	if type(PartyFrame) == "table" then
		for i = 1, 4 do
			local f = PartyFrame["MemberFrame" .. i]
			if f and isFrameOf(f, unit) then return f end
		end
	end
	for i = 6, #FRAMES do
		local f = _G[FRAMES[i]]
		if f and isFrameOf(f, unit) then return f, i > 9 end
	end
	return nil
end

-- Do the raid-style frames stand side by side? Then there is no room to their right: the icons go under them.
local function sideBySide(f)
	local ok, yes = pcall(function()
		local top, left = f:GetTop(), f:GetLeft()
		if type(top) ~= "number" or type(left) ~= "number" then return false end
		for i = 1, #FRAMES do
			local o = _G[FRAMES[i]]
			if o and o ~= f and o.IsVisible and o:IsVisible() and math.abs((o:GetTop() or 0) - top) < 2 and (o:GetLeft() or left) > left then return true end
		end
		return false
	end)
	return ok and yes == true
end

-- PWui Forever's party frame has more beside it than the game's: a member's debuffs, on the side with more room, and a
-- stone that reaches 7 units past the frames. Ours go on that side too, past the stone, in the room under the debuffs:
-- the lower 25 units of the frame's height, so they reach no other member's row. (In that frame's units: PWui's Party.lua.)
local PWUI_OUT, PWUI_TALL = 9, 25

local function pwuiRight() -- which side PWui has the debuffs on, by its own rule
	local ok, right = pcall(function()
		local x, middle = PartyFrame:GetCenter(), UIParent:GetCenter()
		if not (x and middle) then return true end
		return x * (PartyFrame:GetEffectiveScale() / UIParent:GetEffectiveScale()) <= middle
	end)
	return not ok or right
end

-- Where the icons by a member's frame are: their size, what is between two, the first one's anchor (as SetPoint takes it) and
-- which way the others go on from it (1: to the right). at: { frame, raid-style, PWui's }. A place you gave them is the same
-- by each member's frame: { the side of theirs that is held, -, x, y } from the frame's side there; first: without it.
function Beside.spot(at, first)
	local f, compact, pwui = at[1], at[2], at[3]
	local size, gap, dx = PS, 4, 5
	if compact then
		size, gap, dx = PSMALL, 2, 3
	elseif pwui then
		local scale = f:GetEffectiveScale() / UIParent:GetEffectiveScale() -- its frame's units in our icons'
		size, gap, dx = math.min(PS, math.floor(PWUI_TALL * scale)), 3, PWUI_OUT * scale
	end
	size = math.floor(size * scaleOf("party") + 0.5)
	local p = not first and (Beside.now or posOf("party"))
	if type(p) == "table" then
		local right = p[1] == "LEFT"
		return size, gap, right and "LEFT" or "RIGHT", right and "RIGHT" or "LEFT", tonumber(p[3]) or 0, tonumber(p[4]) or 0, right and 1 or -1
	end
	if compact and sideBySide(f) then return size, gap, "TOPLEFT", "BOTTOMLEFT", 0, -2, 1 end
	local away = f.NotPresentIcon -- (WoW Forever's phase or summon icon, right of the frame)
	if type(away) == "table" and away.IsShown and away:IsShown() then dx = dx + 28 end
	if not pwui then return size, gap, "LEFT", "RIGHT", dx, 0, 1 end
	if pwuiRight() then return size, gap, "BOTTOMLEFT", "BOTTOMRIGHT", dx, 0, 1 end
	return size, gap, "BOTTOMRIGHT", "BOTTOMLEFT", -dx, 0, -1
end

-- Puts them there, one after another. Returns their size.
function Beside.seat(list, at)
	local size, gap, point, to, x, y, way = Beside.spot(at)
	for i, b in ipairs(list) do
		b:ClearAllPoints()
		b:SetPoint(point, at[1], to, x + way * (i - 1) * (size + gap), y)
	end
	return size
end

-- In Edit Mode: by member, the frames on the screen, the game's examples too for who is not there
function Beside.examples(frames)
	local out, had, rest = {}, {}, {}
	for k = 1, 4 do
		out[k] = frames["party" .. k]
		if out[k] then had[out[k][1]] = true end
	end
	local function look(frame, compact, pwui) -- (one kind only: under PWui's the game's are "shown" too)
		local any = false
		for i = 1, 4 do
			local ok, f = pcall(function()
				local f = frame(i)
				return type(f) == "table" and f:IsVisible() and f or nil
			end)
			if ok and f then
				any = true
				if not had[f] then rest[#rest + 1] = { f, compact, pwui } end
			end
		end
		return any
	end
	local _ = look(function(i) return _G["CompactPartyFrameMember" .. (i + 1)] end, true)
		or look(function(i) return _G["PWuiForeverParty" .. i] end, false, true)
		or look(function(i) return PartyFrame["MemberFrame" .. i] end, false)
	for k = 1, 4 do out[k] = out[k] or table.remove(rest, 1) end
	return out
end

-- Their box: over those of the first member who has some; in Edit Mode of the first there is, with an example by each
-- frame that has none. While you drag it, it is left alone and they follow it.
function Beside.arrange(frames, needs)
	local bar = Beside.bar
	if not bar or Beside.live then return end
	local pic -- (nil: you track no buff for others)
	for _, b in ipairs(editMode and Core.classBuffs() or {}) do
		if b.party and Core.wanted(b) then pic = pic or Core.spellIcon(b.spell or b.family and b.family[1] or b.blessing and 19740) or QUESTION end
	end
	local edit = pic and db.party and not db.partyOnBar and not Core.inRaid()
	local all, at, n = edit and Beside.examples(frames) or {}, nil, 0
	for k = 1, 4 do
		local f, list = frames["party" .. k] or all[k], needs["party" .. k]
		local some = f and list and #list or 0
		if f and not at and (edit or some > 0) then at, n = f, math.max(1, some) end
		if some > 0 then all[k] = nil end
	end
	local g = bar.ghosts
	if edit and not g then
		g = CreateFrame("Frame", nil, bar)
		g:SetAllPoints(bar)
		g:SetAlpha(0.75)
		for k = 1, 4 do g[k] = Buttons.sample(g, PS, Buttons.skinNow("party"), pic) end
		bar.ghosts = g
	end
	for k, b in ipairs(g or {}) do
		if all[k] then
			local size = Beside.seat({ b }, all[k])
			b:SetSize(size, size)
			dress(b, size, Buttons.skinNow("party"))
		end
		b:SetShown(all[k] ~= nil)
	end
	if g then g:SetShown(edit and true or false) end
	Beside.examplesNow = all
	bar.at = at
	if not at then return bar:Hide() end
	local function box(first)
		local size, gap, point, to, x, y = Beside.spot(at, first)
		bar:SetSize(n * (size + gap) - gap, size)
		bar:ClearAllPoints()
		bar:SetPoint(point, at[1], to, x, y)
		local b = ns.Snap.box(bar)
		if b then return ns.Snap.anchor(b, UIParent:GetSize()) end
	end
	local d = bar.lemDefault -- (Edit Mode's Reset Position)
	local point, x, y = box(true)
	if point then d.point, d.x, d.y = point, x, y end
	point, x, y = box()
	if point then -- (as Edit Mode has the others, for its X and Y)
		bar:ClearAllPoints()
		bar:SetPoint(point, UIParent, point, x, y)
	end
	bar:Show()
end

-- Where the box is now, as a place by its member's frame: right of the frame's middle its left side is held and they go on to
-- the right, else the other way round. nil: the game does not say.
function Beside.where()
	local bar = Beside.bar
	local box, f = ns.Snap.box(bar), bar.at and ns.Snap.box(bar.at[1])
	if not (box and f) then return nil end
	local right = box.l + box.r >= f.l + f.r
	local side = right and "LEFT" or "RIGHT"
	return { side, side, right and box.l - f.r or box.r - f.l, (box.b + box.t - f.b - f.t) / 2 }
end

function Beside.again() -- (nothing new to look up: only their place)
	if Beside.last and not locked() then Beside.layout(Beside.last[1], Beside.last[2]) end
end

-- The drag is over: p is their place (nil: as it was)
function Beside.keep(p, layout)
	if p then setPos("party", p, layout) end
	Beside.live, Beside.now = nil, nil
	Beside.again()
end

-- Their box (at the build). It tells itself that it is on the mouse, in Edit Mode and with Alt held.
function Beside.build(bar)
	Beside.bar = bar
	bar.lemDefault = { point = "CENTER", x = 0, y = 0 }
	bar:SetScript("OnUpdate", Beside.follow)
	hooksecurefunc(bar, "StartMoving", function() Beside.live = true end)
	hooksecurefunc(bar, "StopMovingOrSizing", function() -- (its new place comes at once: keep; not if a fight or Esc ended it)
		C_Timer.After(0, function() if Beside.live then Beside.keep(nil) end end)
	end)
end
function Beside.follow()
	if not Beside.live or locked() then return end
	Beside.now = Beside.where()
	local g = Beside.bar.ghosts
	for k, row in ipairs(rows) do
		local real, example = Beside.last and Beside.last[1]["party" .. k], Beside.examplesNow and Beside.examplesNow[k]
		if real and row[1].need then Beside.seat(row, real) end
		if example and g then Beside.seat({ g[k] }, example) end
	end
end

-- Out of combat. frames: [unit] = { frame, raid-style, PWui's }; needs: [unit] = its needs
function Beside.layout(frames, needs)
	Beside.last = { frames, needs }
	for k = 1, 4 do
		local unit, row = "party" .. k, rows[k]
		local at, list = frames[unit], needs[unit] or {}
		local f = at and at[1]
		local size = f and list[1] and Beside.seat(row, at)
		for i, b in ipairs(row) do
			local need = size and list[i] or nil
			b.need, b.unit, b.cast = need, need and unit or nil, nil
			assign(b, need)
			if need then
				b:SetSize(size, size)
				dress(b, size, Buttons.skinNow("party"))
				b.icon:SetTexture(Core.spellIcon(need.spell) or QUESTION)
				shade(b, need)
				b.small:SetText(need.exp and Parser.fmtTime(need.exp - GetTime()):gsub(":%d+$", "m") or "")
				local strata, level = f:GetFrameStrata(), f:GetFrameLevel()
				if type(strata) == "string" then b:SetFrameStrata(strata) end
				b:SetFrameLevel((type(level) == "number" and level or 0) + 10)
				b:Show()
				if GameTooltip:IsOwned(b) then partyTip(b) end
			else
				b:Hide()
			end
		end
	end
	Beside.arrange(frames, needs)
end

-- ---------------------------------------------------------------------------------------------
-- The one key

-- On cooldown longer than the global one? (Not known: no.)
local function cooling(need)
	local start, dur, hidden
	if need.item then start, dur = Core.itemCooldown(need.item) else start, dur, hidden = Core.spellCooldown(need.spell) end
	if hidden or type(start) ~= "number" or type(dur) ~= "number" then return false end
	return dur > 2 and start + dur > GetTime() + 0.5
end

-- The need the key casts now, of a look (Core.look); what is on cooldown or takes more mana than you have is passed over
-- (with nothing else to do it waits at the spell). While you eat only a drink, while you drink only a food: for anything
-- else you would stand up.
local function pickNext(look)
	local function unsure(need) return need.guess and (need.alone or not need.plain) end -- (hidden, it may be full: no buff food on a guess, and nothing to sit down for)
	if look.eating then
		for _, need in ipairs(db.keyItems and look.mine or {}) do
			local done = look.eats
			if need.drink then done = look.drinks end
			if need.sit and not done and not unsure(need) and not cooling(need) then return need end
		end
		return nil
	end
	local function pick(poor)
		local others, own = {}, {}
		for _, need in ipairs(look.mine) do
			if not unsure(need) and not cooling(need) and (poor or not Core.noPower(need)) then own[#own + 1] = need end
		end
		for _, need in ipairs(look.others) do
			local en = not cooling(need) and Core.aim(need, need.entries)
			local one = en and Core.single(need, en)
			if one and (poor or not Core.noPower(one)) then others[#others + 1] = { unit = en.on, left = en.left, need = one } end
		end
		return Parser.nextNeed(own, others, db.keyItems)
	end
	local n = pick(false) or pick(true)
	return n and (n.need or n)
end

local function setNext(need)
	nextButton.need = need
	nextButton.unit = need and need.unit
	assign(nextButton, need)
end

local function say(s)
	if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(T(s), 1, 0.82, 0) else Core.Print(s) end
end

-- Is there a food or a water that only the game knows the need of?
local function mayEat(look)
	for _, need in ipairs(look and look.mine or {}) do if need.guess and need.alone then return true end end
	return false
end

-- The first item that shows and that the key leaves alone (db.keyItems)
local function itemLeft(look)
	for _, need in ipairs(not db.keyItems and look and look.mine or {}) do if need.item and not need.guess then return need end end
end
-- The key was pressed with only items left: shall it use them too? Asked once, for whether it spends them is yours to say.
local function askItems(need)
	if db.askedItems or not (StaticPopupDialogs and StaticPopup_Show) then return false end
	db.askedItems = true
	StaticPopupDialogs.BUFFUPFOREVER_ITEMS = {
		text = "%s", button1 = YES or "Yes", button2 = NO or "No",
		OnAccept = function()
			db.keyItems = true
			Buttons.queue()
			ns.Window.refresh()
		end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	StaticPopup_Show("BUFFUPFOREVER_ITEMS", T(L("Sırada eşyaların var: " .. need.name .. ".\nTek tuş scroll, iksir, yağ, yemek ve suyunu da kullansın mı?\n\n(Sonra: /bu > Eşyalar)",
		"Your items are next: " .. need.name .. ".\nShall the one key use your scrolls, elixirs, oils, food and water too?\n\n(Later: /bu > Items)")))
	return true
end

-- Why nothing shows, in words; nil: nothing is missing
function Buttons.reason(look)
	look = look or Buttons.last
	if not look then return nil end
	if look.quiet == "dead" then return L("Ölüsün", "You are dead") end
	if look.quiet == "taxi" then return L("Uçuştasın", "You are on a flight") end
	if look.quiet == "mounted" then return L("Binektesin (ayarlardan kapalı)", "You are riding (off in the settings)") end
	if look.quiet == "resting" then return L("Şehirde ya da handasın (ayarlardan kapalı)", "You are in a city or an inn (off in the settings)") end
	if look.hidden then
		return L("Oyun şu an buff'ları eklentilerden gizliyor; yalnız kesin bilinenler çıkar",
			"The game hides the buffs from addons now; only what is sure shows")
	end
	return nil
end

-- ---------------------------------------------------------------------------------------------
-- Layout

local function keyLabel()
	local ok, key = pcall(GetBindingKey, ns.NEXT_COMMAND)
	return ok and Parser.shortKey(key) or ""
end

local function putGroup(list)
	for i, b in ipairs(group.buttons) do
		b.entries = list[i] and list[i].rest or nil
		b.unit = list[i] and list[i].unit or nil
	end
	put(group, list)
end

-- Everything again. Out of combat.
function Buttons.layout()
	if not mine or locked() then return end
	local look = Core.look()
	Buttons.last = look
	local n = pickNext(look)
	local function casts(need) -- (the key's, among the group's buttons)
		return n ~= nil and n.party and n.unit ~= nil and need.key == n.key and need.cast == n.cast and need.on == n.on
	end
	local front = n -- (the big one of "next first")
	if look.mine[1] and look.mine[1].first then -- your mana is gone: the water, also where the key uses no items
		front = look.mine[1]
	elseif n and (n.item or n.make) then -- a buff on cooldown or short of mana: the key goes on, but no mana gem, scroll or food takes its place
		local buffs = {}
		for _, need in ipairs(look.mine) do if not (need.item or need.lack) then buffs[#buffs + 1] = need end end
		front = Parser.nextNeed(buffs) or n
	end
	put(mine, nextFirst("mine", look.mine, function(need) return need == front end))
	-- the others: beside their frames in a party, on the group's buttons in a raid (or without a frame there)
	local raid = Core.inRaid()
	local frames, byUnit, bar = {}, {}, {}
	if not raid and not db.partyOnBar then
		for k = 1, 4 do
			local unit = "party" .. k
			if Core.memberOf(unit) then
				local f, compact, pwui = Buttons.frameOf(unit)
				if f then frames[unit], byUnit[unit] = { f, compact, pwui }, {} end
			end
		end
	end
	for _, need in ipairs(look.others) do
		local rest = {}
		for _, en in ipairs(need.entries) do
			local list = byUnit[en.m.unit]
			if list then
				if #list < ns.MAX_PARTY then list[#list + 1] = Core.single(need, en) end
			else
				rest[#rest + 1] = en
			end
		end
		if #rest > 0 and #bar < ns.MAX_GROUP then
			local one = Core.single(need, Core.aim(need, rest) or rest[1])
			local missing = 0
			for _, en in ipairs(rest) do if not en.left then missing = missing + 1 end end
			one.number, one.missing, one.rest = missing > 0 and missing or #rest, missing, rest
			bar[#bar + 1] = one
		end
	end
	bar = nextFirst("group", bar, casts)
	putGroup(bar)
	Beside.layout(frames, byUnit)
	setNext(n)
	if n then -- the key's name on the button it presses next
		local label = keyLabel()
		if label ~= "" then
			for _, b in ipairs(mine.buttons) do if b.need == n then showKey(b, label) end end
			for _, b in ipairs(group.buttons) do if b.need and casts(b.need) then showKey(b, label) end end
		end
	end
	dressShown()
	showShown()
	if ns.Rescue then
		local ok, err = pcall(ns.Rescue.layout)
		if not ok then Core.report("Rescue", err) end
	end
	ns.Window.looked()
end

local function layoutSafe()
	local ok, err = pcall(Buttons.layout)
	if not ok then Core.report("Layout", err) end
end

-- In a fight: what the key casts next. Its presses (Parser.fightPresses) do it by themselves, this only follows them.
local passed = {} -- [the name of a spell you cast in this fight] = true
local function restNext(main)
	for _, need in ipairs(main and main.rest or {}) do if not (passed[need.cast] or passed[need.name]) then return need end end
end
local function fightNext()
	local main = nextButton.need
	if main and main.turns then return restNext(main) end
	return GetTime() < (shown and shown.till or 0) and restNext(main) or main
end
-- What the press that comes now tries: Ice Barrier and the others in turn; with no Ice Barrier each of yours in turn
local function fightPress()
	local main, press = nextButton.need, nextButton:GetAttribute("press") or 0
	if main and main.turns then return main.rest[press % #main.rest + 1] end
	return main and main.rest and press % 2 == 1 and restNext(main) or main
end

-- The key's name on that button. (A small icon has no room for it: then it stays.)
local function markFight()
	local main = inFight and nextButton.need
	if not main then return end
	local at = fightNext()
	for _, b in ipairs(mine.buttons) do if at and b.need and b.need.key == at.key and b.kind == "small" then at = main end end
	local label = keyLabel()
	for _, b in ipairs(mine.buttons) do if b.need then showKey(b, at and b.need.key == at.key and label or "") end end
end

-- In a fight nothing may move: a button whose buff is on its unit by now fades.
local function dim()
	Core.group() -- (who is in it now, if that changed)
	local function one(b, unit)
		local need = b.need
		if not need or not b:IsShown() then return end
		if unit and unit ~= "player" and Core.ask(UnitExists, unit) == false then
			b:SetAlpha(0) -- (left the group in the fight: the icon cannot be hidden before it ends)
			return
		end
		local on = Core.done(need, unit)
		if b.kind then
			b.on = on
			showTime(b)
		end
		-- what was seen on its unit stays faded where the game says nothing any more; not Ice Barrier, it can break unseen
		if on ~= nil or need.combat then b.cast = on end
		if b.cast then b:SetAlpha(DIM) else shade(b, need) end
	end
	for _, b in ipairs(mine.buttons) do one(b, "player") end
	for _, b in ipairs(group.buttons) do one(b, b.unit) end
	for _, row in ipairs(rows) do
		for _, b in ipairs(row) do one(b, b.unit) end
	end
	showShown()
	markFight()
end

local function dimSafe()
	local ok, err = pcall(dim)
	if not ok then Core.report("Fight", err) end
end

-- Something changed: a new look soon (in a group the auras change many times a second), at once for what you cast and for
-- what comes on you (own); in a fight only the fading.
function Buttons.queue(own)
	if not mine then return end
	local wait = locked() and 0.1 or own and 0.03 or 0.3
	local at = GetTime() + wait
	if queued and due <= at then return end
	queued, due = true, at
	C_Timer.After(wait, function()
		if not queued then return end -- (one asked for later came sooner)
		queued = false
		if locked() then
			dimSafe()
		else
			layoutSafe()
		end
	end)
end

-- You cast a spell (its name). In a fight the button of a buff fades at once.
function Buttons.castNoted(name)
	if not mine then return end
	if inFight then passed[name] = true end
	if shown then
		local now, own, any = GetTime(), name == Core.spellName(shown.b.spell), false
		if own then shown.castAt, shown.till = now, now + shown.b.cooldown end
		for i, ids in ipairs(shown.b.show) do
			if own and i <= 2 or shownNames(i)[name] then
				shown.sent[i], shown.ends[i], any = now, now + ids.lasts, true
			end
		end
		if any then showShown() end
	end
	if locked() then dim() end
end

-- The key in a fight for a class with no Ice Barrier: each buff of yours (list) that is missing as it starts, once (it would
-- cast one over and over else), then those about to end. nil: none.
local function fightKey(list)
	local rest, names = {}, {}
	for _, ending in ipairs({ false, true }) do
		for _, need in ipairs(list) do
			if need.cast and (need.left ~= nil) == ending and not (need.item or need.make or need.idle or need.pet or need.weapon) then
				rest[#rest + 1], names[#names + 1] = need, need.cast
			end
		end
	end
	if not rest[1] then return nil end
	return { key = "fight", turns = true, rest = rest, presses = Parser.fightTurns(names, Core.playerClass() == "DRUID" and "form:0" or nil) }
end

-- A fight starts, the last moment the buttons may change: the buffs that go in one come among yours, and the key casts
-- the first of them and, with every second press, each other one that is missing now, once; with none: fightKey.
function Buttons.fightStarts()
	if not mine then return end
	for _, c in ipairs(covers) do
		stopMove(c.bar)
		c:Hide()
	end
	inFight, passed = true, {}
	if locked() then return end
	if ns.Rescue then
		local ok, err = pcall(ns.Rescue.fightStarts)
		if not ok then Core.report("Rescue", err) end
	end
	local add = Buttons.last and Buttons.last.quiet == "dead" and {} or Core.combatNeeds()
	local list, has = {}, {}
	for _, need in ipairs(add) do has[need.key] = true end
	for _, need in ipairs(mine.list or {}) do
		-- nobody eats in a fight; with Ice Barrier last in the row (below) what comes after it waits for the fight's end
		local after = need.sit or (#add > 0 and (need.item or need.make))
		if not after and not has[need.key] then list[#list + 1] = need end
	end
	local key
	if add[1] then
		local rest, names = {}, {}
		for _, need in ipairs(list) do
			if need.cast and not (need.left or need.idle or need.pet or need.weapon) then
				rest[#rest + 1], names[#names + 1] = need, need.cast
			end
		end
		key = {} -- (its own copy: Ice Barrier's button casts only Ice Barrier)
		for k, v in pairs(add[1]) do key[k] = v end
		key.presses = Parser.fightPresses(key.cast, names, Core.knowsSpell(ns.EVOCATION) and Core.spellName(ns.EVOCATION) or nil)
		key.rest = key.presses and key.presses[2] and rest or nil
	else
		key = fightKey(list)
	end
	setNext(key)
	if db.groupWhen ~= "always" then putGroup(group.list or {}) end
	if #add == 0 then
		if #list < #(mine.list or {}) or db.when ~= "always" then put(mine, list) end
		for _, bar in ipairs({ mine, group }) do
			for _, b in ipairs(bar.buttons) do showKey(b, "") end
		end
		markFight()
		return Buttons.queue()
	end
	for _, need in ipairs(add) do -- (last: the buffs it gives show big at its button)
		if #list >= ns.MAX_MINE then table.remove(list) end
		list[#list + 1] = need
	end
	put(mine, nextFirst("mine", list, function(need) return need.key == add[1].key end))
	for _, b in ipairs(group.buttons) do showKey(b, "") end
	dim()
	Buttons.queue() -- (once more in the fight: WoW Forever hides the auras from then on)
end

function Buttons.fightEnds()
	inFight = false
	if not mine then
		if db then Buttons.build(db) end -- (a /reload in the fight)
		return
	end
	Buttons.place() -- (after a /reload in the fight they are not in their place yet)
	layoutSafe()
	Buttons.queue()
end

function Buttons.keyChanged()
	Buttons.queue()
	ns.Window.refresh()
end

-- ---------------------------------------------------------------------------------------------
-- Build (at login)

-- A bar with nothing on it
local function emptyBar(key, name)
	local bar = CreateFrame("Frame", name, UIParent)
	bar.barKey = key
	bar:SetSize(EDGE * 2 + SIZE, EDGE * 2 + SIZE + NAME_H)
	bar:SetFrameStrata("MEDIUM")
	bar:SetMovable(true)
	bar:SetClampedToScreen(true)
	if bar.SetDontSavePosition then bar:SetDontSavePosition(true) end
	bar:EnableMouse(false) -- (nothing drawn between the buttons: a click there goes to the world)
	bar.buttons = {}
	bar:Hide()
	return bar
end

local function buildBar(key, name, prefix, max, tip)
	local bar = emptyBar(key, name)
	for i = 1, max do
		bar.buttons[i] = makeButton(prefix .. i, bar)
		wire(bar.buttons[i], tip)
	end
	return bar
end

-- What Rescue.lua builds its bar with
Buttons.kit = {
	bar = emptyBar, button = makeButton, shape = shape, dress = dress, cooldown = showCooldown, clear = clear, size = SIZE, gap = GAP, edge = EDGE, under = NAME_H,
	weak = FAR, question = QUESTION, say = say, place = function() placeRescue() end, stopMove = stopMove, inTurn = inTurn, setPresses = setPresses, editing = function() return editMode end, fighting = function() return inFight end,
	newGlow = newGlow, glow = glow, ornate = ornate, showNow = nowIs, newCooldown = newCooldown, text = fontString,
}

function Buttons.build(settings)
	db = settings
	if locked() then return end -- (none can be made now: when the fight ends)
	mine = buildBar("mine", "BuffUpForeverBar", "BuffUpForeverMine", ns.MAX_MINE, mineTip)
	group = buildBar("group", "BuffUpForeverGroupBar", "BuffUpForeverGroup", ns.MAX_GROUP, groupTip)
	Buttons.mine, Buttons.group, Buttons.rows = mine, group, rows
	for k = 1, 4 do
		rows[k] = {}
		for i = 1, ns.MAX_PARTY do
			rows[k][i] = makeIcon("BuffUpForeverParty" .. k .. "_" .. i)
			wire(rows[k][i], partyTip)
		end
	end
	local party = emptyBar("party", "BuffUpForeverPartyBar")
	Beside.build(party)
	Buttons.party = party
	local names = { mine = "Buff Up Forever", party = L("Buff Up Forever · Parti simgeleri", "Buff Up Forever · Party icons"),
		group = function() return db.partyOnBar and L("Buff Up Forever · Grup", "Buff Up Forever · Group") or "Buff Up Forever · Raid" end } -- (what it is for)
	for _, bar in ipairs({ mine, group, party }) do
		buildCover(bar, names[bar.barKey])
		addToEditMode(bar, names[bar.barKey])
	end
	buildShown()
	if ns.Rescue then -- (a new file: not there until the game is started again)
		local ok, err = pcall(ns.Rescue.build, db, Buttons.kit)
		if not ok then Core.report("Rescue", err) end -- (yours and your group's go on without it)
		local own = { rescue = L("Buff Up Forever · Acil", "Buff Up Forever · Rescue"), trinket = "Buff Up Forever · Trinket 1", trinket2 = "Buff Up Forever · Trinket 2",
			cure = L("Buff Up Forever · Zehir ve kanama", "Buff Up Forever · Poison and bleeding") }
		local all = { ns.Rescue.bar, ns.Cures.bar }
		for _, bar in ipairs(ns.Trinkets.bars or {}) do all[#all + 1] = bar end
		for _, bar in ipairs(all) do
			bar.lemDefault = { point = "CENTER", x = 0, y = 0 }
			buildCover(bar, own[bar.barKey])
			addToEditMode(bar, own[bar.barKey])
		end
	end
	Buttons.place()
	hookEditMode()

	-- The one key's button: never on the screen. It casts as the key comes up, so a key, the mouse wheel and
	-- "/click BuffUpForeverNext" all work (that one not in a fight: no macro may press a button with another macro).
	nextButton = CreateFrame("Button", "BuffUpForeverNext", UIParent, "SecureActionButtonTemplate")
	Buttons.next = nextButton
	nextButton:SetAttribute("useOnKeyDown", false)
	nextButton:RegisterForClicks("AnyUp")
	nextButton:Hide()
	inTurn(nextButton)
	nextButton:SetScript("PreClick", function(self)
		if not locked() then
			local ok, look = pcall(Core.look)
			if not ok then return Core.report("Key", look) end
			Buttons.last = look
			setNext(pickNext(look))
		end
		local need = self.need
		if inFight then need = fightPress() end
		if need then Core.tried(need, need.unit) end
	end)
	nextButton:SetScript("PostClick", function(self)
		local item = not self.need and not locked() and not (Buttons.last and Buttons.last.eating) and not Buttons.reason() and itemLeft(Buttons.last)
		if item and askItems(item) then
			-- (the question is on the screen)
		elseif not self.need and not locked() then
			say(Buttons.last and Buttons.last.eating and L("Yiyip içiyorsun: bitince basabilirsin", "You are eating or drinking: press it after")
				or Buttons.reason() or item and L("Sırada eşya var: düğmesine tıkla", "An item is next: click its button")
				or mayEat(Buttons.last) and L("Eksik buff yok. Canın ya da manan azsa düğmesine tıkla", "No buff is missing. Low health or mana? Click its button")
				or L("Eksik buff yok", "No buff is missing"))
		end
		Buttons.queue()
	end)

	local watch, waited = CreateFrame("Frame"), 0
	for _, e in ipairs({ "MODIFIER_STATE_CHANGED", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN" }) do pcall(watch.RegisterEvent, watch, e) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "MODIFIER_STATE_CHANGED" then return Buttons.updateCovers() end
		for _, b in ipairs(mine.buttons) do if b.need and b:IsShown() then showCooldown(b) end end
		showShown()
	end)
	-- once a second: who is within reach and what is about to end change without an event; in a fight only the time left
	-- and whether you have the mana
	watch:SetScript("OnUpdate", function(_, elapsed)
		waited = waited + (elapsed or 0)
		if waited < 1 then return end
		waited = 0
		if locked() then
			dimSafe()
		elseif not queued then
			layoutSafe()
		end
	end)
end
