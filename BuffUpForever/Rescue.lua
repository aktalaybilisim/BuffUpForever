local ADDON, ns = ...

-- The rescue buttons, in a fight. With your health low, one after the other (the line): the best healing potion of your bags,
-- then the best Healthstone, then what has a cooldown (your class's own, and the abilities you added), and last a paladin's Lay
-- on Hands or a mage's Ice Block. What is used, or cannot be used now, goes, and the next one comes. Beside that line your
-- class's own heal. A mage's mana low: the best mana gem; gone: Evocation. A healer's heals for the target, else the focus,
-- else you, with a lower rank when there is too little mana for the highest.
-- Apart from those, on the screen at all times: the trinkets you wear that have a Use: (ns.Trinkets, below); and what takes a
-- poison or a bleeding off you, while you have one (ns.Cures, below).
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
local Rescue, Trinkets, Cures = {}, {}, {}
ns.Rescue, ns.Trinkets, ns.Cures = Rescue, Trinkets, Cures

local Core, Parser, T, L, secret = ns.Core, ns.Parser, ns.T, ns.L, ns.secret
local ask = Core.ask
local db, kit

local NOTHING = "/stopmacro" -- a press that does nothing
local TIERS = 3      -- ranks of a heal that are buttons: the highest, then two for little mana
local MAX_HEALS = 4  -- a healer's buttons
local EMPTY = 0.05   -- a mage's mana is gone: what Evocation waits for
local FAINT, DIM = 0.25, 0.35 -- a cure's button: where nothing tells whether it is needed; on cooldown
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

local function usable(id) return Core.count(id) > 0 and not Core.levelFor(id) end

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
	potions[id] = (named or (gives and kind == 1)) and (gives or Core.minLevel(id) + 1) or false -- (1: the game's potions, WoW Forever)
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
-- potions another; a trinket, worn in that slot, has its own. as: any other kind's word in `used`.)
local used = {} -- potion, stone, aid, 13, 14 = when its cooldown ends
local function cooling(id, potion, worn, as)
	local start, dur = Core.itemCooldown(id, worn)
	if type(start) == "number" and type(dur) == "number" then return start > 0 and dur > 2 and start + dur > GetTime() + 0.5 end
	return (used[as or worn or potion and "potion" or "stone"] or 0) > GetTime()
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

-- The abilities you may add to the buttons for your health: those of your class and your race that you know, then the others
-- you dropped there. { id = the first rank's, spell = the one it casts, name, and what ns.SAVERS says of it }
function Rescue.savers()
	local out, seen = {}, {}
	local function add(e)
		local id = e.ranks[1]
		local name = Core.spellName(id)
		if not name or seen[name] or (e.unless and Core.knowsSpell(e.unless)) or (e.new and not Core.isForever()) then return end
		local top = (Core.knowsSpell(id) or (e.pet and yes(ask(IsSpellKnown, id, true)))) and (Core.topIndex(e.ranks) or e.pet and 1)
		if not top then return end
		seen[name] = true
		out[#out + 1] = { id = id, spell = e.ranks[top], name = name, on = e.on, harm = e.harm, stance = e.stance, when = e.when, shield = e.shield, given = e.given, dropped = e.dropped }
	end
	for _, e in ipairs(ns.SAVERS[Core.playerClass()] or {}) do add(e) end
	for _, e in ipairs(ns.RACE_SAVERS) do add(e) end
	for _, id in ipairs(ns.db.savers or {}) do add({ ranks = { id }, pet = true, dropped = true }) end
	return out
end
-- The IDs of those that are buttons, in their order. Until you choose: your class's first one that is `on`.
local function chosen(list)
	if ns.db.savers then return ns.db.savers end
	for _, s in ipairs(list) do if s.on then return { s.id } end end
	return {}
end
-- Its place among those you see (one you do not know now takes none); nil: not chosen
function Rescue.saverPlace(id, list)
	list = list or Rescue.savers()
	local known, n = {}, 0
	for _, s in ipairs(list) do known[s.id] = true end
	for _, v in ipairs(chosen(list)) do
		if known[v] then n = n + 1 end
		if v == id then return known[v] and n or nil end
	end
end
-- false and why, when it cannot be added
function Rescue.pickSaver(id, on)
	local ids, before, n = {}, ns.db.savers, 0
	for _, v in ipairs(chosen(Rescue.savers())) do if v ~= id then ids[#ids + 1] = v end end
	if on then ids[#ids + 1] = id end
	ns.db.savers = ids
	for _, s in ipairs(Rescue.savers()) do if Rescue.saverPlace(s.id) then n = n + 1 end end -- (not those you do not know now)
	if on and n > ns.MAX_SAVERS then
		ns.db.savers = before
		return false, L("En çok " .. ns.MAX_SAVERS .. " özellik: önce birine tıkla, çıksın.", ns.MAX_SAVERS .. " abilities at most: click one to take it off first.")
	end
	return true
end
-- A spell of yours dropped there. The same answer.
function Rescue.dropSaver(id)
	local name = Core.spellName(id)
	if not name or Core.passiveSpell(id) then return false, L("Bu bir büyü değil ya da pasif: düğmesi olamaz.", "That is no spell, or a passive one: it cannot be a button.") end
	for _, h in ipairs(ns.SELF_HEALS[Core.playerClass()] or {}) do
		if Core.spellName(h.ranks[1]) == name then return false, L(name .. " zaten acil düğmelerinde.", name .. " is among the rescue buttons already.") end
	end
	for _, s in ipairs(Rescue.savers()) do
		if s.name == name then id = s.id end
	end
	if Rescue.saverPlace(id) then return true end
	return Rescue.pickSaver(id, true)
end
-- Is a spell on a cooldown of its own? Where the game hides it (WoW Forever, in a fight), it still tells whether one runs, be
-- it only the global one: with what was seen before, or your own cast of it since, that is enough.
local cast = {} -- [spell] = when its cooldown was seen, or you cast it
local function resting(id)
	local start, dur, hidden, active = Core.spellCooldown(id)
	if hidden then
		if active == false and cast[id] and GetTime() - cast[id] > 1 then cast[id] = nil end
		return cast[id] ~= nil
	end
	local on = type(start) == "number" and type(dur) == "number" and dur > 2 and start + dur > GetTime() + 0.5
	cast[id] = on and GetTime() or nil
	return on
end
-- Can the spell be cast now? Not in Shadowform, for one, or with too little mana.
local function castable(c) return ask(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell, c.spell) ~= false end

-- Can this one be used now? barred: until when Forbearance lets you cast no shield.
local barred = 0
local function ready(need)
	if need.item then return Core.count(need.item) > 0 and not cooling(need.item, need.key == "potion") end
	if resting(need.spell) or Core.noPower(need) then return false end
	return not need.shield or (barred <= GetTime() and castable(need))
end
-- What a press does. One at your target goes there; any other on you, whoever your target is. A warrior in another stance
-- takes the right one first: the game lets a macro cast one thing with each press.
local function saverMacro(s)
	local stance = s.stance and Core.spellName(ns.STANCES[s.stance])
	if stance then return "/cast [stance:" .. s.stance .. "] " .. s.name .. "; " .. stance end
	if s.when then return "/cast [" .. s.when .. "] " .. s.name end
	local harm = s.harm
	if harm == nil then harm = yes(ask(C_Spell and C_Spell.IsSpellHarmful or IsHarmfulSpell, C_Spell and C_Spell.IsSpellHarmful and s.spell or s.name)) end
	return "/cast " .. (harm and "" or "[@player] ") .. s.name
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
local clicked = 0 -- when you last pressed one of ours
local function passed()
	clicked = GetTime()
	Core.tried(nil)
end

-- Is the key for a command pressed together with this one anyway (SHIFT, CTRL, ALT)? Then that cannot mean something else.
local function holds(command, modifier)
	for _, key in ipairs({ select(2, pcall(GetBindingKey, command)) }) do
		if type(key) == "string" and key:find(modifier .. "-", 1, true) then return true end
	end
	return false
end

-- The restricted code of kit.inTurn on a button, once
local function inTurn(b)
	if b.turns then return end
	b.turns = true
	kit.inTurn(b)
end

-- A key's button: its presses go in turn
local function keyButton(name)
	if not keys[name] then
		local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
		b:SetAttribute("useOnKeyDown", false)
		b:RegisterForClicks("AnyUp")
		b:SetScript("PreClick", passed)
		b:Hide()
		inTurn(b)
		keys[name] = b
	end
	return keys[name]
end
-- Under how much of your health a button for it shows (%): its own mark, else the one for all
local function healthMark(need) return tonumber(need.mark and db.rescueMarks[need.mark]) or tonumber(db.rescueAt) or 20 end
local function plan()
	-- (stays: they are there all through the fight. As it was when they were laid out: what takes clicks cannot change in a fight)
	local out = { health = {}, mana = {}, heal = {}, healthKey = {}, manaKey = {}, stays = db.rescueFaint and true or false }
	local function add(row, need)
		out[row][#out[row] + 1] = need
		return need
	end
	-- A heal's ranks, each a button: all of them know the others (group)
	local function ranks(row, h, on, more)
		local group = { tiers = Parser.tiers(Core.topIndex(h.ranks), h.mana and TIERS or 1), ids = {} }
		for i, n in ipairs(group.tiers) do
			local need = add(row, { key = h.key or "self", spell = h.ranks[n], rank = i, group = group, at = more.at, col = more.col, mark = more.mark,
				macro = "/cast " .. on .. " " .. Core.rankName(h.ranks, n) })
			group.ids[i], group[i] = h.ranks[n], need
		end
		return group
	end
	if db.rescue then
		-- the line (stage: 1 what you drink, 2 what has a cooldown, 3 the last), and the key's presses in the same order: what
		-- cannot be used as the fight starts after the rest, else what shows sooner first
		local steps, own, late, heal = {}, {}, {}, nil
		local function step(need, apart)
			local free, mark, at = need.worn ~= nil or ready(need), healthMark(need), #steps + 1
			while at > 1 and (free and not steps[at - 1].free or free == steps[at - 1].free and steps[at - 1].mark < mark) do at = at - 1 end
			if not apart then table.insert(steps, at, { need = need, macro = need.macro, item = need.item ~= nil, free = free, mark = mark }) end
		end
		for _, e in ipairs({ { "potion", bestPotion() }, { "stone", bestStone() } }) do
			if e[2] then step(add("health", { key = e[1], item = e[2], at = "health", mark = e[1], stage = 1, macro = "/use item:" .. e[2] })) end
		end
		-- your trinkets, if you chose so; not one that is still on cooldown (a press for nothing)
		for _, need in ipairs(db.trinketKey and trinkets() or {}) do step(need, cooling(need.item, false, need.worn)) end
		local bear
		for _, h in ipairs(ns.SELF_HEALS[Core.playerClass()] or {}) do
			local top = Core.knowsSpell(h.ranks[1]) and Core.topIndex(h.ranks)
			local name = top and Core.spellName(h.ranks[1])
			if name and h.form then
				bear = { spell = h.ranks[top], form = h.form, cast = "[form:" .. h.form .. "] " .. name .. "; " }
			elseif name and h.mana then
				heal = h
				break
			elseif name then
				local list = h.last and late or own
				list[#list + 1] = { key = "also", spell = h.ranks[top], at = "health", mark = "spell" .. h.ranks[1], stage = h.last and 3 or 2, apart = h.alone,
					macro = "/cast " .. (h.at == "harm" and "[harm,nodead] " or "[@player] ") .. name }
				if not h.also then break end
			end
		end
		for _, need in ipairs(own) do step(add("health", need)) end
		-- the abilities you added, in your order; not one on the key that is still on cooldown
		local savers = Rescue.savers()
		for _, id in ipairs(chosen(savers)) do
			for _, s in ipairs(savers) do
				if s.id == id then
					step(add("health", { key = "own", spell = s.spell, at = "health", mark = "spell" .. s.id, stage = 2, shield = s.shield, given = s.given,
						apart = not db.saverKey, macro = saverMacro(s) }), not db.saverKey or resting(s.spell))
				end
			end
		end
		for _, need in ipairs(late) do step(add("health", need), need.apart) end
		if heal then
			local group = ranks("health", heal, bear and "[noform:" .. bear.form .. ",@player]" or "[@player]", { at = "health", mark = "spell" .. heal.ranks[1] })
			if bear then
				group.bear = bear
				group[1].macro = "/cast " .. bear.cast .. "[@player] " .. Core.rankName(heal.ranks, group.tiers[1])
			end
			heal = group
		end
		for i, s in ipairs(steps) do s.need.step = i end
		out.healthKey = Parser.presses(steps, heal and heal[1].macro)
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
				-- your own heal is the same spell: one button is enough while this one goes to you (detail)
				for _, need in ipairs(out.health) do if need.group and need.group.ids[1] == group.ids[1] then need.twin = group[1] end end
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
		local mark = heal and (tonumber(db.healAt) or 50) or not heal and healthMark(need)
		local held = need.held
		if heal then held = guarded and unit == "player" end
		return "health", (held and math.min(mark, FLASH) or mark) / 100
	end
	-- Evocation waits until the mana is gone, but not when there is no gem to use before it
	if need.at == "empty" and need.gem and Core.count(need.gem) > 0 and not cooling(need.gem) then return "mana", EMPTY end
	return "mana", (tonumber(db.manaAt) or 10) / 100
end

-- Seen while needed; or, if you chose so, all the time, and it glows while needed
local function fade()
	if not now then return end
	local dead = yes(ask(UnitIsDeadOrGhost, "player"))
	local unit = now.heal[1] and healed()
	for _, row in pairs(rows) do
		for _, c in ipairs(row) do
			local a, lit = 1, 0
			if dead and not kit.editing() then
				a = 0
			elseif not kit.editing() then
				local what, mark = markOf(c.need, unit)
				a = Rescue.solid(c.need.at == "heal" and unit or "player", what, mark, 0)
				if now.stays then a, lit = 1, a end
			end
			if not pcall(c.host.SetAlpha, c.host, a) then c.host:SetAlpha(1) end
			if c.b.glow and not pcall(c.b.glow.SetAlpha, c.b.glow, lit) then c.b.glow:SetAlpha(0) end
		end
	end
end

-- The line: which of its buttons have their turn: { [need] = true }. One waits while something before it can still be used, but
-- not for what would show later than itself (its mark is lower). Of what you drink one at a time, then all that have a
-- cooldown; what is last waits for your shields, not for a Hammer of Justice.
local function turns()
	local free, out = {}, {}
	for _, need in ipairs(now.health) do free[need] = need.stage ~= nil and ready(need) end
	for i, need in ipairs(now.health) do
		local mark, go = healthMark(need), free[need]
		for k, n in ipairs(go and now.health or {}) do
			local first = n.stage == 1 and need.stage > 1 or n.shield and need.stage == 3
			local other = healthMark(n)
			if free[n] and (first and other >= mark or n.stage == 1 and need.stage == 1 and (other > mark or other == mark and k < i)) then go = false end
		end
		out[need] = go or nil
	end
	return out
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
	local you = unit == "player" or unit and yes(ask(UnitIsUnit, unit, "player"))
	local turn, named = turns(), false
	for where, row in pairs(rows) do
		for _, c in ipairs(row) do
			local need, b = c.need, c.b
			local a, weak, number = 1, false, ""
			local spell = need.spell
			if need.item then
				local n = Core.count(need.item)
				number = n > 1 and tostring(n) or ""
			end
			if need.stage then
				if not turn[need] then a = 0 end
			elseif need.item then
				if not ready(need) then a = 0 end
			elseif need.group then
				local at, none = rankNow(need.group)
				if at ~= need.rank then a = 0 end
				weak = none
				if need.rank > 1 then number = "R" .. need.group.tiers[need.rank] end
				if need.rank == 1 and need.group.bear and ask(GetShapeshiftForm) == need.group.bear.form then
					spell = need.group.bear.spell
				elseif need.twin and you and (now.stays or select(2, markOf(need.twin, unit)) >= select(2, markOf(need))) then
					a = 0
				end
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
			-- the key's name goes along with what the key uses next (the row is in the line's order, your own heal after it)
			if where == "health" and not need.apart and (need.rank or 1) == 1 then
				local on = not named and (kit.editing() or need.stage == nil or turn[need] ~= nil)
				named = named or on
				b.key:SetText(on and Rescue.keyName or "")
			end
			b.icon:SetDesaturated(weak)
			b:SetAlpha(kit.editing() and 1 or a == 1 and weak and kit.weak or a)
			c.lid:SetShown(a == 0 and kit.fighting() and not kit.editing() and ask(b.IsMouseClickEnabled or b.IsMouseEnabled, b) ~= false)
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
		c.host.barKey = bar.barKey
		c.host:SetSize(kit.size, kit.size)
		c.host:EnableMouse(false)
		c.b = kit.button(name, c.host)
		c.b:SetPoint("CENTER", c.host, "CENTER", 0, 0)
		-- unseen, it must not be in the way of the mouse: the right button (the camera) goes through (and the pointer itself: put)
		if c.b.SetPassThroughButtons then pcall(c.b.SetPassThroughButtons, c.b, "RightButton", "MiddleButton", "Button4", "Button5") end
		if c.b.SetPropagateMouseMotion then pcall(c.b.SetPropagateMouseMotion, c.b, true) end -- (what is under it still knows the pointer)
		c.b:SetScript("PreClick", passed)
		-- One that waits for its turn is not seen, yet takes clicks where the others do, and nothing may change that in a fight.
		-- This may come and go: it lies over such a one, and a click there does nothing, rather than cast what nobody sees.
		c.lid = CreateFrame("Frame", nil, c.host)
		c.lid:SetAllPoints(c.b)
		c.lid:SetFrameLevel((c.b:GetFrameLevel() or 1) + 10)
		c.lid:EnableMouse(true)
		if c.lid.SetMouseMotionEnabled then c.lid:SetMouseMotionEnabled(false) end
		if c.lid.SetPassThroughButtons then pcall(c.lid.SetPassThroughButtons, c.lid, "RightButton", "MiddleButton", "Button4", "Button5") end
		c.lid:Hide()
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

-- Your health's, your mana's, the heals. The line for your health stands after all the others: its places empty one by one, and
-- would else be a gap between those that stay.
local watched, twice, gate -- (below)
local NAMES = { health = "BuffUpForeverRescueButton", mana = "BuffUpForeverManaButton", heal = "BuffUpForeverHeal" }
local function put()
	local bar, cols, lines, taken = Rescue.bar, 0, 1, {}
	for _, part in ipairs({ { "health" }, { "mana" }, { "heal" }, { "health", true } }) do
		for _, need in ipairs(now[part[1]]) do
			if (need.stage ~= nil) == (part[2] == true) then
				if (need.rank or 1) == 1 then cols = cols + 1 end
				need.place = cols
			end
		end
	end
	Rescue.keyName = keyOf(ns.RESCUE_COMMAND)
	for _, row in ipairs({ "health", "mana", "heal" }) do
		rows[row] = {}
		local first -- the first button of what the row's key uses: it has the key's name (apart: the key leaves it out)
		for i, need in ipairs(now[row]) do
			if not first and not need.apart then first = i end
			local rank = need.rank or 1
			lines = math.max(lines, rank)
			local c = cellOf(need.col and NAMES.heal .. need.col .. (rank > 1 and "R" .. rank or "") or NAMES[row] .. i, bar)
			taken[c], rows[row][i] = true, c
			c.need, c.b.need, c.col, c.line = need, need, need.place, rank
			local command = need.col and rank == 1 and ns.healCommand(need.col) or row == "mana" and i == first and ns.MANA_COMMAND -- (your health's: detail)
			set(c.b, need.macro, need.shift and not holds(command, "SHIFT") and need.shift, need.ctrl and not holds(command, "CTRL") and need.ctrl)
			if row == "health" then
				inTurn(c.b)
				SecureHandlerSetFrameRef(c.b, "key", keyButton("BuffUpForeverRescue"))
				c.b:SetAttribute("step", need.step)
				watched(c.b, need.held)
			end
			if row == "mana" then twice(c.b, need.key == "evocation") end
			c.b:EnableMouse(kit.fighting() or not kit.editing()) -- (in Edit Mode a click on one would use it)
			if c.b.SetMouseMotionEnabled then c.b:SetMouseMotionEnabled(false) end -- (after that one, which turns both on)
			kit.shape(c.b, "row")
			kit.dress(c.b, kit.size, ns.Buttons.skinNow("rescue"))
			c.b.label:SetText("")
			c.b.key:SetText(command and keyOf(command) or "")
			if now.stays and not c.b.glow then kit.newGlow(c.b) end
			kit.glow(c.b, now.stays and kit.fighting() or false)
			c.b:Show()
		end
	end
	for _, c in pairs(cells) do
		if c.need and not taken[c] then
			c.need, c.b.need = nil, nil
			set(c.b, nil)
			c.b:Hide()
			c.lid:Hide()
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
		bar.ghost = ns.Buttons.sample(bar, kit.size, ns.Buttons.skinNow("rescue"), ask(C_Item and C_Item.GetItemIconByID or GetItemIcon, 929) or kit.question)
		bar.ghost:SetPoint("TOPLEFT", bar, "TOPLEFT", kit.edge, -kit.edge)
	end
	if bar.ghost then bar.ghost:SetShown(edit and not any and true or false) end
	if edit or (any and kit.fighting()) then return bar:Show() end
	kit.stopMove(bar)
	bar:Hide()
end

-- The buttons for your health that may have a mark of their own (%): { key = in db.rescueMarks, name, icon, own = its mark or nil }.
-- A Healthstone and a potion also with none in the bags.
function Rescue.marks()
	local out, seen = {}, {}
	if not kit then return out end -- (a /reload in a fight: nothing is made before its end)
	local function one(key, name, icon)
		if seen[key] then return end
		seen[key] = true
		out[#out + 1] = { key = key, name = name or "?", icon = icon or kit.question, own = tonumber(db.rescueMarks[key]) }
	end
	local list, held = plan().health, {}
	for _, need in ipairs(list) do if need.item then held[need.key] = need.item end end
	for _, e in ipairs({ { "potion", 929, "Healing Potion" }, { "stone", 5512, "Healthstone" } }) do
		local id = held[e[1]]
		one(e[1], id and Core.itemInfo(id) or e[3], ask(C_Item and C_Item.GetItemIconByID or GetItemIcon, id or e[2]))
	end
	for _, need in ipairs(list) do if need.spell and need.mark then one(need.mark, Core.spellName(need.spell), Core.spellIcon(need.spell)) end end
	return out
end
function Rescue.setMark(key, mark) db.rescueMarks[key] = mark end -- (nil: the one for all)

-- Something changed that the buttons depend on: your spells, your bags, a setting
function Rescue.touch() dirty = true end

-- The key and the buttons for your health do nothing while that is fine (db.rescueLow). No macro may ask for your health, nor may the game's
-- restricted code, and an addon may change nothing in a fight. But that code may ask whether a protected frame is on the
-- screen: one of ours, in the game's own low health warning (the red edges of the screen, at FLASH % of your health), is for
-- as long as that shows. They work always where that warning is turned off or hidden by another addon, a button that is to show
-- sooner than it does too (and the key, when it uses such a one), and from the next fight on after the game was kept from showing it (lost). In that fight nothing
-- can be changed any more: with Alt held they work at any time, so that none is dead when you need it.
--
-- The same frame keeps the buttons nobody sees out of the mouse's way (gate): that code may turn a button's mouse on and off in
-- a fight too. The health's take clicks while the warning shows, the heals' also while your target or focus is someone to heal
-- (how that one is the game tells nobody), all of them with Alt held. Not those that are there all through the fight (now.stays):
-- what one sees takes a click at any time. The key, which one may press unseeing, keeps to your health then too.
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
	-- (each button by its own mark; the key by the highest one of what it uses)
	local top, any = nil, false
	for _, need in ipairs(there and db.rescue and now.health or {}) do
		local mark = healthMark(need)
		need.held = mark <= FLASH and not now.stays
		any = any or need.held
		if not need.apart then top = math.max(top or 0, mark) end
	end
	local key = there and db.rescue and (top or healthMark({})) <= FLASH
	local health = any or key
	local heals = there and db.heal and Rescue.isHealer() and not now.stays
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
	if not probe then for _, need in ipairs(now.health) do need.held = nil end end
	return health and probe ~= nil, heals and probe ~= nil, key and probe ~= nil
end
function gate() -- (out of a fight; those not in it take every click)
	if not probe then return end
	local ok, err = pcall(function()
		local n = 0
		for row, on in pairs({ health = watching, heal = guarded }) do
			for _, c in ipairs(on and kit.fighting() and rows[row] or {}) do
				if row == "heal" or c.need.held then
					n = n + 1
					SecureHandlerSetFrameRef(probe, "b" .. n, c.b)
					c.b:SetAttribute("heals", row == "heal" and 1 or nil)
				end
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
	if down or not locked() or not b:GetAttribute("lowonly") or ask(probe.IsVisible, probe) ~= false or (b:GetAttribute("alt") and IsAltKeyDown()) then return end
	kit.say(L("Canın az değil: bir şey kullanılmadı", "Your health is not low: nothing was used") .. (b:GetAttribute("alt") and L(" (yine de: Alt ile)", " (use it anyway: with Alt)") or ""))
end
function watched(b, held) -- (out of a fight; b: the key, or one of the buttons)
	if held and not b.watched then
		b.watched = true
		if b ~= keys.BuffUpForeverRescue then -- (the key has both)
			inTurn(b)
			b:HookScript("PostClick", refused)
		end
		SecureHandlerSetFrameRef(b, "low", probe)
	end
	b:SetAttribute("lowonly", held and 1 or nil)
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
		inTurn(b)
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
	Cures.layout()
	local state = (kit.editing() and "edit" or "") .. (kit.fighting() and "fight" or "")
	if not dirty and drawn == state then return end
	dirty, drawn = false, state
	now = plan()
	-- the two keys do something in a fight only: filled as it starts, empty again once it is over
	local live = kit.fighting()
	kit.setPresses(keyButton("BuffUpForeverRescue"), live and now.healthKey or {})
	local held
	watching, guarded, held = watches()
	watched(keyButton("BuffUpForeverRescue"), held)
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
-- What can be chosen around one, Random and None first; and what is said about the choice. The same in Edit Mode and in
-- the addon's window.
function Trinkets.choices()
	local out = { { text = T(L("Rastgele", "Random")), value = "random" }, { text = T(L("Yok", "None")), value = "none" } }
	for _, f in ipairs(Trinkets.frames()) do out[#out + 1] = { text = T(L(f.name[1], f.name[2])), value = f.key } end
	return out
end
Trinkets.ABOUT = L("Oyunun kendi ekstra düğme çerçeveleri. Rastgele: her girişte ve her trinket için başka biri. Yeniden seçersen yenisi gelir.",
	"The frames of the game's own extra button. Random: another one with each login and for each trinket. Choose it again for a new one.")
function Trinkets.setFrame(key, frame) -- key: its bar's
	db[key .. "Frame"], picks[key] = frame, {}
	ns.Buttons.layout()
	ns.Window.refresh() -- (chosen there or in Edit Mode: both show it, and whether a skin can be chosen)
	local lem = ns.LibEditMode
	if lem and lem.RefreshFrameSettings then
		C_Timer.After(0, function()
			for _, bar in ipairs(Trinkets.bars) do
				if bar.barKey == key then pcall(lem.RefreshFrameSettings, lem, bar) end
			end
		end)
	end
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
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	if id then
		local name, _, quality = ask((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
		local c = (ITEM_QUALITY_COLORS or {})[quality or 1] or { r = 1, g = 1, b = 1 }
		local use = Core.useText(id)
		GameTooltip:AddLine(name or "?", c.r, c.g, c.b)
		if use ~= "" then GameTooltip:AddLine(use, 0, 1, 0, true) end
	elseif not pcall(GameTooltip.SetSpellByID, GameTooltip, b.need.spell) then
		GameTooltip:AddLine(Core.spellName(b.need.spell) or "?", 1, 1, 1)
	end
	if not kit.fighting() then GameTooltip:AddLine(ns.T(L("Sağ tık: göster / gizle", "Right click: show / hide")), 0.62, 0.62, 0.62) end
	GameTooltip:Show()
end

-- When a trinket's button shows, in the words of a menu
function Trinkets.whenName(when)
	return ns.T(when == "never" and L("Gizle", "Hide") or when == "combat" and L("Savaşta göster", "Show in a fight") or L("Her zaman göster", "Always show"))
end

local function openSettings()
	local f = ns.Window.frame
	if not (f and f:IsShown() and f.pages[6]:IsShown()) then ns.Window.toggle(6) end
end

-- A right click on one, out of a fight: the game's own menu. It never uses the trinket.
local function menu(b, mouse, down)
	if mouse ~= "RightButton" or down or not b.need or locked() then return end
	local key = b:GetParent().barKey .. "When"
	GameTooltip:Hide()
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return openSettings() end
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
		root:CreateButton(ns.T(L("Buff Up Forever ayarları", "Buff Up Forever settings")), openSettings)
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
				kit.dress(b, kit.size, ns.Buttons.skinNow(bar.barKey))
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
			bar.ghost = ns.Buttons.sample(bar, kit.size, ns.Buttons.skinNow(bar.barKey), select(2, ask(GetInventorySlotInfo, "TRINKET" .. (i - 1) .. "SLOT")) or kit.question)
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

-- ---------------------------------------------------------------------------------------------
-- What takes a poison, a bleeding, a disease or a curse off you (ns.CURES), on a bar of its own: your spell for it, else the
-- best item of your bags, shows and glows for as long as you have one on you. A click casts or uses it.
--
-- Out of a fight we read what you have on you. In a fight no button may come, and WoW Forever tells no addon what is on you:
-- the buttons are there from its start with nothing drawn on them, and the game itself puts our picture over one while you are
-- poisoned (its aura container, which takes a kind, but no spell of an enemy: so no bleeding; what stops one cannot be used in
-- a fight anyway, but a dwarf's Stoneform). It lets nobody touch such a picture then: it is made and filled before.

local KIND = { Poison = "poison", Disease = "disease", Curse = "curse" } -- (the game's words, in every language)
local spots, veils = {}, {} -- its buttons: { b, face, need }; [kind] = the frame that holds the game's container
local spent = {}   -- [item:spell] = true: it did not take that one off you
local pressed      -- the last one you clicked: { need, at, had = what was on you }

-- One on you, out of a fight: its kind, its spell, which one it is. false: there is no such one, nil: hidden, or none of these kinds
local function ailment(i)
	local a, _
	if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
		a = C_UnitAuras.GetAuraDataByIndex("player", i, "HARMFUL")
	else
		a = {}
		a.name, _, _, a.dispelName, _, a.auraInstanceID, _, _, _, a.spellId = UnitDebuff("player", i)
		if not a.name then return false end
	end
	if secret(a) then return nil end
	if not a then return false end
	local id, word = a.spellId, a.dispelName
	if secret(id) or secret(word) or not id then return nil end
	return ns.BLEEDS[id] and "bleed" or word and KIND[word] or nil, id, a.auraInstanceID
end
-- All: [kind] = { [spell] = which one }. nil: the game does not tell now.
function Cures.ails()
	if Core.hidden() then return nil end
	local out = {}
	for i = 1, 60 do
		local ok, kind, id, which = pcall(ailment, i)
		if not ok then return nil end
		if kind == false then break end
		if kind then
			out[kind] = out[kind] or {}
			out[kind][id] = which or true
		end
	end
	return out
end

-- Is it on cooldown? c: an item, or a spell of ns.CURES. (All of First Aid's items share one. Where the game hides a spell's,
-- your own cast of it tells.)
local function curing(c)
	if type(c) == "number" then return cooling(c, false, nil, ns.CURE_POTIONS[c] and "potion" or "aid") end
	return resting(c.spell) or c.cooldown ~= nil and select(3, Core.spellCooldown(c.spell)) == true and (used[c.spell] or 0) > GetTime()
end
local function nameOf(need) return need.item and Core.itemInfo(need.item) or need.spell and Core.spellName(need.spell) or nil end

-- What to use for a kind, an item or a spell of ns.CURES: the first one you have and can use; one on cooldown, or a spell you
-- cannot cast now, only where no other is ready; not an item that did not help against what you have now (ids: a spell may
-- fail and help the next time). fight: only what a fight allows.
local function cureFor(kind, ids, fight)
	local later
	for _, c in ipairs(ns.CURES[kind]) do
		if type(c) == "table" then
			if (not c.class or c.class == Core.playerClass()) and Core.knowsSpell(c.spell) and Core.spellName(c.spell) then
				if not curing(c) and castable(c) then return c end
				later = later or c
			end
		elseif usable(c) and not (fight and ns.CALM_CURES[c]) then
			local helps = ids == nil
			for spell in pairs(ids or {}) do helps = helps or not spent[c .. ":" .. spell] end
			if helps and not curing(c) then return c end
			later = later or helps and c or nil
		end
	end
	return later
end
-- The buttons: for what is on you now, or for all that may come in a fight. One thing for two kinds is one button.
local function curesFor(fight)
	local out, ails = {}, not fight and Cures.ails() or nil
	for _, kind in ipairs(ns.CURE_KINDS) do
		local ids = ails and ails[kind]
		local unseen = fight and kind == "bleed" and Core.isForever() -- (nothing could show it: no button one does not know of)
		local what = (fight or ids) and not unseen and cureFor(kind, ids, fight)
		if what then
			local need
			for _, n in ipairs(out) do if n.what == what then need = n end end
			if not need then
				need = { key = "cure", what = what, kinds = {} }
				if type(what) == "table" then
					need.spell, need.macro = what.spell, "/cast [@player] " .. Core.spellName(what.spell)
				else
					need.item, need.macro = what, "/use [@player] item:" .. what
				end
				out[#out + 1] = need
			end
			need.kinds[#need.kinds + 1] = kind
		end
	end
	return out
end

-- It did not help against any of these: another one is offered, or none
local function useless(need, had)
	for _, kind in ipairs(need.kinds) do
		for spell in pairs(had and had[kind] or {}) do
			spent[need.item .. ":" .. spell] = true
			Core.log("item " .. need.item .. " does not take off spell " .. spell)
		end
	end
	ns.Buttons.queue()
end
-- You used something (its spell): one of them? An item, and a moment later, out of a fight, all that was on you is still there:
-- no help.
function Cures.noted(id)
	for _, c in ipairs(spots) do
		if c.need and c.need.spell then
			if c.need.spell == id and c.need.what.cooldown then used[id] = GetTime() + c.need.what.cooldown end
		elseif c.need and select(2, Core.itemSpell(c.need.item)) == id then
			local potion = ns.CURE_POTIONS[c.need.item]
			used[potion and "potion" or "aid"] = GetTime() + (potion and 120 or 60)
		end
	end
	local p = pressed
	if not p or not p.had or GetTime() - p.at > 3 or select(2, Core.itemSpell(p.need.item)) ~= id then return end
	pressed = nil
	C_Timer.After(1.5, function()
		local still = not kit.fighting() and Cures.ails()
		if not still then return end
		for _, kind in ipairs(p.need.kinds) do
			for spell, which in pairs(p.had[kind] or {}) do
				if not still[kind] or still[kind][spell] ~= which then return end
			end
		end
		useless(p.need, p.had)
	end)
end
function Cures.refused(msg)
	if not pressed or GetTime() - pressed.at > 1.5 or secret(msg) or not Parser.says(_G.SPELL_FAILED_NOTHING_TO_DISPEL, msg) then return end
	local p = pressed
	pressed = nil
	useless(p.need, p.had)
end

-- The picture of one
local function newFace(parent)
	local a = ns.Buttons.sample(parent, kit.size, ns.Buttons.skinNow("cure"), kit.question)
	a:SetPoint("CENTER", parent, "CENTER", 0, 0)
	a:EnableMouse(false)
	a.cd = kit.newCooldown(a)
	local over = CreateFrame("Frame", nil, a)
	over:SetAllPoints(a)
	over:SetFrameLevel((a:GetFrameLevel() or 1) + 4)
	over:EnableMouse(false)
	a.count = kit.text(over, NumberFontNormal, "RIGHT")
	a.count:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", -2, 2)
	kit.newGlow(a)
	return a
end
local function paint(a, need, cool)
	a.need = need
	kit.dress(a, kit.size, ns.Buttons.skinNow("cure"))
	a.icon:SetTexture(need.spell and Core.spellIcon(need.spell) or need.item and select(4, Core.itemInfo(need.item)) or kit.question)
	a.icon:SetDesaturated(cool)
	local n = need.item and Core.count(need.item) or 1
	a.count:SetText(n > 1 and tostring(n) or "")
	kit.cooldown(a)
end

-- The glow on a picture only the game shows and hides: nobody tells us when, so its loop is started again and again (the game
-- stops one that is hidden), over a bright edge that needs no start. on: false while its item is on cooldown.
local function shine(a, on)
	local g = a.glow
	if not a.edge then
		a.edge = g:CreateTexture(nil, "BACKGROUND")
		a.edge:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		a.edge:SetBlendMode("ADD")
		a.edge:SetVertexColor(1, 0.85, 0.3)
		a.edge:SetPoint("CENTER", a, "CENTER", 0, 0)
		a.edge:SetSize(kit.size * 1.75 / (g:GetScale() or 1), kit.size * 1.75 / (g:GetScale() or 1))
		if type(g.ProcStartFlipbook) == "table" then g.ProcStartFlipbook:Hide() end -- (the burst's art, all its pictures in one)
		g:Show()
	end
	g:SetAlpha(on and 1 or 0)
	if on and g.moves then
		local plays = g.ProcLoop:IsPlaying()
		if secret(plays) or not plays then g.ProcLoop:Play() end
	end
end
-- The game's container for a kind, with our picture in it. Out of a fight. v.face: nil on a client without it.
local function veilOf(kind)
	local v = veils[kind]
	if v then return v end
	v = CreateFrame("Frame", nil, UIParent)
	veils[kind] = v
	v:SetSize(kit.size, kit.size)
	v:SetFrameStrata("MEDIUM")
	v:SetFrameLevel((Cures.bar:GetFrameLevel() or 1) + 20) -- (over the buttons, under the cover that moves them)
	v:EnableMouse(false)
	v:SetAlpha(0) -- (never hidden: the game keeps it up to date)
	local only = {}
	for word, k in pairs(KIND) do if k == kind then only[word] = true end end
	local face
	local ok, err = pcall(function()
		local box = CreateFrame("AuraContainer", nil, v, "CustomAuraContainerTemplate")
		box:SetAllPoints(v)
		box:SetUnit("player")
		box:AddAuraSlot(kind, "HARMFUL", { candidateFilters = { includeDispelTypes = only }, initializeFrame = function(f)
			f:SetAllPoints(v)
			f:EnableMouse(false)
			face = newFace(f)
			shine(face, true)
		end })
	end)
	if ok then v.face = face else Core.log("no aura container for a " .. kind .. ": " .. tostring(err)) end
	return v
end

function Cures.update()
	local ails = Cures.ails()
	Cures.blind = ails == nil
	for _, c in ipairs(spots) do
		local need = c.need
		if need then
			local none, on, known = need.item ~= nil and Core.count(need.item) == 0, false, not Cures.blind
			local cool = curing(need.what) or need.spell ~= nil and not castable(need.what) -- (or too little mana)
			for _, kind in ipairs(need.kinds) do
				on = on or ails ~= nil and ails[kind] ~= nil
				local v = veils[kind]
				if v and v.face then
					known = true
					v:SetAlpha(Cures.blind and not none and (cool and DIM or 1) or 0)
					if Cures.blind then
						pcall(shine, v.face, not cool)
						pcall(paint, v.face, need, cool)
					end
				end
			end
			-- (a client that hides it and has no such container: faint all through the fight)
			c.face:SetAlpha(not none and (on and 1 or not known and FAINT) or 0)
			paint(c.face, need, cool)
			kit.glow(c.face, on and not none and not cool)
		end
	end
end

-- A right click, out of a fight
local function cureMenu(b, mouse, down)
	if mouse ~= "RightButton" or down or not b.need or locked() then return end
	GameTooltip:Hide()
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return openSettings() end
	MenuUtil.CreateContextMenu(b, function(_, root)
		root:CreateTitle(ns.T(nameOf(b.need) or "?"))
		root:CreateButton(ns.T(L("Bu düğmeleri gösterme", "Do not show these buttons")), function()
			db.cure = false
			Core.Print(L("Zehir ve kanama düğmeleri kapandı (geri: /bu > Acil)", "The buttons for poison and bleeding are off (back: /bu > Rescue)"))
			ns.Buttons.queue()
			ns.Window.refresh()
		end)
		root:CreateDivider()
		root:CreateButton(ns.T(L("Buff Up Forever ayarları", "Buff Up Forever settings")), openSettings)
	end)
end

local function newSpot(i)
	local b = CreateFrame("Button", "BuffUpForeverCureButton" .. i, Cures.bar, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetSize(kit.size, kit.size)
	b:SetPoint("LEFT", Cures.bar, "LEFT", kit.edge + (i - 1) * (kit.size + kit.gap), 0)
	b:SetScript("PreClick", function(_, mouse)
		if not b.need or mouse ~= "LeftButton" then return end
		Core.tried(b.need.item and b.need or nil) -- (an item the game says you cannot use is passed over from then on)
		pressed = b.need.item and { need = b.need, at = GetTime(), had = Cures.ails() } or nil
	end)
	b:HookScript("OnClick", cureMenu)
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	spots[i] = { b = b, face = newFace(b) }
	return spots[i]
end

-- Out of a fight
local function layCures()
	local bar, edit, fight = Cures.bar, kit.editing(), kit.fighting()
	local list = db.cure and not edit and curesFor(fight or Core.hidden()) or {}
	for _, need in ipairs(db.cure and Core.isForever() and curesFor(true) or {}) do -- (what the game may show in the next fight)
		for _, kind in ipairs(need.kinds) do
			local v = veilOf(kind)
			if v.face then
				pcall(paint, v.face, need, false)
				pcall(shine, v.face, true)
			end
		end
	end
	for _, v in pairs(veils) do
		v:SetAlpha(0)
		v:ClearAllPoints()
	end
	for i = 1, math.max(#list, #spots) do
		local need, c = list[i], spots[i] or newSpot(i)
		c.need, c.b.need = need, need
		set(c.b, need and need.macro)
		if need then
			if c.b.SetPassThroughButtons then -- (the camera's; the right one opens the menu, out of a fight)
				pcall(c.b.SetPassThroughButtons, c.b, "MiddleButton", "Button4", "Button5", fight and "RightButton" or "MiddleButton")
			end
			if c.b.SetMouseMotionEnabled then c.b:SetMouseMotionEnabled(not fight) end -- (in a fight it may be unseen: no tooltip)
			for _, kind in ipairs(need.kinds) do
				local v = veils[kind]
				if v then
					v:SetScale(bar:GetScale() or 1)
					v:SetPoint("CENTER", c.b, "CENTER", 0, 0)
				end
			end
		else
			kit.glow(c.face, false)
		end
		c.b:SetShown(need ~= nil)
	end
	bar:SetSize(kit.edge * 2 + math.max(#list, 1) * (kit.size + kit.gap) - kit.gap, kit.edge * 2 + kit.size)
	-- in Edit Mode: one, to see where they come
	edit = edit and db.cure
	if edit and not bar.ghost then
		bar.ghost = ns.Buttons.sample(bar, kit.size, ns.Buttons.skinNow("cure"), ask(C_Item and C_Item.GetItemIconByID or GetItemIcon, 6452) or kit.question)
		bar.ghost:SetPoint("CENTER", bar, "CENTER")
	end
	if bar.ghost then bar.ghost:SetShown(edit) end
	if edit or list[1] then
		bar:Show()
	else
		kit.stopMove(bar)
		bar:Hide()
	end
	Cures.update()
end
function Cures.layout()
	if not Cures.bar or locked() then return end
	local ok, err = pcall(layCures)
	if not ok then Core.report("Cures", err) end
end

-- Each bar's skin on all of its buttons, now: only textures change, in a fight too (but for the pictures the game itself shows
-- then: those with the next layout)
function Rescue.redress()
	if not Rescue.bar then return end
	local function on(a, key) if a then pcall(kit.dress, a, kit.size, ns.Buttons.skinNow(key)) end end
	for _, c in pairs(cells) do on(c.b, "rescue") end
	on(Rescue.bar.ghost, "rescue")
	local files = framesOf()
	for _, bar in ipairs(Trinkets.bars) do
		for _, a in pairs({ bar.buttons[1] or false, bar.ghost or false }) do
			if a then
				on(a, bar.barKey)
				kit.ornate(a, files[bar.barKey])
			end
		end
	end
	for _, c in ipairs(spots) do on(c.face, "cure") end
	for _, v in pairs(veils) do on(v.face, "cure") end
	on(Cures.bar.ghost, "cure")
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
	Cures.bar = kit.bar("cure", "BuffUpForeverCureBar")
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
		SPELLS_CHANGED = function() -- (learned, or a warlock's other demon: the window's list too)
			Rescue.touch()
			ns.Window.refresh()
		end,
		BAG_UPDATE_DELAYED = Rescue.touch, PLAYER_LEVEL_UP = Rescue.touch, UPDATE_BINDINGS = Rescue.touch,
		PLAYER_EQUIPMENT_CHANGED = function()
			Rescue.touch()
			Trinkets.layout()
			ns.Window.refresh()
		end,
		UI_ERROR_MESSAGE = function(_, msg) Cures.refused(msg) end,
		BAG_UPDATE_COOLDOWN = function() safely(Trinkets.update) end, SPELL_UPDATE_COOLDOWN = function() safely(Trinkets.update) end,
		UNIT_SPELLCAST_SUCCEEDED = function(unit, _, id)
			if secret(unit) or secret(id) or unit ~= "player" then return end
			Trinkets.noted(id)
			Cures.noted(id)
			if begun and (id == ns.EVOCATION or now and now.sequence and select(2, Core.itemSpell(now.sequence)) == id) then onward = true end
			local name, wait = Core.spellName(id), ask(GetSpellBaseCooldown, id)
			for _, need in ipairs(name and now and now.health or {}) do
				if need.spell and Core.spellName(need.spell) == name then
					if type(wait) ~= "number" or wait > 2000 then cast[need.spell] = GetTime() end
					if need.shield and (not need.given or GetTime() - clicked < 1.5) then barred = GetTime() + ns.FORBEARANCE end -- (given: by our button it is on you)
				end
			end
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
		if kit.fighting() or Cures.blind then safely(Cures.update) end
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
	local cures = {}
	for _, c in ipairs(spots) do if c.need then cures[#cures + 1] = tostring(nameOf(c.need)) .. " (" .. table.concat(c.need.kinds, "+") .. ")" end end
	for kind, v in pairs(veils) do cures[#cures + 1] = kind .. (v.face and L(": oyun gösterir", ": the game shows it") or L(": kutu yok", ": no container")) end
	if cures[1] then add(L("Zehir ve kanama: ", "Poison and bleeding: ") .. table.concat(cures, ", ")) end
	if not now then return end
	local names = { health = L("Can", "Health"), mana = "Mana", heal = "Heal" }
	for _, row in ipairs({ "health", "mana", "heal" }) do
		local t = {}
		for _, need in ipairs(now[row]) do
			t[#t + 1] = tostring(need.item and Core.itemInfo(need.item) or Core.spellName(need.spell)) .. (need.group and " R" .. need.group.tiers[need.rank] or "")
		end
		if #t > 0 then add(names[row] .. ": " .. table.concat(t, ", ")) end
	end
	local marks = {}
	for key, mark in pairs(db.rescueMarks) do marks[#marks + 1] = tostring(key) .. " " .. tostring(mark) .. "%" end
	if marks[1] then
		table.sort(marks)
		add(L("Ayrı eşikler: ", "Marks of their own: ") .. table.concat(marks, ", "))
	end
	if db.rescue then add(L("Acil can tuşu: ", "The key for your health: ") .. (keys.BuffUpForeverRescue and keys.BuffUpForeverRescue:GetAttribute("lowonly") and L("yalnız canın azken", "only while it is low") or L("her zaman", "always"))) end
	add(L("Can okunuyor: ", "Health can be read: ") .. (ask(UnitHealth, "player") and L("evet", "yes") or curveOf(0.2, 0) and L("oyun gösteriyor", "the game shows it") or L("hayır", "no")))
end
