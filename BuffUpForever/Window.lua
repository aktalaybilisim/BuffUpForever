local ADDON, ns = ...

-- The window (/bu), the Forever addons' own: the game's portrait frame with the logo and the version in its title, and
-- the game's tabs. Buffs: whose missing buffs show and which ones. Items: the food, elixirs and weapon oils you track.
-- Who has what: your group and its buffs in a table. Look: the buttons' layout, skin, size and place. General: the one
-- key, when they show, the language. Rescue: the buttons that come in a fight when health or mana is low. Esc closes it.
local Window = {}
ns.Window = Window

local Core, Parser, Buttons, T, L = ns.Core, ns.Parser, ns.Buttons, ns.T, ns.L
local LOGO = ns.LOGO
local W, H = 610, 500
local PAGE_W = W - 2 * 12 - 2 * 10
local GOLD, WHITE, GREY = { 1, 0.82, 0 }, { 1, 1, 1 }, { 0.62, 0.62, 0.62 }

local win, db
local controls = {} -- every control with a refresh of its own

-- ---------------------------------------------------------------------------------------------
-- Parts

local function text(parent, object, color, justify, width)
	local f = parent:CreateFontString(nil, "OVERLAY")
	f:SetFontObject(object)
	if color then f:SetTextColor(color[1], color[2], color[3]) end
	f:SetJustifyH(justify or "LEFT")
	if width then f:SetWidth(width) end
	return f
end

local function oneLine(f)
	if f.SetWordWrap then f:SetWordWrap(false) end
	return f
end

local function heading(parent, x, y, s)
	local f = text(parent, GameFontNormal, GOLD)
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	f:SetText(T(s))
	return f
end

local function hint(parent, x, y, width, s)
	local f = text(parent, GameFontHighlightSmall, GREY, "LEFT", width)
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	f:SetText(T(s))
	return f
end

local function tooltip(f, title, ...)
	local lines = { ... }
	f:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(T(type(title) == "function" and title() or title), 1, 0.82, 0)
		for _, s in ipairs(lines) do
			if type(s) == "function" then s = s() end
			if s then GameTooltip:AddLine(T(s), 1, 1, 1, true) end
		end
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function changed()
	Core.forgetPlan()
	if ns.Rescue then ns.Rescue.touch() end
	Buttons.queue()
	Window.refresh()
end

