local ADDON, ns = ...

-- What is missing on whom: the buffs of your class (ns.CLASS_BUFFS) on you and your group, your pet, and the food,
-- elixirs and weapon oils you track. Buttons.lua shows them, Window.lua has the settings.
--
-- A buff is on someone when an aura with the name of any of its spells is on them (every rank and the group version).
-- WoW Forever hides the auras from addons in every fight and, in a battleground, for the whole match. Then nothing is
-- guessed: the last look is kept, your own casts are added to it, and only what that tells for sure is offered (a buff
-- only you can give yourself, after you died for example).
local Core = {}
ns.Core = Core

local Parser, T, L, secret = ns.Parser, ns.T, ns.L, ns.secret
local db -- this character's settings
local GetTime = GetTime

-- ---------------------------------------------------------------------------------------------
-- Small helpers

local function Print(msg)
	if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff7fd5ffBuff Up Forever:|r " .. T(tostring(msg))) end
end
Core.Print = Print

-- A game function's answers; nothing when the client does not have it, it fails, or the game hides them.
local function ask(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d, e = pcall(fn, ...)
	if not ok or secret(a) or secret(b) or secret(c) or secret(d) or secret(e) then return nil end
	return a, b, c, d, e
end
Core.ask = ask

local function yes(v) return v == true or v == 1 end

local said = {}
-- An error in a part of the addon: in the chat, once each, and in the log (/bu log).
function Core.report(where, err)
	local s = where .. ": " .. tostring(err)
	if said[s] then return end
	said[s] = true
	Core.log(s)
	Print(L("Hata (", "Error (") .. where .. "): " .. tostring(err))
end

function Core.log(msg)
	local root = ns.root
	if not root then return end
	root.log = root.log or {}
	local log = root.log
	log[#log + 1] = (date and date("%m-%d %H:%M:%S") or "") .. " " .. msg
	while #log > 60 do table.remove(log, 1) end
end

local function copyDefaults(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			copyDefaults(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

local forever
-- WoW Forever (else Classic Era)
function Core.isForever()
	if forever == nil then
		if WOW_PROJECT_CAMELOT ~= nil then
			forever = WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
		else
			local v = GetBuildInfo and select(4, GetBuildInfo())
			forever = type(v) == "number" and v >= 16000 and v < 20500
		end
	end
	return forever
end

function Core.inCombat() return InCombatLockdown and InCombatLockdown() and true or false end

function Core.playerClass()
	local _, class = ask(UnitClass, "player")
	return class or ""
end

-- ---------------------------------------------------------------------------------------------
-- Spells

function Core.spellName(id)
	if not id then return nil end
	return ask(C_Spell and C_Spell.GetSpellName, id) or (ask(GetSpellInfo, id))
end

function Core.spellIcon(id)
	if not id then return nil end
	local t = ask(C_Spell and C_Spell.GetSpellTexture, id) or ask(GetSpellTexture, id)
	if t then return t end
	local _, _, icon = ask(GetSpellInfo, id)
	return icon
end

-- start, duration (either may be a value the game hides in a fight), whether the numbers are hidden, and what WoW
-- Forever never hides: is it on a cooldown (the global one and a lockout count too)
function Core.spellCooldown(id)
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, info = pcall(C_Spell.GetSpellCooldown, id)
		if ok and type(info) == "table" and not secret(info) then
			return info.startTime, info.duration, secret(info.startTime) or secret(info.duration), info.isActive
		end
	elseif GetSpellCooldown then
		local ok, s, d = pcall(GetSpellCooldown, id)
		if ok then return s, d, secret(s) or secret(d) end
	end
end

-- A spell's cooldown as the game's duration object (WoW Forever), the global cooldown left out: what a cooldown frame
-- takes from an addon while the numbers are hidden. nil on clients without it.
function Core.spellCooldownDuration(id)
	if not (C_Spell and C_Spell.GetSpellCooldownDuration) then return nil end
	local ok, d = pcall(C_Spell.GetSpellCooldownDuration, id, true)
	if ok then return d end
end

function Core.spellKnown(id)
	return yes(ask(IsSpellKnown, id)) or yes(ask(IsPlayerSpell, id)) or yes(ask(C_SpellBook and C_SpellBook.IsSpellKnown, id))
end

-- The spell the game casts for a name you know: its highest rank (nil when you do not know it).
function Core.topRank(name)
	if not name then return nil end
	if C_Spell and C_Spell.GetSpellInfo then
		local info = ask(C_Spell.GetSpellInfo, name)
		if type(info) == "table" and not secret(info.spellID) and type(info.spellID) == "number" then return info.spellID end
	end
	if GetSpellInfo then
		local ok, _, _, _, _, _, _, id = pcall(GetSpellInfo, name)
		if ok and type(id) == "number" then return id end
	end
end

-- What you know of the spells, read once and again when your spellbook changes.
local knows, tops, names = {}, {}, {}

function Core.knowsSpell(id)
	if not id then return false end
	if knows[id] == nil then
		knows[id] = Core.spellKnown(id) or (Core.spellName(id) ~= nil and Core.topRank(Core.spellName(id)) ~= nil)
	end
	return knows[id]
end

-- The place of the highest rank you know in a list of ranks, nil when you know none. (WoW Forever says "known" only
-- for the highest rank: the ones under it were learned on the way.)
function Core.topIndex(ranks)
	local key = ranks[1]
	if tops[key] == nil then
		tops[key] = false
		local top = Core.topRank(Core.spellName(ranks[1]))
		for i = #ranks, 1, -1 do
			if ranks[i] == top or Core.spellKnown(ranks[i]) then
				tops[key] = i
				break
			end
		end
		if not tops[key] and top then tops[key] = #ranks end -- (a rank this list does not have)
	end
	return tops[key] or nil
end

-- A rank as the game casts it: the highest you know by its name (a new rank counts at once), a lower one as
-- "Name(Rank 3)".
function Core.rankName(ranks, i)
	local name = Core.spellName(ranks[1])
	if not name or i == nil or i >= (Core.topIndex(ranks) or i) then return name end
	local sub = ask(C_Spell and C_Spell.GetSpellSubtext, ranks[i]) or ask(GetSpellSubtext, ranks[i])
	if type(sub) ~= "string" or not sub:find("%d") then sub = (type(RANK) == "string" and RANK or "Rank") .. " " .. i end
	return name .. "(" .. sub .. ")"
end

-- A passive spell (nothing to cast: Omen of Clarity on WoW Forever)
function Core.passiveSpell(id)
	return yes(ask((C_Spell and C_Spell.IsSpellPassive) or IsPassiveSpell, id))
end

-- The names (a set) of the auras that count as a buff, kept under key
local function namesOf(key, ...)
	local set = names[key]
	if set then return set end
	set = {}
	for i = 1, select("#", ...) do
		for _, id in ipairs((select(i, ...)) or {}) do
			local n = Core.spellName(id)
			if n then set[n] = true end
		end
	end
	names[key] = set
	return set
end
Core.namesOf = namesOf

local function buffNames(b)
	return namesOf(b.key, b.family or { b.spell }, b.ranks, b.group and b.group.ranks)
end

-- Every blessing's names, single and greater; one blessing's
local function blessingNames(kind)
	if kind then
		local bl = ns.BLESSINGS[kind]
		return namesOf("bless." .. kind, bl.ranks, bl.group.ranks)
	end
	local set = names.blessing
	if not set then
		set = {}
		for k in pairs(ns.BLESSINGS) do
			for n in pairs(blessingNames(k)) do set[n] = true end
		end
		names.blessing = set
	end
	return set
end

local function inList(list, id)
	for _, x in ipairs(list or {}) do if x == id then return true end end
	return false
end

-- ---------------------------------------------------------------------------------------------
-- Items

-- name, link, equip slot, icon
function Core.itemInfo(id)
	local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if not (fn and id) then return nil end
	local ok, name, link, _, _, _, _, _, _, loc, icon = pcall(fn, id)
	if not ok then return nil end
	if not icon then icon = ask(C_Item and C_Item.GetItemIconByID, id) or ask(GetItemIcon, id) end
	return name, link, loc, icon
end

function Core.count(id)
	return ask((C_Item and C_Item.GetItemCount) or GetItemCount, id) or 0
end

function Core.minLevel(id)
	local _, _, _, _, min = ask((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
	return type(min) == "number" and min or 0
end
-- What the game refused you to use: [item > slot (the weapon it was for; 0: none)] = your level and that weapon then. It is
-- passed over until one of them is another.
local turnedDown = {}
local function standing(slot) return tostring(ask(UnitLevel, "player")) .. "/" .. tostring(slot and ask(GetInventoryItemID, "player", slot)) end
local function wasRefused(id, slot) return turnedDown[id .. ">" .. (slot or 0)] == standing(slot) end
-- The level an item wants while yours is too low for it; 0: the game refused it. nil: you can use it.
function Core.levelFor(id)
	local level = ask(UnitLevel, "player")
	local min = type(level) == "number" and Core.minLevel(id) or 0
	if min > 0 and min > level then return min end
	return wasRefused(id) and 0 or nil
end
function Core.levelWord(min)
	return min > 0 and L("Seviye ", "Level ") .. min or L("Kullanılmaz", "Not usable")
end

-- the name and ID of an item's Use: spell
function Core.itemSpell(id)
	return ask((C_Item and C_Item.GetItemSpell) or GetItemSpell, id)
end

-- worn: the slot you wear it in
function Core.itemCooldown(id, worn)
	if worn then
		local s, d = ask(GetInventoryItemCooldown, "player", worn)
		if s then return s, d end
	end
	local s, d = ask((C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown, id)
	return s, d
end

-- The lines of an item's tooltip; nil while the game has not loaded it.
local scanTip
local function itemLines(id)
	local out = {}
	if C_TooltipInfo and C_TooltipInfo.GetItemByID then
		local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
		if ok and type(data) == "table" then
			for _, l in ipairs(data.lines or {}) do
				if not secret(l.leftText) and type(l.leftText) == "string" then out[#out + 1] = l.leftText end
			end
		end
	else
		if not scanTip then scanTip = CreateFrame("GameTooltip", "BuffUpForeverScanTip", nil, "GameTooltipTemplate") end
		pcall(function()
			scanTip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
			scanTip:ClearLines()
			scanTip:SetItemByID(id)
			for i = 1, scanTip:NumLines() or 0 do
				local line = _G["BuffUpForeverScanTipTextLeft" .. i]
				local s = line and line:GetText()
				if type(s) == "string" then out[#out + 1] = s end
			end
		end)
	end
	if #out < 2 then
		ask(C_Item and C_Item.RequestLoadItemDataByID, id)
		return nil
	end
	return out
end
-- All of them, lower case
function Core.itemText(id)
	local lines = itemLines(id)
	return lines and Parser.plain(table.concat(lines, "\n")):lower()
end

local fedName -- (asked for once: Who has what compares it with every buff of the whole raid)
function Core.wellFedName()
	fedName = fedName or Core.spellName(ns.WELL_FED_SPELL)
	return fedName or "Well Fed"
end

-- "food", "elixir", "weapon" or nil (nothing you would keep up): see Parser.itemKind. Second: it imbues (a poison, a
-- scroll that imbues: WoW Forever keeps those apart from oils and stones, a weapon has room for both). Third: the kind of
-- weapon it goes on, when it wants one.
local function readKind(id, spell)
	if not spell then return nil end
	local _, _, loc = Core.itemInfo(id)
	if type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_NON_EQUIP" then return nil end -- (gear)
	local t = Core.itemText(id)
	if not t or t:find("teaches you", 1, true) then return nil end -- (a recipe's text holds what it makes)
	local food = spell == Core.spellName(ns.FOOD_SPELL) or spell == "Food"
	local kind, on = Parser.itemKind(t, { food = food, fed = Core.wellFedName():lower(), weapon = type(WEAPON) == "string" and WEAPON:lower() or nil })
	return kind, t:find("use: imbue", 1, true) ~= nil or t:find("poison", 1, true) ~= nil, on
end

-- Read once for each item. The game sends an item's data and text a moment after it is first asked for: until they are
-- whole nothing is kept. Fourth: it is not known yet.
local USE_WORD = (type(ITEM_SPELL_TRIGGER_ONUSE) == "string" and ITEM_SPELL_TRIGGER_ONUSE or "Use:"):lower()
Core.USE_WORD = USE_WORD
-- What an item's Use: does, as its tooltip says it
function Core.useText(id)
	local out = {}
	for _, l in ipairs(itemLines(id) or {}) do
		if Parser.plain(l):lower():find(USE_WORD, 1, true) == 1 then out[#out + 1] = l end
	end
	return table.concat(out, "\n")
end
local kinds, tries = {}, {}
function Core.itemKind(id)
	local k = kinds[id]
	if k then return k[1], k[2], k[3] end
	if not Core.itemInfo(id) then
		ask(C_Item and C_Item.RequestLoadItemDataByID, id)
		return nil, false, nil, true
	end
	local spell = Core.itemSpell(id)
	local kind, imbues, on = readKind(id, spell)
	if spell and not kind and not (Core.itemText(id) or ""):find(USE_WORD, 1, true) then
		tries[id] = (tries[id] or 0) + 1
		if tries[id] < 10 then return nil, false, nil, true end
	end
	local text = Core.itemText(id)
	local drinks = Parser.sits(text) and Parser.mana(text) ~= nil or spell ~= nil and spell == Core.spellName(ns.DRINK_SPELL)
	local eats = spell ~= nil and spell == Core.spellName(ns.FOOD_SPELL) -- (a plain food, also where its text is in another language)
	kinds[id] = { kind, imbues, on, kind == "food" or drinks or eats or Parser.sits(text), drinks }
	return kind, imbues, on
end

-- Do you sit down to use it?
function Core.sits(id)
	if not kinds[id] then Core.itemKind(id) end
	return kinds[id] ~= nil and kinds[id][4]
end

-- Does it give your mana back while you sit? (A water; a food that gives both.)
function Core.drinks(id)
	return Core.sits(id) and kinds[id][5]
end

-- Does it go on the weapon you hold in this slot? on: "staff", "dagger"... (nil or another word: on any; the game's tables)
local SUBCLASS = { sharp = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true }, blunt = { [4] = true, [5] = true, [10] = true, [13] = true },
	staff = { [10] = true }, dagger = { [15] = true }, sword = { [7] = true, [8] = true }, axe = { [0] = true, [1] = true },
	mace = { [4] = true, [5] = true }, polearm = { [6] = true } }
local function goesOn(on, slot)
	local set = on and SUBCLASS[on]
	if not set then return true end
	local held = ask(GetInventoryItemID, "player", slot)
	local of = held and ask(function() return (select(7, ((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant)(held))) end)
	return type(of) ~= "number" or set[of] == true
end

-- Has an oil, a stone... of your list no weapon of yours to go on? (A Weightstone with a sword in hand; or the game refused it.)
function Core.noWeaponFor(it)
	if it.kind ~= "weapon" then return false end
	local _, _, on = Core.itemKind(it.id)
	for hand = 1, 2 do
		local slot = hand == 1 and 16 or 17
		if (it.hand == nil or it.hand == hand) and ask(GetInventoryItemID, "player", slot) and (hand == 1 or Core.offHandWeapon())
			and goesOn(on, slot) and not wasRefused(it.id, slot) then return false end
	end
	return true
end
-- Is it passed over now?
function Core.unfit(it) return Core.levelFor(it.id) ~= nil or Core.noWeaponFor(it) end

-- Each item in your bags once
local function eachBagItem(fn)
	local had = {}
	local slots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
	local at = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
	for bag = 0, (NUM_BAG_SLOTS or 4) do
		for slot = 1, ask(slots, bag) or 0 do
			local id = ask(at, bag, slot)
			if id and not had[id] then
				had[id] = true
				fn(id)
			end
		end
	end
end

Core.eachBagItem = eachBagItem

-- Are the items' texts in English? What a food gives and how long an elixir lasts is read from them.
function Core.english()
	local l = ask(GetLocale)
	return type(l) ~= "string" or l:find("^en") ~= nil or l == "trTR"
end

-- The buff foods in your bags: { id, spell = the ID of its Use:, rank = how good it is for your class, min = its level },
-- and the plain waters and foods: { id, min, gives = how much mana or health it gives back, conjured = }.
-- Read again when the bags change (Core.bagsTouched), or 2 seconds later when an item was not known yet.
local foods, foodsLate, waters, meals
local sitting = {} -- [the spell of a food or drink seen in your bags] = "food", "drink" or "both": the buff while you eat or drink it
local CONJURED = (type(ITEM_CONJURED) == "string" and ITEM_CONJURED or "Conjured Item"):lower()
function Core.bagsTouched() foods = nil end
-- What an item is to eat or drink: { id, min, food = true (a buff food), meal = true (a plain one) or neither (a water), ... }, false: nothing. Second: not known yet.
local function edible(id)
	local kind, _, _, late = Core.itemKind(id)
	local use, spell = Core.itemSpell(id)
	if not (use and Core.sits(id)) then return false, late end
	local drinks = Core.drinks(id)
	local text = Core.itemText(id)
	sitting[use] = not drinks and "food" or (text or ""):find("%f[%a]eating%f[%A]") and "both" or "drink"
	if kind ~= "food" and kind then return false, late or not text end
	local out = { id = id, spell = spell, min = Core.minLevel(id), conjured = (text or ""):find(CONJURED, 1, true) ~= nil }
	if kind == "food" then
		out.food, out.rank = true, Parser.foodRank(text, ns.FOOD_STATS, ns.FOOD_WEIGHTS[Core.playerClass()])
	end
	out.meal = not out.food and sitting[use] ~= "drink"
	out.gives = ((out.food or out.meal) and Parser.meal or Parser.mana)(text) or 0
	return out, late or not text
end
local edibles = {} -- [item] = what edible() said, once it is known (its text does not change: read once, not with each loot)
local function bagFoods()
	if foods and not (foodsLate and GetTime() >= foodsLate) then return foods end
	foods, waters, meals, foodsLate = {}, {}, {}, nil
	eachBagItem(function(id)
		local e, late = edibles[id], nil
		if e == nil then
			e, late = edible(id)
			if late then foodsLate = GetTime() + 2 else edibles[id] = e end
		end
		if e then
			local list = e.food and foods or e.meal and meals or waters
			list[#list + 1] = e
		end
	end)
	return foods
end

-- The food to offer when your list has none in the bags: the one you ate last, else the best there for your class (of
-- two as good the higher level one) that you are high enough for. nil: none.
function Core.bagFood()
	local best
	for _, f in ipairs(bagFoods()) do
		if not Core.levelFor(f.id) then
			if f.id == db.lastFood then return f.id end
			if (f.rank > 0 or not Core.english()) and (not best or f.rank > best.rank or (f.rank == best.rank and f.min > best.min)) then best = f end
		end
	end
	return best and best.id
end

-- The one that gives the most back, of two as good the conjured one. nil: none you can eat or drink.
local function bestOf(list)
	local best
	local function better(a, b)
		if a.gives ~= b.gives then return a.gives > b.gives end
		if a.min ~= b.min then return a.min > b.min end
		return a.conjured and not b.conjured
	end
	for _, w in ipairs(list) do
		if not Core.levelFor(w.id) and (not best or better(w, best)) then best = w end
	end
	return best and best.id
end
function Core.bagWater()
	bagFoods()
	return bestOf(waters)
end
-- The food for your health: the best plain one, with none of those a buff food. Second: is it a plain one?
function Core.bagMeal()
	bagFoods()
	local id = bestOf(meals)
	if id then return id, true end
	return Core.bagFood() or bestOf(foods), false
end

-- Is your health under half (ns.MEAL_AT)? WoW Forever hides it. There the game's own red flash at the edges of the screen
-- tells (it comes at about a third), and a health that has not moved for STILL seconds is full: out of a fight some always
-- comes back by itself. nil: between those, not to be known.
local STILL, moved, flowed = 10, 0, 0 -- moved: when your health last did; flowed: your mana
do
	local f = CreateFrame("Frame")
	for _, e in ipairs({ "UNIT_HEALTH", "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT" }) do pcall(f.RegisterUnitEvent, f, e, "player") end
	f:SetScript("OnEvent", function(_, event, _, power)
		if event == "UNIT_HEALTH" then moved = GetTime() elseif secret(power) or power == nil or power == "MANA" then flowed = GetTime() end
	end)
end
function Core.lowHealth()
	local have, most = ask(UnitHealth, "player"), ask(UnitHealthMax, "player")
	if type(have) == "number" and type(most) == "number" then return have < most * ns.MEAL_AT end
	local flash = _G.LowHealthFrame
	if type(flash) == "table" and yes(ask(flash.IsShown, flash)) then return true end
	if GetTime() - moved > STILL then return false end
	return nil
end

-- Is there mana to drink for? Where the game hides how much you have: yes, for a class that has any.
local NO_MANA = { WARRIOR = true, ROGUE = true }
function Core.thirsty()
	if NO_MANA[Core.playerClass()] then return false end
	local have, most = ask(UnitPower, "player", 0), ask(UnitPowerMax, "player", 0)
	if type(have) ~= "number" or type(most) ~= "number" then return true end
	return have < most
end

-- Is your mana low: a fifth or less, the game's own mark for its "Low Mana" warning? WoW Forever hides how much you have.
-- There that warning tells (the game's floating combat text, when it is on), and your spells do: the game says whether you
-- have the mana for one, so with none for a spell that takes a fifth or less of it all, it is low. Second: was it down to
-- a twentieth (EMPTY)? From then until it is no longer low you drink first, before any buff. Third: may it be low all the same?
-- So long as no spell of yours was refused for its mana (proved; the dearest one is, soon) we do not know that the game tells, nor
-- where it hides how much you can have: then it shows the water's button itself (guess), while your mana moves.
local LOW, EMPTY, MANY, HOLD = ns.WATER_AT, 0.05, 15, 20 -- MANY: so many spells are asked (the game says nothing of a portal's mana with no rune in the bags); HOLD: seconds it counts as low after (what comes back by itself does not take the water away)
local dear -- { most = all your mana, low, empty = the dearest spells you know that take LOW (EMPTY) of it or less }
local lowTill, emptied, proved = 0, false, false
local function dearSpells(most)
	if dear and dear.most == most and dear.empty[1] then return dear end -- (none: looked for again, Clearcasting makes them all free)
	dear = { most = most, low = {}, empty = {}, top = {} }
	local book, bank = C_SpellBook or {}, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
	local all = {}
	for line = 1, ask(book.GetNumSpellBookSkillLines) or 0 do
		local info = ask(book.GetSpellBookSkillLineInfo, line)
		local from, n = type(info) == "table" and info.itemIndexOffset or 0, type(info) == "table" and info.numSpellBookItems or 0
		for slot = from + 1, from + n do
			local it = ask(book.GetSpellBookItemInfo, slot, bank)
			local id = type(it) == "table" and not it.isPassive and not it.isOffSpec and it.spellID
			local costs = id and ask(C_Spell and C_Spell.GetSpellPowerCost, id)
			for _, c in ipairs(type(costs) == "table" and costs or {}) do
				if not secret(c.cost) and c.type == 0 and c.cost > 0 then all[#all + 1] = { id = id, cost = c.cost } end
			end
		end
	end
	table.sort(all, function(a, b) return a.cost > b.cost end)
	for i = 1, math.min(#all, 5) do dear.top[i] = all[i].id end
	for _, s in ipairs(all) do
		if s.cost <= most * LOW and #dear.low < MANY then dear.low[#dear.low + 1] = s.id end
		if s.cost <= most * EMPTY and #dear.empty < MANY then dear.empty[#dear.empty + 1] = s.id end
	end
	if not dear.empty[1] and all[1] then dear.empty[1] = all[#all].id end -- (none that cheap: not even your cheapest)
	return dear
end
local function warned()
	local f = _G.CombatText
	if type(f) ~= "table" or not yes(ask(f.IsEventRegistered, f, "UNIT_POWER_UPDATE")) then return false end
	return not secret(f.lowMana) and f.lowMana ~= nil and f.lowMana ~= false
end
function Core.lowMana()
	if NO_MANA[Core.playerClass()] then return false end
	local have, most = ask(UnitPower, "player", 0), ask(UnitPowerMax, "player", 0)
	local low, empty, known = false, false, type(have) == "number"
	if type(most) == "number" and most > 0 then
		if type(have) == "number" then
			low, empty = have <= most * LOW, have <= most * EMPTY
		else
			local spells = dearSpells(most)
			for _, id in ipairs(spells.empty) do empty = empty or Core.noPower({ spell = id }) end
			low = empty or warned()
			for _, id in ipairs(low and {} or spells.low) do low = low or Core.noPower({ spell = id }) end
			proved = proved or low
			for _, id in ipairs(proved and {} or spells.top) do proved = proved or Core.noPower({ spell = id }) end
			known = proved and spells.low[1] ~= nil
		end
	end
	emptied = low and (emptied or empty) -- (a potion, Evocation: at once no more)
	if low then lowTill = GetTime() + HOLD end
	local is = GetTime() < lowTill
	return is, emptied, not is and not known and GetTime() - flowed <= STILL
end
-- Where the game hides it, for the report: all your mana, and the spells that tell of a low one
function Core.manaReport()
	local most = ask(UnitPowerMax, "player", 0)
	if type(most) ~= "number" then return L("hepsi de gizli", "all of it hidden too") end
	local spells, short = dearSpells(most), 0
	for _, id in ipairs(spells.low) do if Core.noPower({ spell = id }) then short = short + 1 end end
	return most .. ", " .. short .. "/" .. #spells.low .. (proved and "" or " ?")
end

-- Are you eating or drinking? (Any cast would have you stand up.) Second and third: which of them. satTill: you are for
-- that long, the buff not seen: it takes a moment to come, and where the game hides it (a battleground) only your use of
-- the food tells.
local satTill = { food = 0, drink = 0 }
local function seatFood(name) -- "food", "drink", "both" or nil
	if Core.namesOf("drink", { ns.DRINK_SPELL })[name] or name:find("%f[%a]Drink$") then return "drink" end
	return sitting[name] or ((Core.namesOf("meal", { ns.FOOD_SPELL })[name] or name:find("%f[%a]Food$")) and "food") or nil
end
local function seated(what, seconds)
	for _, k in ipairs({ "food", "drink" }) do if what == k or what == "both" then satTill[k] = GetTime() + seconds end end
end
function Core.eating(me)
	local now = GetTime()
	local on = { food = now < satTill.food, drink = now < satTill.drink }
	local s = me and not Core.hidden() and Core.auras(me)
	if s then
		bagFoods()
		for _, e in ipairs(s.list) do -- (short ones only: some foods give a buff of the same name)
			local what = e.name and e.exp > now and (e.dur or 0) <= 60 and seatFood(e.name)
			if what then on[what] = true end
		end
	end
	local eats, drinks = on.food or on.both or false, on.drink or on.both or false
	return eats or drinks, eats, drinks
end
function Core.stoodUp() satTill.food, satTill.drink = 0, 0 end

-- A weapon in the off hand: not a shield, a book or an orb (nothing goes on those).
function Core.offHandWeapon()
	local id = ask(GetInventoryItemID, "player", 17)
	if not id then return false end
	local _, _, loc = Core.itemInfo(id)
	return loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND"
end

-- The temporary enchants on a weapon (hand: 1 main, 2 off): a list of { left = seconds, imbue = true (a shaman's, a
-- poison), false (an oil, a stone), nil (not known: Classic Era) }; nil when the game does not say.
function Core.weaponEnchants(hand)
	if C_Item and C_Item.GetWeaponEnchantInfo then
		local ok, list = pcall(C_Item.GetWeaponEnchantInfo, hand - 1) -- (Enum.WeaponSlot: MainHand 0, OffHand 1)
		if ok and type(list) == "table" and not secret(list) then
			local out = {}
			for _, e in ipairs(list) do
				if type(e) == "table" and not secret(e.hasEnchant) and e.hasEnchant and not secret(e.timeLeft) and type(e.timeLeft) == "number" then
					local kind = not secret(e.enchantType) and e.enchantType or nil -- (Enum.ItemEnchantType: Temporary 2, Imbue 3)
					out[#out + 1] = { left = e.timeLeft / 1000, imbue = kind and kind == 3 }
				end
			end
			return out
		end
	end
	if GetWeaponEnchantInfo then
		local ok, has1, left1, _, _, has2, left2 = pcall(GetWeaponEnchantInfo)
		if not ok then return nil end
		local has, left = has1, left1
		if hand == 2 then has, left = has2, left2 end
		if secret(has) or secret(left) then return nil end
		if has and type(left) == "number" then return { { left = left / 1000 } } end
		return {}
	end
	return nil
end

-- A weapon has one place for an imbue (a poison, a scroll) and, on WoW Forever, another for an oil or a stone. What goes
-- to the same place wipes what is there.
local function imbuesOf(id)
	if db.itemImbues[id] ~= nil then return db.itemImbues[id] end
	return select(2, Core.itemKind(id)) and true or false
end
local function placeOf(hand, imbues) return hand .. (imbues and Core.isForever() and " imbue" or "") end

-- How long what is in that place of a weapon lasts; nil: nothing is. Second: the game says.
local function enchantLeft(hand, imbues)
	local list = Core.weaponEnchants(hand)
	if not list then return nil, false end
	local left
	for _, e in ipairs(list) do
		if e.imbue == nil or e.imbue == imbues then left = math.max(left or 0, e.left) end
	end
	return left, true
end

-- Putting an item on a weapon takes 3 seconds. From the start of that cast until its enchant is seen nothing is offered
-- for its place: the game queues a press near the cast's end, and the second one would wipe the first.
local coats = {} -- [place] = { id = the item, imbues, guid, till, had, other = what was left in its place and the other one, done = it went off }
local aimed      -- the item one of our buttons was last asked to put on a weapon: { id, hand, time }

-- The cast of an item you track for your weapon started (done: went off)
local function coat(name, spellID, guid, done)
	local item
	for _, it in ipairs(db.items) do
		local spell, id = Core.itemSpell(it.id)
		if it.kind == "weapon" and spell and (id == spellID or spell == name) then
			item = it.id
			break
		end
	end
	if not item then return end
	local now, found = GetTime(), false
	for _, c in pairs(coats) do
		if done and c.id == item and not c.done then c.done, c.till, found = true, now + 3, true end
	end
	if found then return end
	local only = aimed and aimed.id == item and now - aimed.time < 5 and aimed.hand or nil -- (used elsewhere: either hand)
	local imbues = imbuesOf(item)
	for hand = only or 1, only or 2 do
		coats[placeOf(hand, imbues)] = { id = item, imbues = imbues, guid = guid, till = now + (done and 3 or 5), done = done,
			had = enchantLeft(hand, imbues), other = enchantLeft(hand, not imbues) }
	end
end

-- That cast was broken off: offered again
local function uncoat(guid)
	for place, c in pairs(coats) do
		if not c.done and c.guid == guid then coats[place] = nil end
	end
end

-- Is something being put there now? Until the game shows it in its place; when it turns up in the other one instead, that
-- is remembered for the item.
local function coating(hand, imbues)
	local place = placeOf(hand, imbues)
	local c = coats[place]
	if not c then return false end
	local left = c.done and enchantLeft(hand, c.imbues) or nil
	if left and left > (c.had or 0) + 1 then
		coats[place] = nil
		return false
	end
	if GetTime() <= c.till then return true end
	coats[place] = nil
	local there = c.done and not left and enchantLeft(hand, not c.imbues) or nil
	if there and there > (c.other or 0) + 1 then db.itemImbues[c.id] = not c.imbues end
	return false
end

-- The item above entry i of your list that goes to the same place: i waits until that one is not in your bags. (One you
-- cannot use now keeps nothing waiting.)
function Core.spareOf(i)
	local it = db.items[i]
	if not it or it.kind ~= "weapon" or Core.unfit(it) then return nil end
	for k = 1, i - 1 do
		local o = db.items[k]
		if o.kind == "weapon" and not Core.unfit(o) and (o.hand == nil or it.hand == nil or o.hand == it.hand) and placeOf(1, imbuesOf(o.id)) == placeOf(1, imbuesOf(it.id)) then
			return o.id
		end
	end
	return nil
end

-- ---------------------------------------------------------------------------------------------
-- You and your group

local roster -- a list of { unit, key (its GUID), class, sub (its raid group), name }; you first. nil: to be read again
local incomplete -- the game has not told someone's class yet: asked again at the next look
local byUnit = {}
local stale = {}   -- [member's key] = true: something changed on them since their buffs were read
local touched = {} -- [unit] = time: something changed on them just now, or while the group is to be read again

local plans -- which paladin gives each class what (Core.blessPlan), made again after a change
-- The group changed. It is read again by whoever asks for it next, the next look at the latest: as a raid forms the game
-- tells of it many times in a row. What changed on a unit a moment before may be on who has that unit now.
function Core.forgetGroup()
	if roster then
		local now = GetTime()
		for unit, at in pairs(touched) do if now - at > 0.5 then touched[unit] = nil end end
	end
	roster, plans = nil, nil
end

function Core.inRaid() return yes(ask(IsInRaid)) end

local function member(unit, sub)
	local guid = ask(UnitGUID, unit)
	local _, class = ask(UnitClass, unit)
	return { unit = unit, key = guid or unit, class = class, sub = sub or 1, name = ask(UnitName, unit), me = unit == "player" or nil }
end

function Core.group()
	if roster then return roster end
	local had = {}
	for unit, m in pairs(byUnit) do
		had[m.key] = true
		if touched[unit] then stale[m.key] = true end -- (they may have been read from a unit that was someone else by then)
	end
	roster, byUnit = { member("player") }, {}
	incomplete = false
	if Core.inRaid() then
		for i = 1, 40 do
			local u = "raid" .. i
			if yes(ask(UnitExists, u)) then
				local _, _, sub = ask(GetRaidRosterInfo, i)
				local role = ask(function() return (select(10, GetRaidRosterInfo(i))) end)
				if yes(ask(UnitIsUnit, u, "player")) then
					roster[1].sub = sub or 1
					byUnit[u] = roster[1]
				else
					roster[#roster + 1] = member(u, sub)
				end
				byUnit[u] = byUnit[u] or roster[#roster]
				byUnit[u].tank = role == "MAINTANK" or nil -- (no Salvation for them)
			end
		end
	else
		for i = 1, 4 do
			local u = "party" .. i
			if yes(ask(UnitExists, u)) then roster[#roster + 1] = member(u) end
		end
	end
	for _, m in ipairs(roster) do
		byUnit[m.unit] = m
		if not m.class then incomplete = true end
	end
	-- The others' buffs need no new reading. Someone new may have been here before: what was seen of them is old.
	for unit, m in pairs(byUnit) do
		if touched[unit] or not had[m.key] or m.key == m.unit then stale[m.key] = true end
	end
	touched = {}
	return roster
end

-- The member a unit token stands for (nil: not in the group)
function Core.memberOf(unit)
	Core.group()
	return byUnit[unit]
end

-- Alive and online
local function buffable(m)
	if yes(ask(UnitIsDeadOrGhost, m.unit)) then return false end
	if not m.me and ask(UnitIsConnected, m.unit) == false then return false end
	return m.class ~= nil
end

-- Near enough for the game to know their buffs (about 100 yards)
function Core.visible(m)
	return m.me or ask(UnitIsVisible, m.unit) ~= false
end

-- Within reach of the spell (by name) now? (Not known: yes; the game says it if not.)
local behind = {} -- [member's key] = time: the game said they are behind a wall or too far: not within reach until then
function Core.canReach(spell, m)
	if m.me then return true end
	if not Core.visible(m) or (behind[m.key] or 0) > GetTime() then return false end
	local r = ask((C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange, spell, m.unit)
	if yes(r) then return true elseif r == false or r == 0 then return false end
	local near, checked = ask(UnitInRange, m.unit)
	if checked then return near and true or false end
	return true
end

-- Is a unit within a spell's reach? nil: the game does not say.
function Core.spellReaches(id, unit)
	local r = ask((C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange, C_Spell and C_Spell.IsSpellInRange and id or Core.spellName(id), unit)
	if yes(r) then return true elseif r == false or r == 0 then return false end
end

local function levelOf(m)
	return ask(UnitEffectiveLevel, m.unit) or ask(UnitLevel, m.unit)
end

-- Are you the only one of your class in the group?
local function onlyOne()
	local mine, n = Core.playerClass(), 0
	for _, m in ipairs(Core.group()) do if m.class == mine then n = n + 1 end end
	return n < 2
end

-- ---------------------------------------------------------------------------------------------
-- Auras. One look at each member is kept until something changes on them (UNIT_AURA): in a raid most looks are saved.

local seen = {}    -- [member's key] = { name = { [buff name] = aura }, id = { [spell ID] = aura }, list = { auras } };
                   -- sure: you died, all was gone then; partial: only your own casts are in it
local away = {}    -- [member's key] = true: too far for the game to know their buffs (another zone)
local recent = {}  -- [member's key] = { [buff name] = time }: you cast it on them just now, its aura is on the way
local blocked = {} -- [member's key .. "|" .. buff, or which blessing] = time: the game refused it (a stronger one is on them)
local petDead = 0  -- until then your pet is dead and gone from sight: the game said so when you called it

-- Did the game refuse it on this member a while ago? (kind: that blessing; the others may still land)
local function refused(b, m, kind)
	local t = blocked[m.key .. "|" .. (kind or b.key)]
	return t ~= nil and t > GetTime()
end

-- Does the game hide auras now? (WoW Forever: in a fight, and in a battleground all along.)
function Core.hidden()
	return yes(ask(C_Secrets and C_Secrets.ShouldAurasBeSecret))
end

local function readAuras(unit)
	local s = { name = {}, id = {}, list = {} }
	local shares = Core.playerClass() == "PALADIN" -- (only they ask whose it is)
	local function key(src) return shares and src and (byUnit[src] and byUnit[src].key or ask(UnitGUID, src)) or nil end
	for i = 1, 60 do
		local e
		if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
			local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
			if not ok then return nil end
			local whole = secret(a)
			if not whole and type(a) ~= "table" then break end
			if whole or secret(a.name) then
				if Core.hidden() then return nil end -- (else only this one is hidden: passed over)
			else
				-- by whom: "player", another unit, or nil when they are not around (isFromPlayerOrPlayerPet says any player).
				-- Kept as their key: the unit is someone else once the group changes.
				local src = a.sourceUnit
				e = { name = a.name, id = not secret(a.spellId) and a.spellId or nil, icon = not secret(a.icon) and a.icon or nil,
					exp = not secret(a.expirationTime) and a.expirationTime or 0, dur = not secret(a.duration) and a.duration or 0,
					mine = secret(src) or src == "player", by = not secret(src) and key(src) or nil }
				local p = a.points
				if type(p) == "table" and not secret(p) and not secret(p[1]) then e.points = p[1] end
			end
		elseif UnitBuff then
			local ok, n, icon, _, _, dur, exp, src, _, _, id = pcall(UnitBuff, unit, i)
			if not ok or secret(n) then return nil end
			if n == nil then break end
			e = { name = n, id = id, icon = icon, exp = exp or 0, dur = dur or 0, mine = src == "player", by = key(src) }
		else
			return nil
		end
		if e and type(e.name) == "string" then
			local old = s.name[e.name]
			if not old or (e.mine and not old.mine) then s.name[e.name] = e end
			if e.id then s.id[e.id] = e end
			s.list[#s.list + 1] = e
		end
	end
	return s
end

-- The last look at a member's buffs, a new one when something changed and the game lets us. nil: never seen. One in
-- another zone has none as far as the game tells: not read then, and read again once they are back.
function Core.auras(m)
	local s = seen[m.key]
	if not Core.visible(m) then
		away[m.key] = true
		return s
	end
	if away[m.key] then away[m.key], stale[m.key] = nil, true end
	if s and not stale[m.key] then return s end
	if Core.hidden() then return s end
	local fresh = readAuras(m.unit)
	if not fresh then return s end
	seen[m.key], stale[m.key] = fresh, nil
	for n, e in pairs(fresh.name) do
		if e.mine and type(e.dur) == "number" and e.dur >= 60 then db.lasts[n] = e.dur end -- (for noteOn)
	end
	return fresh
end

-- Something changed on a unit. Is it you or one of your group?
function Core.changed(unit)
	local m = byUnit[unit]
	if roster and not m then return false end
	touched[unit] = GetTime() -- (the unit may be someone else by now)
	if roster then stale[m.key] = true end
	return true
end

function Core.forgetAuras()
	for k in pairs(seen) do stale[k] = true end
end

-- The aura of any of the names (a set) on m, and whether its buffs are known at all. mine: only one you cast.
-- real: only what is seen on m, with its time, not one on its way.
local JUST = { exp = 0, dur = 0, mine = true } -- (on its way)
function Core.find(m, set, mine, real)
	local now = GetTime()
	local r = not real and recent[m.key]
	if r then
		for n, t in pairs(r) do
			if t <= now then r[n] = nil elseif set[n] then return JUST, true end
		end
	end
	local s = Core.auras(m)
	if not s then return nil, false end
	local best
	for n in pairs(set) do
		local e = s.name[n]
		if e and (e.mine or not mine) and (e.exp == 0 or e.exp > now) and (not best or (best.exp ~= 0 and (e.exp == 0 or e.exp > best.exp))) then
			best = e
		end
	end
	return best, best ~= nil or not s.partial
end

-- Is one of the names (a set) the stance you are in? (A paladin's auras are stances; the game says which one is on also
-- where it hides the buffs.) nil: no such stances.
function Core.inForm(set)
	local n = ask(GetNumShapeshiftForms)
	if type(n) ~= "number" or n < 1 then return nil end
	for i = 1, n do
		local _, active, _, id = ask(GetShapeshiftFormInfo, i)
		if yes(active) and type(id) == "number" and set[Core.spellName(id) or ""] then return true end
	end
	return false
end

-- Seconds left on an aura; nil: it has no end.
local function leftOf(e)
	if not e or type(e.exp) ~= "number" or e.exp == 0 then return nil end
	return e.exp - GetTime()
end
Core.leftOf = leftOf

local function soon(left, dur) return Parser.soon(left, dur, db.soon) end

-- You cast a buff on m: until its aura can be seen (a moment later, or after the fight) it counts as on them.
local function noteOn(m, name, id)
	local now = GetTime()
	recent[m.key] = recent[m.key] or {}
	recent[m.key][name] = now + 1.5
	if Core.hidden() then
		local s = seen[m.key]
		if not s then
			s = { name = {}, id = {}, list = {}, partial = true }
			seen[m.key] = s
		end
		local dur = db.lasts[name] or 1800
		local e = { name = name, id = id, icon = Core.spellIcon(id), exp = now + dur, dur = dur, mine = true }
		s.name[name] = e
		if id then s.id[id] = e end
	end
end

-- 0.1.8 and before kept how long every buff on anyone lasts. noteOn asks only for your class's buffs and what you track.
-- While the game does not tell yet what one of those does, nothing is dropped.
local function cleanLasts()
	local keep = {}
	for _, b in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do
		for n in pairs(b.blessing and blessingNames() or buffNames(b)) do keep[n] = true end
	end
	for _, it in ipairs(db.items) do
		local spell = Core.itemSpell(it.id)
		if not spell then return end
		keep[spell] = true
	end
	for n in pairs(db.lasts) do if not keep[n] then db.lasts[n] = nil end end
end

-- You died: your buffs are gone (the game may be hiding that).
function Core.died()
	local m = Core.group()[1]
	recent[m.key] = nil
	if Core.hidden() then seen[m.key] = { name = {}, id = {}, list = {}, sure = true } else stale[m.key] = true end
end

-- ---------------------------------------------------------------------------------------------
-- Which buffs

-- Does a buff come on the screen? Each one has its check box; the situational ones (off) start off.
local function ticked(b)
	local v = db.track[b.key]
	if v == nil then return not b.off end
	return v
end
-- Of the buffs that take each other's place (b.apart), only the first one ticked counts.
function Core.wanted(b)
	if not ticked(b) then return false end
	if b.apart then
		for _, o in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do
			if o == b then break end
			if o.apart == b.apart and ticked(o) then return false end
		end
	end
	return true
end
-- Tick one, or take its tick off: ticking one of those that take each other's place takes it off the others.
function Core.track(b, on)
	db.track[b.key] = on
	if not (on and b.apart) then return end
	for _, o in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do
		if o ~= b and o.apart == b.apart then db.track[o.key] = false end
	end
end

-- The class's buffs you can have here: not another race's, not a passive one. all: the ones you have not learned too.
function Core.classBuffs(all)
	local out = {}
	local _, race = ask(UnitRace, "player")
	for _, b in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do
		if (not b.race or b.race == race) and not (b.spell and Core.passiveSpell(b.spell)) and (all or b.blessing or Core.buffSpell(b)) then
			out[#out + 1] = b
		end
	end
	return out
end

function Core.buffLabel(b)
	if b.label then return L(b.label[1], b.label[2]) end
	return Core.spellName(b.spell) or "?"
end

-- The highest rank you know of something to carry (its place in b.carry), and whether one that counts is in your bags: of
-- that rank, or for what a spell makes (a Healthstone another warlock gave you) of a higher one too.
function Core.carryRank(b)
	if not b.ranks then
		b.ranks = {}
		for n, row in ipairs(b.carry) do b.ranks[n] = row[1] end
	end
	return Core.topIndex(b.ranks)
end
function Core.carried(b)
	local n = Core.carryRank(b)
	for k = n or 1, n and (b.make and #b.carry or n) or 0 do
		for i = 2, #b.carry[k] do
			if Core.count(b.carry[k][i]) > 0 then return true end
		end
	end
	return false
end

-- The spell of a buff you would cast now: of a family (an armor, an aura, an aspect, an imbue, a demon) the one you
-- used last (db.pick), else the first you know.
function Core.buffSpell(b)
	if b.carry then
		local n = Core.carryRank(b)
		return n and b.carry[n][1] or nil
	end
	if b.spell then return Core.knowsSpell(b.spell) and b.spell or nil end
	local pick = db.pick[b.key]
	if pick and inList(b.family, pick) and Core.knowsSpell(pick) then return pick end
	for _, id in ipairs(b.prefer or b.family or {}) do
		if Core.knowsSpell(id) then return id end
	end
	return nil
end

local function notePick(b, name)
	for _, id in ipairs(b.family or {}) do
		if Core.spellName(id) == name and not inList(b.travel, id) then db.pick[b.key] = id end -- (Cheetah: not one to keep on)
	end
end

-- ---------------------------------------------------------------------------------------------
-- Paladins who agree on the blessings. Each tells the others of the group, in messages only the addon sees, which
-- blessings they know and which ones they chose (Parser.packShare). From that each one's addon makes the same plan
-- (Parser.shareBlessings): nobody leads, and nobody has to set anything. Paladins without the addon are not in it:
-- what they give is seen on the members. The game takes no messages at times (WoW Forever: a battleground, a boss fight,
-- perhaps all of a dungeon): then the last thing told counts, for you as for the others, until you can tell again.
-- The plan is for who has no blessing yet. One that is on them stays, whoever gave it, and the others go around it: nobody
-- waits for a paladin who is away from the keyboard, and nobody casts again only because someone joined (but nextBlessing).
-- Those who use PallyPower are in the plan too, through its own messages: what it says they give stays theirs, whatever
-- the others do. They see what you know and give, and a leader of theirs can give you a blessing for a class.

local PREFIX = "BuffUpForever"
local heard = {}  -- [member's key] = what that paladin told
local toldTo = {} -- [member's key] = true: that paladin was in the group when you told last
local told, mine  -- what you told last: the message, and what it says
local answer      -- someone asked
local telling     -- a timer is on its way to tell
local locked      -- the game took no messages at the last look
local again       -- it does again: what the others told in the meantime may be lost, so they are asked
local pally = { rows = {}, at = {} } -- PallyPower. rows: [member's key] = what it told of that paladin (fixed); at: [class] =
                  -- when yours was assigned; told: what it has of you; asked, answer, timer, quiet, runs (you use it too)

-- The points you have in a talent (the spell of each point)
local function points(talent)
	for i = #(talent or {}), 1, -1 do if Core.spellKnown(talent[i]) then return i end end
	return 0
end

-- The blessing a leader assigned to you for a class with PallyPower
function Core.assigned(class)
	local v = db.share and db.assigned[class]
	return v and ns.BLESSINGS[v] and Core.knowsSpell(ns.BLESSINGS[v].spell) and v or nil
end

-- What is set for a class: what you chose ("none" too), else what was assigned to you. nil: auto.
local function chosen(class)
	local v = db.bless[class]
	if v == "none" or ns.BLESSINGS[v or ""] then return v end
	return Core.assigned(class)
end

-- What you would tell now
local function myShare()
	local s = { id = Core.group()[1].key, on = false, rank = {}, extra = {}, choice = {} }
	for _, b in ipairs(ns.CLASS_BUFFS.PALADIN) do
		if b.blessing and db.share and Core.wanted(b) then s.on = (Core.inRaid() and db.raid or not Core.inRaid() and db.party) and true or false end
	end
	for _, k in ipairs(ns.BLESS_KEYS) do
		local bl = ns.BLESSINGS[k]
		s.rank[k] = Core.knowsSpell(bl.spell) and Core.topIndex(bl.ranks) or 0
		s.extra[k] = points(bl.talent)
	end
	for _, c in ipairs(ns.CLASSES) do s.choice[c] = chosen(c) end
	return s
end

-- What a paladin of the group told, with this addon or with PallyPower
local function shareOf(key)
	local s, row = heard[key], pally.rows[key]
	if row and not (s and s.on) and (not s or next(row.choice)) then return row end
	return s
end

-- The paladins who share now, you among them, always in the same order: { m, key, s }: who told you, was told, and is near.
-- nil: there is nobody to share with. (own: what PallyPower is told of you. Those far away count too, and you alone.)
function Core.sharers(own)
	local me = own or mine
	if not (me and me.on and db.share) then return nil end
	local out = {}
	for _, m in ipairs(Core.group()) do
		local s = m.me and me or shareOf(m.key)
		if s and s.on and (m.me or (s.fixed or toldTo[m.key]) and ask(UnitIsConnected, m.unit) ~= false and (own or Core.visible(m))) then
			out[#out + 1] = { m = m, key = m.key, s = s }
		end
	end
	if #out < 2 and not own then return nil end
	table.sort(out, function(a, b) return a.key < b.key end)
	return out
end

local function makePlans(sharers)
	local out = {}
	for _, c in ipairs(sharers and ns.CLASSES or {}) do
		local pals = {}
		for _, p in ipairs(sharers) do
			local can, pick = {}, p.s.choice[c]
			for k, bl in pairs(ns.BLESSINGS) do
				local rank = math.min(p.s.rank[k] or 0, #bl.ranks)
				if rank > 0 then can[k] = (bl.points and bl.points[rank] or rank) * (1 + (p.s.extra[k] or 0) * (bl.better or 0)) end
			end
			if pick ~= "none" and (pick or not p.s.fixed) then pals[#pals + 1] = { key = p.key, can = can, pick = pick, fixed = p.s.fixed } end
		end
		out[c] = Parser.shareBlessings(pals, ns.BLESS_ORDER[c] or ns.BLESS_ORDER.other)
	end
	return out
end

-- Who gives a class which blessing: { [member's key] = blessing }; nil: you share with nobody.
function Core.blessPlan(class)
	if not plans then plans = makePlans(Core.sharers()) end
	return plans[class or ""]
end

function Core.forgetPlan() plans = nil end -- (a setting changed)

-- Do you share at all, and does that paladin (who may be too far away to count now)? And is it with PallyPower?
function Core.sharing(m)
	local s = mine
	if m then s = shareOf(m.key) end
	return s ~= nil and s.on and db.share, s ~= nil and s.fixed
end

-- Does another paladin of the plan give that blessing to the class?
local function othersGive(plan, kind)
	local me = Core.group()[1].key
	for key, k in pairs(plan or {}) do if k == kind and key ~= me then return true end end
	return false
end

-- The other paladins of the group who are online, as a set of keys; whether one of them is new to you (not told yet), and
-- whether you have not heard from a new one.
local function otherPaladins()
	local set, new, asks = {}, false, false
	for _, m in ipairs(Core.group()) do
		if not m.me and m.class == "PALADIN" and ask(UnitIsConnected, m.unit) ~= false then
			set[m.key] = true
			if not toldTo[m.key] then new, asks = true, asks or not heard[m.key] end
		end
	end
	return set, new, asks
end

-- Where a message to the group goes
local function groupChannel()
	if yes(ask(IsInGroup, LE_PARTY_CATEGORY_INSTANCE or 2)) then return "INSTANCE_CHAT" end
	return Core.inRaid() and "RAID" or "PARTY"
end

-- A message to the group. false: the game takes none now.
local function send(prefix, text)
	if yes(ask(C_ChatInfo.InChatMessagingLockdown)) then return false end
	local ok, r = pcall(C_ChatInfo.SendAddonMessage, prefix, text, groupChannel())
	return ok and (r == nil or r == true or r == 0)
end

-- PallyPower users tell the group as they join it, not when you do: those who are there are asked. Only when there is a
-- paladin who does not answer this addon, and once more (last) when one of them told nothing at all.
local function askPally(last)
	if (pally.asked and not last) or Core.playerClass() ~= "PALADIN" or not db.share then return end
	for _, m in ipairs(Core.group()) do
		if not m.me and m.class == "PALADIN" and not heard[m.key] and not (last and pally.rows[m.key]) and ask(UnitIsConnected, m.unit) ~= false then
			pally.asked = send(ns.PALLY.prefix, "REQ")
			if not last then C_Timer.After(30, function() askPally(true) end) end
			return
		end
	end
end

local function tell()
	telling = nil
	local to, _, asks = otherPaladins()
	if next(to) == nil then return end
	asks = asks or again
	local now = myShare()
	if send(PREFIX, Parser.packShare(now, ns.BLESS_KEYS, ns.CLASSES, asks)) then
		told, mine, toldTo, answer = Parser.packShare(now, ns.BLESS_KEYS, ns.CLASSES), now, to, nil
		if again then pally.asked = nil end
		again = nil
		if asks then C_Timer.After(5, askPally) end
		Core.forgetPlan()
		ns.Buttons.queue()
	else -- (the game takes no messages now)
		telling = true
		C_Timer.After(20, tell)
	end
end

-- Is there something the others do not know: someone new, a change, a question? Looked at each time the buffs are; told
-- a second later, so that many changes go in one message.
local function checkShare()
	plans = nil
	local was = locked
	locked = yes(ask(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown))
	if was and not locked then again = true end
	if telling or Core.playerClass() ~= "PALADIN" or not (C_ChatInfo and C_ChatInfo.SendAddonMessage and C_Timer) then return end
	local to, new = otherPaladins()
	if next(to) == nil or not (new or answer or again or told ~= Parser.packShare(myShare(), ns.BLESS_KEYS, ns.CLASSES)) then return end
	telling = true
	C_Timer.After(1, tell)
end

-- What PallyPower is told of you: what you know, and what you give each class. nil: nothing.
local function pallyText()
	local s, me, row = myShare(), Core.group()[1].key, {}
	if not s.on and not pally.told then return nil end
	for c, plan in pairs(s.on and makePlans(Core.sharers(s)) or {}) do row[c] = plan[me] end
	return Parser.packPally(s, row, ns.PALLY.keys, ns.PALLY.classes)
end

-- Is there someone to tell?
local function pallyNear() return (pally.answer or pally.told or next(pally.rows)) and not pally.runs end

-- Told again when they have something else of you, or when one of them asked: two seconds later, so that many changes go in
-- one message, and not while someone assigns. (PallyPower sends a leader's click two seconds late, and what you tell takes
-- the place of your whole row there: the clicks on their way would be lost.)
local function tellPally()
	pally.timer = nil
	if not pallyNear() then return end -- (you left the group)
	local wait = (pally.quiet or 0) - GetTime()
	if wait > 0 then
		pally.timer = true
		C_Timer.After(wait + 0.1, tellPally)
		return
	end
	local text = pallyText()
	if text and (pally.answer or text ~= pally.told) then
		if not send(ns.PALLY.prefix, text) then
			pally.timer = true
			C_Timer.After(20, tellPally)
			return
		end
		pally.told = text
	end
	pally.answer = nil
end

local function checkPally()
	if pally.timer or not pallyNear() or Core.playerClass() ~= "PALADIN" or not (C_ChatInfo and C_ChatInfo.SendAddonMessage and C_Timer) then return end
	pally.timer = true
	C_Timer.After(2, tellPally)
end

-- A player's whole name as another client writes it: "Name-Realm" on Classic Era (home: the realm when there is none),
-- "Name Surname" on WoW Forever
local function fullName(name, home)
	local who, realm = tostring(name or ""):match("^([^%-]+)%-?(.*)$")
	if not who or Core.isForever() then return who end
	if realm == "" then realm = home or ask(GetRealmName) or "" end
	realm = realm:gsub("[%s%-']", "")
	return who .. "-" .. realm, realm
end

local function memberNamed(name, home)
	local who = fullName(name, home)
	for _, m in ipairs(who and Core.group() or {}) do
		local n = ask(GetUnitName, m.unit, true) or ask(UnitName, m.unit)
		if n and fullName(n) == who then return m end
	end
	return nil
end

-- May they change what others give? As PallyPower has it: nobody leads in a battleground's group.
local function leads(m)
	if groupChannel() == "INSTANCE_CHAT" then return false end
	return yes(ask(UnitIsGroupLeader, m.unit)) or yes(ask(UnitIsGroupAssistant, m.unit))
end

-- What a leader gives you (choice: [class] = blessing, false: none). PallyPower has it of you from now on.
local function assign(choice)
	for c, v in pairs(choice) do
		if (db.assigned[c] or false) ~= v then db.assigned[c], pally.at[c] = v or nil, GetTime() end
	end
	if pally.told then
		pally.told = Parser.changePally(pally.told, choice, ns.PALLY.keys, ns.PALLY.classes)
	else
		pally.answer = true
	end
end

local function onPally(text, sender)
	local msg = Parser.readPally(text, ns.PALLY.keys, ns.PALLY.classes)
	local from = msg and memberNamed(sender)
	if msg then pally.got = (pally.got or 0) + 1 end
	if msg and not from then pally.strange = (pally.strange or 0) + 1 end
	if not from or (from.me and not pally.runs) then return end -- (your own comes back to you)
	local row = pally.rows[from.key]
	if msg.kind == "ask" then
		if not heard[from.key] or row then pally.answer = true end
	elseif msg.kind == "self" then
		if from.me then
			assign(msg.choice)
		elseif from.class == "PALADIN" then
			if not row and not heard[from.key] then pally.answer = true end -- (back in the game: they have nothing of you)
			pally.rows[from.key] = { on = true, fixed = true, rank = msg.rank, extra = msg.extra, choice = {} }
			for c, v in pairs(msg.choice) do pally.rows[from.key].choice[c] = v or nil end
		end
	elseif msg.kind == "free" then
		if row then row.free = msg.yes end
	elseif msg.kind == "clear" then
		if not leads(from) then return end
		for _, r in pairs(pally.rows) do r.choice = {} end
		local none = {}
		for _, c in ipairs(ns.CLASSES) do none[c] = false end
		assign(none)
		pally.quiet = GetTime() + 4
	else
		local to = memberNamed(msg.name, select(2, fullName(sender)))
		local r = to and pally.rows[to.key]
		if not to or not (to == from or leads(from) or r and r.free) then return end
		pally.quiet = GetTime() + 4
		if to.me then assign(msg.choice) elseif r then for c, v in pairs(msg.choice) do r.choice[c] = v or nil end end
	end
	plans = nil
	checkPally() -- (in a fight too)
	ns.Buttons.queue()
end

-- You joined or left a group: what was assigned in the last one is over, and who is here now is asked again
local function forgetPally()
	pally.rows, pally.at, pally.told, pally.asked, pally.answer, plans = {}, {}, nil, nil, nil, nil
	again = true
	for c in pairs(db.assigned) do db.assigned[c] = nil end
end

local function onShare(prefix, text, _, sender)
	if secret(prefix) or secret(text) then return end
	if prefix == ns.PALLY.prefix and not secret(sender) then return onPally(text, sender) end
	if prefix ~= PREFIX then return end
	local s, asks = Parser.readShare(text, ns.BLESS_KEYS, ns.CLASSES)
	if not s then return end
	for _, m in ipairs(Core.group()) do
		if m.key == s.id and m.class == "PALADIN" and not m.me then -- (your own comes back to you)
			heard[m.key], plans = s, nil
			if asks then answer = true end
			ns.Buttons.queue()
		end
	end
end

-- For the report: how the sharing goes (units, no names). strange: messages whose sender was not found in the group.
local function shareLines(add)
	add(L("Paladin paylaşımı: ", "Paladins share: ") .. (db.share and L("açık", "on") or L("kapalı", "off")) .. " · "
		.. (told and L("anlatıldı", "told") or L("anlatılmadı", "not told")) .. (locked and L(" · oyun şu an mesaj almıyor", " · the game takes no messages now") or "")
		.. " · PallyPower: " .. (pally.runs and L("sende de var", "you have it too") or pally.told or "-") .. " · "
		.. L("gelen ", "received ") .. (pally.got or 0) .. L(", tanınmayan ", ", strange ") .. (pally.strange or 0))
	for _, m in ipairs(Core.group()) do
		if not m.me and m.class == "PALADIN" then
			local s, row = heard[m.key], pally.rows[m.key]
			add(m.unit .. ": Buff Up Forever " .. (s and (s.on and "+" or L("kapalı", "off")) or "-") .. " · PallyPower " .. (row and "+" or "-")
				.. (toldTo[m.key] and "" or L(" · ona anlatılmadı", " · not told to them")) .. (Core.visible(m) and "" or L(" · uzakta", " · far away")))
		end
	end
	for _, c in ipairs(ns.CLASSES) do
		local plan, t = Core.blessPlan(c), {}
		for _, m in ipairs(plan and Core.group() or {}) do if plan[m.key] then t[#t + 1] = m.unit .. " " .. ns.BLESSINGS[plan[m.key]].short end end
		local a = Core.assigned(c)
		if #t > 0 or a then add(c .. ": " .. table.concat(t, ", ") .. (a and L(" · atanan ", " · assigned ") .. ns.BLESSINGS[a].short or "")) end
	end
end

-- Those who left are forgotten, with their buffs. And what a paladin told who left or went offline: they may come back with
-- other talents, or without the addon. Half a minute later: on a loading screen the group is not all there for a moment.
local pruning
local function prune()
	if pruning or not C_Timer then return end
	pruning = true
	C_Timer.After(30, function()
		pruning, plans = nil, nil
		local here = {}
		for _, m in ipairs(Core.group()) do here[m.key] = ask(UnitIsConnected, m.unit) ~= false end
		for _, t in ipairs({ heard, toldTo, pally.rows }) do
			for key in pairs(t) do if not here[key] then t[key] = nil end end
		end
		for _, t in ipairs({ seen, stale, away, recent, behind }) do
			for key in pairs(t) do if here[key] == nil then t[key] = nil end end
		end
		if not Core.inRaid() and not yes(ask(IsInGroup)) then forgetPally() end -- (you left while you were offline)
	end)
end

-- The best rank of def you know that lands on a member. nil: none does (they are of too low a level).
local function rankOn(def, m)
	local top = Core.topIndex(def.ranks)
	return top and (m.me and top or Parser.rankFor(def.levels, top, levelOf(m)))
end
-- Is a camp's buff on them that is at least as strong as rank i of def? The game would refuse the cast.
local function campOn(def, m, i)
	local camp = def.camp and ns.CAMP[def.camp]
	local s = camp and def.points and Core.isForever() and seen[m.key]
	local on = s and s.id[camp.aura]
	return on and (on.exp == 0 or on.exp > GetTime())
		and Parser.campStops(type(on.points) == "number" and on.points > 0 and on.points or camp.points, def.points[i]) or false
end
-- Could you give a member that blessing: you know it, it lands on them, and nobody has given it yet?
local function free(m, kind)
	local bl = ns.BLESSINGS[kind]
	if (kind == "salvation" and m.tank) or not Core.knowsSpell(bl.spell) or refused(nil, m, kind) then return false end
	local i = rankOn(bl, m)
	return i ~= nil and not campOn(bl, m, i) and Core.find(m, blessingNames(kind)) == nil
end

-- A paladin's blessing for a member: the one of the plan you share, else the one set for their class, else (auto)
-- the first of what the class wants (ns.BLESS_ORDER) that you know. One that is on them from another paladin, or cannot
-- land, holds no place, also when you chose it: the next one that is missing. nil: none.
function Core.blessingFor(m)
	local class = m.class or ""
	local v = chosen(class) or "auto"
	if v == "none" then return nil end
	local plan = Core.blessPlan(class)
	local yours = plan and plan[Core.group()[1].key]
	local kind = yours
	for _ = 1, 8 do -- yours is on them from someone you share with: you give theirs (that one too: the next one's)
		if not kind then break end
		if free(m, kind) then return kind end
		local e = Core.find(m, blessingNames(kind))
		kind = e and e.by and plan[e.by] or nil
	end
	if plan and yours ~= v or v == "salvation" and m.tank then v = "auto" end
	if v ~= "auto" and free(m, v) then return v end
	for _, kind in ipairs(ns.BLESS_ORDER[class] or ns.BLESS_ORDER.other) do
		if not othersGive(plan, kind) and free(m, kind) then return kind end
	end
	return nil
end

-- One of yours is about to end, and you share with nobody: what comes after it. What is set for the class, on auto Kings
-- (you gave Might before you learned it), and the same one again where that cannot be given.
local function renewed(m, kind)
	local v = chosen(m.class)
	if not v or not Core.knowsSpell(ns.BLESSINGS[v].spell) then v = "kings" end
	return v ~= kind and free(m, v) and v or kind
end
-- One of yours is on a member: the blessing to offer (nil: none, as you set for the class), and whether now (else as it
-- ends). With a plan the same one again, and the one of the plan now only when whoever gives yours by the plan does not give
-- that one in its place: a low level paladin who knows nothing but Might, one who keeps to what PallyPower says. And when you
-- were assigned another one since you cast it (e). Not in a fight: nothing is missing.
local function nextBlessing(m, kind, e, hidden)
	if chosen(m.class) == "none" then return nil, false end
	if not kind or hidden or InCombatLockdown() then return kind, false end
	if kind == "salvation" and m.tank then -- (the greater one lands on the whole class)
		local other = Core.blessingFor(m)
		return other or kind, other ~= nil
	end
	local plan, me, set = Core.blessPlan(m.class), Core.group()[1].key, Core.assigned(m.class)
	if chosen(m.class) ~= set then set = nil end
	local yours = set
	if plan then yours = plan[me] end
	if not yours or yours == kind or Core.find(m, blessingNames(yours)) then return plan and kind or renewed(m, kind), false end
	local at = pally.at[m.class]
	if yours == set and at and type(e.exp) == "number" and type(e.dur) == "number" and e.exp > 0 and e.exp - e.dur < at then return yours, true end
	for key, k in pairs(plan or {}) do
		local s = k == kind and key ~= me and shareOf(key)
		if s and (s.fixed or (s.rank[yours] or 0) == 0) then return yours, true end
	end
	return plan and kind or renewed(m, kind), false
end

-- ---------------------------------------------------------------------------------------------
-- Needs. A need is one buff to cast:
--   key, name, spell (its icon and tooltip), cast (what the button casts), on (the unit it is cast on; nil: nobody is
--   within reach), left and exp (it is still on, about to end), group + reagent (the group version), names (its auras)
-- One of yours may also be: item (+ slot: the weapon it goes on), weapon (an imbue: its hand), pet, combat (Ice Barrier).
-- One of the others' has entries: who misses it, each { m, left, exp, cast, on, group, far }.

-- Can an aura answer for this member now? In a fight or a battleground (hidden) only what is sure: what only you give.
local function answers(b, m, e, known, hidden)
	if not known then return false end
	if not hidden or e then return true end
	if not m.me then return false end
	return b.blessing or not (b.party or b.any) or onlyOne()
end

-- Who misses buff b (def: a blessing, which one: kind, or b itself, with ranks, levels, points, camp) among the members
local function entryFor(b, def, m, e, hidden, kind)
	local left = leftOf(e)
	if e and not soon(left, e.dur) then return nil end
	if refused(b, m, kind) then return nil end
	local en = { m = m, sub = m.sub, class = m.class, left = e and left or nil, exp = e and e.exp or nil }
	if def.ranks and def.levels then
		local i = rankOn(def, m)
		if not i then return nil end -- (none of the ranks lands on them)
		if campOn(def, m, i) then return nil end
		en.cast, en.rank = Core.rankName(def.ranks, i), def.ranks[i]
	end
	return en
end

-- The group version of a buff for the entries: marks the ones it goes for.
local function planGroup(b, g, entries, scope)
	if not g or #entries < 3 then return end
	local at = Core.topIndex(g.ranks)
	if not at then return end
	local reagent = b.blessing and ns.SYMBOL_OF_KINGS or (g.reagents and (g.reagents[at] or g.reagents[#g.reagents]))
	if reagent and Core.count(reagent) <= 0 then return end
	local level = g.levels and g.levels[at] or 0
	for _, en in ipairs(entries) do
		local lvl = levelOf(en.m)
		en.ok = Core.visible(en.m) and (type(lvl) ~= "number" or lvl + 10 >= level)
	end
	local set = Parser.groupSet(entries, scope)
	if not set then return end
	local name, on = Core.spellName(g.ranks[1]), nil
	if scope == "all" then on = "player" end -- (it goes on the whole raid around you)
	for _, en in ipairs(set) do
		if not on and Core.canReach(name, en.m) then on = en.m.unit end
	end
	for _, en in ipairs(set) do
		en.group, en.reagent, en.cast, en.on, en.name, en.far = g.ranks[1], reagent, name, on, name, on == nil
	end
end

-- A need of the entries
local function makeNeed(b, spell, entries, set)
	local need = { key = b.key, spell = spell, name = Core.spellName(spell), names = set, entries = entries, party = true, b = b }
	for _, en in ipairs(entries) do
		if not en.group then
			en.name, en.cast = need.name, en.cast or need.name
			en.far = not Core.canReach(need.name, en.m)
			en.on = not en.far and en.m.unit or nil
		end
	end
	return need
end

-- Have you too little mana (rage...) now for what a need casts? (WoW Forever hides how much you have, not this.)
function Core.noPower(need)
	if need.item or need.idle or not need.spell then return false end
	local _, short = ask(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell, need.group or need.rank or need.spell)
	return yes(short)
end

-- A need's next cast for a list of entries: the first within reach that misses it, else the first about to end.
function Core.aim(need, entries)
	local first, later
	for _, en in ipairs(entries) do
		if en.on then
			if not en.left then first = first or en else later = later or en end
		end
	end
	return first or later
end

-- One member's entry as a need of its own (your button, a button beside a party frame)
local function single(need, en)
	return { key = need.key, b = need.b, spell = en.group or need.spell, name = en.name, names = need.names, cast = en.cast, on = en.on,
		rank = en.rank, unit = en.m.unit, left = en.left, exp = en.exp, group = en.group, reagent = en.reagent, far = en.far, party = true,
		blessing = need.blessing, was = en.was, entries = need.entries }
end
Core.single = single

local function blessingNeeds(b, members, hidden, out)
	local order, kinds = {}, {}
	local all = blessingNames()
	for _, m in ipairs(members) do
		local e, known = Core.find(m, all, true)
		if answers(b, m, e, known, hidden) then
			local kind, was
			if e then -- one of yours
				for k in pairs(ns.BLESSINGS) do if e.name and blessingNames(k)[e.name] then kind = k end end
				local now
				was = kind
				kind, now = nextBlessing(m, kind, e, hidden)
				if now then e = nil end
			else
				kind = Core.blessingFor(m)
			end
			local en = kind and entryFor(b, ns.BLESSINGS[kind], m, e, hidden, kind)
			if en then
				if e and was ~= kind then en.was = ns.BLESSINGS[was].short end -- (another one than what is about to end)
				if not kinds[kind] then
					kinds[kind] = {}
					order[#order + 1] = kind
				end
				table.insert(kinds[kind], en)
			end
		end
	end
	for _, kind in ipairs(order) do
		local bl = ns.BLESSINGS[kind]
		planGroup(b, bl.group, kinds[kind], "class")
		local need = makeNeed(b, bl.spell, kinds[kind], all)
		need.blessing = kind
		out[#out + 1] = need
	end
end

-- Your pet: none out. (Not while riding: the game puts it away then.)
local function petNeed(b)
	local me = Core.group()[1]
	if yes(ask(IsMounted)) or refused(b, me) then return nil end
	local out = yes(ask(UnitExists, "pet"))
	if out or petDead > GetTime() then
		if not (b.revive and (not out or yes(ask(UnitIsDead, "pet"))) and Core.knowsSpell(b.revive)) then return nil end
		return { key = b.key, b = b, pet = true, spell = b.revive, name = Core.spellName(b.revive), cast = Core.spellName(b.revive), on = "player" }
	end
	if b.gone and Core.find(me, namesOf("gone", b.gone)) then return nil end
	local spell = Core.buffSpell(b)
	if spell and b.shard and b.shard[spell] and Core.count(ns.SOUL_SHARD) <= 0 then
		spell = Core.knowsSpell(b.family[1]) and b.family[1] or nil -- (no Soul Shard: the Imp)
	end
	if not spell then return nil end
	local name = Core.spellName(spell)
	return { key = b.key, b = b, pet = true, spell = spell, name = name, cast = name, on = "player",
		other = b.revive and Core.knowsSpell(b.revive) and Core.spellName(b.revive) or nil } -- (right click: Revive Pet)
end

-- Something to have in the bags, and there is none: a mana gem, a Healthstone, an Ankh. One just made takes a moment to
-- get there.
local made = {} -- [buff key] = until when it is taken to be there
local function carryNeed(b, me)
	if Core.carried(b) or (made[b.key] or 0) > GetTime() or refused(b, me) then return nil end
	if b.needs and Core.count(b.needs) <= 0 then return nil end
	if b.used then
		for _, m in ipairs(Core.group()) do
			if Core.visible(m) and Core.find(m, namesOf("used." .. b.key, b.used), true) then return nil end
		end
	end
	local row = b.carry[Core.carryRank(b)]
	local name = Core.spellName(row[1])
	return { key = b.key, b = b, lack = row[2], title = Core.itemInfo(row[2]) or name, spell = row[1], name = name, on = "player",
		make = b.make, idle = not b.make, cast = b.make and name or nil,
		castID = b.make and name and name:find("(", 1, true) and row[1] or nil } -- ("Create Healthstone (Greater)": read as a rank)
end

-- A shaman's imbue on the main hand
local function imbueNeed(b, spell)
	if not ask(GetInventoryItemID, "player", 16) or coating(1, true) then return nil end
	local left, known = enchantLeft(1, true)
	if not known then return nil end
	if left and not soon(left, Core.isForever() and 3600 or 300) then return nil end -- (how long a new one lasts)
	local name = Core.spellName(spell)
	return { key = b.key, b = b, weapon = 1, spell = spell, name = name, cast = name, on = "player", left = left, exp = left and GetTime() + left }
end

-- A buff only you get: an armor, an aura, Ice Barrier...
local function ownNeed(b, me, hidden)
	if b.pet then return petNeed(b) end
	if b.carry then return carryNeed(b, me) end
	local spell = Core.buffSpell(b)
	if not spell or Core.passiveSpell(spell) or refused(b, me) then return nil end
	if b.rage then
		local rage = ask(UnitPower, "player", 1)
		if type(rage) == "number" then
			if rage < b.rage then return nil end
		elseif not yes(ask(C_Spell and C_Spell.IsSpellUsable, spell)) then -- (WoW Forever hides how much rage you have)
			return nil
		end
	end
	if b.weapon then return imbueNeed(b, spell) end
	local set = buffNames(b)
	local e, known = Core.find(me, set, not b.any)
	if not e and b.form and Core.inForm(set) then return nil end -- (on, under another paladin's of the same name)
	if e and b.family and e.name then notePick(b, e.name) end -- the one on you is the one offered when it goes
	if not answers(b, me, e, known, hidden) then return nil end
	local left = leftOf(e)
	if e and (b.combat or not soon(left, e.dur)) then return nil end
	if e and b.family and e.name then spell = Core.buffSpell(b) or spell end
	local name = Core.spellName(spell)
	return { key = b.key, b = b, spell = spell, name = name, cast = name, on = "player", names = set, combat = b.combat,
		left = left, exp = e and e.exp or nil }
end

-- Well Fed: food gives many buffs, each its own spell: known by its spell, the icon of the game's own, or the name.
local fedIcon
function Core.isWellFed(e)
	if e.id and ns.WELL_FED[e.id] then return true end
	if fedIcon == nil then fedIcon = Core.spellIcon(ns.WELL_FED_SPELL) or false end
	if fedIcon and e.icon == fedIcon then return true end
	return e.name == "Well Fed" or e.name == Core.wellFedName()
end

-- The Well Fed buff on a member (also one a food of yours gave under another name)
function Core.fed(m)
	local s = Core.auras(m)
	if not s then return nil end
	local now, best = GetTime(), nil
	for _, e in ipairs(s.list) do
		if e.exp == 0 or e.exp > now then
			local fed = Core.isWellFed(e) or db.fedNames[e.name]
			if fed and (not best or e.exp > best.exp) then best = e end
		end
	end
	return best
end

-- May the things you track from your bags show here?
function Core.itemsHere()
	if db.itemsWhere == "always" then return true end
	if db.itemsWhere == "instance" then
		local inside = ask(IsInInstance)
		return yes(inside)
	end
	return not yes(ask(IsResting))
end

-- What you sit down for, in order. Beside the food goes a water (db.water), unless one you track is missing or the food
-- gives mana too; also while you eat any food, and without one when your mana is low or a missing buff takes more than
-- you have (short). One use of the food takes the drink along (with). Second: your mana is gone, you drink before any buff
-- (first): the drink, then the food (the key has you eat while you drink).
-- Your health under half and no food to eat for its buff: a plain food (db.meal), with the drink when there is one, one use for
-- both. Where the game hides your health: its button is seen only when it is that low (guess: what the game itself shows it by). After a
-- drink the key's next press eats it, a plain one only; with nothing to drink (alone) the key leaves it: your health may be full.
local function seat(list, me, short)
	local _, eats, drinks = Core.eating(me)
	local food, at, drink
	if drinks then lowTill = 0 end
	local low, empty, maybe = false, false, false
	if not drinks and db.water then low, empty, maybe = Core.lowMana() end
	for i, n in ipairs(list) do
		if n.drink then drink = drink or n elseif n.kind == "food" and not food then food, at = n, i end
	end
	local hurt, meal, plain = false, nil, nil
	if db.meal and not food and not eats then
		hurt = Core.lowHealth()
		if hurt ~= false then meal, plain = Core.bagMeal() end
	end
	local starts = meal ~= nil and hurt and not (drink or drinks or short or low) -- (you sit down for the food, the drink goes with it)
	local sure = food or eats or short or low or starts
	if db.water and not drink and not drinks and (sure or maybe) and Core.thirsty() then
		local id = Core.bagWater()
		if id then
			drink = { key = "water", item = id, kind = "water", name = Core.itemInfo(id) or "?", on = "player", auto = true, sit = true, drink = true,
				beside = true, short = short, low = low or maybe, guess = not sure and "mana" or nil, alone = not sure or nil }
			if sure then table.insert(list, (at or 0) + 1, drink) else list[#list + 1] = drink end
		end
	end
	if meal then
		local alone = starts or not (drink and sure or drinks)
		food = { key = "meal", item = meal, kind = "meal", name = Core.itemInfo(meal) or "?", on = "player", auto = true, sit = true, beside = not alone,
			guess = hurt == nil and "health" or nil, plain = plain, alone = alone }
		if starts and drink then table.insert(list, #list, food) else list[#list + 1] = food end
		if hurt and drink and not starts then drink.with = meal end
	end
	if food and drink and not drinks then food.with = drink.item end
	if not (drink and empty) then return list, false end
	local order = { drink }
	for _, n in ipairs(list) do if n ~= drink then order[#order + 1] = n end end
	for _, n in ipairs(order) do n.first = true end
	return order, true
end

-- The food, elixirs and weapon oils you track: the ones in your bags whose buff is missing. One you cannot use now (your
-- level, your weapon) is passed over, the next on your list comes in its place. Food also by itself
-- (db.autoFood): when none on your list is in the bags, the best one there.
local function itemNeeds(me, hidden, out, short)
	if (#db.items == 0 and not db.autoFood and not db.water and not db.meal) or not Core.itemsHere() then return end
	local now = GetTime()
	local fedDone, hands, sits = false, {}, {}
	local function add(it, left, slot, imbues)
		local name = Core.itemInfo(it.id)
		local sit = it.kind == "food" or Core.sits(it.id) or nil
		local to = sit and sits or out -- (what you sit down for comes last, wherever it is on your list)
		to[#to + 1] = { key = "item" .. it.id, item = it.id, kind = it.kind, slot = slot, imbues = imbues, name = name or "?", on = "player", left = left,
			exp = left and now + left or nil, auto = it.auto, sit = sit, drink = sit and Core.drinks(it.id) or nil }
	end
	local s = Core.auras(me)
	local function food(it)
		fedDone = true
		local e = Core.fed(me)
		local left = leftOf(e)
		if e and not soon(left, e.dur) then return end
		local id = it and it.id or Core.bagFood()
		if not id then return end
		local eating = Core.itemSpell(id) -- (its Use: "Food", "Nutritious Food": the buff while you eat)
		if select(2, Core.eating(me)) or Core.find(me, namesOf("meal", { ns.FOOD_SPELL })) or (eating and Core.find(me, { [eating] = true })) then return end
		add(it or { id = id, kind = "food", auto = true }, left)
	end
	for _, it in ipairs(db.items) do
		local kind, _, on, late = Core.itemKind(it.id)
		if kind then it.kind = kind end -- (one saved before its kind could be told: a food or a scroll as an elixir)
		if not late and Core.count(it.id) > 0 and not Core.levelFor(it.id) then
			if it.kind == "weapon" then
				for hand = 1, 2 do -- (the first of your list that is in the bags and goes on that weapon, for each place)
					local wants = it.hand == nil or it.hand == hand
					local there
					if hand == 1 then there = ask(GetInventoryItemID, "player", 16) ~= nil else there = Core.offHandWeapon() end
					local busy = coating(hand, imbuesOf(it.id)) -- (first: it may learn which place the item takes)
					local imbues = imbuesOf(it.id)
					local place = placeOf(hand, imbues)
					if wants and there and not hands[place] and goesOn(on, hand == 1 and 16 or 17) and not wasRefused(it.id, hand == 1 and 16 or 17) then
						hands[place] = true
						local left, known = enchantLeft(hand, imbues)
						if known and not busy and (not left or soon(left, 1800)) then add(it, left, hand == 1 and 16 or 17, imbues) end
					end
				end
			elseif it.kind == "food" then
				if not fedDone and not hidden and s then food(it) end
			elseif s and not s.partial and not (hidden and s.sure) then
				-- an elixir: its buff has the name or the ID of its spell, or the name it was seen to give
				local spell, id = Core.itemSpell(it.id)
				local e = (id and s.id[id]) or (spell and s.name[spell]) or (db.itemAura[it.id] and s.name[db.itemAura[it.id]]) or nil
				if e and e.exp ~= 0 and e.exp <= now then e = nil end
				if not e and spell then e = Core.find(me, { [spell] = true }) end
				local left = leftOf(e)
				local drinking = e and Core.sits(it.id) and (e.dur or 0) > 0 and e.dur <= 60 -- (not its buff yet)
				if not drinking and (not e or soon(left, e.dur)) then add(it, left) end
			end
		end
	end
	if not fedDone and db.autoFood and not hidden and s then food(nil) end
	local seated, first = seat(sits, me, short)
	for i, need in ipairs(seated) do table.insert(out, first and i or #out + 1, need) end
end

-- Why nothing shows now: "dead", "taxi", "mounted", "resting" or nil
function Core.quiet()
	if yes(ask(UnitIsDeadOrGhost, "player")) then return "dead" end
	if yes(ask(UnitOnTaxi, "player")) then return "taxi" end
	if db.hideMounted and yes(ask(IsMounted)) then return "mounted" end
	if db.hideResting and yes(ask(IsResting)) then return "resting" end
	return nil
end

-- Does a buff you track go on others, and do theirs show? As of the last look. If not, nobody's buffs are read for it but
-- yours: a rogue has no use for a raid's. The Who has what tab reads them itself while it is open. On WoW Forever it has
-- only the last ones seen in a fight, so two of the group are read each second there.
local theirs = false
local turn, turnAt = 0, 0
local function readSome()
	if theirs or not Core.isForever() or GetTime() < turnAt or Core.hidden() then return end
	turnAt = GetTime() + 1
	local all, some = Core.group(), 2
	for _ = 2, #all do
		turn = turn % (#all - 1) + 1
		local m = all[turn + 1]
		local had = seen[m.key]
		if Core.auras(m) ~= had then some = some - 1 end -- (nothing changed on them: not read)
		if some == 0 then return end
	end
end

-- Everything missing now: { mine = { needs }, others = { needs }, hidden = the game hides the auras, quiet = why
-- nothing shows }. others: each need with its entries, never you. Out of a fight.
function Core.look()
	local out = { mine = {}, others = {} }
	if incomplete then Core.forgetGroup() end
	Core.group()
	checkShare()
	checkPally()
	readSome()
	out.quiet = Core.quiet()
	if out.quiet then return out end
	local members, me, buffs = {}, Core.group()[1], Core.classBuffs()
	theirs = false
	if (db.party and not Core.inRaid()) or (db.raid and Core.inRaid()) then
		for _, b in ipairs(buffs) do theirs = theirs or (b.party and Core.wanted(b)) or false end
	end
	for _, m in ipairs(Core.group()) do
		if m.me or theirs then
			Core.auras(m)
			if buffable(m) and Core.visible(m) then members[#members + 1] = m end
		end
	end
	local hidden = Core.hidden()
	out.hidden = hidden
	out.eating, out.eats, out.drinks = Core.eating(me)
	local needs = {}
	for _, b in ipairs(buffs) do
		if Core.wanted(b) then
			if b.blessing then
				blessingNeeds(b, members, hidden, needs)
			elseif not b.party then
				local need = ownNeed(b, me, hidden)
				if need then needs[#needs + 1] = need end
			else
				local spell = Core.buffSpell(b)
				if spell and not (b.needs and Core.count(b.needs) <= 0) then
					local set, entries = buffNames(b), {}
					for _, m in ipairs(members) do
						if not inList(b.skip, m.class) then
							local e, known = Core.find(m, set)
							if answers(b, m, e, known, hidden) then entries[#entries + 1] = entryFor(b, b, m, e, hidden) end
						end
					end
					if #entries > 0 then
						planGroup(b, b.group, entries, Core.isForever() and "all" or "sub")
						needs[#needs + 1] = makeNeed(b, spell, entries, set)
					end
				end
			end
		end
	end
	for _, need in ipairs(needs) do
		if need.entries then
			local others = {}
			for _, en in ipairs(need.entries) do
				if en.m.me then
					if db.mine then out.mine[#out.mine + 1] = single(need, en) end
				else
					others[#others + 1] = en
				end
			end
			if #others > 0 then
				need.entries = others
				out.others[#out.others + 1] = need
			end
		elseif db.mine then
			out.mine[#out.mine + 1] = need
		end
	end
	if db.mine then
		local short = false
		for _, need in ipairs(out.mine) do short = short or Core.noPower(need) end
		for _, need in ipairs(out.others) do
			local en = Core.aim(need, need.entries)
			short = short or (en ~= nil and Core.noPower(single(need, en)))
		end
		itemNeeds(me, hidden, out.mine, short)
	end
	return out
end

-- The buffs that go in a fight (Ice Barrier) that you know and track: among yours as a fight starts.
function Core.combatNeeds()
	local out = {}
	if not db.mine then return out end
	for _, b in ipairs(Core.classBuffs()) do
		if b.combat and Core.wanted(b) then
			local spell = Core.buffSpell(b)
			local name = Core.spellName(spell)
			out[#out + 1] = { key = b.key, b = b, spell = spell, name = name, cast = name, on = "player", names = buffNames(b), combat = true }
		end
	end
	return out
end

-- In a fight: is a need's buff on its unit now? true, false, or nil when the game does not say. (Ice Barrier can break
-- any time: what your cast tells is not enough for it.)
function Core.done(need, unit)
	if need.pet then return yes(ask(UnitExists, "pet")) and not yes(ask(UnitIsDead, "pet")) end
	if need.lack then return Core.carried(need.b) end
	if need.weapon or need.slot then
		local left, known = enchantLeft(need.weapon or (need.slot == 17 and 2 or 1), need.weapon ~= nil or need.imbues)
		if not known then return nil end
		return left ~= nil and left > (need.left or 0) + 1
	end
	if not need.names then return nil end
	local hidden = Core.hidden()
	if hidden and need.combat then return nil end
	local m = Core.memberOf(unit or "player")
	if not m then return nil end
	if need.b and need.b.form then
		local on = Core.inForm(need.names)
		if on ~= nil then return on end
	end
	local e, known = Core.find(m, need.names, need.blessing ~= nil or (need.b ~= nil and not need.b.party and not need.b.any))
	if e then return need.exp == nil or e.exp == 0 or e.exp > need.exp + 1 end
	if hidden or not known then return nil end
	return false
end

-- ---------------------------------------------------------------------------------------------
-- Your casts

local sent = {}  -- [cast] = { to = the name of its target ("": none, nil: the game hides it), time }
local lastTry    -- the last thing one of our buttons was asked to cast: { key, kind = which blessing, name, member, time }
local usedItem   -- the item one of our buttons was last asked to use: { id, slot, time }
local tasting    -- an item you track was just used: which new buff comes of it

-- A button of ours was pressed for a need on a unit
function Core.tried(need, unit)
	if not need or need.item then
		usedItem = need and { id = need.item, slot = need.slot, time = GetTime() } or nil
		if need and need.slot then aimed = { id = need.item, hand = need.slot == 17 and 2 or 1, time = GetTime() } end
		if need and need.sit then
			seated((need.with or (need.drink and need.kind == "food")) and "both" or need.drink and "drink" or "food", 1.5)
		end
		lastTry = nil
		return
	end
	local m = Core.memberOf(unit or "player")
	lastTry = m and { key = need.key, kind = need.blessing, name = need.name, m = m, time = GetTime(), make = need.make } or nil
end

local REFUSED = { "SPELL_FAILED_AURA_BOUNCED", "SPELL_FAILED_LOWLEVEL", "SPELL_FAILED_NO_PET", "ERR_NO_PET", "PETTAME_NOPETAVAILABLE",
	"SPELL_FAILED_ALREADY_HAVE_PET" }
local NO_ROOM = { "ERR_INV_FULL", "ERR_ITEM_MAX_COUNT", "SPELL_FAILED_TOO_MANY_OF_ITEM" } -- (the bags are full; the one you may have is in the bank)
local NO_SIGHT = { "SPELL_FAILED_LINE_OF_SIGHT", "SPELL_FAILED_OUT_OF_RANGE", "ERR_SPELL_OUT_OF_RANGE" }
local PET_DEAD = { "ERR_PET_SPELL_DEAD", "PETTAME_DEAD" }
-- An item you cannot use: your level (WoW Forever says the second one), class, race or skill; not for the weapon you hold
local NOT_YOU = { "ERR_CANT_EQUIP_LEVEL_I", "ERR_SCALING_STAT_ITEM_LEVEL_TOO_LOW", "ITEM_WRONG_CLASS", "ITEM_WRONG_RACE", "ERR_CANT_EQUIP_SKILL",
	"ERR_PROFICIENCY_NEEDED" }
local NOT_THIS = { "ERR_INVALID_ITEM_TARGET", "SPELL_FAILED_EQUIPPED_ITEM_CLASS", "SPELL_FAILED_EQUIPPED_ITEM_CLASS_MAINHAND",
	"SPELL_FAILED_EQUIPPED_ITEM_CLASS_OFFHAND" }
local function oneOf(list, msg)
	for _, k in ipairs(list) do if _G[k] == msg then return true end end
	return false
end

-- The game refused the cast: a stronger one is on them already, they are too low for it, you have no pet to call. That
-- one is not offered again for a while (a blessing: the next one is). A dead pet you called: Revive Pet is offered in its
-- place. Someone behind a wall: the key and the raid's buttons go on with the next one. An item you cannot use: passed
-- over from then on.
local function onError(_, msg)
	if secret(msg) or type(msg) ~= "string" then return end
	if usedItem and GetTime() - usedItem.time < 1.5 then
		local function said(list) for _, k in ipairs(list) do if Parser.says(_G[k], msg) then return true end end end
		local slot = said(NOT_THIS) and usedItem.slot or nil
		if slot or said(NOT_YOU) then
			turnedDown[usedItem.id .. ">" .. (slot or 0)] = standing(slot)
			Core.log("refused: item " .. usedItem.id .. " (" .. msg .. ")")
			usedItem = nil
			ns.Buttons.queue()
			return
		end
	end
	if not lastTry or GetTime() - lastTry.time > 3 then return end
	if lastTry.key == "pet" and oneOf(PET_DEAD, msg) and petDead <= GetTime() then
		petDead = GetTime() + 600
		lastTry = nil
		ns.Buttons.queue()
	elseif oneOf(REFUSED, msg) or (lastTry.key == "pet" and oneOf(PET_DEAD, msg)) then
		blocked[lastTry.m.key .. "|" .. (lastTry.kind or lastTry.key)] = GetTime() + 600
		Core.log("refused: " .. (lastTry.kind or lastTry.key) .. " (" .. msg .. ")")
		lastTry = nil
		ns.Buttons.queue()
	elseif oneOf(NO_SIGHT, msg) then
		if not lastTry.m.me then behind[lastTry.m.key] = GetTime() + 5 end
		lastTry = nil
		ns.Buttons.queue()
	elseif lastTry.make and oneOf(NO_ROOM, msg) then -- (the key goes on with the rest)
		blocked[lastTry.m.key .. "|" .. lastTry.key] = GetTime() + 60
		lastTry = nil
		ns.Buttons.queue()
	end
end

-- The member your cast of the spell went on. nil: not one of your group, or not known (the game may hide the name):
-- nobody is taken to have it then, unless one of our buttons cast it.
local function targetOf(castGUID, spell)
	local s = not secret(castGUID) and castGUID and sent[castGUID] or nil
	local name = s and s.to
	if not name then
		return lastTry and lastTry.name == spell and GetTime() - lastTry.time < 3 and lastTry.m or nil
	end
	if name == "" then return Core.group()[1] end
	for _, m in ipairs(Core.group()) do
		if m.name and (m.name == name or name:find(m.name .. "-", 1, true) == 1) then return m end
	end
	return nil
end

local function onCast(unit, castGUID, spellID)
	if unit ~= "player" or secret(spellID) or type(spellID) ~= "number" then return end
	local name = Core.spellName(spellID)
	if not name then return end
	tasting = nil -- (the next buff on you may be this cast's)
	coat(name, spellID, castGUID, true)
	local meal = seatFood(name)
	if meal then seated(meal, Core.hidden() and 30 or 1.5) else Core.stoodUp() end
	local to = targetOf(castGUID, name)
	if not secret(castGUID) and castGUID then sent[castGUID] = nil end
	local me = Core.group()[1]
	for _, b in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do
		notePick(b, name)
		if b.blessing then
			for _, bl in pairs(ns.BLESSINGS) do
				if Core.spellName(bl.spell) == name then
					if to then noteOn(to, name, spellID) end
				elseif Core.spellName(bl.group.ranks[1]) == name and to then
					for _, m in ipairs(Core.group()) do if m.class == to.class and Core.visible(m) then noteOn(m, name, spellID) end end
				end
			end
		elseif b.carry then
			if b.make and Core.buffSpell(b) == spellID then made[b.key] = GetTime() + 2 end
		elseif not b.pet and not b.weapon then
			if b.group and Core.spellName(b.group.ranks[1]) == name then
				for _, m in ipairs(Core.group()) do
					if Core.visible(m) and (Core.isForever() or (to and m.sub == to.sub)) then noteOn(m, name, spellID) end
				end
			elseif buffNames(b)[name] then
				if b.family and not b.party and Core.hidden() and seen[me.key] then -- (a new armor takes the old one's place)
					for n in pairs(buffNames(b)) do seen[me.key].name[n] = nil end
				end
				if not b.party then noteOn(me, name, spellID) elseif to then noteOn(to, name, spellID) end
			end
		end
	end
	-- a food: remembered, and the name of the buff it gives
	local function tasteOf(id, food)
		if Core.hidden() then return end
		local before = {}
		local s = Core.auras(me)
		for _, e in ipairs(s and s.list or {}) do before[e.name] = e.exp end
		tasting = { id = id, food = food, before = before, till = GetTime() + (food and 14 or 2) }
	end
	for _, f in ipairs(bagFoods()) do
		if f.spell == spellID then
			db.lastFood = f.id
			tasteOf(f.id, true)
			break
		end
	end
	-- an item you track: its spell
	for _, it in ipairs(db.items) do
		local spell, id = Core.itemSpell(it.id)
		if spell and it.kind == "elixir" and (id == spellID or spell == name) then
			noteOn(me, name, spellID)
			tasteOf(it.id, false)
		end
	end
	ns.Buttons.castNoted(name)
	ns.Buttons.queue(true)
end

-- Every class's own buffs and a camp's: never what a food or an elixir gave
local function classNames()
	local ids = {}
	local function add(list) for _, id in ipairs(list or {}) do ids[#ids + 1] = id end end
	for _, list in pairs(ns.CLASS_BUFFS) do
		for _, b in ipairs(list) do
			add({ b.spell })
			add(b.family)
			add(b.group and b.group.ranks)
		end
	end
	for _, bl in pairs(ns.BLESSINGS) do add({ bl.spell, bl.group.ranks[1] }) end
	for _, c in pairs(ns.CAMP) do add({ c.aura }) end
	return namesOf("every class", ids)
end

-- After an item you track: the new buff it gave, when that is not the name of its spell.
local function taste()
	if not tasting then return end
	if GetTime() > tasting.till or Core.hidden() then
		tasting = nil
		return
	end
	local me = Core.group()[1]
	local s = Core.auras(me)
	local spell, id = Core.itemSpell(tasting.id)
	local others = classNames()
	for _, e in ipairs(s and s.list or {}) do
		if e.mine and not others[e.name] and (e.dur or 0) >= 120 and (tasting.before[e.name] == nil or e.exp > tasting.before[e.name] + 5) then
			if e.id ~= id and e.name ~= spell and not (tasting.food and Core.isWellFed(e)) then
				if tasting.food then db.fedNames[e.name] = true else db.itemAura[tasting.id] = e.name end
				Core.log("item " .. tasting.id .. " gives " .. e.name)
			end
			tasting = nil
			return
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- The items you track

-- Tracks an item (its place in the list is yours: dragged in the window). true, or false and why not.
function Core.addItem(id)
	for _, it in ipairs(db.items) do
		if it.id == id then return false, L("Bu zaten listede.", "It is in the list already.") end
	end
	if #db.items >= ns.MAX_ITEMS then return false, L("Liste dolu (" .. ns.MAX_ITEMS .. ").", "The list is full (" .. ns.MAX_ITEMS .. ").") end
	if not Core.itemSpell(id) then return false, L("Bu kullanılan bir eşya değil.", "That is not an item you use.") end
	local min = Core.levelFor(id)
	if min then
		local name = Core.itemInfo(id) or "?"
		return false, min > 0 and L(name .. " seviye " .. min .. " istiyor; o seviyeye gelince ekleyebilirsin.",
			name .. " needs level " .. min .. ": you can add it once you are there.")
			or L("Oyun " .. name .. " kullanmana izin vermiyor.", "The game does not let you use " .. name .. ".")
	end
	local kind = Core.itemKind(id)
	if not kind and not Core.english() and ask(function()
		return (select(6, ((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant)(id)))
	end) == 0 then
		kind = "elixir" -- (a consumable whose text we cannot read: you know what it is for)
	end
	if not kind then
		return false, L("Bu eşya uzun süreli bir buff vermiyor (ya da metni henüz yüklenmedi; bir daha dene).",
			"This item gives no lasting buff (or its text has not loaded yet; try again).")
	end
	db.items[#db.items + 1] = { id = id, kind = kind }
	ns.Buttons.queue()
	return true
end

function Core.removeItem(id)
	for i, it in ipairs(db.items) do
		if it.id == id then
			table.remove(db.items, i)
			ns.Buttons.queue()
			return
		end
	end
end

-- The food, elixirs and oils in your bags that you can use and do not track yet
function Core.itemsToAdd(max)
	local out, had = {}, {}
	for _, it in ipairs(db.items) do had[it.id] = true end
	eachBagItem(function(id)
		if not had[id] and #out < max and Core.itemKind(id) and not Core.unfit({ id = id, kind = Core.itemKind(id) }) then out[#out + 1] = id end
	end)
	return out
end

-- ---------------------------------------------------------------------------------------------
-- Start, events

local eventFrame = CreateFrame("Frame")
local handlers = {}
local function on(event, fn)
	if handlers[event] == nil then
		if not pcall(eventFrame.RegisterEvent, eventFrame, event) then return end -- (not in this client)
	end
	handlers[event] = fn
end
eventFrame:SetScript("OnEvent", function(_, event, ...)
	local fn = handlers[event]
	if not fn then return end
	local ok, err = pcall(fn, ...)
	if not ok then Core.report(event, err) end
end)

-- Whose settings: by the character's own ID. (Its name and realm are no key on WoW Forever, where the game is to stop
-- telling the realm.) Should the game not tell the ID once: the one last used under this name.
local function nameKey() return (ask(UnitName, "player") or "?") .. "-" .. (ask(GetRealmName) or "") end
function Core.charKey()
	local id = ask(UnitGUID, "player")
	if id then return id end
	for k, c in pairs(ns.root.chars) do if type(c) == "table" and c.who == nameKey() then return k end end
	return nameKey()
end

local function learned()
	knows, tops, names = {}, {}, {}
	fedIcon, fedName, dear = nil, nil, nil
	ns.Buttons.queue()
end

-- Docks Forever shows missing buffs too: said once at login while both do.
local function docksToo()
	if type(DocksForeverDB) ~= "table" or type(DocksForeverDB.chars) ~= "table" or not _G.DocksForeverBuffBar then return end
	local d = DocksForeverDB.chars[nameKey()]
	if type(d) == "table" and d.showBuffs ~= false and next(ns.CLASS_BUFFS[Core.playerClass()] or {}) then
		Print(L("Docks Forever da eksik buff'ları gösteriyor. İkisi birden çıkmasın diye oradan kapat: /docks > Uyarılar > Eksik buff'lar.",
			"Docks Forever shows missing buffs too. To see them once, turn it off there: /docks > Warnings > Missing buffs."))
	end
end

local function start()
	BuffUpForeverDB = type(BuffUpForeverDB) == "table" and BuffUpForeverDB or {}
	local root = BuffUpForeverDB
	root.chars = type(root.chars) == "table" and root.chars or {}
	ns.root = root
	local key = Core.charKey()
	root.chars[key] = type(root.chars[key]) == "table" and root.chars[key] or {}
	db = root.chars[key]
	db.who = nameKey()
	for old, new in pairs({ vertical = "layout", groupVertical = "groupLayout" }) do -- (before the layouts: only a column)
		if db[old] and db[new] == nil then db[new] = "column" end
		db[old] = nil
	end
	if db.align == nil then ns.Buttons.recentre(db) end
	for _, bar in ipairs({ "group", "rescue", "trinket", "trinket2", "cure" }) do -- (0.2.3 and before: as yours; one skin for all)
		if bar ~= "group" and db[bar .. "Size"] == nil then db[bar .. "Size"] = db.scale end
		if db[bar .. "Skin"] == nil then db[bar .. "Skin"] = db.skin end
	end
	if db.partySkin == nil then db.partySkin = db.groupSkin end -- (0.2.4 and before: the group's)
	copyDefaults(db, ns.DEFAULTS)
	ns.db = db
	for _, b in ipairs(ns.CLASS_BUFFS[Core.playerClass()] or {}) do -- (both ticked, from before they took each other's place)
		if b.apart and db.track[b.key] and not Core.wanted(b) then db.track[b.key] = false end
	end
	-- the interface language: the one you chose, else Turkish on a Turkish client
	ns.lang = (root.lang == "tr" or root.lang == "en") and root.lang or (ask(GetLocale) == "trTR" and "tr" or "en")
	ns.realLetters = root.realLetters and true or false
	ns.setBindingNames()
	ns.Buttons.build(db)
	if ns.MinimapButton then -- (a new file: not there until the game is started again)
		ns.Print = Print
		ns.MinimapButton.build({ name = "BuffUpForeverMinimapButton", title = "Buff Up Forever", icon = ns.LOGO, db = root, angle = 352,
			slash = "/bu minimap", open = function() ns.Window.toggle() end, changed = function() ns.Window.refresh() end })
	end

	local queue = ns.Buttons.queue
	on("UNIT_AURA", function(unit)
		if secret(unit) or type(unit) ~= "string" or not Core.changed(unit) then return end
		if unit == "player" then taste() end
		if unit == "player" or theirs then queue(unit == "player") end
	end)
	local function regroup()
		Core.forgetGroup()
		prune()
		queue()
	end
	if Core.playerClass() == "PALADIN" and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		pcall(C_ChatInfo.RegisterAddonMessagePrefix, ns.PALLY.prefix)
		pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
		pally.runs = yes(ask(C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded, "PallyPower"))
		if not Core.isForever() then ns.PALLY.classes[9] = nil end -- (pets)
		on("CHAT_MSG_ADDON", onShare)
		on("GROUP_JOINED", forgetPally)
		on("GROUP_LEFT", forgetPally)
	end
	on("GROUP_ROSTER_UPDATE", regroup)
	on("PLAYER_ENTERING_WORLD", function()
		blocked = {}
		Core.forgetAuras() -- (what changed behind the loading screen)
		regroup()
	end)
	on("UNIT_NAME_UPDATE", function(unit) if not secret(unit) and byUnit[unit] then regroup() end end)
	on("UNIT_CONNECTION", function(unit, online)
		local m = not secret(unit) and Core.memberOf(unit)
		if m then Core.changed(unit) end -- (what they had may have run out while they were away)
		if m and online == false then heard[m.key], toldTo[m.key], pally.rows[m.key], plans = nil, nil, nil, nil end
		if m and online and m.class == "PALADIN" and C_Timer then
			C_Timer.After(20, function() askPally(true) end) -- (once they are in the game)
		end
		queue()
	end)
	on("UNIT_LEVEL", function()
		queue()
		ns.Window.bagsChanged() -- (an item may be yours to use now)
	end)
	on("UNIT_PET", function(unit)
		if secret(unit) or unit ~= "player" then return end
		petDead = 0
		blocked[Core.group()[1].key .. "|pet"] = nil
		queue()
	end)
	on("UPDATE_SHAPESHIFT_FORM", function() queue() end)
	on("UNIT_INVENTORY_CHANGED", function(unit) if unit == "player" then queue() end end)
	on("WEAPON_ENCHANT_CHANGED", function() queue() end)
	on("BAG_UPDATE_DELAYED", function()
		Core.bagsTouched()
		queue()
		ns.Window.bagsChanged()
	end)
	on("GET_ITEM_INFO_RECEIVED", function() ns.Window.bagsChanged() end)
	on("SPELLS_CHANGED", learned)
	on("PLAYER_UPDATE_RESTING", function() queue() end)
	on("PLAYER_MOUNT_DISPLAY_CHANGED", function() queue() end)
	on("PLAYER_STARTED_MOVING", Core.stoodUp)
	on("PLAYER_DEAD", function()
		Core.died()
		queue()
	end)
	on("PLAYER_ALIVE", function() queue() end)
	on("PLAYER_UNGHOST", function() queue() end)
	on("UNIT_SPELLCAST_SENT", function(unit, target, castGUID)
		if unit ~= "player" or secret(castGUID) or not castGUID then return end
		sent[castGUID] = { to = not secret(target) and (type(target) == "string" and target or "") or nil, time = GetTime() }
	end)
	on("UNIT_SPELLCAST_START", function(unit, castGUID, spellID)
		if unit ~= "player" or secret(castGUID) or secret(spellID) or type(spellID) ~= "number" then return end
		coat(Core.spellName(spellID), spellID, castGUID)
		ns.Buttons.queue(true)
	end)
	for _, e in ipairs({ "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }) do
		on(e, function(unit, castGUID)
			if unit ~= "player" or secret(castGUID) or not castGUID then return end
			uncoat(castGUID)
			ns.Buttons.queue(true)
		end)
	end
	on("UNIT_SPELLCAST_SUCCEEDED", onCast)
	on("UI_ERROR_MESSAGE", onError)
	on("ADDON_RESTRICTION_STATE_CHANGED", function() -- the game hides the auras from now on, or shows them again
		Core.forgetAuras()
		queue()
	end)
	on("PLAYER_REGEN_DISABLED", function()
		ns.Buttons.fightStarts() -- the last moment a button may change
		C_Timer.After(0, ns.Window.refresh) -- (what is not to be chosen in a fight: greyed once it has begun)
	end)
	on("PLAYER_REGEN_ENABLED", function()
		for k, s in pairs(sent) do if GetTime() - s.time > 10 then sent[k] = nil end end -- (casts that never went off)
		Core.forgetAuras()
		ns.Buttons.fightEnds()
		ns.Window.refresh()
	end)
	on("UPDATE_BINDINGS", function() ns.Buttons.keyChanged() end)
	-- The game's popup "... has been blocked" does not say what was called: /bu log does, and from where.
	local function blocked(event, addon, what)
		if type(what) == "string" and what:find("LowHealthFrame", 1, true) and ns.Rescue then ns.Rescue.lose() end -- (whoever it blames)
		if addon ~= ADDON then return end
		local ok, stack = pcall(debugstack, 2, 10, 0)
		Core.log(event .. ": " .. tostring(what) .. (InCombatLockdown() and " [combat]" or "")
			.. (ok and type(stack) == "string" and " < " .. stack:gsub("%s*\n%s*", " < ") or ""))
	end
	on("ADDON_ACTION_BLOCKED", function(...) blocked("blocked", ...) end)
	on("ADDON_ACTION_FORBIDDEN", function(...) blocked("forbidden", ...) end)
	Core.group()
	queue()
	if C_Timer then
		C_Timer.After(8, docksToo)
		C_Timer.After(8, cleanLasts) -- (the game loads the items' spells in the meantime)
	end
end
on("PLAYER_LOGIN", start)

-- ---------------------------------------------------------------------------------------------
-- You, in full (the Who has what tab)

-- Each buff of yours, each thing you track from your bags, and the lasting buffs others gave you, as rows: { part =
-- "buffs", "items" or "others", icon, name, have, left = seconds (nil: it has no end), dur, word = what shows in place
-- of the time, off = drawn faded (one you do not track), unknown = the game has not shown it (hidden since you logged in) }.
function Core.mine()
	local rows, me, now = {}, Core.group()[1], GetTime()
	local s = Core.auras(me)
	local known = s ~= nil and not s.partial
	local onRow = {} -- the auras that have a row of their own
	local function row(part, icon, name, e, word, off, n, unknown)
		if e and e.name then onRow[e.name] = true end
		local left = leftOf(e)
		if left and left <= 0 then e, left = nil, nil end
		rows[#rows + 1] = { part = part, icon = icon, name = name or "?", have = e ~= nil, left = left, dur = e and e.dur or nil,
			word = word, off = off, n = n, unknown = unknown and e == nil or nil }
	end
	local function bags(n) return L("çantada ", "in bags: ") .. n end
	local NONE = L("yok", "none")
	local MISSING = known and NONE or "?" -- (for what is read from your buffs)
	for _, b in ipairs(Core.classBuffs()) do
		local spell = Core.buffSpell(b)
		local name = spell and not b.carry and Core.spellName(spell) or Core.buffLabel(b)
		local icon = Core.spellIcon(spell or b.spell or (b.family or {})[1])
		local off = not Core.wanted(b)
		if b.blessing then
			local e = Core.find(me, blessingNames())
			row("buffs", e and e.icon or Core.spellIcon(ns.BLESSINGS.kings.spell), e and e.name or name, e, not e and MISSING or nil, off and not e, nil, not known)
		elseif b.carry then
			local n, from, id = 0, Core.carryRank(b) or 1, nil
			for k = from, b.make and #b.carry or from do -- (as Core.carried: a better one another warlock gave you counts too)
				for i = 2, #b.carry[k] do
					local have = Core.count(b.carry[k][i])
					if have > 0 then n, id = n + have, b.carry[k][i] end
				end
			end
			id = id or b.carry[from][2]
			local _, _, _, art = Core.itemInfo(id)
			row("items", art or icon, Core.itemInfo(id) or name, n > 0 and { exp = 0 } or nil, n > 0 and bags(n) or NONE, off, n)
		elseif b.pet then
			local out = yes(ask(UnitExists, "pet")) and not yes(ask(UnitIsDead, "pet"))
			row("buffs", icon, out and ask(UnitName, "pet") or name, out and { exp = 0 } or nil, out and L("yanında", "with you") or NONE, off and not out)
		elseif b.weapon then
			local left = enchantLeft(1, true)
			row("buffs", icon, name, left and { exp = now + left, dur = Core.isForever() and 3600 or 300 } or nil, not left and (off and L("kapalı", "off") or NONE) or nil, off and not left)
		else
			local set = buffNames(b)
			local e = Core.find(me, set, not (b.party or b.any)) -- (another paladin's aura is not yours)
			if e == nil and b.form and Core.inForm(set) then e = { exp = 0 } end
			local word = not e and (off and L("kapalı", "off") or not known and "?" or b.combat and L("savaşta gelir", "comes in a fight") or NONE) or nil
			row("buffs", e and e.icon or icon, b.family and e and e.name or name, e, word, off and not e, nil, not known)
		end
	end
	local fed, foods = Core.fed(me), false
	for _, it in ipairs(db.items) do
		local name, _, _, icon = Core.itemInfo(it.id)
		local kind = it.kind or Core.itemKind(it.id)
		local n = Core.count(it.id)
		local e
		if kind == "food" then
			e, foods = fed, true
		elseif kind == "weapon" then
			local left = enchantLeft(it.hand or 1, imbuesOf(it.id)) -- (an oil, or a poison)
			e = left and { exp = now + left, dur = 1800 } or nil
		elseif s then
			local spell, id = Core.itemSpell(it.id)
			e = (id and s.id[id]) or (spell and s.name[spell]) or (db.itemAura[it.id] and s.name[db.itemAura[it.id]]) or nil
			if e and e.exp ~= 0 and e.exp <= now then e = nil end
		end
		local min = not e and Core.levelFor(it.id) or nil
		local wrong = not e and not min and n > 0 and Core.noWeaponFor(it)
		local hid = kind ~= "weapon" and not known and not min
		row("items", icon, name and (n > 0 and name .. " (" .. n .. ")" or name), e,
			not e and (min and Core.levelWord(min) or wrong and L("silaha uymaz", "wrong weapon") or hid and "?" or n > 0 and NONE or bags(0)) or nil,
			min ~= nil or wrong, n, hid)
	end
	if not foods and (fed or db.autoFood) then
		row("items", fed and fed.icon or Core.spellIcon(ns.WELL_FED_SPELL), fed and fed.name or Core.wellFedName(), fed, not fed and MISSING or nil, nil, nil, not known)
	end
	if db.water and not NO_MANA[Core.playerClass()] then
		local id = Core.bagWater()
		if id then
			local name, _, _, icon = Core.itemInfo(id)
			row("items", icon, name, { exp = 0 }, bags(Core.count(id)), nil, Core.count(id))
		end
	end
	for _, e in ipairs(s and s.list or {}) do
		if not onRow[e.name] and e.icon and (e.dur or 0) >= 600 and e.exp > now and not Core.isWellFed(e) then
			row("others", e.icon, e.name, e)
		end
	end
	return rows
end

-- ---------------------------------------------------------------------------------------------
-- /bu

-- What the addon sees, for a screenshot: the client, whether the auras can be read, your buffs, the items you track, the
-- weapon, the frames.
function Core.reportLines()
	local out = {}
	local function add(s) out[#out + 1] = s end
	add("v" .. ns.VERSION .. " · " .. (Core.isForever() and "WoW Forever" or "Classic Era") .. " · " .. tostring(GetBuildInfo and GetBuildInfo() or "?")
		.. " · " .. Core.playerClass())
	add(L("Buff'lar okunabiliyor: ", "Buffs can be read: ") .. (Core.hidden() and L("hayır (oyun gizliyor)", "no (the game hides them)") or L("evet", "yes")))
	for _, b in ipairs(Core.classBuffs()) do
		local spell = Core.buffSpell(b)
		if spell then
			local top = b.ranks and Core.topIndex(b.ranks)
			add("- " .. tostring(Core.spellName(spell)) .. (top and (" " .. L("rütbe", "rank") .. " " .. top .. "/" .. #b.ranks) or "")
				.. (Core.wanted(b) and "" or L(" (kapalı)", " (off)")))
		end
	end
	if Core.playerClass() == "PALADIN" then shareLines(add) end
	local big = ns.Buttons.shown
	if big then
		add(tostring(Core.buffLabel(big.b)) .. " > " .. (big.read and L("okunuyor", "read") or L("oyun çiziyor", "drawn by the game"))
			.. (GetTime() < (big.till or 0) and L(" (bekleme süresinde)", " (on cooldown)") or ""))
	end
	-- the game's own measure of what addons take of a frame (60 frames a second: 16.7 ms each)
	local metric, prof = Enum and Enum.AddOnProfilerMetric, C_AddOnProfiler
	if metric and prof then
		local function ms(v) return type(v) == "number" and ("%.2f ms"):format(v) or "?" end
		add(L("Yük: ortalama ", "Load: on average ") .. ms(ask(prof.GetAddOnMetric, ADDON, metric.SessionAverageTime))
			.. L(", en uzun ", ", longest ") .. ms(ask(prof.GetAddOnMetric, ADDON, metric.PeakTime))
			.. L(", 10 ms üstü ", ", over 10 ms ") .. tostring(ask(prof.GetAddOnMetric, ADDON, metric.CountTimeOver10Ms) or "?") .. L(" kez", " times"))
		local t = {}
		for _, r in ipairs(ask(prof.GetTopKAddOnsForMetric, metric.CountTimeOver10Ms, 4) or {}) do
			if type(r) == "table" and not secret(r.metricValue) then t[#t + 1] = tostring(r.addOnName) .. " " .. tostring(r.metricValue) end
		end
		if #t > 0 then add(L("10 ms üstü en çok: ", "Most often over 10 ms: ") .. table.concat(t, ", ")) end
	end
	if ns.Rescue then ns.Rescue.reportLines(add) end
	local me = Core.group()[1]
	local s = Core.auras(me)
	for i, e in ipairs(s and s.list or {}) do
		add(i .. ". " .. tostring(e.name) .. " · id " .. tostring(e.id) .. " · " .. (e.exp == 0 and "+" or Parser.fmtTime(e.exp - GetTime()))
			.. (e.mine and L(" · senden", " · yours") or ""))
	end
	local water, mana = Core.bagWater(), ask(UnitPower, "player", 0)
	if water then
		add(L("Su: ", "Water: ") .. tostring(Core.itemInfo(water)) .. " · mana " .. (mana and (mana .. "/" .. tostring(ask(UnitPowerMax, "player", 0)))
			or L("gizli", "hidden") .. " [" .. Core.manaReport() .. "]") .. (Core.lowMana() and L(" (az)", " (low)") or "") .. (db.water and "" or L(" (kapalı)", " (off)")))
	end
	local meal = db.meal and Core.bagMeal()
	if meal then
		local low = Core.lowHealth()
		add(L("Can için yemek: ", "Food for your health: ") .. tostring(Core.itemInfo(meal)) .. " · " .. (low == nil and L("can gizli", "health hidden") or low and L("can az", "health low") or L("can yeter", "health fine")))
	end
	for _, it in ipairs(db.items) do
		local kind, _, on, late = Core.itemKind(it.id)
		local min = Core.levelFor(it.id)
		add("* " .. tostring(Core.itemInfo(it.id)) .. " x" .. Core.count(it.id) .. " · " .. (min and Core.levelWord(min) .. " · " or Core.noWeaponFor(it) and L("silaha uymaz · ", "wrong weapon · ") or "") .. (late and "..." or tostring(kind)) .. (imbuesOf(it.id) and " imbue" or "")
			.. (on and " " .. on or "") .. " · " .. tostring((Core.itemSpell(it.id))) .. (db.itemAura[it.id] and " > " .. db.itemAura[it.id] or ""))
	end
	for hand = 1, 2 do
		local list = Core.weaponEnchants(hand)
		local t = {}
		for _, e in ipairs(list or {}) do t[#t + 1] = Parser.fmtTime(e.left) .. (e.imbue and " imbue" or "") end
		add((hand == 1 and L("Ana el: ", "Main hand: ") or L("Yan el: ", "Off hand: ")) .. (list == nil and "?" or #t == 0 and "-" or table.concat(t, ", ")))
	end
	for _, m in ipairs(Core.group()) do
		if not m.me then
			local f = ns.Buttons.frameOf(m.unit)
			add(m.unit .. ": " .. L("çerçeve ", "frame ") .. tostring(f and ((f.GetDebugName and ask(f.GetDebugName, f)) or (f.GetName and f:GetName()) or "?") or "-"))
		end
	end
	return out
end

SLASH_BUFFUPFOREVER1, SLASH_BUFFUPFOREVER2 = "/bu", "/buffupforever"
-- (only our own key: assigning the game's table itself, even to itself, taints every slash command in our name)
SlashCmdList.BUFFUPFOREVER = function(msg)
	if not db then return end
	local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if cmd == "" then
		ns.Window.toggle()
	elseif cmd == "kim" or cmd == "who" then
		ns.Window.toggle(3)
	elseif cmd == "lang" or cmd == "dil" then
		if rest == "tr" or rest == "en" then
			ns.root.lang = rest
			Print(rest == "tr" and "Dil: Türkçe. /reload ile uygulanır." or "Language: English. Applies after /reload.")
		else
			Print("/bu lang tr | en")
		end
	elseif cmd == "harf" then
		ns.root.realLetters = not ns.root.realLetters
		Print(L("ş, ğ, ı harfleri: ", "The letters ş, ğ, ı: ") .. (ns.root.realLetters and L("olduğu gibi", "as they are") or "s, g, i") .. " (/reload)")
	elseif cmd == "reset" then
		ns.Buttons.resetPlaces()
		Print(L("Düğmeler ilk yerlerine döndü.", "The buttons are back in their first place."))
	elseif cmd == "lock" or cmd == "kilit" then
		db.locked = not db.locked
		Print(db.locked and L("Yerleri kilitli.", "Their place is locked.") or L("Yerleri açık: Alt + sürükle.", "Their place is unlocked: Alt + drag."))
	elseif cmd == "minimap" and ns.MinimapButton then
		ns.MinimapButton.show(ns.root.minimap == false)
		ns.Window.refresh()
		Print(ns.root.minimap and L("Minimap düğmesi açık.", "The minimap button is shown.") or L("Minimap düğmesi gizli.", "The minimap button is hidden."))
	elseif cmd == "rapor" or cmd == "report" then
		for _, s in ipairs(Core.reportLines()) do Print(s) end
	elseif cmd == "log" then
		for _, s in ipairs(ns.root.log or {}) do Print(s) end
	else
		Print(L("/bu: pencere · /bu kim: kimde ne var · /bu lock: yerlerini kilitle · /bu reset: ilk yerleri · /bu minimap: minimap düğmesi · /bu lang tr|en · /bu rapor",
			"/bu: the window · /bu who: who has what · /bu lock: lock their place · /bu reset: first place · /bu minimap: the minimap button · /bu lang tr|en · /bu report"))
	end
end

function BuffUpForever_OnAddonCompartmentClick() ns.Window.toggle() end
