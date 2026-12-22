local ADDON, ns = ...

-- The rescue buttons, in a fight. With your health low: the best Healthstone and healing potion of your bags and your class's
-- own heal (a mage's Ice Block only once none of those is ready). A mage's mana low: the best mana gem; gone: Evocation. A healer's heals for the target, else the focus, else you,
-- with a lower rank when there is too little mana for the highest.
-- Apart from those, on the screen at all times: the trinkets you wear that have a Use: (ns.Trinkets, below).
--
-- In a fight no button may come or go, and WoW Forever hides from addons how much health and mana anyone has. So all of them
-- are there from the start of the fight, unseen, and the game itself makes one visible: it turns the hidden health into how
-- solid the button is (a curve), without telling the addon.
--
-- A macro cannot choose by mana: the game tries no second cast after one that failed, and no macro may press a button with
-- another macro. So each rank is a button of its own, and the one you have the mana for shows.
--
-- They stand over the buttons of your missing buffs, and move with those, until you give them a place of their own in Edit Mode.
--
-- None gets in another's way: each has a place of its own, the items are not on the global cooldown, no macro stops a cast
-- (/stopcasting), and nothing here for mana, nor the one key, breaks off Evocation.
local Rescue, Trinkets = {}, {}
ns.Rescue, ns.Trinkets = Rescue, Trinkets

local Core, Parser, T, L, secret = ns.Core, ns.Parser, ns.T, ns.L, ns.secret
local ask = Core.ask
local db, kit

local NOTHING = "/stopmacro" -- a press that does nothing
local TIERS = 3      -- ranks of a heal that are buttons: the highest, then two for little mana
local MAX_HEALS = 4  -- a healer's buttons
local EMPTY = 0.05   -- a mage's mana is gone: what Evocation waits for
local FAINT, DIM = 0.25, 0.35 -- shown while there is no need (a setting); on cooldown
local OTHERS = "[@target,help,nodead][@focus,help,nodead][@player]"
local FLASH = 35     -- the game's own low health warning: at this share of your health
local AGAIN = 2      -- Evocation's button: so many seconds for the second click, once the pointer has left it

Rescue.MAX_HEALS = MAX_HEALS

local rows = {}    -- health, mana, heal: each a list of the cells in use { host, b, need }
local cells = {}   -- [button's name] = its cell, in use or not
local keys = {}    -- [name] = a button that is never on the screen: a key presses it
local dirty, drawn = true, nil
local watching, guarded -- is the health's row, and the heals' one, bound to the game's low health warning? (watches)
local now          -- what the buttons hold: { health = { needs }, mana = { needs }, heal = { needs }, key =, manaKey = }

local function yes(v) return v == true or v == 1 end
local function locked() return InCombatLockdown() and true or false end

-- ---------------------------------------------------------------------------------------------
-- What there is

-- The level an item wants
local function minLevel(id)
	local _, _, _, _, min = ask((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
	return type(min) == "number" and min or 0
end
local function usable(id)
	local level = ask(UnitLevel, "player")
	return Core.count(id) > 0 and (type(level) ~= "number" or minLevel(id) <= level)
end

-- An item's text. Second: the game has not sent all of it yet (asked ten times at most: in some languages it has no such word).
local tries = {}
local function textOf(id)
	local text = Core.itemInfo(id) and Core.itemText(id)
	if text and text:find(Core.USE_WORD, 1, true) then return text end
	tries[id] = (tries[id] or 0) + 1
	if tries[id] < 10 then return nil, true end
	return text
end

-- How good a healing potion an item is: what it gives, where its text cannot be read (another language) its level; false: none.
-- Second: not known yet.
local potions = {}
for _, e in ipairs(ns.HEALTHSTONES) do potions[e[1]] = false end
local function potion(id)
	if potions[id] ~= nil then return potions[id] end
	if not Core.itemInfo(id) then
		ask(C_Item and C_Item.RequestLoadItemDataByID, id)
		return false, true
	end
	local spell = Core.itemSpell(id)
	if not spell then
		potions[id] = false
		return false
	end
	local text, unknown = textOf(id)
	if unknown then return false, true end
	local named, gives = Core.namesOf("potion", ns.POTION_SPELLS)[spell], Parser.healing(text)
	local kind = ask(function() return (select(7, ((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant)(id))) end)
	potions[id] = (named or (gives and kind == 1)) and (gives or minLevel(id) + 1) or false -- (1: the game's potions, WoW Forever)
	return potions[id]
end

local function best(each, gives)
	local id, much, late
	each(function(i)
		local n, unknown = gives(i)
		late = late or unknown
		if n and usable(i) and (not id or n > much) then id, much = i, n end
	end)
	if late then C_Timer.After(2, Rescue.touch) end
	return id
end
local function bestPotion() return best(Core.eachBagItem, potion) end
-- (by its text first: on WoW Forever a talent's Healthstone may give less than the plain one)
local stoneGives = {}
for _, e in ipairs(ns.HEALTHSTONES) do stoneGives[e[1]] = e[2] end
local function bestStone()
	return best(Core.eachBagItem, function(id)
		if not stoneGives[id] then return false end
		local text, unknown = textOf(id)
		return Parser.healing(text) or stoneGives[id], unknown
	end)
end
local function bestGem()
	for i = #ns.MANA_GEMS, 1, -1 do if usable(ns.MANA_GEMS[i]) then return ns.MANA_GEMS[i] end end
end

-- Is an item on cooldown? Where the game hides it, your own use of one tells. (A Healthstone and a mana gem share theirs, all
-- potions another; a trinket, worn in that slot, has its own.)
local used = {} -- potion, stone, 13, 14 = when its cooldown ends
local function cooling(id, potion, worn)
	local start, dur = Core.itemCooldown(id, worn)
	if type(start) == "number" and type(dur) == "number" then return start > 0 and dur > 2 and start + dur > GetTime() + 0.5 end
	return (used[worn or potion and "potion" or "stone"] or 0) > GetTime()
end

-- The trinkets you wear that have a Use:, each what a button does. By their slot: nobody can change them in a fight.
local asked = {} -- [item ID] = how often the game was asked for it
local function trinketIn(slot)
	local id = ask(GetInventoryItemID, "player", slot)
	if id and not Core.itemInfo(id) then -- (not known yet: asked again)
		asked[id] = (asked[id] or 0) + 1
		ask(C_Item and C_Item.RequestLoadItemDataByID, id)
		if asked[id] <= 10 then
			C_Timer.After(2, function()
				Rescue.touch()
				ns.Buttons.queue()
				ns.Window.refresh()
			end)
		end
	elseif id and Core.itemSpell(id) then
		return { key = "trinket", item = id, worn = slot, macro = "/use " .. slot }
	end
end
local function trinkets()
	local out = {}
	for _, slot in ipairs(ns.TRINKET_SLOTS) do out[#out + 1] = trinketIn(slot) end
	return out
end

-- Is one of these items in your bags and off cooldown?
local function ready(needs)
	for _, need in ipairs(needs) do
		if Core.count(need.item) > 0 and not cooling(need.item, need.key == "potion") then return true end
	end
	return false
end

-- The heals a healer knows: { key, ranks, name }
function Rescue.heals()
	local out = {}
	for _, h in ipairs(ns.HEALS[Core.playerClass()] or {}) do
		if Core.knowsSpell(h.ranks[1]) and Core.topIndex(h.ranks) then
			out[#out + 1] = { key = h.key, ranks = h.ranks, name = Core.spellName(h.ranks[1]) }
		end
	end
	return out
end
function Rescue.isHealer() return ns.HEALS[Core.playerClass()] ~= nil end
function Rescue.isMage() return Core.playerClass() == "MAGE" end

-- Is a heal one of the buttons? Until you choose, the fastest you know is. (The window asks too, before the buttons are made:
-- after a /reload in a fight.)
function Rescue.picked(key)
	if next(ns.db.heals) == nil then
		local first = Rescue.heals()[1]
		return first ~= nil and first.key == key
	end
	return ns.db.heals[key] == true
end
function Rescue.pick(key, on)
	if next(ns.db.heals) == nil then
		for _, h in ipairs(Rescue.heals()) do ns.db.heals[h.key] = Rescue.picked(h.key) end
	end
	ns.db.heals[key] = on and true or false
end

-- ---------------------------------------------------------------------------------------------
-- The macros (out of a fight only)

-- shift, ctrl: with that key held down
local function set(b, macro, shift, ctrl)
	for prefix, text in pairs({ ["*"] = macro or false, ["shift-"] = shift or false, ["ctrl-"] = ctrl or false }) do
		if b[prefix] ~= text then
			b[prefix] = text
			b:SetAttribute(prefix .. "type1", text and "macro" or nil)
			b:SetAttribute(prefix .. "macrotext1", text or nil)
		end
	end
end

-- (what the game may say of this cast is not about the last buff)
local function passed() Core.tried(nil) end

-- Is the key for a command pressed together with this one anyway (SHIFT, CTRL, ALT)? Then that cannot mean something else.
local function holds(command, modifier)
	for _, key in ipairs({ select(2, pcall(GetBindingKey, command)) }) do
		if type(key) == "string" and key:find(modifier .. "-", 1, true) then return true end
	end
	return false
end

-- A key's button: its presses go in turn
local function keyButton(name)
	if not keys[name] then
		local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
		b:SetAttribute("useOnKeyDown", false)
		b:RegisterForClicks("AnyUp")
		b:SetScript("PreClick", passed)
		b:Hide()
		kit.inTurn(b)
		keys[name] = b
	end
	return keys[name]
end
local function plan()
	local out = { health = {}, mana = {}, heal = {}, healthKey = {}, manaKey = {} }
	local function add(row, need)
		out[row][#out[row] + 1] = need
		return need
	end
	-- A heal's ranks, each a button: all of them know the others (group)
	local function ranks(row, h, on, more)
		local group = { tiers = Parser.tiers(Core.topIndex(h.ranks), h.mana and TIERS or 1), ids = {} }
		for i, n in ipairs(group.tiers) do
			local need = add(row, { key = h.key or "self", spell = h.ranks[n], rank = i, group = group, at = more.at, col = more.col,
				macro = "/cast " .. on .. " " .. Core.rankName(h.ranks, n) })
			group.ids[i], group[i] = h.ranks[n], need
		end
		return group
	end
	if db.rescue then
		local items, casts, drinks = {}, {}, {}
		for _, e in ipairs({ { "stone", bestStone() }, { "potion", bestPotion() } }) do
			if e[2] then
				local need = add("health", { key = e[1], item = e[2], at = "health", macro = "/use item:" .. e[2] })
				if items[1] and cooling(items[1].item, items[1].key == "potion") then table.insert(items, 1, need) else items[#items + 1] = need end -- (what is ready first)
			end
		end
		for i, need in ipairs(items) do items[i], drinks[i] = need.macro, need end
		-- your trinkets, if you chose so; not one that is still on cooldown (a press for nothing)
		for _, need in ipairs(db.trinketKey and trinkets() or {}) do
			if not cooling(need.item, false, need.worn) then items[#items + 1] = need.macro end
		end
		local bear
		for _, h in ipairs(ns.SELF_HEALS[Core.playerClass()] or {}) do
			local top = Core.knowsSpell(h.ranks[1]) and Core.topIndex(h.ranks)
			local name = top and Core.spellName(h.ranks[1])
			if name and h.form then
				bear = { spell = h.ranks[top], form = h.form, cast = "[form:" .. h.form .. "] " .. name .. "; " }
			elseif name and h.also then
				local need = add("health", { key = "also", spell = h.ranks[top], at = "health", after = h.last and drinks, apart = h.alone, macro = "/cast [@player] " .. name })
				if h.last then -- (a press of its own, after the items')
					table.insert(items, ready(drinks) and #items + 1 or 1, need.macro)
				elseif not h.alone then
					casts[#casts + 1] = need.macro
				end
			elseif name then
				local on = h.at == "harm" and "[harm,nodead]" or bear and "[noform:" .. bear.form .. ",@player]" or "[@player]"
				local group = ranks("health", h, on, { at = "health" })
				if bear then
					group.bear = bear
					group[1].macro = "/cast " .. bear.cast .. "[@player] " .. Core.rankName(h.ranks, group.tiers[1])
				end
				casts[#casts + 1] = group[1].macro
				break
			end
		end
		out.healthKey = Parser.presses(items, casts)
	end
	if db.manaRescue and Rescue.isMage() then
		local gem = bestGem()
		local evocation = Core.knowsSpell(ns.EVOCATION) and Core.spellName(ns.EVOCATION)
		local free = evocation and "[nochanneling:" .. evocation .. "] " or ""
		local uses = gem and add("mana", { key = "gem", item = gem, at = "mana", macro = "/use " .. free .. "item:" .. gem }).macro
		local casts = evocation and add("mana", { key = "evocation", spell = ns.EVOCATION, at = "empty", gem = gem, macro = "/cast " .. free .. evocation }).macro
		-- The key. Nothing on the screen of the game tells low mana, so nothing can hold it back as the health's (watches). But
		-- the game refuses a gem with your mana full, and its cast sequence goes on only after one that went off: so Evocation
		-- (8 minutes) is not thrown away by a press too many. With no gem to go first it takes a second press.
		if not casts or db.evoKey == "never" then
			out.manaKey[1] = uses
		elseif db.evoKey == "turn" then
			out.manaKey = uses and (cooling(gem) and { casts, uses } or { uses, casts }) or { casts }
		elseif uses and not cooling(gem) then
			out.sequence = gem
			out.manaKey[1] = "/castsequence " .. free .. "reset=combat item:" .. gem .. ", " .. evocation
		else
			out.manaKey = { uses or NOTHING, casts }
		end
	end
	if db.heal then
		local n = 0
		for _, h in ipairs(Rescue.heals()) do
			if Rescue.picked(h.key) and n < MAX_HEALS then
				n = n + 1
				local group = ranks("heal", { key = h.key, ranks = h.ranks, mana = true }, OTHERS, { at = "heal", col = n })
				-- its key with Shift or Ctrl: the lower ranks
				group[1].shift, group[1].ctrl = group[2] and group[2].macro, group[3] and group[3].macro
			end
		end
		out.heals = n
	end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- How solid a button is: 1 under its mark, else 0 (or faint)

-- A step: 1 under the mark, `rest` from there on. The game reads it with a health it does not tell.
local curves = {}
local function curveOf(mark, rest)
	local key = mark .. "|" .. rest
	if curves[key] == nil then
		local ok, c = pcall(function()
			local c = C_CurveUtil.CreateCurve()
			c:SetType(Enum.LuaCurveType.Step)
			c:AddPoint(0, 1)
			c:AddPoint(mark, rest)
			return c
		end)
		curves[key] = ok and c or false
		if not ok then Core.log("no curve: " .. tostring(c)) end
	end
	return curves[key] or nil
end

-- what: "health" or "mana" of a unit; mark: its share of all of it. The answer may be a hidden value: only for SetAlpha.
function Rescue.solid(unit, what, mark, rest)
	local have, most
	if what == "mana" then have, most = ask(UnitPower, unit, 0), ask(UnitPowerMax, unit, 0) else have, most = ask(UnitHealth, unit), ask(UnitHealthMax, unit) end
	if type(have) == "number" and type(most) == "number" then
		return most > 0 and have < most * mark and 1 or rest
	end
	local curve, ok, a = curveOf(mark, rest), nil, nil
	if curve and what == "mana" and UnitPowerPercent then
		ok, a = pcall(UnitPowerPercent, unit, 0, false, curve)
	elseif curve and what == "health" and UnitHealthPercent then
		ok, a = pcall(UnitHealthPercent, unit, true, curve)
	end
	if ok and (secret(a) or type(a) == "number") then return a end
	return 1 -- (not to be known: it stays in sight)
end

-- Whom the heals go to, as their macro chooses
local function healed()
	for _, u in ipairs({ "target", "focus" }) do
		if yes(ask(UnitExists, u)) and yes(ask(UnitCanAssist, "player", u)) and not yes(ask(UnitIsDeadOrGhost, u)) then return u end
	end
	return "player"
end

local function markOf(need, unit)
	-- (yours: not before it takes clicks, gate. The marks can be changed in a fight, what takes clicks cannot.)
	if need.at == "health" or need.at == "heal" then
		local heal = need.at == "heal"
		local mark = tonumber(heal and db.healAt or not heal and db.rescueAt) or (heal and 50 or 20)
		local held = watching
		if heal then held = guarded and unit == "player" end
		return "health", (held and math.min(mark, FLASH) or mark) / 100
	end
	-- Evocation waits until the mana is gone, but not when there is no gem to use before it
	if need.at == "empty" and need.gem and Core.count(need.gem) > 0 and not cooling(need.gem) then return "mana", EMPTY end
	return "mana", (tonumber(db.manaAt) or 10) / 100
end

local function fade()
	if not now then return end
	local dead, rest = yes(ask(UnitIsDeadOrGhost, "player")), db.rescueFaint and FAINT or 0
	local unit = now.heal[1] and healed()
	for _, row in pairs(rows) do
		for _, c in ipairs(row) do
			local a = 1
			if not kit.editing() then
				local what, mark = markOf(c.need, unit)
				if dead then a = 0 elseif c.need.after and ready(c.need.after) then a = rest else a = Rescue.solid(c.need.at == "heal" and unit or "player", what, mark, rest) end
			end
			if not pcall(c.host.SetAlpha, c.host, a) then c.host:SetAlpha(1) end
		end
	end
end

-- Which of a heal's ranks shows: the highest you have the mana for (second: for none of them, the first stays, paler)
local function rankNow(group)
	if group.bear and ask(GetShapeshiftForm) == group.bear.form then return 1, Core.noPower({ spell = group.bear.spell }) end
	for i, id in ipairs(group.ids) do if not Core.noPower({ spell = id }) then return i, false end end
	return 1, true
end

-- What is on each one: its icon, how many, the rank, the cooldown; paler when a press would do nothing
local function detail()
	if not now then return end
	local unit = now.heal[1] and healed()
	local name = unit and ask(UnitName, unit)
	for _, row in pairs(rows) do
		for _, c in ipairs(row) do
			local need, b = c.need, c.b
			local a, weak, number = 1, false, ""
			local spell = need.spell
			if need.item then
				local n = Core.count(need.item)
				number = n > 1 and tostring(n) or ""
				if n == 0 then a = 0 elseif cooling(need.item, need.key == "potion") then a = DIM end
			elseif need.group then
				local at, none = rankNow(need.group)
				if at ~= need.rank then a = 0 end
				weak = none
				if need.rank > 1 then number = "R" .. need.group.tiers[need.rank] end
				if need.rank == 1 and need.group.bear and ask(GetShapeshiftForm) == need.group.bear.form then spell = need.group.bear.spell end
			else
				weak = Core.noPower(need)
			end
			if need.at == "heal" then
				if unit ~= "player" and Core.spellReaches(need.spell, unit) == false then weak = true end
				b.label:SetText(name and T(name) or "")
			end
			local face = need.item or spell
			if need.shown ~= face then
				need.shown = face
				b.icon:SetTexture(need.item and select(4, Core.itemInfo(need.item)) or Core.spellIcon(spell) or kit.question)
			end
			b.icon:SetDesaturated(weak or a == DIM)
			b:SetAlpha(kit.editing() and 1 or a == 1 and weak and kit.weak or a)
			b.count:SetText(number)
			kit.cooldown(b)
		end
	end
end

local function update()
	local ok, err = pcall(function()
		fade()
		detail()
	end)
	if not ok then Core.report("Rescue", err) end
end

-- ---------------------------------------------------------------------------------------------
-- Layout (out of a fight)

local function cellOf(name, bar)
	local c = cells[name]
	if not c then
		c = { host = CreateFrame("Frame", nil, bar) }
		c.host:SetSize(kit.size, kit.size)
		c.host:EnableMouse(false)
		c.b = kit.button(name, c.host)
		c.b:SetPoint("CENTER", c.host, "CENTER", 0, 0)
		-- unseen, it must not be in the way of the mouse: the right button (the camera) goes through (and the pointer itself: put)
		if c.b.SetPassThroughButtons then pcall(c.b.SetPassThroughButtons, c.b, "RightButton", "MiddleButton", "Button4", "Button5") end
		if c.b.SetPropagateMouseMotion then pcall(c.b.SetPropagateMouseMotion, c.b, true) end -- (what is under it still knows the pointer)
		c.b:SetScript("PreClick", passed)
		cells[name] = c
	end
	return c
end

local function keyOf(command)
	local ok, key = pcall(GetBindingKey, command)
	return ok and Parser.shortKey(key) or ""
end

-- Where each one stands: side by side in a row, or under one another; the lower ranks of a heal behind its first (in a row over
-- your buffs' buttons: away from those)
function Rescue.arrange()
	if not now then return end
	local bar, step, under = Rescue.bar, kit.size + kit.gap, now.heal[1] and kit.under or 0 -- (under: the name a heal goes to)
	local down = ns.Buttons.layoutOf("rescue") == "column"
	for _, row in pairs(rows) do
		for _, c in ipairs(row) do
			local x, y = kit.edge + (c.col - 1) * step, kit.edge + (c.line - 1) * (step + under)
			if down then x, y = kit.edge + (c.line - 1) * step, kit.edge + (c.col - 1) * (step + under) end
			c.host:ClearAllPoints()
			if bar.up and not down then c.host:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, y + under) else c.host:SetPoint("TOPLEFT", bar, "TOPLEFT", x, -y) end
		end
	end
	return step, under, down
end

-- Your health's, your mana's, the heals
local watched, twice, gate -- (below)
local NAMES = { health = "BuffUpForeverRescueButton", mana = "BuffUpForeverManaButton", heal = "BuffUpForeverHeal" }
local function put()
	local bar, cols, lines, taken = Rescue.bar, 0, 1, {}
	for _, row in ipairs({ "health", "mana", "heal" }) do
		rows[row] = {}
		local first -- the first button of what the row's key uses: it has the key's name (apart: the key leaves it out)
		for i, need in ipairs(now[row]) do
			if not first and not need.apart then first = i end
			local rank = need.rank or 1
			if rank == 1 then cols = cols + 1 end
			lines = math.max(lines, rank)
			local c = cellOf(need.col and NAMES.heal .. need.col .. (rank > 1 and "R" .. rank or "") or NAMES[row] .. i, bar)
			taken[c], rows[row][i] = true, c
			c.need, c.b.need, c.col, c.line = need, need, cols, rank
			local command = need.col and rank == 1 and ns.healCommand(need.col) or row ~= "heal" and i == first and (row == "mana" and ns.MANA_COMMAND or ns.RESCUE_COMMAND)
			set(c.b, need.macro, need.shift and not holds(command, "SHIFT") and need.shift, need.ctrl and not holds(command, "CTRL") and need.ctrl)
			if row == "health" then watched(c.b) end
			if row == "mana" then twice(c.b, need.key == "evocation") end
			c.b:EnableMouse(kit.fighting() or not kit.editing()) -- (in Edit Mode a click on one would use it)
			if c.b.SetMouseMotionEnabled then c.b:SetMouseMotionEnabled(false) end -- (after that one, which turns both on)
			kit.shape(c.b, "row")
			kit.dress(c.b, kit.size, ns.Buttons.skinNow())
			c.b.label:SetText("")
			c.b.key:SetText(command and keyOf(command) or "")
			c.b:Show()
		end
	end
	for _, c in pairs(cells) do
		if c.need and not taken[c] then
			c.need, c.b.need = nil, nil
			set(c.b, nil)
			c.b:Hide()
		end
	end
	gate()
	local any = cols > 0
	local step, under, down = Rescue.arrange()
	cols = math.max(cols, 1)
	bar:SetSize(kit.edge * 2 + (down and lines or cols) * step - kit.gap, kit.edge * 2 + (down and cols or lines) * (step + under) - kit.gap)
	kit.place()
	-- in Edit Mode with nothing for it in the bags: a potion, to see where they come
	local edit = kit.editing() and (db.rescue or (db.manaRescue and Rescue.isMage()) or (db.heal and Rescue.isHealer()))
	if edit and not any and not bar.ghost then
		bar.ghost = ns.Buttons.sample(bar, kit.size, ns.Buttons.skinNow(), ask(C_Item and C_Item.GetItemIconByID or GetItemIcon, 929) or kit.question)
		bar.ghost:SetPoint("TOPLEFT", bar, "TOPLEFT", kit.edge, -kit.edge)
	end
	if bar.ghost then bar.ghost:SetShown(edit and not any and true or false) end
	if edit or (any and kit.fighting()) then return bar:Show() end
	kit.stopMove(bar)
	bar:Hide()
end

-- Something changed that the buttons depend on: your spells, your bags, a setting
function Rescue.touch() dirty = true end

-- The key and the buttons for your health do nothing while that is fine (db.rescueLow). No macro may ask for your health, nor may the game's
-- restricted code, and an addon may change nothing in a fight. But that code may ask whether a protected frame is on the
-- screen: one of ours, in the game's own low health warning (the red edges of the screen, at FLASH % of your health), is for
-- as long as that shows. They work always where that warning is turned off or hidden by another addon, where the button itself
-- is to show sooner than it, and from the next fight on after the game was kept from showing it (lost). In that fight nothing
-- can be changed any more: with Alt held they work at any time, so that none is dead when you need it.
--
-- The same frame keeps the buttons nobody sees out of the mouse's way (gate): that code may turn a button's mouse on and off in
-- a fight too. The health's take clicks while the warning shows, the heals' also while your target or focus is someone to heal
-- (how that one is the game tells nobody), all of them with Alt held.
local GATE = [[
	local state = self:GetAttribute("state-mouse")
	for i = 1, self:GetAttribute("count") or 0 do
		local b = self:GetFrameRef("b" .. i)
		b:EnableMouse(low or state == "alt" or (state == "heal" and b:GetAttribute("heals")))
	end
]]
local WHEN = "[mod:alt] alt; [@target,help,nodead][@focus,help,nodead] heal; none"
local probe, lost
local function watches()
	local f = _G.LowHealthFrame
	local there = db.rescueLow and not lost and type(f) == "table" and yes(ask(f.IsEventRegistered, f, "UNIT_HEALTH"))
		and ask(f.GetParent, f) == nil -- (it has none: another addon's, to hide it)
	local health = there and db.rescue and (tonumber(db.rescueAt) or 20) <= FLASH
	local heals = there and db.heal and Rescue.isHealer()
	local on = health or heals
	if on and not probe then
		local ok, p = pcall(function()
			local p = CreateFrame("Frame", nil, f, "SecureHandlerStateTemplate,SecureHandlerShowHideTemplate")
			p:SetSize(1, 1)
			p:EnableMouse(false)
			p:SetAttribute("_onshow", "local low = true " .. GATE)
			p:SetAttribute("_onhide", "local low = false " .. GATE)
			p:SetAttribute("_onstate-mouse", "local low = self:IsVisible() " .. GATE)
			return p
		end)
		if ok then probe = p else lost = true Core.log("no watch on your health: " .. tostring(p)) end
	end
	if probe then -- (a frame that holds a protected one, or that one hangs on, is protected too: let go of it when not needed)
		local to = on and f or UIParent
		probe:ClearAllPoints()
		probe:SetParent(to)
		probe:SetPoint("CENTER", to, "CENTER", 0, 0)
	end
	return health and probe ~= nil, heals and probe ~= nil
end
function gate() -- (out of a fight; those not in it take every click)
	if not probe then return end
	local ok, err = pcall(function()
		local n = 0
		for row, on in pairs({ health = watching, heal = guarded }) do
			for _, c in ipairs(on and kit.fighting() and rows[row] or {}) do
				n = n + 1
				SecureHandlerSetFrameRef(probe, "b" .. n, c.b)
				c.b:SetAttribute("heals", row == "heal" and 1 or nil)
			end
		end
		probe:SetAttribute("count", n)
		if n == 0 then return UnregisterStateDriver(probe, "mouse") end
		RegisterStateDriver(probe, "mouse", WHEN)
		SecureHandlerExecute(probe, "local low = self:IsVisible() " .. GATE)
	end)
	if not ok then Core.report("Rescue", err) end
end
function Rescue.lose()
	if (watching or guarded) and not lost and locked() then
		kit.say(L("Oyunun düşük can uyarısı çıkamadı: bu savaşta acil can tuşunu ve düğmelerini Alt basılıyken kullan", "The game's low health warning could not show: in this fight hold Alt to use the key and buttons for your health"))
	end
	lost, dirty = true, true
	Core.log("the game could not show its low health warning: from the next fight on the key for your health works always")
end
local function refused(b, _, down) -- (a button's click has two ends: told once)
	if down or not locked() or not watching or ask(probe.IsVisible, probe) ~= false or (b:GetAttribute("alt") and IsAltKeyDown()) then return end
	kit.say(L("Canın az değil: bir şey kullanılmadı", "Your health is not low: nothing was used") .. (b:GetAttribute("alt") and L(" (yine de: Alt ile)", " (use it anyway: with Alt)") or ""))
end
function watched(b) -- (out of a fight; b: the key, or one of the buttons)
	if watching and not b.watched then
		b.watched = true
		if b ~= keys.BuffUpForeverRescue then -- (the key has both)
			kit.inTurn(b)
			b:HookScript("PostClick", refused)
		end
		SecureHandlerSetFrameRef(b, "low", probe)
	end
	b:SetAttribute("lowonly", watching and 1 or nil)
	b:SetAttribute("alt", (b ~= keys.BuffUpForeverRescue or not holds(ns.RESCUE_COMMAND, "ALT")) and 1 or nil)
end

-- Evocation's button. Nothing on the screen of the game tells low mana, so it takes clicks all through the fight, seen or not:
-- one alone does nothing (the key's restricted code, TURN), that a click meant for the world does not start its 8 minutes. The
-- first one shows a frame without a picture over it, which the game hides again AGAIN seconds after the pointer has left. Until
-- then each click is a cast: one the game refuses (the global cooldown) is tried again with the next.
local function again(b, _, down)
	if not down and not b.was and b:GetAttribute("twice") and b.armed:IsShown() then kit.say(L("Evocation: bir daha tıkla", "Evocation: click again")) end
end
function twice(b, on)
	if on and not b.armed then
		b.armed = CreateFrame("Frame", nil, b, "SecureHandlerBaseTemplate")
		b.armed:SetAllPoints(b)
		b.armed:EnableMouse(false)
		SecureHandlerSetFrameRef(b, "armed", b.armed)
		kit.inTurn(b)
		b:HookScript("PreClick", function() b.was = b.armed:IsShown() end)
		b:HookScript("PostClick", again)
	end
	if b.armed then b.armed:Hide() end
	b:SetAttribute("twice", on and AGAIN or nil)
end

-- Why a press of the mana key did nothing, where we can tell. begun: it was pressed in this fight, onward: its cast sequence
-- saw the gem go off (one used from your bags or your bars before the first press it does not see).
local begun, onward
local function manaSays()
	if not now.manaKey[1] then
		kit.say(L("Hazır mana taşı yok", "No mana gem to use"))
	elseif now.manaKey[1] == NOTHING and keys.BuffUpForeverMana:GetAttribute("press") == 1 then
		kit.say(L("Mana taşı yok: Evocation için bir daha bas", "No mana gem: press again for Evocation"))
	elseif now.sequence and not onward and cooling(now.sequence) then
		kit.say(L("Mana taşı beklemede: Evocation'ı düğmesinden at", "The mana gem is on cooldown: cast Evocation with its button"))
	end
end

-- Everything again, when something changed. Out of a fight.
function Rescue.layout()
	if not Rescue.bar or locked() then return end
	Trinkets.layout()
	local state = (kit.editing() and "edit" or "") .. (kit.fighting() and "fight" or "")
	if not dirty and drawn == state then return end
	dirty, drawn = false, state
	now = plan()
	-- the two keys do something in a fight only: filled as it starts, empty again once it is over
	local live = kit.fighting()
	kit.setPresses(keyButton("BuffUpForeverRescue"), live and now.healthKey or {})
	watching, guarded = watches()
	watched(keyButton("BuffUpForeverRescue"))
	begun, onward = false, false
	if Rescue.isMage() then kit.setPresses(keyButton("BuffUpForeverMana"), live and now.manaKey or {}) end
	put()
	update()
end

-- ---------------------------------------------------------------------------------------------
-- The trinkets you wear that have a Use:, each on a bar of its own (Trinkets.bars: the upper one's, the lower one's): on the
-- screen at all times, in a fight only, or hidden. One click uses it at any time, and then it glows for as long as what it
-- does lasts.

local MOST, SHORT = 60, 3 -- seconds it glows: never longer; where nothing tells how long it lasts
local ROOM_W, ROOM_H = 164, 84 -- the room one takes with a frame of the game's around it
local lit = {}  -- [slot] = { name = its buff, at = used, till =, seen = its buff was seen }
local picks = { trinket = {}, trinket2 = {} } -- [item ID] = its random frame on that bar, until the next login
local busy      -- does one of them glow or cool down?

-- The frames this client has
function Trinkets.frames()
	local out = {}
	for _, f in ipairs(ns.TRINKET_FRAMES) do if not f.new or Core.isForever() then out[#out + 1] = f end end
	return out
end
function Trinkets.setFrame(key, frame) -- key: its bar's
	db[key .. "Frame"], picks[key] = frame, {}
	ns.Buttons.layout()
end
-- Which one goes around each: [its bar's key] = the file; nil: none. A random one is never the other one's.
local function framesOf()
	local out, taken = {}, {}
	for _, bar in ipairs(Trinkets.bars) do
		for _, f in ipairs(Trinkets.frames()) do
			if f.key == db[bar.barKey .. "Frame"] then out[bar.barKey], taken[f.file] = f.file, true end
		end
	end
	for _, bar in ipairs(Trinkets.bars) do
		local key, id = bar.barKey, bar.worn and bar.worn.item or 0
		if not out[key] and db[key .. "Frame"] ~= "none" then
			local mine, free = picks[key], {}
			for _, f in ipairs(Trinkets.frames()) do
				if not taken[f.file] and (not f.camp or f.camp == ask(UnitFactionGroup, "player")) then free[#free + 1] = f.file end
			end
			if not mine[id] or taken[mine[id]] then mine[id] = free[math.random(#free)] end
			out[key], taken[mine[id]] = mine[id], true
		end
	end
	return out
end
-- What is in the upper (1) or the lower slot (2), for the window: its name, its icon, can it be used?
function Trinkets.worn(i)
	local need = trinketIn(ns.TRINKET_SLOTS[i])
	local id = need and need.item or ask(GetInventoryItemID, "player", ns.TRINKET_SLOTS[i])
	local name, icon
	if id then name, icon = Core.itemInfo(id), select(4, Core.itemInfo(id)) end
	return name, icon or select(2, ask(GetInventorySlotInfo, "TRINKET" .. (i - 1) .. "SLOT")) or "Interface\\Icons\\INV_Misc_QuestionMark", need ~= nil
end

-- Does it glow? Until its text says it is over, or the game, where that lets us see your buffs.
local function glows(need)
	local l, now = lit[need.worn], GetTime()
	if not l then return false end
	if now > l.at + 0.5 and not Core.hidden() then
		local e = Core.find(Core.group()[1], { [l.name] = true }, false, true)
		if e then
			l.seen = true
			l.till = math.min(l.at + MOST, now + (Core.leftOf(e) or MOST))
		elseif l.seen then
			l.till = now
		end
	end
	if now >= l.till then lit[need.worn] = nil end
	return now < l.till
end

function Trinkets.update()
	busy = false
	for _, bar in ipairs(Trinkets.bars or {}) do
		local b = bar.buttons[1]
		if b and b.need then
			local on, cool = glows(b.need), cooling(b.need.item, false, b.need.worn)
			busy = busy or on or cool
			b.icon:SetDesaturated(cool and not on)
			if b.art then b.art:SetDesaturated(cool and not on) end -- (in color: ready)
			kit.cooldown(b)
			kit.glow(b, on)
		end
	end
end
local function safely(fn)
	local ok, err = pcall(fn)
	if not ok then Core.report("Trinkets", err) end
end

-- You used something (its spell): one of them?
function Trinkets.noted(id)
	for _, bar in ipairs(Trinkets.bars or {}) do
		local need = bar.worn -- (a hidden one too: the key for your health may have used it)
		local name, spell = nil, nil
		if need then name, spell = Core.itemSpell(need.item) end
		if spell and spell == id then
			local now = GetTime()
			used[need.worn] = now + 120
			lit[need.worn] = { name = name, at = now, till = now + math.min(MOST, Parser.useLasts(Core.itemText(need.item)) or SHORT) }
			busy = true
		end
	end
	if busy then safely(Trinkets.update) end
end

-- What a click does, no more: not the whole item, which the game sets beside the ones you wear
local function tip(b)
	if not b.need then return end
	local id = b.need.item
	local name, _, quality = ask((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
	local c = (ITEM_QUALITY_COLORS or {})[quality or 1] or { r = 1, g = 1, b = 1 }
	local use = Core.useText(id)
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	GameTooltip:AddLine(name or "?", c.r, c.g, c.b)
	if use ~= "" then GameTooltip:AddLine(use, 0, 1, 0, true) end
	if not kit.fighting() then GameTooltip:AddLine(ns.T(L("Sağ tık: göster / gizle", "Right click: show / hide")), 0.62, 0.62, 0.62) end
	GameTooltip:Show()
end

-- When a trinket's button shows, in the words of a menu
function Trinkets.whenName(when)
	return ns.T(when == "never" and L("Gizle", "Hide") or when == "combat" and L("Savaşta göster", "Show in a fight") or L("Her zaman göster", "Always show"))
end

-- A right click on one, out of a fight: the game's own menu. It never uses the trinket.
local function menu(b, mouse, down)
	if mouse ~= "RightButton" or down or not b.need or locked() then return end
	local key = b:GetParent().barKey .. "When"
	local function settings()
		local f = ns.Window.frame
		if not (f and f:IsShown() and f.pages[6]:IsShown()) then ns.Window.toggle(6) end
	end
	GameTooltip:Hide()
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return settings() end
	MenuUtil.CreateContextMenu(b, function(_, root)
		root:CreateTitle(ns.T(Core.itemInfo(b.need.item) or "Trinket"))
		for _, when in ipairs(ns.TRINKET_WHEN) do
			root:CreateRadio(Trinkets.whenName(when), function(v) return db[key] == v end, function(v)
				db[key] = v
				if v == "never" then Core.Print(L("Trinket gizlendi (geri: /bu > Acil)", "Trinket hidden (back: /bu > Rescue)")) end
				ns.Buttons.queue()
				ns.Window.refresh()
				return MenuResponse and MenuResponse.CloseAll
			end, when)
		end
		root:CreateDivider()
		root:CreateButton(ns.T(L("Buff Up Forever ayarları", "Buff Up Forever settings")), settings)
	end)
end

local function trinketButton(i, bar)
	local b = kit.button("BuffUpForeverTrinketButton" .. i, bar)
	b:SetPoint("CENTER", bar, "CENTER")
	b:SetScript("PreClick", passed)
	b:HookScript("OnClick", menu)
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	kit.newGlow(b)
	return b
end

-- Out of a fight
local function layTrinkets()
	local edit = kit.editing()
	for i, bar in ipairs(Trinkets.bars) do bar.worn = trinketIn(ns.TRINKET_SLOTS[i]) end
	local files = framesOf()
	for i, bar in ipairs(Trinkets.bars) do
		local when, file = db[bar.barKey .. "When"], files[bar.barKey]
		local need = (edit or kit.showNow(when)) and bar.worn or nil
		local faint = when == "never" and 0.4 or 1 -- (a hidden one, in Edit Mode: there it can be brought back)
		local b = bar.buttons[1]
		if need and not b then
			b = trinketButton(i, bar)
			bar.buttons[1] = b
		end
		bar:SetSize(kit.edge * 2 + (file and ROOM_W or kit.size), kit.edge * 2 + (file and ROOM_H or kit.size))
		if b then
			b.need = need
			set(b, need and need.macro)
			if need then
				b:EnableMouse(kit.fighting() or not edit) -- (in Edit Mode a click on one would use it)
				if b.SetPassThroughButtons then -- (the camera's; the right one opens the menu, out of a fight)
					pcall(b.SetPassThroughButtons, b, "MiddleButton", "Button4", "Button5", kit.fighting() and "RightButton" or "MiddleButton")
				end
				kit.shape(b, "row")
				kit.dress(b, kit.size, ns.Buttons.skinNow())
				kit.ornate(b, file)
				b.icon:SetTexture(select(4, Core.itemInfo(need.item)) or kit.question)
				b:SetAlpha(faint)
			else
				kit.glow(b, false)
			end
			b:SetShown(need ~= nil)
		end
		-- in Edit Mode with none on you: the empty slot, to see where it comes
		if edit and not need and not bar.ghost then
			bar.ghost = ns.Buttons.sample(bar, kit.size, ns.Buttons.skinNow(), select(2, ask(GetInventorySlotInfo, "TRINKET" .. (i - 1) .. "SLOT")) or kit.question)
			bar.ghost:SetPoint("CENTER", bar, "CENTER")
		end
		if bar.ghost then
			kit.ornate(bar.ghost, file)
			bar.ghost:SetAlpha(faint)
			bar.ghost:SetShown(edit and not need)
		end
		if edit or need then
			bar:Show()
		else
			kit.stopMove(bar)
			bar:Hide()
		end
	end
	Trinkets.update()
end
function Trinkets.layout()
	if Trinkets.bars and not locked() then safely(layTrinkets) end
end

-- The last moment they may change
function Rescue.fightStarts()
	dirty = true
	Rescue.layout()
end

-- ---------------------------------------------------------------------------------------------
-- Build (at login), events

function Rescue.build(settings, tools)
	db, kit = settings, tools
	rows.health, rows.mana, rows.heal = {}, {}, {}
	Rescue.rows = rows
	Rescue.bar = kit.bar("rescue", "BuffUpForeverRescueBar")
	Trinkets.bars = {}
	for i, key in ipairs(ns.TRINKET_BARS) do Trinkets.bars[i] = kit.bar(key, "BuffUpForeverTrinketBar" .. i) end
	for _, name in ipairs({ "BuffUpForeverRescue", Rescue.isMage() and "BuffUpForeverMana" or nil }) do
		keyButton(name):SetScript("PostClick", function(self)
			if not locked() then
				kit.say(L("Acil tuşlar yalnız savaşta çalışır", "The rescue keys work in a fight only"))
			elseif name == "BuffUpForeverRescue" then
				refused(self)
			elseif now then
				manaSays()
			end
		end)
	end
	if Rescue.isMage() then keyButton("BuffUpForeverMana"):HookScript("PreClick", function() begun = true end) end

	local f, waited = CreateFrame("Frame"), 0
	local handlers = {
		SPELLS_CHANGED = Rescue.touch, BAG_UPDATE_DELAYED = Rescue.touch, PLAYER_LEVEL_UP = Rescue.touch, UPDATE_BINDINGS = Rescue.touch,
		PLAYER_EQUIPMENT_CHANGED = function()
			Rescue.touch()
			Trinkets.layout()
			ns.Window.refresh()
		end,
		BAG_UPDATE_COOLDOWN = function() safely(Trinkets.update) end, SPELL_UPDATE_COOLDOWN = function() safely(Trinkets.update) end,
		UNIT_SPELLCAST_SUCCEEDED = function(unit, _, id)
			if secret(unit) or secret(id) or unit ~= "player" then return end
			Trinkets.noted(id)
			if begun and (id == ns.EVOCATION or now and now.sequence and select(2, Core.itemSpell(now.sequence)) == id) then onward = true end
			for _, row in pairs(rows) do
				for _, c in ipairs(row) do
					if c.need.item and select(2, Core.itemSpell(c.need.item)) == id then used[c.need.key == "potion" and "potion" or "stone"] = GetTime() + 120 end
				end
			end
		end,
	}
	local function health(unit)
		if kit.fighting() and (secret(unit) or unit == nil or unit == "player" or unit == "target" or unit == "focus") then
			local ok, err = pcall(fade)
			if not ok then Core.report("Rescue", err) end
		end
	end
	for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE" }) do handlers[e] = health end -- (a raid's too: let go at once)
	for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UPDATE_SHAPESHIFT_FORM" }) do
		handlers[e] = function() if kit.fighting() then update() end end
	end
	for e in pairs(handlers) do pcall(f.RegisterEvent, f, e) end
	f:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)
	f:SetScript("OnUpdate", function(_, elapsed)
		waited = waited + (elapsed or 0)
		if waited < 0.2 then return end
		waited = 0
		if busy then safely(Trinkets.update) end
		if kit.fighting() then update() end
	end)
end

-- For /bu report
function Rescue.reportLines(add)
	local worn = {}
	for _, bar in ipairs(Trinkets.bars or {}) do
		local need = bar.worn
		if need then worn[#worn + 1] = tostring(Core.itemInfo(need.item)) .. " (" .. need.worn .. (bar:IsShown() and ")" or L(", kapalı)", ", not shown)")) end
	end
	if worn[1] then add("Trinket: " .. table.concat(worn, ", ")) end
	if not now then return end
	local names = { health = L("Can", "Health"), mana = "Mana", heal = "Heal" }
	for _, row in ipairs({ "health", "mana", "heal" }) do
		local t = {}
		for _, need in ipairs(now[row]) do
			t[#t + 1] = tostring(need.item and Core.itemInfo(need.item) or Core.spellName(need.spell)) .. (need.group and " R" .. need.group.tiers[need.rank] or "")
		end
		if #t > 0 then add(names[row] .. ": " .. table.concat(t, ", ")) end
	end
	if db.rescue then add(L("Acil can tuşu: ", "The key for your health: ") .. (watching and L("yalnız canın azken", "only while it is low") or L("her zaman", "always"))) end
	add(L("Can okunuyor: ", "Health can be read: ") .. (ask(UnitHealth, "player") and L("evet", "yes") or curveOf(0.2, 0) and L("oyun gösteriyor", "the game shows it") or L("hayır", "no")))
end