-- get, set: its value; sub: greyed out while sub() is false
local function check(parent, x, y, label, get, set, tip, sub)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(24, 24)
	cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local lab = oneLine(text(parent, GameFontHighlight, nil, "LEFT", 240))
	lab:SetPoint("LEFT", cb, "RIGHT", 2, 1)
	lab:SetText(T(label))
	cb.label = lab
	cb:SetScript("OnClick", function(self)
		set(self:GetChecked() and true or false)
		changed()
	end)
	if tip then tooltip(cb, label, tip) end
	function cb.refresh()
		cb:SetChecked(get() and true or false)
		local on = sub == nil or sub()
		if on then cb:Enable() else cb:Disable() end
		local c = on and WHITE or GREY
		lab:SetTextColor(c[1], c[2], c[3])
	end
	controls[#controls + 1] = cb
	return cb
end

local function settingCheck(parent, x, y, key, label, tip, sub)
	return check(parent, x, y, label, function() return db[key] end, function(on) db[key] = on end, tip, sub)
end

-- Everything the window shows is the game's own art: what lights up under the mouse (a row's, an icon's)...
local ROW_LIGHT, ICON_LIGHT = "Interface\\QuestFrame\\UI-QuestTitleHighlight", "Interface\\Buttons\\ButtonHilight-Square"
local function light(b, file)
	local t = b:CreateTexture(nil, "HIGHLIGHT")
	t:SetTexture(file)
	t:SetBlendMode("ADD")
	t:SetAllPoints(b)
	return t
end

-- With PWui Forever: a plain line of ours (a backdrop's edge) as its theme has it in a window; without it, as it is.
local function themed(r, g, b)
	if PWui and PWui.Color then return PWui.Color("windows", r, g, b) end
	return r, g, b
end

-- ...and a choice as a picture with its word under it, in the edge of the game's tooltips: gold around the chosen one.
local TILE_W, TILE_H = 112, 58
local TOOLTIP = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
local function tile(parent, x, y, word, get, set)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(TILE_W, TILE_H)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	b:SetBackdrop(TOOLTIP)
	light(b, ICON_LIGHT):SetAlpha(0.5)
	local t = oneLine(text(b, GameFontHighlightSmall, nil, "CENTER", TILE_W - 6))
	t:SetPoint("BOTTOM", b, "BOTTOM", 0, 5)
	t:SetText(T(word))
	b:SetScript("OnClick", function()
		set()
		changed()
	end)
	function b.refresh()
		b.on = get() and true or false
		if b.on then
			b:SetBackdropBorderColor(1, 0.82, 0, 1)
			b:SetBackdropColor(0.43, 0.34, 0.18, 1)
			t:SetTextColor(1, 0.91, 0.66)
		else
			b:SetBackdropBorderColor(themed(0.55, 0.45, 0.3))
			b:SetBackdropColor(0.18, 0.145, 0.1, 1)
			t:SetTextColor(0.8, 0.75, 0.65)
		end
	end
	controls[#controls + 1] = b
	return b
end

-- A layout small on its tile, the way its buttons stand on the screen: the icons of the buffs that row shows (4 side by
-- side, 3 one under another), a list's with two lines for its words. As big as the 37 px above the tile's word let them be.
local function sketch(b, way, icons)
	local n = math.min(#icons, (way == "column" or way == "list") and 3 or 4)
	b.pics = {}
	local function box(x, y, w, h, file)
		local t = b:CreateTexture(nil, "ARTWORK")
		t:SetTexture(file)
		t:SetPoint("TOPLEFT", b, "TOP", x, -y)
		t:SetSize(w, h)
		return t
	end
	local function icon(i, x, y, s)
		local t = box(x, y, s, s, icons[i])
		t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		b.pics[i] = t
	end
	if way == "row" then
		local w = n * 21 - 3
		for i = 1, n do icon(i, -w / 2 + (i - 1) * 21, 13, 18) end
	elseif way == "column" or way == "list" then
		local top = 4 + (37 - (n * 13 - 2)) / 2
		for i = 1, n do
			if way == "column" then
				icon(i, -5.5, top + (i - 1) * 13, 11)
			else
				icon(i, -31, top + (i - 1) * 13, 11)
				local y, bar = top + (i - 1) * 13, "Interface\\TargetingFrame\\UI-StatusBar"
				box(-16, y + 2, 47, 3, bar):SetVertexColor(0.9, 0.85, 0.75)
				box(-16, y + 7, 30, 2, bar):SetVertexColor(0.6, 0.5, 0.36)
			end
		end
	else -- the next one big, the rest small beside it, their bottoms in line
		local w = 26 + (n > 1 and (n - 1) * 13 + 1 or 0)
		icon(1, -w / 2, 9, 26)
		for i = 2, n do icon(i, -w / 2 + 29 + (i - 2) * 13, 24, 11) end
	end
end

-- The icons a row of the layouts shows: the buffs you track before the others, the ones you know before those you do
-- not, one of each (one of those that take each other's place). Mine: all of yours and food; the group's: those you give
-- others, and their group version.
local function layoutIcons(group)
	local out, seen, apart = {}, {}, {}
	local function add(id)
		local t = id and Core.spellIcon(id)
		if t and not seen[t] then
			seen[t] = true
			out[#out + 1] = t
		end
	end
	for pass = 1, 3 do
		for _, b in ipairs(Core.classBuffs(true)) do
			local known = b.blessing or Core.buffSpell(b) ~= nil
			local now = pass == 1 and known and Core.wanted(b) or pass == 2 and known and not Core.wanted(b) or pass == 3 and not known
			if now and (b.party or not group) and not (b.apart and apart[b.apart]) then
				if b.apart then apart[b.apart] = true end
				if b.blessing then
					for _, k in ipairs({ "kings", "might", "wisdom" }) do add(ns.BLESSINGS[k].spell) end
				else
					add(Core.buffSpell(b) or b.spell or (b.prefer or b.family or {})[1] or b.carry and b.carry[1][1])
					if group and b.group then add(b.group.ranks[1]) end
				end
			end
		end
	end
	if not group then add(ns.WELL_FED_SPELL) end
	if #out == 0 and group then return layoutIcons(false) end
	if #out == 0 then out[1] = "Interface\\Icons\\INV_Misc_QuestionMark" end
	return out
end

local function button(parent, x, y, w, label, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w, 22)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	b:SetText(T(label or ""))
	b:SetScript("OnClick", onClick)
	return b
end

-- A button that steps through values: name(value) is its text.
local function cycle(parent, x, y, w, steps, get, set, name, title, ...)
	local b = button(parent, x, y, w, "", function()
		local now, to = get(), steps[1]
		for i, v in ipairs(steps) do if v == now then to = steps[i % #steps + 1] end end
		set(to)
		changed()
	end)
	function b.refresh() b:SetText(T(name(get()))) end
	tooltip(b, title, ...)
	controls[#controls + 1] = b
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Buffs

local function className(class)
	local t = LOCALIZED_CLASS_NAMES_MALE
	return (type(t) == "table" and t[class]) or (class:sub(1, 1) .. class:sub(2):lower())
end

local FAMILY_TIP = { "Hangisi: en son kullandığın. Başkasını bir kez atman yeter.", "Which one: the one you used last. To change it, cast another one once." }

-- "Amplify Magic takes its place: ticking one takes the other off."
local function apartTip(b, list)
	local names = {}
	for _, o in ipairs(list) do if o ~= b and o.apart == b.apart then names[#names + 1] = Core.buffLabel(o) end end
	local them = table.concat(names, ", ")
	return L(them .. " ile aynı anda olmaz, biri diğerini siler. Birini işaretleyince diğeri kapanır.",
		"It and " .. them .. " take each other's place. Tick one: the other goes off.")
end

-- What the group's paladins do about the blessings
local function sharedWords()
	local out, away, silent = {}, {}, {}
	if not Core.sharing() then return "" end
	local shares = {}
	for _, p in ipairs(Core.sharers() or {}) do shares[p.key] = true end
	for _, m in ipairs(Core.group()) do
		if not m.me and m.class == "PALADIN" then
			local on, pally = Core.sharing(m)
			local list = shares[m.key] and out or on and away or silent
			list[#list + 1] = Buttons.colored(m) .. (pally and " (PallyPower)" or "")
		end
	end
	local s = #out > 0 and L("Paylaştıkların: ", "You share with: ") .. table.concat(out, ", ") .. ". " or ""
	if #away > 0 then s = s .. L("Uzakta: ", "Too far away: ") .. table.concat(away, ", ") .. ". " end
	if #silent > 0 then
		s = s .. L("Paylaşmayanlar: ", "Not sharing: ") .. table.concat(silent, ", ")
			.. L(" (attıklarına bakılır, aynısı verilmez).", " (what they give is seen, and not given twice).")
	end
	return s
end

local function buildBuffs(page)
	heading(page, 4, -2, L("Kimin eksikleri çıksın", "Whose missing buffs show"))
	settingCheck(page, 0, -18, "mine", L("Benim", "Mine"),
		L("Sende eksik olanlar ekranda düğme olur. Tıkla: kendine atılır.", "Yours show as buttons on the screen. Click one: it is cast on you."))
	settingCheck(page, 140, -18, "party", L("Partimin", "My party's"),
		L("Her birinin parti çerçevesinin yanında küçük simgeler. Tıkla: ona atılır.",
			"Small icons beside each one's party frame. Click one: it is cast on that player."))
	settingCheck(page, 290, -18, "raid", L("Raid'imin", "My raid's"),
		L("Her buff için tek düğme, üstünde kaç kişide eksik olduğu. Tıkla: menzildeki sıradakine atılır; reagent'ın varsa grup buff'ı.",
			"One button for each buff, with how many miss it. Click: cast on the next one within reach; with its reagent in your bags, the group version."))

	heading(page, 4, -56, L("Takip edilen buff'ların", "The buffs it tracks"))
	local list = Core.classBuffs(true)
	page.checks = {}
	for i, b in ipairs(list) do
		local x, y = ((i - 1) % 2) * 280, -72 - math.floor((i - 1) / 2) * 24
		local cb = check(page, x, y, Core.buffLabel(b), function() return Core.wanted(b) end, function(on) Core.track(b, on) end,
			b.apart and apartTip(b, list)
			or b.combat and L("Sende yokken düğmesi çıkar. Savaş başlayınca hep gelir, savaş bitene kadar durur. Verdiği buff'lar kalan süreleriyle büyük görünür: savaşta bekleme süresi bitince, savaş dışında hemen.",
				"Its button shows while it is not on you. As a fight starts it always comes, and stays until it ends. The buffs it gives you show big, with the time left: in a fight once its cooldown is over, out of one at once.")
			or b.make and L("Çantanda yokken düğmesi çıkar; tıkla, yapılsın. Tek tuş da yapar, buff'lardan sonra.",
				"Its button shows while there is none in your bags; click it to make one. The one key does too, after the buffs.")
			or b.carry and L("Çantanda hiç kalmayınca düğmesi çıkar: satıcıdan almayı unutma.",
				"Its button shows while there is none in your bags: a reminder to buy some.")
			or b.family and L(FAMILY_TIP[1], FAMILY_TIP[2])
			or b.off and L("Duruma göre atılan bir buff: baştan kapalı gelir.", "A buff for some situations: it starts off.") or nil)
		local set = cb.refresh
		function cb.refresh()
			set()
			if not b.blessing and not Core.buffSpell(b) then -- not learned yet
				cb.label:SetTextColor(GREY[1], GREY[2], GREY[3])
			end
		end
		page.checks[b.key] = cb
	end
	local y = -72 - math.ceil(#list / 2) * 24 - 8
	if #list == 0 then
		hint(page, 4, -74, PAGE_W - 8, L("Sınıfının takip edilecek buff'ı yok. Yemek, iksir ve zehirlerin: Eşyalar sekmesi.",
			"Your class has no buffs to track. Your food, elixirs and poisons: the Items tab."))
		y = -110
	end
	page.bless = {}
	if Core.playerClass() == "PALADIN" then
		heading(page, 4, y, L("Hangi sınıfa hangi blessing", "Which blessing for each class"))
		local steps = {} -- (only the ones the game has: WoW Forever has no Salvation, Light or Sanctuary)
		for _, v in ipairs(ns.BLESS_STEPS) do
			if not ns.BLESSINGS[v] or Core.spellName(ns.BLESSINGS[v].spell) then steps[#steps + 1] = v end
		end
		for i, class in ipairs(ns.CLASSES) do
			page.bless[class] = cycle(page, ((i - 1) % 3) * 186, y - 18 - math.floor((i - 1) / 3) * 25, 182, steps,
				function() return db.bless[class] or "auto" end, function(v) db.bless[class] = v end,
				function(v)
					local bl, plan = ns.BLESSINGS[v], v ~= "none" and Core.blessPlan(class)
					local s = className(class) .. ": " .. (bl and bl.short or (v == "none" and L("yok", "none") or L("otomatik", "auto")))
					local yours = plan and plan[Core.group()[1].key]
					if not plan and v == "auto" then plan, yours = Core.assigned(class), Core.assigned(class) end
					if not plan or yours == v then return s end
					return s .. " (" .. (yours and ns.BLESSINGS[yours].short or L("yok", "none")) .. ")" -- (what your share is)
				end, className(class),
				function() return Buttons.planLine(class) end,
				function()
					local a = (db.bless[class] or "auto") == "auto" and Core.assigned(class)
					return a and L("PallyPower ile sana atanan: ", "Assigned to you with PallyPower: ") .. ns.BLESSINGS[a].short or nil
				end,
				L("Otomatik: biliyorsan Kings; yoksa warrior ve rogue'a Might, diğerlerine Wisdom. Otomatikte de, kendin seçince de: başka bir paladin aynısını attıysa eksik olan sıradaki gelir.",
					"Auto: Kings when you know it; else Might for warriors and rogues, Wisdom for the others. On auto and when you choose: if another paladin gave the same one, the next one that is missing comes."),
				L("Tıkla: değiştir", "Click: change"))
		end
		y = y - 18 - 3 * 25 - 6
		page.share = settingCheck(page, 0, y, "share", L("Diğer paladinlerle paylaş", "Share with other paladins"),
			L("Grupta Buff Up Forever kullanan paladinler kendiliğinden anlaşır: otomatik olanlarda her biri başka bir blessing verir. Elle seçtiğin sende kalır; ikiniz aynısını seçtiyse daha güçlü olanınki geçer. PallyPower kullananlara atanan onlarda kalır, sen eksik olanı verirsin; liderin sana atadığı, otomatik olan sınıflarda geçer.",
				"Paladins of the group who use Buff Up Forever agree by themselves: where it says auto, each gives another blessing. What you choose stays yours; when two choose the same, the stronger one gives it. Those who use PallyPower keep what is assigned to them, and you give what is missing; what a leader assigns to you with it counts for the classes on auto."))
		page.shared = hint(page, 4, y - 28, PAGE_W - 8, "")
	end
	page.status = hint(page, 4, y - 4, PAGE_W - 8, "")
	if page.shared then -- (as many lines as the paladins need)
		page.status:ClearAllPoints()
		page.status:SetPoint("TOPLEFT", page.shared, "BOTTOMLEFT", 0, -8)
	end
	function page.refresh()
		for _, b in pairs(page.bless) do b.refresh() end
		if page.shared then page.shared:SetText(T(sharedWords())) end
		page.status:SetText(T(Buttons.reason() or L("Bir düğmeyi Shift + sağ tıklarsan o buff'ı takip etmez; buradan geri açarsın.",
			"Shift + right click a button and that buff is not tracked any more; turn it on again here.")))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Items

local ROW = 22

local function dropHere()
	local ok, kind, id = pcall(GetCursorInfo)
	if not ok or kind ~= "item" or type(id) ~= "number" then return false end
	ClearCursor()
	local added, why = Core.addItem(id)
	if not added then Core.Print(why) end
	Window.refresh()
	return true
end

local TOO_HIGH = { 1, 0.3, 0.3 }
local KINDS = { food = { "Yemek", "Food" }, elixir = { "İksir", "Elixir" }, weapon = { "Silah", "Weapon" } }

local function buildItems(page)
	hint(page, 4, -2, PAGE_W - 8, L("Çantandan yemek, iksir, scroll, zehir ya da silah yağını buraya sürükle. Buff'ı yokken ya da bitmek "
		.. "üzereyken düğmesi ekrana gelir. Yemekte ve aynı ele sürülenlerde çantanda olan en üstteki kullanılır; sırayı sürükleyerek değiştir.",
		"Drag food, elixirs, scrolls, poisons or weapon oils here from your bags. While the buff is missing or about to end, its button "
		.. "comes on the screen. Of your foods, and of those for the same hand, the topmost one in your bags is used: drag to change the order."))
	page:EnableMouse(true)
	page:SetScript("OnReceiveDrag", dropHere)
	page:SetScript("OnMouseUp", dropHere)
	local top = -44
	local box = page:CreateTexture(nil, "BACKGROUND")
	box:SetPoint("TOPLEFT", page, "TOPLEFT", 0, top + 2)
	box:SetSize(PAGE_W, ns.MAX_ITEMS * ROW / 2 + 4)
	box:SetColorTexture(0, 0, 0, 0.25)

	page.rows = {}
	local dragged -- the row being dragged
	for i = 1, ns.MAX_ITEMS do
		local col, at = i > ns.MAX_ITEMS / 2 and 1 or 0, (i - 1) % (ns.MAX_ITEMS / 2)
		local r = CreateFrame("Button", nil, page)
		r:SetSize(PAGE_W / 2 - 4, ROW)
		r:SetPoint("TOPLEFT", page, "TOPLEFT", 2 + col * PAGE_W / 2, top - at * ROW)
		r.index = i
		light(r, ROW_LIGHT):SetAlpha(0.6)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(18, 18)
		r.icon:SetPoint("LEFT", r, "LEFT", 2, 0)
		r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		r.name = oneLine(text(r, GameFontHighlight, nil, "LEFT", 130))
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
		r.hand = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
		r.hand:SetSize(66, 18)
		r.hand:SetPoint("RIGHT", r, "RIGHT", -22, 0)
		r.kind = text(r, GameFontHighlightSmall, GREY, "RIGHT", 62)
		r.kind:SetPoint("RIGHT", r, "RIGHT", -26, 0)
		r.remove = CreateFrame("Button", nil, r, "UIPanelCloseButton")
		r.remove:SetSize(18, 18)
		r.remove:ClearAllPoints()
		r.remove:SetPoint("RIGHT", r, "RIGHT", 0, 0)
		r.remove:SetScript("OnClick", function()
			local it = db.items[r.index]
			if it then Core.removeItem(it.id) end
			Window.refresh()
		end)
		tooltip(r.remove, L("Takip etme", "Stop tracking"))
		r.hand:SetScript("OnClick", function()
			local it = db.items[r.index]
			if not it then return end
			if it.hand == nil then it.hand = 1 elseif it.hand == 1 then it.hand = 2 else it.hand = nil end
			changed()
		end)
		tooltip(r.hand, L("Hangi eline", "Which hand"), L("Hançer hançer üstüne: iki zehri ayrı ellere ver.", "Two poisons: give each a hand of its own."),
			L("Tıkla: değiştir", "Click: change"))
		r:RegisterForDrag("LeftButton")
		r:SetScript("OnReceiveDrag", dropHere)
		r:SetScript("OnMouseUp", dropHere)
		r:SetScript("OnDragStart", function()
			if not db.items[r.index] then return end
			dragged = r
			r:SetAlpha(0.4)
		end)
		r:SetScript("OnDragStop", function()
			if dragged ~= r then return end
			dragged = nil
			r:SetAlpha(1)
			for _, o in ipairs(page.rows) do
				if o:IsVisible() and o:IsMouseOver() then
					Parser.move(db.items, r.index, math.min(o.index, #db.items))
					break
				end
			end
			changed()
		end)
		r:SetScript("OnEnter", function(self)
			local it = db.items[self.index]
			if not it or dragged then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not pcall(GameTooltip.SetItemByID, GameTooltip, it.id) then GameTooltip:AddLine(Core.itemInfo(it.id) or "?") end
			local first = Core.spareOf(self.index)
			if first then
				local name = Core.itemInfo(first) or "?"
				GameTooltip:AddLine(T(L("Yedek: silahta " .. name .. " ile aynı yere sürülür, biri ötekini siler. O çantanda yokken sıra buna gelir.",
					"Spare: it takes the same place on the weapon as " .. name .. ", one wipes the other. It comes when you have none of that.")), 1, 0.82, 0, true)
			end
			if Core.levelFor(it.id) then
				GameTooltip:AddLine(T(L("Kullanabileceğin zamana kadar atlanır, sıra bir sonrakine geçer.", "Passed over until you can use it: the next one comes.")), 1, 0.82, 0, true)
			elseif Core.noWeaponFor(it) then
				GameTooltip:AddLine(T(L("Takılı silahına sürülmez. Uygun bir silah takana kadar atlanır, sıra bir sonrakine geçer.",
					"It does not go on the weapon you wear. Passed over until you wear one it goes on: the next one comes.")), 1, 0.82, 0, true)
			end
			GameTooltip:AddLine(T(L("Sürükle: sırasını değiştir", "Drag: change its place")), 0.7, 0.7, 0.7)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		page.rows[i] = r
	end

	local y = top - ns.MAX_ITEMS / 2 * ROW - 12
	page.addTitle = heading(page, 4, y, L("Çantandakiler: tıkla, listeye eklensin", "In your bags: click one to add it"))
	page.adds = {}
	for i = 1, 18 do
		local b = CreateFrame("Button", nil, page)
		b:SetSize(28, 28)
		b:SetPoint("TOPLEFT", page, "TOPLEFT", 4 + (i - 1) * 31, y - 18)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints(b)
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		light(b, ICON_LIGHT)
		b:SetScript("OnClick", function(self)
			local ok, why = Core.addItem(self.id)
			if not ok then Core.Print(why) end
			GameTooltip:Hide()
			Window.refresh()
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not pcall(GameTooltip.SetItemByID, GameTooltip, self.id) then GameTooltip:AddLine(Core.itemInfo(self.id) or "?") end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		b:Hide()
		page.adds[i] = b
	end
	page.none = hint(page, 4, y - 20, PAGE_W - 8, L("Çantanda eklenecek başka bir şey yok.", "Nothing else in your bags to add."))

	y = y - 60
	page.where = cycle(page, 0, y, 270, { "out", "instance", "always" }, function() return db.itemsWhere end, function(v) db.itemsWhere = v end,
		function(v)
			return L("Ne zaman: ", "When: ") .. (v == "always" and L("her yerde", "everywhere")
				or v == "instance" and L("yalnız zindan ve raid'de", "only in dungeons and raids") or L("şehir ve han dışında", "not in cities and inns"))
		end, L("Eşyaların düğmeleri ne zaman çıksın", "When the items' buttons show"), L("Tıkla: değiştir", "Click: change"))
	settingCheck(page, 284, y + 1, "keyItems", L("Tek tuş bunları da kullansın", "The one key uses them too"),
		L("Kapalıysa sıradaki eksik buff tuşu yemeğini ve iksirini harcamaz; onları düğmesinden kullanırsın.",
			"Off: the key for the next missing buff never spends your food and elixirs; you use those from their buttons."))
	settingCheck(page, 0, y - 26, "autoFood", L("Yemek buff'ın yokken çantandaki en uygun yemek çıksın", "No Well Fed: offer the best food in your bags"),
		L("Listendeki yemeklerden biri çantandaysa o çıkar. Yoksa en son yediğin, o da yoksa sınıfına en uygun olan.",
			"A food on your list comes first. With none of those in your bags: the one you ate last, else the best one for your class."))
		.label:SetWidth(PAGE_W - 40) -- (the row is its own)
	settingCheck(page, 0, y - 50, "water", L("Su da çıksın: yemeğin yanında ve manan azalınca", "Water too: beside the food, and when your mana is low"),
		L("Çantandaki en iyi su. Yemeği kullanınca ikisi birlikte başlar; yerken de düğmesinden ya da tek tuşla içebilirsin. Manan beşte bire inince ya da eksik bir buff'a yetmeyince yemek olmadan da çıkar (savaş dışında).",
			"The best water in your bags. Using the food starts both; while you eat, its button or the one key has you drink too. Also without food when a fifth of your mana is left or it is too little for a missing buff (not in a fight)."))
		.label:SetWidth(PAGE_W - 40)
	settingCheck(page, 0, y - 74, "meal", L("Canım yarının altındaysa yemek de çıksın", "Health under half: offer food for it too"),
		L("Savaş bitince çantandaki en iyi düz yemek (buff vermeyen). Hiç yoksa buff yemeği. Manan tam değilse su ile birlikte başlar. ",
			"Once the fight is over, the best plain food in your bags (one without a buff). With none, a buff food. With your mana not full the water goes with it. ")
			.. (Core.isForever() and L("WoW Forever canını eklentilere söylemez. Canın üçte birin altındayken düğmesi de tek tuş da çalışır. Üçte bir ile yarı arasında düğmesini oyunun kendisi gösterir: tıkla. Tek tuş o arada yalnız su içiyorsan yedirir.",
				"WoW Forever does not tell addons your health. Under about a third its button and the one key both work. Between that and half the game itself shows the button: click it. The one key eats it there only if you are drinking.")
			or L("Tek basış ikisini birden başlatır.", "One press does both.")))
		.label:SetWidth(PAGE_W - 40)

	function page.refresh()
		for i, r in ipairs(page.rows) do
			local it = db.items[i]
			r.icon:SetShown(it ~= nil)
			r.name:SetShown(it ~= nil)
			r.remove:SetShown(it ~= nil)
			r.hand:SetShown(it ~= nil and it.kind == "weapon")
			r.kind:SetShown(it ~= nil and it.kind ~= "weapon")
			if it then
				local name, _, _, icon = Core.itemInfo(it.id)
				local n, min, unfit = Core.count(it.id), Core.levelFor(it.id), Core.unfit(it)
				r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				r.icon:SetDesaturated(n == 0 or unfit)
				r.name:SetText((name or "...") .. " |cff9d9d9d" .. n .. "|r")
				local c = n > 0 and not unfit and WHITE or GREY
				r.name:SetTextColor(c[1], c[2], c[3])
				if min then -- (its level in the place of its kind or its hand)
					r.hand:Hide()
					r.kind:Show()
				end
				r.kind:SetText(T(min and Core.levelWord(min) or KINDS[it.kind] and L(KINDS[it.kind][1], KINDS[it.kind][2]) or ""))
				c = min and TOO_HIGH or GREY
				r.kind:SetTextColor(c[1], c[2], c[3])
				r.hand:SetText(T(it.hand == 1 and L("Ana el", "Main") or it.hand == 2 and L("Yan el", "Off hand") or L("İki el", "Both")))
			end
		end
		local adds = Core.itemsToAdd(#page.adds)
		for i, b in ipairs(page.adds) do
			b.id = adds[i]
			b:SetShown(adds[i] ~= nil)
			if adds[i] then b.icon:SetTexture((select(4, Core.itemInfo(adds[i]))) or "Interface\\Icons\\INV_Misc_QuestionMark") end
		end
		page.none:SetShown(#adds == 0)
	end
end

-- ---------------------------------------------------------------------------------------------
-- Who has what

-- Alone: you in full, a row for each buff and item with its time in a bar. In a group: yours in a strip on top, then a
-- table under the game's Who list headers (a row for each one, a bar for each buff), and under it who misses what.
local NAME_W, LINE, LINES, EXTRAS, WHO_H = 150, 20, 19, 5, 372 -- WHO_H: the page's height
local SELF_LINES, SELF_LINE, STRIP = 15, 22, 20
local TABS = "Interface\\FriendsFrame\\WhoFrame-ColumnTabs"
local BAR = "Interface\\TargetingFrame\\UI-StatusBar"
local CLASS_ART = "Interface\\TargetingFrame\\UI-Classes-Circles"
local GREEN_BAR, SOON_BAR, RED = { 0.15, 0.62, 0.15 }, { 0.8, 0.62, 0 }, { 1, 0.3, 0.3 }

-- The columns shown now: a buff someone in the group can cast, or one that someone has
function Window.columns()
	local has, out = {}, {}
	for _, m in ipairs(Core.group()) do if m.class then has[m.class] = true end end
	for _, c in ipairs(ns.COLUMNS) do
		local show = c.food or (has[c.class] and not c.quiet and Core.spellName(c.icon) ~= nil)
		if not show then
			local set = Core.namesOf("col." .. c.key, c.ids)
			for _, m in ipairs(Core.group()) do if Core.find(m, set) then show = true end end
		end
		if show then out[#out + 1] = c end
	end
	return out
end

-- A cell: "have" (and the aura), "missing", "no" (that class has no use of it) or "unknown"
function Window.cell(m, c)
	local e, known
	if c.food then
		e = Core.fed(m)
		known = Core.auras(m) ~= nil
	else
		e, known = Core.find(m, Core.namesOf("col." .. c.key, c.ids))
	end
	if e then return "have", e end
	if not known or not Core.visible(m) then return "unknown" end
	return Window.wants(m, c) and "missing" or "no"
end

-- Is that buff of use to m, and missing it something to tell? (Not a blessing: one of each paladin; food is their own business.)
function Window.wants(m, c)
	if (c.key == "intellect" or c.key == "spirit") and (m.class == "WARRIOR" or m.class == "ROGUE") then return false end
	return not (c.class == "PALADIN" or c.food)
end

-- The game's Who list column header (WhoFrame-ColumnTabs): its left end, middle and right end
local function columnTab(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(24)
	local function part(l, r, w)
		local t = f:CreateTexture(nil, "BACKGROUND")
		t:SetTexture(TABS)
		t:SetTexCoord(l, r, 0, 0.75)
		if w then t:SetSize(w, 24) end
		if PWui and PWui.Dark then PWui.Dark(t, "windows") end
		return t
	end
	local left, right, mid = part(0, 0.078125, 5), part(0.90625, 0.96875, 4), part(0.078125, 0.90625)
	left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
	mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
	return f
end

-- A time in a bar: full as it starts, empty as it ends
local function timeBar(parent, w, h)
	local b = CreateFrame("StatusBar", nil, parent)
	b:SetSize(w, h)
	b:SetStatusBarTexture(BAR)
	b:SetMinMaxValues(0, 1)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints(b)
	b.bg:SetColorTexture(0, 0, 0, 0.5)
	b.text = text(b, GameFontHighlightSmall, nil, "CENTER")
	return b
end

local function minutes(left) return (Parser.fmtTime(left):gsub(":%d+$", "m")) end

-- One buff on a bar: green while it lasts, gold as it ends, empty with red "none" while it is missing, grey words
-- ("off") for what is not tracked
local function showTime(b, have, left, dur, word, off)
	local soon = have and left and dur and dur > 0 and Parser.soon(left, dur, math.max(db.soon, 1))
	b:SetValue(have and (left and dur and dur > 0 and math.min(1, left / dur) or 1) or 0)
	local c = soon and SOON_BAR or GREEN_BAR
	b:SetStatusBarColor(c[1], c[2], c[3])
	b.text:SetText(T(have and left and minutes(left) or word or (have and "" or L("yok", "none"))))
	c = off and GREY or soon and GOLD or have and WHITE or RED
	b.text:SetTextColor(c[1], c[2], c[3])
end

local function classIcon(t, class)
	local c = CLASS_ICON_TCOORDS and class and CLASS_ICON_TCOORDS[class]
	t:SetShown(c ~= nil)
	if c then
		t:SetTexture(CLASS_ART)
		t:SetTexCoord(c[1], c[2], c[3], c[4])
	end
end

-- A member's lasting buffs, for the tooltip of their row
local function auraTip(owner, m)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:AddLine(T(Buttons.colored(m)))
	local s, now = Core.auras(m), GetTime()
	local any = false
	for _, e in ipairs(s and s.list or {}) do
		if e.name and (e.exp == 0 or e.exp > now) then
			any = true
			GameTooltip:AddDoubleLine(T(e.name), e.exp == 0 and "" or minutes(e.exp - now), 1, 1, 1, 0.62, 0.62, 0.62)
		end
	end
	if not any then GameTooltip:AddLine(T(s and L("Buff'ı yok.", "No buffs.") or L("Buff'ları görülemiyor.", "Their buffs cannot be seen.")), 0.62, 0.62, 0.62) end
	GameTooltip:Show()
end

local PARTS = { { "buffs", "Buff'ların", "Your buffs" }, { "items", "Eşyaların", "Your items" }, { "others", "Başkalarından", "From others" } }

-- Alone: you in full
local function buildSelf(page, box)
	box.title = heading(box, 4, -2, L("Sende", "On you"))
	box.who = text(box, GameFontHighlightSmall, GREY, "RIGHT", 300)
	box.who:SetPoint("TOPRIGHT", box, "TOPRIGHT", -4, -4)
	box.lines = {}
	for i = 1, SELF_LINES do
		local y = -24 - (i - 1) * SELF_LINE
		local l = {}
		l.head = text(box, GameFontNormalSmall or GameFontNormal, GOLD)
		l.head:SetPoint("TOPLEFT", box, "TOPLEFT", 4, y - 6)
		l.icon = box:CreateTexture(nil, "ARTWORK")
		l.icon:SetSize(SELF_LINE - 3, SELF_LINE - 3)
		l.icon:SetPoint("TOPLEFT", box, "TOPLEFT", 10, y)
		l.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		l.name = oneLine(text(box, GameFontHighlight, nil, "LEFT", 270))
		l.name:SetPoint("TOPLEFT", box, "TOPLEFT", 10 + SELF_LINE + 4, y - 4)
		l.bar = timeBar(box, 250, 14)
		l.bar:SetPoint("TOPRIGHT", box, "TOPRIGHT", -6, y - 3)
		l.bar.text:SetJustifyH("RIGHT")
		l.bar.text:SetPoint("RIGHT", l.bar, "RIGHT", -4, 0)
		box.lines[i] = l
	end
	box.hint = hint(box, 4, -WHO_H + 14, PAGE_W - 8,
		L("Partiye ya da raid'e girince grubundakiler de burada: kimde ne var, ne kadar kaldı.",
			"In a party or a raid your group is here too: who has what, and for how long."))
	box.first = 0
	function box.refresh()
		local me = Core.group()[1]
		local level = me and Core.ask(UnitLevel, "player")
		box.who:SetText(T((me and me.class and className(me.class) or "") .. (type(level) == "number" and ("  " .. level) or "")
			.. "  ·  " .. L("tek başına", "on your own")))
		local list = {}
		local rows = Core.mine()
		for _, part in ipairs(PARTS) do
			local first = true
			for _, r in ipairs(rows) do
				if r.part == part[1] then
					if first then list[#list + 1] = { head = L(part[2], part[3]) } end
					first = false
					list[#list + 1] = r
				end
			end
		end
		box.size = #list
		box.first = math.max(0, math.min(box.first, #list - SELF_LINES))
		for i, l in ipairs(box.lines) do
			local r = list[i + box.first]
			l.row = r
			l.head:SetText(r and r.head and T(r.head) or "")
			local row = r and not r.head
			l.icon:SetShown(row and true or false)
			l.name:SetShown(row and true or false)
			l.bar:SetShown(row and true or false)
			if row then
				l.icon:SetTexture(r.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				l.icon:SetDesaturated(r.off and true or false)
				l.name:SetText(T(r.name))
				local c = r.off and GREY or WHITE
				l.name:SetTextColor(c[1], c[2], c[3])
				showTime(l.bar, r.have, r.left, r.dur, r.word, r.off or r.unknown)
			end
		end
	end
end

-- In a group: yours in a strip, the table, who misses what
local function buildGroup(page, box)
	-- yours, small
	box.title = heading(box, 4, -3, L("Sende", "On you"))
	box.strip = {}
	for i = 1, STRIP do
		local f = CreateFrame("Frame", nil, box)
		f:SetSize(18, 18)
		f:EnableMouse(true)
		f.icon = f:CreateTexture(nil, "ARTWORK")
		f.icon:SetAllPoints(f)
		f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		f.time = text(f, GameFontHighlightSmall, nil, "CENTER", 30)
		f.time:SetPoint("TOP", f, "BOTTOM", 0, -1)
		tooltip(f, function() return f.row and (f.row.name .. " · " .. (f.row.left and minutes(f.row.left) or f.row.word or "")) or "" end)
		box.strip[i] = f
	end
	-- the headers: the name, a buff each, the others
	local top = -36
	box.nameTab = columnTab(box)
	box.nameTab:SetPoint("TOPLEFT", box, "TOPLEFT", 0, top)
	box.nameTab:SetWidth(NAME_W)
	local word = text(box.nameTab, GameFontNormalSmall or GameFontNormal, GOLD)
	word:SetPoint("LEFT", box.nameTab, "LEFT", 10, 1)
	word:SetText(T(L("Oyuncu", "Player")))
	page.heads = {}
	for i = 1, #ns.COLUMNS do
		local h = columnTab(box)
		h:EnableMouse(true)
		h.icon = h:CreateTexture(nil, "ARTWORK")
		h.icon:SetSize(18, 18)
		h.icon:SetPoint("CENTER", h, "CENTER", 0, 1)
		h.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		tooltip(h, function() return h.col and (h.col.food and Core.wellFedName() or Core.spellName(h.col.icon)) or "" end)
		page.heads[i] = h
	end
	box.restTab = columnTab(box)
	box.restWord = text(box.restTab, GameFontNormalSmall or GameFontNormal, GOLD)
	box.restWord:SetPoint("LEFT", box.restTab, "LEFT", 8, 1)
	box.restWord:SetText(T(L("Diğer", "Others")))
	-- a row for each one
	page.lines = {}
	for i = 1, LINES do
		local r = { cells = {}, bars = {}, extras = {} }
		local y = top - 26 - (i - 1) * LINE
		r.y = y
		r.bg = box:CreateTexture(nil, "BACKGROUND")
		r.bg:SetPoint("TOPLEFT", box, "TOPLEFT", 0, y)
		r.bg:SetSize(PAGE_W, LINE)
		r.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.04 or 0)
		r.hit = CreateFrame("Button", nil, box)
		r.hit:SetPoint("TOPLEFT", box, "TOPLEFT", 0, y)
		r.hit:SetSize(PAGE_W, LINE)
		light(r.hit, ROW_LIGHT):SetAlpha(0.6)
		r.hit:SetScript("OnEnter", function(self) if r.m then auraTip(self, r.m) end end)
		r.hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r.class = box:CreateTexture(nil, "ARTWORK")
		r.class:SetSize(16, 16)
		r.class:SetPoint("TOPLEFT", box, "TOPLEFT", 4, y - 2)
		r.level = text(box, GameFontHighlightSmall, GREY, "LEFT")
		r.level:SetPoint("TOPLEFT", box, "TOPLEFT", 23, y - 5)
		r.name = oneLine(text(box, GameFontHighlightSmall, nil, "LEFT", NAME_W - 46))
		r.name:SetPoint("TOPLEFT", box, "TOPLEFT", 42, y - 5)
		for c = 1, #ns.COLUMNS do
			r.bars[c] = timeBar(box, 40, 14)
			r.cells[c] = r.bars[c].text
			r.cells[c]:SetPoint("CENTER", r.bars[c], "CENTER", 0, 0)
		end
		for x = 1, EXTRAS do -- other lasting buffs (elixirs, scrolls, a camp's): right of the table
			local b = CreateFrame("Frame", nil, box)
			b:SetSize(15, 15)
			b:SetFrameLevel((r.hit:GetFrameLevel() or 1) + 2)
			b:EnableMouse(true)
			b.icon = b:CreateTexture(nil, "ARTWORK")
			b.icon:SetAllPoints(b)
			b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			tooltip(b, function()
				return b.aura and (b.aura.name .. " · " .. Parser.fmtTime(b.aura.exp - GetTime())) or ""
			end)
			b.y = y - 2
			r.extras[x] = b
		end
		page.lines[i] = r
	end
	-- who misses what
	box.missingHead = heading(box, 4, 0, L("Eksikler", "Missing"))
	box.missing = {}
	for i = 1, #ns.COLUMNS do
		local m = { icon = box:CreateTexture(nil, "ARTWORK"), text = oneLine(text(box, GameFontHighlightSmall, nil, "LEFT", PAGE_W - 34)) }
		m.icon:SetSize(15, 15)
		m.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		box.missing[i] = m
	end
end

local function buildWho(page)
	page.solo = CreateFrame("Frame", nil, page)
	page.solo:SetAllPoints(page)
	page.party = CreateFrame("Frame", nil, page)
	page.party:SetAllPoints(page)
	buildSelf(page, page.solo)
	buildGroup(page, page.party)
	page.status = hint(page, 4, -WHO_H + 14, PAGE_W - 8, "")
	page.first = 0
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d)
		if page.solo:IsShown() then
			page.solo.first = math.max(0, math.min(page.solo.first - d * 3, (page.solo.size or 0) - SELF_LINES))
		else
			page.first = math.max(0, math.min(page.first - d * 3, #Core.group() - (page.rows or LINES)))
		end
		page.refresh()
	end)
	local waited = 0
	page:SetScript("OnUpdate", function(_, elapsed)
		waited = waited + (elapsed or 0)
		if waited < 1 then return end
		waited = 0
		page.refresh()
	end)
	function page.refresh()
		local members = Core.group()
		local alone = #members <= 1
		page.solo:SetShown(alone)
		page.party:SetShown(not alone)
		if alone then
			page.solo.refresh()
			page.status:SetText(T(Core.hidden() and L("Oyun şu an buff'ları gizliyor: son görülenler.", "The game hides the buffs now: these are the last ones seen.") or ""))
			page.solo.hint:SetShown(not Core.hidden())
			return
		end
		local box, cols, now = page.party, Window.columns(), GetTime()
		-- yours, small
		local mine, n = Core.mine(), 0
		for _, r in ipairs(mine) do
			if r.part ~= "others" and not r.off and n < STRIP then
				n = n + 1
				local f = box.strip[n]
				f.row = r
				f.icon:SetTexture(r.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				f.icon:SetDesaturated(not r.have and not r.unknown)
				f.time:SetText(T(r.have and (r.left and minutes(r.left) or r.n and tostring(r.n) or "") or r.unknown and "?" or L("yok", "none")))
				local c = r.unknown and GREY or not r.have and RED or (r.left and r.dur and Parser.soon(r.left, r.dur, math.max(db.soon, 1))) and GOLD or WHITE
				f.time:SetTextColor(c[1], c[2], c[3])
				f:Show()
			end
		end
		for i = n + 1, STRIP do box.strip[i]:Hide() end
		local step = math.min(31, math.floor((PAGE_W - 64) / math.max(n, 1))) -- (room for the times, side by side)
		for i = 1, n do
			box.strip[i]:ClearAllPoints()
			box.strip[i]:SetPoint("TOPLEFT", box, "TOPLEFT", 64 + (i - 1) * step, 0)
		end
		-- the headers
		local colW = math.max(36, math.min(58, math.floor((PAGE_W - NAME_W - 96) / math.max(#cols, 1))))
		local restX = NAME_W - 2 + #cols * (colW - 2)
		local inCols = {}
		for i, h in ipairs(page.heads) do
			local c = cols[i]
			h.col = c
			h:SetShown(c ~= nil)
			if c then
				h:ClearAllPoints()
				h:SetPoint("TOPLEFT", box.nameTab, "TOPLEFT", NAME_W - 2 + (i - 1) * (colW - 2), 0)
				h:SetWidth(colW)
				h.icon:SetTexture(Core.spellIcon(c.icon))
				for nm in pairs(c.ids and Core.namesOf("col." .. c.key, c.ids) or {}) do inCols[nm] = true end
			end
		end
		box.restTab:ClearAllPoints()
		box.restTab:SetPoint("TOPLEFT", box.nameTab, "TOPLEFT", restX, 0)
		box.restTab:SetWidth(math.max(24, PAGE_W - restX))
		-- who misses what: a line for each buff someone misses (or has for a short while yet)
		local lacks = {}
		for c, col in ipairs(cols) do
			local who = {}
			for _, m in ipairs(members) do
				local state, e = Window.cell(m, col)
				if state == "missing" then
					who[#who + 1] = Buttons.colored(m)
				elseif state == "have" and Window.wants(m, col) and e.exp ~= 0 and Parser.soon(e.exp - now, e.dur, math.max(db.soon, 1)) then
					who[#who + 1] = Buttons.colored(m) .. " |cffffd100(" .. minutes(e.exp - now) .. ")|r"
				end
			end
			if #who > 0 then lacks[#lacks + 1] = { col = col, who = who } end
		end
		-- how many rows there is room for: the ones missing something get the rest
		local room = WHO_H - 62 - 20
		local want = #lacks > 0 and (24 + #lacks * 18) or 0
		local rows = math.max(1, math.min(LINES, math.floor((room - want) / LINE)))
		if rows < #members then rows = math.min(#members, math.max(rows, 8), LINES) end
		page.rows = rows
		page.first = math.max(0, math.min(page.first, #members - rows))
		local raid = Core.inRaid()
		for i, r in ipairs(page.lines) do
			local m = i <= rows and members[i + page.first] or nil
			r.m = m
			r.bg:SetShown(m ~= nil)
			r.hit:SetShown(m ~= nil)
			classIcon(r.class, m and m.class)
			if not m then r.class:Hide() end
			local level = m and Core.ask(UnitLevel, m.unit)
			r.level:SetText(type(level) == "number" and level > 0 and tostring(level) or "")
			r.name:SetText(m and T((raid and ("|cff9d9d9d" .. m.sub .. "|r ") or "") .. Buttons.colored(m)) or "")
			for c, b in ipairs(r.bars) do
				local col = cols[c]
				b:SetShown(m ~= nil and col ~= nil)
				local f = r.cells[c]
				if m and col then
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", box, "TOPLEFT", NAME_W - 2 + (c - 1) * (colW - 2) + 5, r.y - 3)
					b:SetWidth(colW - 10)
					local state, e = Window.cell(m, col)
					if state == "have" then
						local left = e.exp ~= 0 and e.exp - now or nil
						showTime(b, true, left, e.dur, left and nil or "+")
					else
						showTime(b, false, nil, nil, state == "missing" and L("yok", "none") or state == "unknown" and "?" or "-", state ~= "missing")
						b.bg:SetShown(state == "missing")
					end
					if state == "have" then b.bg:Show() end
				else
					f:SetText("")
				end
			end
			local k, fit = 0, math.min(EXTRAS, math.floor((PAGE_W - restX - 10) / 17))
			local s = m and Core.auras(m)
			for _, e in ipairs(s and s.list or {}) do
				if k < fit and (e.dur or 0) >= 600 and e.exp > now and not inCols[e.name] and not Core.isWellFed(e) and e.icon then
					k = k + 1
					local b = r.extras[k]
					b.aura = e
					b.icon:SetTexture(e.icon)
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", box, "TOPLEFT", restX + 8 + (k - 1) * 17, b.y)
					b:Show()
				end
			end
			for x = k + 1, EXTRAS do r.extras[x]:Hide() end
		end
		-- who misses what, under the rows
		local y = -36 - 26 - math.min(rows, #members) * LINE - 8
		local fit = math.floor((WHO_H - 20 + y - 22) / 18)
		box.missingHead:ClearAllPoints()
		box.missingHead:SetPoint("TOPLEFT", box, "TOPLEFT", 4, y)
		box.missingHead:SetShown(#lacks > 0 and fit > 0)
		for i, m in ipairs(box.missing) do
			local l = i <= fit and lacks[i]
			m.icon:SetShown(l and true or false)
			m.text:SetShown(l and true or false)
			if l then
				m.icon:ClearAllPoints()
				m.icon:SetPoint("TOPLEFT", box, "TOPLEFT", 8, y - 20 - (i - 1) * 18)
				m.icon:SetTexture(Core.spellIcon(l.col.icon))
				m.text:ClearAllPoints()
				m.text:SetPoint("TOPLEFT", box, "TOPLEFT", 28, y - 22 - (i - 1) * 18)
				m.text:SetText(T((l.col.food and Core.wellFedName() or Core.spellName(l.col.icon) or "?") .. ": " .. table.concat(l.who, ", ")))
			end
		end
		page.missingLines = #lacks
		local more = #members - rows
		page.status:SetText(T(Core.hidden() and L("Oyun şu an buff'ları gizliyor: son görülenler.", "The game hides the buffs now: these are the last ones seen.")
			or more > 0 and L("Fare tekerleği: diğerleri", "Mouse wheel: the others") or L("Satırın üstüne gel: o kişinin bütün buff'ları.", "Point at a row: all of that one's buffs.")))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Look

local LAYOUT_TIPS = {
	row = { "Yan yana, aksiyon barının üstünde.", "Side by side, over the action bar." },
	column = { "Alt alta, karakterinin yanında.", "One under another, beside your character." },
	list = { "Simgesi, adı ve durumu: eksik ya da kalan süresi.", "The icon, the name and what is wrong: missing, or the time left." },
	next = { "Tek tuşun atacağı buff büyük ve adıyla, kalanlar yanında küçük.", "The buff the one key casts next big and with its name, the rest small beside it." },
}
local SKIN_TIPS = {
	game = { "Oyunun çanta düğmelerinin bronz çerçevesi.", "The bronze frame of the game's bag buttons." },
	cooldown = { "Oyunun Cooldown Manager simgeleri gibi.", "Like the icons of the game's Cooldown Manager." },
}

local function buildLook(page)
	heading(page, 4, -2, L("Diziliş", "Layout"))
	local first = Core.classBuffs()[1]
	local icon = first and Core.spellIcon(first.spell or first.family and first.family[1] or first.carry and first.carry[1][1] or ns.WELL_FED_SPELL) or Core.spellIcon(ns.WELL_FED_SPELL)
	page.way = {}
	local pics = { mine = layoutIcons(false), group = layoutIcons(true) }
	for r, w in ipairs({ { "mine", L("Benimkiler:", "Mine:") }, { "group", L("Grubunkiler:", "The group's:") } }) do
		local y = -20 - (r - 1) * (TILE_H + 6)
		local lab = oneLine(text(page, GameFontHighlight, nil, "LEFT", 88))
		lab:SetPoint("LEFT", page, "TOPLEFT", 4, y - TILE_H / 2)
		lab:SetText(T(w[2]))
		page.way[w[1]] = {}
		for i, way in ipairs(Buttons.LAYOUTS) do
			local b = tile(page, 94 + (i - 1) * (TILE_W + 6), y, Buttons.layoutName(way), function() return Buttons.layoutOf(w[1]) == way end,
				function() Buttons.setLayout(w[1], way) end)
			sketch(b, way, pics[w[1]])
			tooltip(b, Buttons.layoutName(way), L(LAYOUT_TIPS[way][1], LAYOUT_TIPS[way][2]))
			page.way[w[1]][way] = b
		end
	end

	-- each bar has its own: which one you choose it for ("all": every one), beside the heading
	heading(page, 4, -156, "Skin")
	local BARS = { { "all", L("Bütün barlar", "All bars") }, { "mine", L("Benimkiler", "Mine") }, { "group", L("Grubunkiler", "The group's") },
		{ "party", L("Parti simgeleri", "Party icons") }, { "rescue", L("Acil düğmeleri", "Rescue buttons") }, { "trinket", "Trinket 1" }, { "trinket2", "Trinket 2" },
		{ "cure", L("Zehir ve kanama", "Poison and bleeding") } }
	local skinOf = "all"
	local function wears(name)
		for _, e in ipairs(BARS) do
			if e[1] ~= "all" and (skinOf == "all" or skinOf == e[1]) and Buttons.skinNow(e[1]) ~= name then return false end
		end
		return true
	end
	local skins = Buttons.skins()
	if #skins > 1 then
		local ok, pick = pcall(CreateFrame, "DropdownButton", nil, page, "WowStyle1DropdownTemplate")
		if ok and pick and pick.SetupMenu then
			pick:SetPoint("TOPLEFT", page, "TOPLEFT", 44, -147)
			pick:SetSize(186, 25)
			pick:SetupMenu(function(_, root)
				for _, e in ipairs(BARS) do
					local seen = e[1] == "all" or Buttons.skinSeen(e[1])
					local r = root:CreateRadio(T(e[2] .. (seen and "" or L(" (çerçevesi var)", " (has a frame)"))), function(key) return skinOf == key end, function(key)
						skinOf = key
						Window.refresh()
					end, e[1])
					if not seen and r and r.SetEnabled then r:SetEnabled(false) end -- (its frame, under these: None)
				end
			end)
			function pick.refresh() -- (that trinket got a frame meanwhile)
				if skinOf == "all" or Buttons.skinSeen(skinOf) then return end
				skinOf = "all"
				if pick.GenerateMenu then pick:GenerateMenu() end
			end
			controls[#controls + 1] = pick
			page.skinOf = pick
		end
	end
	page.skin = {}
	for i, s in ipairs(skins) do
		local b = tile(page, (i - 1) * (TILE_W + 6), -174, s[2], function() return wears(s[1]) end, function() Buttons.setSkin(s[1], skinOf ~= "all" and skinOf or nil) end)
		Buttons.sample(b, 28, s[1], icon):SetPoint("TOP", b, "TOP", 0, -7)
		tooltip(b, s[2], L(SKIN_TIPS[s[1]][1], SKIN_TIPS[s[1]][2]))
		page.skin[s[1]] = b
	end

	heading(page, 284, -156, L("Boyut", "Size"))
	local function size(y, key, label)
		local t = text(page, GameFontHighlight)
		t:SetPoint("TOPLEFT", page, "TOPLEFT", 284, y - 5)
		t.refresh = function() t:SetText(T(label .. ": " .. L("%", "") .. math.floor(Buttons.share(key) * 100 + 0.5) .. L("", "%"))) end
		controls[#controls + 1] = t
		for i, s in ipairs({ { "-", -0.05 }, { "+", 0.05 } }) do
			local b = button(page, 444 + i * 30, y, 28, s[1], function()
				Buttons.setShare(key, Buttons.share(key) + s[2])
				Window.refresh()
			end)
			tooltip(b, label, L("Oyunun aksiyon barı düğmelerine göre, %50 ile %150 arası.", "As a share of the game's action bar buttons, 50% to 150%."))
		end
	end
	size(-176, "mine", L("Benimkiler", "Mine"))
	size(-204, "group", L("Grubunkiler", "The group's"))

	-- each trinket's frame, in place of a skin: as in Edit Mode, and out of a fight as there
	page.frame = {}
	for i, key in ipairs(ns.Trinkets and ns.TRINKET_BARS or {}) do
		local x = 4 + (i - 1) * 282
		local t = oneLine(text(page, GameFontHighlight, nil, "LEFT", 124))
		t:SetPoint("TOPLEFT", page, "TOPLEFT", x, -242)
		t:SetText(T(L("Trinket " .. i .. " çerçevesi", "Trinket " .. i .. " frame")))
		local ok, pick = pcall(CreateFrame, "DropdownButton", nil, page, "WowStyle1DropdownTemplate")
		if ok and pick and pick.SetupMenu then
			local function now() return db[key .. "Frame"] end
			pick:SetPoint("TOPLEFT", page, "TOPLEFT", x + 128, -237)
			pick:SetSize(150, 25)
			pick:SetupMenu(function(_, root)
				if root.SetScrollMode then root:SetScrollMode(400) end
				for _, c in ipairs(ns.Trinkets.choices()) do
					root:CreateRadio(c.text, function(v) return now() == v end, function(v)
						if InCombatLockdown() then return end
						pick.at = v -- (the menu writes it itself)
						ns.Trinkets.setFrame(key, v)
					end, c.value)
				end
			end)
			function pick.refresh()
				pick:SetEnabled(not InCombatLockdown())
				if pick.at ~= now() then -- (chosen in Edit Mode meanwhile)
					pick.at = now()
					if pick.GenerateMenu then pick:GenerateMenu() end
				end
			end
			pick:HookScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine("Trinket " .. i, 1, 0.82, 0)
				GameTooltip:AddLine(T(ns.Trinkets.ABOUT), 1, 1, 1, true)
				GameTooltip:AddLine(T(L("Yok: yukarıdaki görünüm geçerli olur. Savaşta değiştirilemez.", "None: the skin above is seen. Not to be changed in a fight.")), 1, 1, 1, true)
				GameTooltip:Show()
			end)
			pick:HookScript("OnLeave", function() GameTooltip:Hide() end)
			controls[#controls + 1] = pick
			page.frame[key] = pick
		end
	end

	page.beside = check(page, 0, -266, L("Partide herkesin yanında simge", "Party: an icon beside each member"),
		function() return not db.partyOnBar end, function(on) db.partyOnBar = not on end,
		L("Her üyenin parti çerçevesinin yanında, onda eksik olan buff'ın simgesi. Yeri ve boyutu Düzen Modu'ndaki kendi kutusunda. Kapalıysa raid'deki gibi: grup düğmelerinde her buff için tek düğme.",
			"Beside each member's party frame, the icons of your buffs they miss. Their place and size: their own box in Edit Mode. Off: as in a raid, one of the group's buttons for each buff."))
	settingCheck(page, 280, -266, "locked", L("Yerlerini kilitle", "Lock their place"),
		L("Alt + sürükle ile taşınmaz. Oyunun Düzen Modu'nda yine taşınır.", "Alt + drag does not move them. The game's Edit Mode still does."))
	page.named = {}
	for i, e in ipairs({ { "mine", L("Büyük düğmenin adı: benimkiler", "The big button's name: mine") },
		{ "group", L("Büyük düğmenin adı: grubunkiler", "The big button's name: the group's") } }) do
		page.named[e[1]] = check(page, (i - 1) * 280, -290, e[2],function() return Buttons.named(e[1]) end, function(on) Buttons.setNamed(e[1], on) end,
			L("\"Sıradaki\" dizilişinde. Kapalıysa yalnız simgesi durur; adını üstüne gelince okursun.",
				"In the \"Next first\" layout. Off: only its icon; point at it to read the name."),
			function() return Buttons.layoutOf(e[1]) == "next" end)
	end
	button(page, 0, -320, 270, L("Yerlerini sıfırla", "Reset their place"), function()
		if InCombatLockdown() then return end
		Buttons.resetPlaces()
		Buttons.queue()
	end)
	hint(page, 284, -322, PAGE_W - 290, L("Taşımak: Alt + sürükle ya da oyunun Düzen Modu. Hizalama ve diğer barların boyutu da orada.",
		"To move them: Alt + drag, or the game's Edit Mode. Alignment and the other bars' size are there too."))
	local fight = hint(page, 4, -354, PAGE_W - 8, L("Savaştasın: diziliş savaş bitince değişir.", "You are in a fight: the layout changes when it ends."))
	function page.refresh() fight:SetShown(InCombatLockdown() and true or false) end
end

-- ---------------------------------------------------------------------------------------------
-- General

local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function chord(key)
	return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
end

local function keyText(key)
	if not key or key == "" then return L("Tuş yok", "Not bound") end -- ("-" is a key)
	local s = GetBindingText and GetBindingText(key)
	return (type(s) == "string" and s ~= "") and s or key
end

-- One key for the next missing buff (or another command of ours), in the game's own key bindings (nil: none). Not in a fight.
function Window.bind(key, command)
	command = command or ns.NEXT_COMMAND
	if InCombatLockdown() then
		Core.Print(L("Savaşta tuş atanamaz; savaştan sonra tekrar dene.", "Keys cannot change in combat; try again after it."))
		return false
	end
	for _, k in ipairs({ GetBindingKey(command) }) do SetBinding(k) end
	if key then SetBinding(key, command) end
	if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
	Window.refresh()
	return true
end

-- The button that waits for a key: click it, then press one (with Shift, Ctrl or Alt), a mouse button or the wheel. With a
-- key set, an X beside it takes that off again (so does a right click).
local stopWaiting -- the one that waits now: only one at a time
local function keyButton(page, x, y, w, command, title, ...)
	command = command or ns.NEXT_COMMAND
	local b = button(page, x, y, w, "")
	local waiting = false
	b:RegisterForClicks("AnyUp")
	b:EnableKeyboard(false)
	b.clear = CreateFrame("Button", nil, b, "UIPanelCloseButton")
	b.clear:SetSize(22, 22)
	b.clear:ClearAllPoints()
	b.clear:SetPoint("LEFT", b, "RIGHT", 2, 0)
	tooltip(b.clear, L("Tuşu kaldır", "Remove the key"))
	function b.refresh()
		local key = GetBindingKey(command)
		b:SetText(T(waiting and L("Bir tuşa bas...", "Press a key...") or keyText(key)))
		b.clear:SetShown(key ~= nil)
		b:SetWidth(key and w - 24 or w)
	end
	local function stop()
		waiting = false
		if stopWaiting == b.stop then stopWaiting = nil end
		b:EnableKeyboard(false)
		if b.EnableMouseWheel then b:EnableMouseWheel(false) end
		b.refresh()
	end
	b.stop = stop
	b.clear:SetScript("OnClick", function()
		stop()
		GameTooltip:Hide()
		Window.bind(nil, command)
	end)
	local function take(key)
		stop()
		key = chord(key)
		local was = GetBindingAction and GetBindingAction(key) or ""
		if type(was) == "string" and was ~= "" and was ~= command then -- the game uses it for something else: asked first
			StaticPopup_Show("BUFFUPFOREVER_BIND", T(keyText(key) .. L(" şu an şunun için: ", " is now for: ") .. (_G["BINDING_NAME_" .. was] or was)
				.. (command == ns.NEXT_COMMAND and L("\nBunun yerine sıradaki eksik buff'ı atsın mı?", "\nUse it for the next missing buff instead?")
					or L("\nBunun yerine şunun için olsun mu: ", "\nUse it for this instead: ") .. (_G["BINDING_NAME_" .. command] or title))), nil, { key = key, command = command })
		else
			Window.bind(key, command)
		end
	end
	b:SetScript("OnClick", function(_, mouse)
		if waiting then
			if MOUSE[mouse] then take(MOUSE[mouse]) else stop() end
		elseif mouse == "RightButton" then
			Window.bind(nil, command)
		elseif mouse == "LeftButton" and not InCombatLockdown() then
			if stopWaiting then stopWaiting() end
			waiting, stopWaiting = true, stop
			b:EnableKeyboard(true)
			if b.EnableMouseWheel then b:EnableMouseWheel(true) end
			b.refresh()
		end
	end)
	b:SetScript("OnKeyDown", function(_, key)
		if not waiting or MODIFIERS[key] then return end
		if key == "ESCAPE" then stop() else take(key) end
	end)
	b:SetScript("OnMouseWheel", function(_, d)
		if waiting then take(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end
	end)
	b:HookScript("OnHide", stop)
	StaticPopupDialogs.BUFFUPFOREVER_BIND = {
		text = "%s", button1 = YES or "Yes", button2 = NO or "No",
		OnAccept = function(_, data) if data then Window.bind(data.key, data.command) end end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	if title then
		tooltip(b, title, ...)
		controls[#controls + 1] = b
		return b
	end
	local barrier = false -- a class with a buff for a fight (a mage): only its players read about it
	for _, c in ipairs(Core.classBuffs(true)) do barrier = barrier or c.combat end
	tooltip(b, L("Sıradaki eksik buff'ı at", "Cast the next missing buff"),
		L("Her basışta sıradaki: " .. (barrier and "önce Ice Barrier (yalnız manan bitmişse su ondan önce gelir), sonra" or "önce") .. " sende eksikler, sonra grubunda menzilde olanlar, sonra bitmek üzere olanlar. İksir, scroll ve silah yağı bunlardan sonra, yemek ve su en son gelir. Manan yetmeyen büyü atlanır. Yerken basarsan kalkmazsın." .. (barrier and " Savaşta bir basış Ice Barrier'ı dener, sonraki savaş başında eksik olan buff'larından birini; her birini bir kez atar." or " Savaşta, savaş başında sende eksik olanların her birini bir kez atar."),
			"Each press casts the next one: first " .. (barrier and "Ice Barrier (only a drink when your mana is gone comes before it), then " or "") .. "yours, then those of your group within reach, then the ones about to end. Elixirs, scrolls and oils come after these, food and water last. A spell you have too little mana for is passed over. Pressed while you eat it does not have you stand up." .. (barrier and " In a fight one press tries Ice Barrier, the next one a buff of yours that was missing as the fight began; each of those once." or " In a fight it casts each buff of yours that was missing as the fight began, once.")),
		L("Tıkla, sonra bir tuşa bas (Shift, Ctrl, Alt ya da fare tekerleği ile de olur).", "Click it, then press a key (Shift, Ctrl, Alt and the mouse wheel work too)."),
		L("Sağ tık: tuşu sil · Esc: vazgeç", "Right click: clear the key · Esc: cancel"))
	controls[#controls + 1] = b
	return b
end

local function buildGeneral(page)
	heading(page, 4, -2, L("Tek tuş", "The one key"))
	local lab = text(page, GameFontHighlight)
	lab:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -24)
	lab:SetText(T(L("Sıradaki eksik buff'ı at:", "Cast the next missing buff:")))
	page.key = keyButton(page, 190, -19, 170)

	heading(page, 4, -56, L("Ne zaman", "When"))
	page.soon = cycle(page, 0, -74, 270, { 0, 1, 2, 5, 10, 15 }, function() return db.soon end, function(v) db.soon = v end, function(v)
		return v > 0 and (L("Bitmeden " .. v .. " dk önce çıksın", "Show " .. v .. " min before it ends")) or L("Yalnız bitince çıksın", "Show only once it is gone")
	end, L("Bitmek üzere olan buff'lar", "Buffs about to end"),
		L("Düğmesi kalan süresiyle geri gelir; tıkla, yenilensin. Kısa buff'larda (5 dakikalık blessing) son beşte birinde.",
			"Its button comes back with the time left: click it to renew. A short one (a 5 minute blessing) only in its last fifth."),
		L("Tıkla: değiştir", "Click: change"))
	settingCheck(page, 0, -100, "hideMounted", L("Binekteyken gizle", "Hide while riding"))
	settingCheck(page, 280, -100, "hideResting", L("Şehirde ve handa gizle", "Hide in cities and inns"))

	heading(page, 4, -138, "Dil / Language")
	cycle(page, 0, -156, 270, { "tr", "en" }, function() return ns.root.lang or ns.lang end, function(v)
		ns.root.lang = v
		if v ~= ns.lang then StaticPopup_Show("BUFFUPFOREVER_RELOAD") end
	end, function(v) return v == "tr" and "Türkçe" or "English" end, "Dil / Language",
		L("Arayüz yeniden yüklenince uygulanır.", "Applies after the interface reloads."), L("Tıkla: değiştir", "Click: change"))
	StaticPopupDialogs.BUFFUPFOREVER_RELOAD = {
		text = T("Dil, arayüz yeniden yüklenince değişir. Şimdi yüklensin mi?\n\nThe language changes after the interface reloads. Reload now?"),
		button1 = YES or "Yes", button2 = NO or "No",
		OnAccept = function() ReloadUI() end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}

	if ns.MinimapButton then
		heading(page, 4, -194, "Minimap")
		page.minimap = check(page, 0, -210, L("Minimap düğmesini göster", "Show the minimap button"),
			function() return ns.root.minimap ~= false end, ns.MinimapButton.show,
			L("Tıkla: bu pencere. Sürükle: yerini değiştir. Shift + sol tık: gizle.", "Click it: this window. Drag: move it. Shift + left click: hide it."))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Rescue

local KEY_HELP = { "Tıkla, sonra bir tuşa bas. Sağ tık: tuşu kaldır.", "Click, then press a key. Right click: no key." }
local MARKS = { 10, 15, 20, 25, 30, 35, 40, 50, 60, 70, 80, 90 }

-- The health buttons' own marks, on a panel over the tab: a line for each button. It goes with the tab, or with its button.
local function buildMarks(page, over)
	local Rescue, STEP, ROWS = ns.Rescue, 24, 10
	local own, list = { 0 }, {} -- (0: the one for all)
	for i, v in ipairs(MARKS) do own[i + 1] = v end
	local p = CreateFrame("Frame", nil, page, "BackdropTemplate")
	p:SetPoint("TOPRIGHT", over, "BOTTOMRIGHT", 0, -2)
	p:SetWidth(348)
	p:SetFrameLevel((page:GetFrameLevel() or 1) + 40)
	p:SetBackdrop(TOOLTIP)
	p:SetBackdropColor(0.05, 0.05, 0.05, 1)
	local back = p:CreateTexture(nil, "BACKGROUND") -- (nothing of the tab shows through)
	back:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -4)
	back:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -4, 4)
	back:SetColorTexture(0.05, 0.05, 0.05, 1)
	p:EnableMouse(true)
	p:Hide()
	page:HookScript("OnHide", function() p:Hide() end)
	heading(p, 12, -10, L("Her düğmenin kendi can sınırı", "A mark for each button"))
	local close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
	close:SetSize(20, 20)
	close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -5)
	close:SetScript("OnClick", function() p:Hide() end)
	p.rows = {}
	for i = 1, ROWS do
		local y = -30 - (i - 1) * STEP
		local icon = p:CreateTexture(nil, "ARTWORK")
		icon:SetSize(20, 20)
		icon:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y - 1)
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		local name = oneLine(text(p, GameFontHighlight, nil, "LEFT", 158))
		name:SetPoint("LEFT", icon, "RIGHT", 6, 0)
		local function get() return list[i] and list[i].own or 0 end
		local function set(v)
			if not list[i] then return end
			Rescue.setMark(list[i].key, v ~= 0 and v or nil)
			changed()
		end
		local b = cycle(p, 200, y, 136, own, get, function() end, function(v)
			return v == 0 and L("ortak: %" .. db.rescueAt, "for all: " .. db.rescueAt .. "%") or L("%" .. v .. " altında", "Under " .. v .. "%")
		end, function() return list[i] and list[i].name or "" end,
			L("Düğmesi canın bunun altına inince çıkar. \"ortak\": sekmedeki sınır geçerlidir.", "Its button shows when your health is under this. \"for all\": it goes by the mark on the tab."),
			function()
				return get() > 35 and db.rescueLow and not db.rescueFaint and L("%35'ten yüksek: bu düğme canın ne olursa olsun tıklamayı alır.", "Over 35%: this button takes a click at any health.") or nil
			end, L("Sol tık: artır, sağ tık: azalt", "Left click: up, right click: down"))
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(_, mouse)
			local at = 1
			for k, v in ipairs(own) do if v == get() then at = k end end
			set(own[(at - 1 + (mouse == "RightButton" and -1 or 1)) % #own + 1])
		end)
		local fresh = b.refresh
		function b.refresh()
			local e = list[i]
			b:SetShown(e ~= nil)
			icon:SetShown(e ~= nil)
			name:SetShown(e ~= nil)
			if not e then return end
			fresh()
			icon:SetTexture(e.icon)
			name:SetText(T(e.name))
			local c = e.own and WHITE or GREY
			name:SetTextColor(c[1], c[2], c[3])
		end
		p.rows[i], b.name, b.art = b, name, icon
	end
	p.note = hint(p, 12, 0, 324, L("Tuş canını okuyamaz: basınca önce sınırı yüksek olanı kullanır, sınırı düşük olanı sonraki basışlarda.",
		"The key cannot read your health: it uses what has the higher mark first, the rest with the next presses."))
	function p.look() -- (before the rows' own refresh)
		p:SetBackdropBorderColor(themed(0.6, 0.6, 0.6))
		list = p:IsShown() and Rescue.marks() or {}
		local n = math.min(#list, ROWS)
		p.note:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -34 - n * STEP)
		p:SetHeight(34 + n * STEP + 36)
	end
	return p
end

local function buildRescue(page)
	local Rescue = ns.Rescue
	if not Rescue then
		hint(page, 4, -4, PAGE_W - 8, L("Oyunu tamamen kapatıp aç: yeni dosyalar ancak o zaman yüklenir.", "Close the game and start it again: only then are new files loaded."))
		return
	end
	local function mark(y, key, sub, title, ...)
		local b = cycle(page, 280, y, 130, MARKS, function() return db[key] end, function(v) db[key] = v end,
			function(v) return L("%" .. v .. " altında", "Under " .. v .. "%") end, title, ...)
		local set = b.refresh
		function b.refresh()
			set()
			if sub() then b:Enable() else b:Disable() end
		end
		return b
	end
	local change = L("Tıkla: değiştir", "Click: change")

	heading(page, 4, -2, L("Canın azalınca (savaşta)", "Your health low (in a fight)"))
	page.rescue = settingCheck(page, 0, -18, "rescue", L("Acil can düğmeleri", "Rescue buttons for health"),
		L("Sırayla çıkarlar: önce çantandaki en iyi healing potion, sonra Healthstone, onlar kullanılınca kalkan gibi özelliklerin. Kullanılan ya da beklemede olan gider. Sınıfının kendi heal'i yanlarında durur.",
			"They come one after the other: the best healing potion in your bags, then the Healthstone, and once those are used your abilities, a shield for one. What is used or on cooldown goes. Your class's own heal stands beside them.")
			.. (Rescue.isMage() and L(" En son Ice Block çıkar (talent'ın varsa).", " Ice Block comes last (if you have the talent).") or "")
			.. (Core.playerClass() == "PALADIN" and L(" En son, atılacak kalkanın kalmayınca Lay on Hands çıkar.", " Lay on Hands comes last, once you have no shield left to cast.") or ""))
	page.rescueAt = mark(-19, "rescueAt", function() return db.rescue end, L("Can bunun altına inince çıkar", "Shows when your health is under this"), change)
	-- each button's own mark
	page.marks = button(page, 420, -43, 140, "", function()
		page.markList:SetShown(not page.markList:IsShown())
		Window.refresh()
	end)
	page.markList = buildMarks(page, page.marks)
	function page.marks.refresh()
		local n = 0
		for _ in pairs(db.rescueMarks) do n = n + 1 end
		page.marks:SetText(T(L("Ayrı sınırlar", "Separate marks") .. (n > 0 and " (" .. n .. ")" or "")))
		if db.rescue then page.marks:Enable() else page.marks:Disable() page.markList:Hide() end
		page.markList.look()
	end
	tooltip(page.marks, L("Her düğmeye ayrı can sınırı", "A mark for each button"),
		L("Örnek: potion %35'in altında, Divine Shield %15'in altında çıksın.", "For example: the potion under 35%, Divine Shield under 15%."))
	table.insert(controls, 1, page.marks) -- (before the lines it fills)
	page.rescueKey = keyButton(page, 420, -19, 140, ns.RESCUE_COMMAND, L("Acil can tuşu", "The key for your health"),
		L("Her basış sıradakini kullanır: önce potion, sonra Healthstone (her biriyle sınıfının heal'ini de atar), sonra bekleme süreli özelliğin. Aşağıda seçersen trinket'lerin ve kendi özelliklerin de girer. Yalnız savaşta çalışır.",
			"Each press uses the next one: the potion, then the Healthstone (with each your class's heal too), then your class's ability that has a cooldown. Your trinkets and your own abilities too, if you choose so below. It works in a fight only.")
			.. (Rescue.isMage() and L(" Mage'de en son Ice Block atılır.", " A mage's Ice Block comes last.") or "")
			.. (Core.playerClass() == "PALADIN" and L(" Lay on Hands tuşa dahil değil, yalnız düğmesinden atılır.", " Lay on Hands is not on the key, only on its button.") or ""),
		L(KEY_HELP[1], KEY_HELP[2]))

	settingCheck(page, 0, -42, "rescueLow", L("Acil can tuşu ve düğmeleri yalnız canın azken çalışsın", "The key and buttons for your health work only while it is low"),
		L("Canın az değilken tuşa basman potion'ını ve büyünü harcamaz, düğmelerin yerine tıklaman da oyun dünyasına gider. Oyun canını savaşta eklentilere söylemez; bu yüzden oyunun kendi düşük can uyarısına bakar (ekranın kenarları kızarır, canın %35'in altında). O uyarı oyunun ayarlarından kapalıysa her zaman çalışırlar; sınırı %35'ten yüksek olan düğme de, öyle birini kullanan tuş da. Alt basılıyken canın ne olursa olsun çalışırlar. Dost hedefin ve focus'un yokken heal düğmeleri de böyledir; sana heal o zaman en erken %35'te görünür. Aşağıdaki \"Savaş boyunca dursunlar\" açıkken bu yalnız tuş içindir: görünen düğme her zaman tıklanır.",
			"While your health is not low a press spends no potion and no spell, and a click where the buttons are goes to the game world. The game does not tell addons your health in a fight, so they go by the game's own low health warning (the red edges of the screen, under 35%). With that warning turned off in the game's settings they always work; so does a button with a mark above 35%, and the key when it uses such a one. With Alt held they work at any health. With no friendly target or focus the heal buttons do the same: a heal for you then shows under 35% at the soonest. With \"There all through the fight\" below on, this is for the key alone: a button you see always takes your click."))
		.label:SetWidth(390)

	page.trinkets = {}
	for i, bar in ipairs(ns.TRINKET_BARS) do
		local x, key = 4 + (i - 1) * 206, bar .. "When"
		local icon = page:CreateTexture(nil, "ARTWORK")
		icon:SetSize(20, 20)
		icon:SetPoint("TOPLEFT", page, "TOPLEFT", x, -70)
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		local b = cycle(page, x + 23, -69, 178, ns.TRINKET_WHEN, function() return db[key] end, function(v) db[key] = v end, function(v)
			return "Trinket " .. i .. ": " .. (v == "never" and L("gizli", "hidden") or v == "combat" and L("savaşta", "in a fight") or L("her zaman", "always"))
		end, function()
			local name, _, usable = ns.Trinkets.worn(i)
			return "Trinket " .. i .. ": " .. (name and name .. (usable and "" or L(" (kullanılmaz, düğmesi yok)", " (no use, so no button)")) or L("takılı değil", "none worn"))
		end, i == 1 and L("Karakter penceresindeki üstteki trinket'in.", "The upper trinket of your character window.") or L("Karakter penceresindeki alttaki trinket'in.", "The lower trinket of your character window."),
			L("Kullanılabiliyorsa kendi düğmesi olur: tıklayınca kullanılır, etkisi sürdükçe çevresi parlar. Sağ tık: göster ya da gizle. Alt basılıyken sürükle, ya da oyunun Düzen Modu'nda yerini ve boyutunu seç. Çerçevesi orada ya da Görünüm sekmesinde seçilir. İkisinin ayarları ayrıdır.",
				"If it can be used it has a button of its own: a click uses it, and it glows for as long as what it does lasts. Right click: show or hide it. Drag it with Alt held, or choose its place and size in the game's Edit Mode. Its frame is chosen there or on the Look tab. Each of the two has its own."), change)
		local set = b.refresh
		function b.refresh()
			set()
			local _, art, usable = ns.Trinkets.worn(i)
			icon:SetTexture(art)
			icon:SetDesaturated(not usable)
		end
		page.trinkets[i], b.art = b, icon
	end
	page.trinketKey = settingCheck(page, 414, -68, "trinketKey", L("Can tuşunda da", "On the health key too"),
		L("Acil can tuşu trinket'lerini de kullanır: Healthstone ve potion'dan sonraki basışlarda, gizlediklerini de. Savaş başlarken bekleme süresi dolmamış olanı o savaşta atlar.",
			"The key for your health uses your trinkets too, a hidden one as well: with the presses after the Healthstone and the potion. One still on cooldown as a fight starts is left out in that fight."))

	-- your own abilities: the icons of those you know, a click makes one a button; the last place takes any other from your spellbook
	page.savers = {}
	local strip = CreateFrame("Frame", nil, page)
	strip:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -95)
	strip:SetSize(408, 28)
	strip:EnableMouse(true)
	local word = oneLine(text(strip, GameFontHighlight, nil, "LEFT", 106))
	word:SetPoint("LEFT", strip, "LEFT", 5, 0)
	word:SetText(T(L("Özelliklerin:", "Your abilities:")))
	local function dropSpell()
		local kind, pets, _, id = Core.ask(GetCursorInfo)
		if kind == nil then return false end
		if kind == "petaction" then id = type(pets) == "number" and pets > 10 and pets or nil end -- (from your pet's bar; under that: Attack, Follow...)
		if (kind ~= "spell" and kind ~= "petaction") or type(id) ~= "number" then
			Core.Print(L("Buraya büyü kitabından bir büyü sürükle.", "Drag a spell here from your spellbook."))
			return true
		end
		ClearCursor()
		local ok, why = Rescue.dropSaver(id)
		if not ok then Core.Print(why) end
		changed()
		return true
	end
	strip:SetScript("OnReceiveDrag", dropSpell)
	strip:SetScript("OnMouseUp", dropSpell)
	for i = 1, 10 do
		local b = CreateFrame("Button", nil, strip)
		b:SetSize(26, 26)
		b:SetPoint("LEFT", strip, "LEFT", 110 + (i - 1) * 29, 0)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints(b)
		b.on = b:CreateTexture(nil, "OVERLAY")
		b.on:SetTexture("Interface\\Buttons\\CheckButtonHilight")
		b.on:SetBlendMode("ADD")
		b.on:SetAllPoints(b)
		b.place = text(b, NumberFontNormalSmall, WHITE, "RIGHT")
		b.place:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
		light(b, ICON_LIGHT)
		b:SetScript("OnReceiveDrag", dropSpell)
		b:SetScript("OnClick", function()
			if dropSpell() then return end
			if not b.saver then return Core.Print(L("Buraya büyü kitabından bir büyü sürükle.", "Drag a spell here from your spellbook.")) end
			local ok, why = Rescue.pickSaver(b.saver.id, not Rescue.saverPlace(b.saver.id))
			if not ok then Core.Print(why) end
			GameTooltip:Hide()
			changed()
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			local s = self.saver
			if not s then
				GameTooltip:AddLine(T(L("Başka bir özellik ekle", "Add another ability")), 1, 0.82, 0)
				GameTooltip:AddLine(T(L("Büyü kitabından bir büyüyü buraya sürükle. En çok " .. ns.MAX_SAVERS .. " özellik düğme olur.",
					"Drag a spell here from your spellbook. " .. ns.MAX_SAVERS .. " abilities at most are buttons.")), 1, 1, 1, true)
			else
				if not pcall(GameTooltip.SetSpellByID, GameTooltip, s.spell) then GameTooltip:AddLine(T(s.name), 1, 0.82, 0) end
				if s.stance then
					local stance = Core.spellName(ns.STANCES[s.stance]) or "?"
					GameTooltip:AddLine(T(L(stance .. " ister. Başka duruştaysan ilk basış o duruşa geçirir, ikincisi bunu atar.",
						"It wants " .. stance .. ". In another stance the first press takes that one, the second casts this.")), 1, 0.82, 0, true)
				end
				GameTooltip:AddLine(T(Rescue.saverPlace(s.id) and L("Tıkla: acil düğmelerinden çıkar", "Click: take it off the rescue buttons")
					or L("Tıkla: acil düğmelerine ekle", "Click: add it to the rescue buttons")), 0.7, 0.7, 0.7)
			end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		page.savers[i] = b
	end
	function strip.refresh()
		local list = Rescue.savers()
		for i, b in ipairs(page.savers) do
			local s = i < #page.savers and list[i] or nil
			b.saver = s
			b:SetShown(s ~= nil or i == math.min(#list, #page.savers - 1) + 1)
			local place = s and Rescue.saverPlace(s.id, list)
			b.icon:SetTexture(s and (Core.spellIcon(s.spell) or "Interface\\Icons\\INV_Misc_QuestionMark") or "Interface\\PaperDollInfoFrame\\Character-Plus")
			if s then b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) else b.icon:SetTexCoord(0, 1, 0, 1) end
			b.icon:SetDesaturated(s ~= nil and not (place and db.rescue))
			b.icon:SetAlpha((not s or place) and db.rescue and 1 or 0.55)
			b.on:SetShown(place ~= nil and db.rescue and true or false)
			b.place:SetText(place and tostring(place) or "")
			if db.rescue then b:Enable() else b:Disable() end
		end
	end
	controls[#controls + 1] = strip
	page.saverKey = settingCheck(page, 414, -97, "saverKey", L("Can tuşunda da", "On the health key too"),
		L("Acil can tuşu seçtiğin özellikleri de atar: potion ve Healthstone'dan sonra her basış sıradakini. Savaş başlarken bekleme süresi dolmamış olanı o savaşta atlar.",
			"The key for your health casts the abilities you chose too: after the potion and the Healthstone, the next one with each press. One still on cooldown as a fight starts is left out in that fight."),
		function() return db.rescue end)

	local y = -134
	if Rescue.isMage() then
		heading(page, 4, y, L("Manan azalınca (savaşta)", "Your mana low (in a fight)"))
		page.mana = settingCheck(page, 0, y - 16, "manaRescue", L("Mana taşı ve Evocation", "Mana gem and Evocation"),
			L("Çantandaki en iyi mana taşı. Manan bitince (%5) ya da taş kalmayınca Evocation da çıkar. Evocation sürerken hiçbiri onu kesmez. Evocation düğmesi iki tıklama ister: oyun düşük manayı bildirmediği için görünmezken de tıklanabilir, yanlış bir tıklama onu başlatmasın.",
				"The best mana gem in your bags. With your mana gone (5%), or no gem left, Evocation shows too. None of them cuts off Evocation. Its button takes two clicks: the game tells nobody of low mana, so it can be clicked while unseen too, and a stray click must not start it."))
		page.manaAt = mark(y - 17, "manaAt", function() return db.manaRescue end, L("Mana bunun altına inince çıkar", "Shows when your mana is under this"), change)
		page.manaKey = keyButton(page, 420, y - 17, 140, ns.MANA_COMMAND, L("Acil mana tuşu", "The key for your mana"),
			L("İlk basış mana taşını kullanır, sonraki Evocation atar (aşağıdaki seçime göre). Yalnız savaşta çalışır.", "The first press uses the mana gem, the next one casts Evocation (as chosen below). It works in a fight only."), L(KEY_HELP[1], KEY_HELP[2]))
		page.evoKey = cycle(page, 24, y - 43, 386, { "after", "never", "turn" }, function() return db.evoKey end, function(v) db.evoKey = v end,
			function(v)
				return L("Tuşta Evocation: ", "Evocation on the key: ") .. (v == "never" and L("yok, yalnız düğmesinden", "never, only its button")
					or v == "turn" and L("her ikinci basışta", "with every second press") or L("mana taşı kullanılınca", "once the gem was used"))
			end, L("Evocation acil mana tuşunda ne zaman gelsin", "When the mana key casts Evocation"),
			L("Mana taşı kullanılınca: manan doluyken oyun taşı kullandırmaz, Evocation da boşa gitmez. Çantanda taş yoksa Evocation ikinci basışta gelir. Oyun manan azken göstereceği bir uyarı koymadığı için tuş senin sınırına bakamaz.",
				"Once the gem was used: with full mana the game refuses the gem, so Evocation is not wasted either. With no gem in your bags it takes a second press. The game has no warning of its own for low mana, so the key cannot go by your mark."), change)
		y = y - 84
	end
	page.heals = {}
	if Rescue.isHealer() then
		heading(page, 4, y, L("Başkalarına heal (savaşta)", "Healing others (in a fight)"))
		page.heal = settingCheck(page, 0, y - 16, "heal", L("Hedefe ya da focus'a heal", "Heal the target or the focus"),
			L("Dost hedefine, o yoksa focus'a, o da yoksa sana. Manan en yüksek rank'a yetmiyorsa altında yettiği rank'ın düğmesi çıkar (R4). Tuşla: Shift orta, Ctrl en düşük rank.",
				"On your friendly target, else the focus, else you. With too little mana for the highest rank, the button of a rank you can pay for shows under it (R4). With the key: Shift for the middle rank, Ctrl for the lowest."))
		page.healAt = mark(y - 17, "healAt", function() return db.heal end, L("Canı bunun altına inince çıkar", "Shows when their health is under this"), change)
		hint(page, 4, y - 44, PAGE_W - 8, L("Düğme olacak heal'ler (en çok 4). Tuşları her zaman çalışır, düğme görünmese de.",
			"The heals that are buttons (4 at most). Their keys always work, also while the button does not show."))
		local known = {}
		local most = #ns.HEALS[Core.playerClass()]
		for i = 1, most do
			local top = y - 62 - (i - 1) * 25
			local function heal() return known[i] end
			local cb = check(page, 14, top, "", function() return heal() and Rescue.picked(heal().key) end, function(on) Rescue.pick(heal().key, on) end, nil, function() return db.heal end)
			local set = cb.refresh
			local place = text(page, GameFontHighlightSmall, GREY, "RIGHT", 120)
			place:SetPoint("TOPLEFT", page, "TOPLEFT", 290, top - 6)
			function cb.refresh()
				known = Rescue.heals()
				cb:SetShown(heal() ~= nil)
				set()
				cb.label:SetText(heal() and T(heal().name .. (i == 1 and L(" (en hızlı)", " (the fastest)") or "")) or "")
				local n = 0
				for k = 1, i do if known[k] and Rescue.picked(known[k].key) then n = n + 1 end end
				cb.slot = heal() and Rescue.picked(heal().key) and n <= Rescue.MAX_HEALS and n or nil
				place:SetText(cb.slot and T(L(cb.slot .. ". düğme", "Button " .. cb.slot)) or "")
			end
			page.heals[i] = cb
		end
		page.healKeys = {}
		local first = y - 62
		for i = 1, Rescue.MAX_HEALS do
			local key = keyButton(page, 420, first, 140, ns.healCommand(i), L(i .. ". heal düğmesinin tuşu", "The key for heal button " .. i),
				L("Shift ile basınca orta, Ctrl ile en düşük rank (o tuş birleşimi başka bir şeye atanmamışsa). Tuşun kendisi Shift'liyse en yüksek rank atılır.", "With Shift the middle rank, with Ctrl the lowest (unless that combination is bound to something else). A key that has Shift in it itself casts the highest."),
				L(KEY_HELP[1], KEY_HELP[2]))
			local set = key.refresh
			function key.refresh() -- in the line of the heal that is button i: beside another one it would read as that one's key
				set()
				local at
				for line, cb in ipairs(page.heals) do if cb.slot == i then at = line end end
				if at then
					key:ClearAllPoints()
					key:SetPoint("TOPLEFT", page, "TOPLEFT", 420, first - (at - 1) * 25)
				end
				key:SetShown(at ~= nil) -- (hidden only when it has no line: hiding it ends its wait for a key)
			end
			page.healKeys[i] = key
		end
		y = y - 62 - most * 25 - 4
	end
	page.faint = settingCheck(page, 0, y, "rescueFaint", L("Savaş boyunca dursunlar", "There all through the fight"),
		L("Açıkken sıradaki düğme savaş boyunca görünür, canın ne olursa olsun tıklanır ve canın sınırın altına inince çevresi parlar. Sırası gelmeyenlerin yeri boştur, oraya sol tıklama bir şey yapmaz. Kapalıyken düğmeler gerekene kadar hiç görünmez. Oyun savaşta düğme ekletmediği için savaşta yerlerinde yine dururlar. O zaman üstteki \"yalnız canın azken\" kutusu açıksa can düğmelerinin yerine tıklaman canın az değilken oyun dünyasına gider, heal düğmelerininki de dost hedefin ya da focus'un yokken. Dost hedefin varken heal düğmelerinin, her zaman da mana düğmelerinin yeri tıklamayı alır (Evocation iki tıklama ister). Yerleri sık tıkladığın bir yerdeyse Düzen Modu'nda başka yere koy.",
			"On: the one whose turn it is shows all through the fight, takes your click at any health, and glows once your health is under its mark. The places of those that wait are empty, and a left click there does nothing. Off: the buttons are not seen until they are needed. The game lets no button come in a fight, so in one they are in their place all the same. Then, with the box \"only while it is low\" above on, a click where the health buttons are goes to the game world while your health is not low, and one where the heals are while you have no friendly target or focus either. With one the heals' place takes the click, the mana buttons' always does (Evocation wants two). If you often click where they are, put them elsewhere in Edit Mode."))
	page.cure = settingCheck(page, 320, y, "cure", L("Zehir ve kanama düğmesi", "Poison and bleeding button"),
		L("Üzerinde zehir, kanama, hastalık ya da lanet varken onu kaldıran şeyin düğmesi çıkar ve parlar: sınıfının büyüsü (Purify, Cure Poison, Remove Curse gibi), yoksa First Aid'in Anti-Venom'u, turnikesi, lapası, ırkının özelliği ya da bir potion. Tıkla: kullanılır. Sana olmayan ya da işe yaramayan eşya atlanır. Turnike ve lapa savaşta kullanılamadığı için onların düğmesi savaştan sonra çıkar. Savaşta düğme görünmezken de yerinde durur: oraya tıklama onu kullanabilir. Yeri ve boyutu: Alt basılıyken sürükle ya da oyunun Düzen Modu.",
			"While you have a poison, a bleeding, a disease or a curse on you, the button of what takes it off shows and glows: a spell of your class (Purify, Cure Poison, Remove Curse and so on), else First Aid's Anti-Venom, tourniquet or poultice, your race's ability or a potion. A click uses it. An item you cannot use, or that does not help, is passed over. The tourniquets and poultices cannot be used in a fight: their button comes after it. In a fight the button is in its place while unseen too: a click there may use it. Its place and size: drag it with Alt held, or the game's Edit Mode."))
	hint(page, 4, y - 30, PAGE_W - 8, L("Yerleri: eksik buff düğmelerinin üstü. Oyunun Düzen Modu'nda ayrı kutuları var: yerini, boyutunu, sıra ya da sütun olmasını seç.",
		"Their place: over the buttons of your missing buffs. In the game's Edit Mode they have a box of their own: its place, size, a row or a column."))
end

-- ---------------------------------------------------------------------------------------------
-- The window

local TITLES = { { "Buff'lar", "Buffs" }, { "Eşyalar", "Items" }, { "Kimde ne var", "Who has what" }, { "Görünüm", "Look" },
	{ "Genel", "General" }, { "Acil", "Rescue" } }
local BUILD = { buildBuffs, buildItems, buildWho, buildLook, buildGeneral, buildRescue }

local function build()
	db = ns.db
	win = CreateFrame("Frame", "BuffUpForeverWindow", UIParent)
	Window.frame = win
	win:SetSize(W, H)
	win:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:SetClampedToScreen(true)
	win:Hide()

	-- the game's portrait frame (else a plain dark panel with the title on top)
	local title = "Buff Up Forever v" .. ns.VERSION
	local ok, content = pcall(CreateFrame, "Frame", nil, win, "PortraitFrameTemplateNoCloseButton")
	local portrait = ok and content and true or false
	if portrait then
		content:SetAllPoints(win)
		if content.SetTitle then content:SetTitle(title) end
		if content.SetPortraitToAsset then pcall(content.SetPortraitToAsset, content, LOGO) end
	else
		content = CreateFrame("Frame", nil, win)
		content:SetAllPoints(win)
		local bg = content:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(content)
		bg:SetColorTexture(0.08, 0.07, 0.06, 0.97)
		local name = text(content, GameFontNormalLarge, GOLD, "CENTER")
		name:SetPoint("TOP", content, "TOP", 0, -10)
		name:SetText(title)
	end
	-- dragged by its title bar
	local drag = CreateFrame("Frame", nil, win)
	drag:SetPoint("TOPLEFT", win, "TOPLEFT", 60, 0)
	drag:SetPoint("TOPRIGHT", win, "TOPRIGHT", -30, 0)
	drag:SetHeight(28)
	drag:SetFrameLevel(content:GetFrameLevel() + 5)
	drag:EnableMouse(true)
	drag:RegisterForDrag("LeftButton")
	drag:SetScript("OnDragStart", function() win:StartMoving() end)
	drag:SetScript("OnDragStop", function() win:StopMovingOrSizing() end)
	-- the close button, over the frame's border pieces (the portrait frame draws its title bar on high levels)
	local top = CreateFrame("Frame", nil, win)
	top:SetAllPoints(win)
	local close = CreateFrame("Button", nil, top, "UIPanelCloseButton")
	close:ClearAllPoints()
	if portrait then
		close:SetSize(19, 19)
		close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -1)
	else
		close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -5, -5)
	end
	close:SetScript("OnClick", function() win:Hide() end)
	local function highest(f, best)
		best = math.max(best or 0, f:GetFrameLevel())
		if f.GetChildren then
			for _, child in ipairs({ f:GetChildren() }) do best = highest(child, best) end
		end
		return best
	end

	local okInset, inset = pcall(CreateFrame, "Frame", nil, content, "InsetFrameTemplate")
	if not (okInset and inset) then
		inset = CreateFrame("Frame", nil, content)
		local bg = inset:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(inset)
		bg:SetColorTexture(0, 0, 0, 0.5)
	end
	inset:SetPoint("TOPLEFT", content, "TOPLEFT", 12, -86)
	inset:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -12, 14)

	local pages = {}
	win.pages = pages
	for i, def in ipairs(TITLES) do
		local page = CreateFrame("Frame", nil, inset)
		page:SetPoint("TOPLEFT", inset, "TOPLEFT", 10, -10)
		page:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -10, 10)
		page.title = L(def[1], def[2])
		BUILD[i](page)
		page:Hide()
		page:SetScript("OnShow", function()
			db.tab = i
			Window.refresh()
		end)
		pages[i] = page
	end

	-- the tabs: the game's, else plain buttons over the inset
	local tabsOk = TabSystemMixin and TabSystemOwnerMixin and Mixin and pcall(function()
		local tabs = CreateFrame("Frame", nil, inset, "TabSystemTemplate")
		tabs.tabTemplate = "TabSystemTopButtonTemplate"
		TabSystemMixin.OnLoad(tabs)
		tabs:SetPoint("BOTTOMLEFT", inset, "TOPLEFT", 18, 0)
		inset.TabSystem = tabs
		Mixin(inset, TabSystemOwnerMixin)
		TabSystemOwnerMixin.OnLoad(inset)
		inset:SetTabSystem(tabs)
		local ids = {}
		for i, page in ipairs(pages) do ids[i] = inset:AddNamedTab(T(page.title), page) end
		inset:SetTab(ids[1])
		win.select = function(i) inset:SetTab(ids[i]) end
	end)
	if not tabsOk then
		if inset.TabSystem then inset.TabSystem:Hide() end
		local tabs = {}
		win.select = function(i)
			for j, page in ipairs(pages) do
				page:SetShown(j == i)
				tabs[j]:SetAlpha(j == i and 1 or 0.65)
			end
		end
		for i, page in ipairs(pages) do
			local b = button(top, 0, 0, 94, page.title, function() win.select(i) end)
			b:ClearAllPoints()
			b:SetPoint("BOTTOMLEFT", inset, "TOPLEFT", 8 + (i - 1) * 96, 3)
			tabs[i] = b
		end
	end

	win:SetScript("OnShow", function()
		local level = highest(content) + 5
		top:SetFrameLevel(level)
		close:SetFrameLevel(level + 2)
		Window.refresh()
	end)
	tinsert(UISpecialFrames, "BuffUpForeverWindow")
	-- PWui Forever themes it at once, so that it does not come up bright the first time: by itself it would take the border
	-- and the background, not the inset's edge and the tabs in it. Our own lines are painted again as the theme changes.
	if PWui and PWui.Window then
		PWui.Window(win)
		PWui.Window(content)
	end
	if PWui and PWui.OnChange then PWui.OnChange(Window.refresh) end
end

-- The window's controls as the settings are now
function Window.refresh()
	if not win or not win:IsShown() then return end
	for _, c in ipairs(controls) do c.refresh() end
	for _, page in ipairs(win.pages) do
		if page:IsShown() and page.refresh then page.refresh() end
	end
end

-- A new look was taken: the reason nothing shows may have changed.
function Window.looked()
	if win and win:IsShown() and win.pages[1]:IsShown() then win.pages[1].refresh() end
end

local soonBags = false
function Window.bagsChanged()
	if soonBags or not (win and win:IsShown() and win.pages[2]:IsShown()) then return end
	soonBags = true
	C_Timer.After(0.3, function()
		soonBags = false
		if win:IsShown() and win.pages[2]:IsShown() then win.pages[2].refresh() end
	end)
end

-- Opens it (on that tab, else the last one); again: closes it.
function Window.toggle(tab)
	if not ns.db then return end
	if not win then build() end
	local at = tab or db.tab or 1
	if not BUILD[at] then at = 1 end
	if win:IsShown() and (not tab or win.pages[tab]:IsShown()) then
		win:Hide()
		return
	end
	win:Show()
	win.select(at)
	Window.refresh()
end
