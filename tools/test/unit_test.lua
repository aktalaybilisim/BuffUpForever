-- Unit tests of the pure parts (no game calls): Data.lua and Parser.lua only. check.js runs this after the syntax
-- check; %DIR% is the addon folder.
local dir = "%DIR%"
local ns = {}
assert(loadfile(dir .. "/Data.lua"))("BuffUpForever", ns)
assert(loadfile(dir .. "/Parser.lua"))("BuffUpForever", ns)
assert(loadfile(dir .. "/Snap.lua"))("BuffUpForever", ns)
local P = ns.Parser

local bad, n = 0, 0
local function case(got, want, what)
	n = n + 1
	if got ~= want then
		bad = bad + 1
		print(string.format("FAIL %-56s -> %s   (expected %s)", what, tostring(got), tostring(want)))
	end
end

-- the rank that lands on someone
local INT = { 1, 14, 28, 42, 56 }
case(P.rankFor(INT, 5, 60), 5, "level 60 gets the highest rank")
case(P.rankFor(INT, 5, 46), 5, "rank 5 (56) lands on level 46")
case(P.rankFor(INT, 5, 45), 4, "not on level 45: rank 4")
case(P.rankFor(INT, 5, 3), 1, "level 3 gets rank 1")
case(P.rankFor(INT, 2, 60), 2, "never above the highest you know")
case(P.rankFor({ 30, 42, 56 }, 3, 12), nil, "none lands on level 12")
case(P.rankFor(INT, 5, nil), 5, "level not known: the highest")
case(P.rankFor(INT, 5, -1), 5, "level not known (skull): the highest")
case(P.rankFor(INT, nil, 60), nil, "you know none")

-- about to end
case(P.soon(299, 3600, 5), true, "under 5 minutes of an hour")
case(P.soon(301, 3600, 5), false, "over 5 minutes of an hour")
case(P.soon(120, 300, 5), false, "a 5 minute blessing with 2 left: not yet")
case(P.soon(59, 300, 5), true, "a 5 minute blessing in its last minute")
case(P.soon(60, 3600, 0), false, "turned off")
case(P.soon(nil, nil, 5), false, "no end")
case(P.soon(-3, 3600, 5), false, "already gone")
case(P.soon(200, 0, 5), true, "its whole length not known: the minutes count")

-- who a group version goes for
local function m(sub, class, ok) return { sub = sub, class = class, ok = ok ~= false } end
local list = { m(1, "MAGE"), m(1, "MAGE"), m(2, "PRIEST"), m(2, "MAGE"), m(2, "PRIEST") }
case(#P.groupSet(list, "all"), 5, "the whole raid")
case(#P.groupSet(list, "sub"), 3, "the subgroup with the most")
case(P.groupSet(list, "sub")[1].sub, 2, "that is the second")
case(#P.groupSet(list, "class"), 3, "the class with the most")
case(P.groupSet({ m(1, "MAGE"), m(1, "MAGE") }, "all"), nil, "two are too few")
case(P.groupSet({ m(1), m(1), m(1, nil, false) }, "all"), nil, "one it does not land on does not count")

-- a camp's buff
case(P.campStops(25, 22), true, "a weaker cast is refused")
case(P.campStops(25, 25), true, "an equal one too")
case(P.campStops(25, 31), false, "a stronger one goes")
case(P.campStops(nil, 31), false, "no camp buff")

-- Edit Mode's magnets
local Snap = ns.Snap
local function box(l, b, w, h) return { l = l, r = l + w, b = b, t = b + h } end
local function finds(bx, scene)
	scene.w, scene.h, scene.boxes, scene.range = 1920, 1080, scene.boxes or {}, 8
	local dx, dy, x, y = Snap.find(bx, scene)
	return ("%g %g %s %s"):format(dx, dy, x and ("%g"):format(x) or "nil", y and ("%g"):format(y) or "nil")
end
case(finds(box(905, 300, 100, 40), {}), "5 0 960 nil", "the middle of the screen")
case(finds(box(953, 300, 100, 40), {}), "7 0 960 nil", "a side in the middle")
case(finds(box(952, 300, 10, 10), {}), "3 0 960 nil", "its middle in the middle goes before a side, also a nearer one")
case(finds(box(905, 516, 100, 40), {}), "5 4 960 540", "both ways")
case(finds(box(3, 1035, 100, 40), {}), "-3 5 0 1080", "the screen's edges")
case(finds(box(700, 300, 100, 40), {}), "0 0 nil nil", "nothing near")
case(finds(box(755, 336, 90, 40), { step = 100 }), "5 4 760 340", "the grid's lines")
case(finds(box(300, 245, 100, 40), { boxes = { box(290, 200, 120, 40) } }), "0 -5 350 240", "on a frame, middle over middle")
case(finds(box(415, 203, 100, 40), { boxes = { box(290, 200, 120, 40) } }), "-5 -3 410 220", "beside it, level with it")
case(finds(box(600, 245, 100, 40), { boxes = { box(290, 200, 120, 40) } }), "0 0 nil nil", "not over it: nothing")
local function hangs(bx, side) local p, x, y = Snap.anchor(bx, 1920, 1080, side) return ("%s %g %g"):format(p, x, y) end
case(hangs(box(910, 520, 100, 40)), "CENTER 0 0", "hung by its middle")
case(hangs(box(10, 20, 100, 40)), "BOTTOMLEFT 10 20", "by the near corner")
case(hangs(box(1810, 1030, 100, 40)), "TOPRIGHT -10 -10", "the other corner")
case(hangs(box(10, 20, 100, 40), "RIGHT"), "BOTTOMRIGHT -1810 20", "by the side asked for")
case(hangs(box(10, 20, 100, 40), ""), "BOTTOM -900 20", "by its middle, anywhere")

-- the one key
local miss, ending, barrier, oil = { k = "miss" }, { k = "ending", left = 60 }, { k = "barrier", combat = true }, { k = "oil", item = 1 }
local gNext, gFar, gEnding = { k = "g", unit = "party1" }, { k = "far" }, { k = "ge", unit = "party2", left = 100 }
local function nxt(own, group, items) local r = P.nextNeed(own, group, items) return r and r.k end
case(nxt({ barrier, ending, miss }, { gNext }), "miss", "yours first")
case(nxt({ barrier, ending }, { gFar, gNext }), "g", "then the others' within reach")
case(nxt({ barrier, ending }, { gFar, gEnding }), "ending", "then yours about to end")
case(nxt({ barrier }, { gEnding }), "ge", "then theirs about to end")
case(nxt({ barrier }, { gFar }), "barrier", "the one for a fight after them")
case(nxt({ oil }, {}), nil, "an item only when wanted")
case(nxt({ oil }, {}, true), "oil", "an item, wanted")
case(nxt({}, {}), nil, "nothing")
local meal, stale = { k = "meal", item = 2, sit = true }, { k = "stale", item = 3, sit = true, left = 30 }
local oilEnding = { k = "oil ending", item = 5, left = 60 }
case(nxt({ oil, ending }, { gNext }, true), "g", "the others' buffs before your oil")
case(nxt({ oil, ending }, { gEnding }, true), "ending", "what is about to end before it too")
case(nxt({ oil }, { gEnding }, true), "ge", "also the others'")
case(nxt({ oil, oilEnding, meal, barrier }, {}, true), "barrier", "Ice Barrier before an oil, a scroll, food")
case(nxt({ stale, meal, oilEnding, oil }, {}, true), "oil", "then the missing item")
case(nxt({ stale, meal, oilEnding }, {}, true), "oil ending", "the one about to end; food waits for everything else")
case(nxt({ meal, barrier, ending }, { gEnding }, true), "ending", "what is about to end before food")
case(nxt({ meal, barrier }, {}, true), "barrier", "Ice Barrier before food")
case(nxt({ meal }, { gFar }, true), "meal", "food when nobody else can be reached")
case(nxt({ stale, meal }, {}, true), "meal", "a missing one before one about to end, food too")
case(nxt({ meal }, {}), nil, "food only when the key may use items")
local water = { k = "water", item = 4, sit = true, beside = true }
case(nxt({ stale, water }, {}, true), "stale", "a food about to end before the water beside it")
case(nxt({ water }, {}, true), "water", "a water alone")
water.first, meal.first = true, true
case(nxt({ water, meal, miss, barrier }, { gNext }, true), "water", "your mana is gone: you drink before any buff")
case(nxt({ water, meal, miss }, { gNext }), "miss", "not when the key may use no items")
water.first, meal.first = nil, nil
local gem, ankh = { k = "gem", make = true }, { k = "ankh", idle = true }
case(nxt({ gem, miss }, {}), "miss", "a buff before a mana gem")
case(nxt({ gem }, { gNext }), "g", "the others' buffs before it too")
case(nxt({ gem, ending }, { gEnding }), "ending", "and what is about to end")
case(nxt({ gem, oil, meal, barrier }, {}, true), "barrier", "Ice Barrier before a mana gem")
case(nxt({ oil, meal, gem }, {}, true), "gem", "a mana gem before your items and food")
case(nxt({ ankh }, {}, true), nil, "an Ankh is not cast")
case(nxt({ ankh, meal }, {}, true), "meal", "and is not in the way")
case(P.fightMacro("Ice Barrier", {}), nil, "a fight, nothing else missing: no macro")
case(P.fightMacro("Ice Barrier", { "Arcane Intellect", "Ice Armor" }),
	"/cast [@player] Ice Barrier\n/castsequence [@player] reset=combat Arcane Intellect, Ice Armor, null", "Ice Barrier, then the others once")
local long = {}
for i = 1, 20 do long[i] = "A Spell With A Long Name " .. i end
case(#P.fightMacro("Ice Barrier", long) <= 255, true, "no longer than a macro may be")
case(P.fightMacro("Ice Barrier", long):sub(-6), ", null", "and it still ends")
case(P.sits("use: restores 1392 health over 30 sec. must remain seated while eating."), true, "you sit down for food")
case(P.sits("use: restores 1392 health over 30 sec. if you spend at least 10 sec eating, you will become well fed"), true, "also where the text only speaks of eating")
case(P.sits("use: restores 2934 mana over 30 sec. must remain seated while drinking."), true, "and for a drink")
case(P.sits("use: increases agility by 25 for 1 hour."), false, "not for an elixir")
case(P.sits("use: heating oil for 30 min."), false, "a word that only ends like it")
case(P.sits(nil), false, "no text")
case(P.mana("use: restores 2934 mana over 30 sec. must remain seated while drinking."), 2934, "a water's mana")
case(P.mana("use: restores 2148 health and 4,410 mana over 30 sec. must remain seated while eating."), 4410, "a food that gives both")
case(P.mana("use: restores 4% of your mana per second for 30 sec. must remain seated while drinking."), math.huge, "a share of all your mana")
case(P.mana("restores 100% health and 100% mana over 20 sec."), math.huge, "written the other way")
case(P.mana("use: restores 874 health over 27 sec. you will become well fed and gain 8 mana every 5 seconds for 10 min."), nil, "mana after the meal is not it")
case(P.mana(nil), nil, "no text, no mana")

-- items
local o = { fed = "well fed", weapon = "weapon" }
local food = { fed = "well fed", food = true }
case(P.itemKind("use: restores 874 health over 24 sec. must remain seated while eating. if you spend at least 10 seconds eating you will become well fed and gain 12 stamina", food), "food", "a food that makes you Well Fed")
case(P.itemKind("use: restores 1392 health over 30 sec. must remain seated while eating.", food), nil, "a plain food")
case(P.itemKind("use: restores 61 health over 18 sec. also increases your stamina by 10 for 10 min.", food), "food", "a food that gives something more")
case(P.itemKind("use: restores 1392 health over 30 sec. if you spend at least 10 sec eating, you will become well fed and gain 9 spell damage for 15 min.", o), "food", "WoW Forever's Nutritious Food")
case(P.itemKind("use: your well fed buffs metabolize 50% slower. lasts 1 hour.", o), "elixir", "one that speaks of your Well Fed buffs is no food")
do
	local stats, mage = { spell = { "spell damage" }, int = { "intellect" }, sta = { "stamina" } }, { spell = 6, int = 5, sta = 1 }
	case(P.foodRank("restores health. you will become well fed and gain 9 spell damage for 15 min.", stats, mage), 606, "a food's rank: its best stat")
	case(P.foodRank("well fed and gain 5 stamina and intellect", stats, mage), 506, "two stats: the sum breaks a tie")
	case(P.foodRank("well fed and gain 10 fishing skill", stats, mage), 0, "nothing the class wants")
	case(P.foodRank("gives intellect. well fed and gain 5 stamina", stats, mage), 101, "only what the buff gives counts")
end
case(P.itemKind("scroll of imbue balefrost\nuse: imbue a staff with magic for 1 hour, reducing your spell targets' frost resistance by 10.", o), "weapon", "a scroll that imbues")
case(select(2, P.itemKind("use: imbue a dagger with magic for 1 hour.", o)), "dagger", "the weapon it goes on")
case(P.itemKind("use: imbue a cloak with resistance for 60 minutes.", o), "elixir", "a cloak is no weapon")
case(P.itemKind("use: increases agility by 25 for 1 hour.", o), "elixir", "an elixir")
case(P.itemKind("use: increases the target's stamina by 16 for 30 min.", o), "elixir", "a scroll")
case(P.itemKind("use: while applied to target weapon it restores 12 mana. lasts 30 minutes.", o), "weapon", "an oil")
case(P.itemKind("use: coats a weapon with poison that lasts for 30 minutes.", o), "weapon", "a poison")
case(P.itemKind("use: restores 1050 to 1750 health.", o), nil, "a healing potion")
case(P.itemKind("use: increases the player's run speed by 40% for 15 sec.", o), nil, "a swiftness potion")
case(P.itemKind(nil, o), nil, "no text")

-- the order of a list
local l = { "a", "b", "c", "d" }
case(P.move(l, 1, 3), true, "a moves")
case(table.concat(l), "bcad", "to the third place")
case(P.move(l, 4, 1), true, "d moves")
case(table.concat(l), "dbca", "to the front")
case(P.move(l, 2, 2), false, "the same place")
case(P.move(l, 2, 9), false, "out of the list")

-- labels
case(P.fmtTime(7200), "2h", "2 hours")
case(P.fmtTime(3599), "59m", "an hour less a second")
case(P.fmtTime(252), "4:12", "minutes")
case(P.fmtTime(41.2), "42", "seconds")
case(P.fmtTime(0), "", "none")
case(P.shortKey("SHIFT-1"), "S-1", "Shift + 1")
case(P.shortKey("CTRL-NUMPAD3"), "C-N3", "Ctrl + number pad 3")
case(P.shortKey("MOUSEWHEELUP"), "WU", "wheel up")
case(P.shortKey(nil), "", "no key")

-- letters
case(ns.T("Sıradaki eksik buff'ı at, ŞĞİ çöü"), "Siradaki eksik buff'i at, SGI çöü", "letters the fonts lack")

-- the tables: each rank has its level, its points (where given), each group rank its reagent
local function whole(b, what)
	if b.ranks then
		case(#b.ranks, #(b.levels or {}), what .. ": a level for each rank")
		if b.points then case(#b.points, #b.ranks, what .. ": points for each rank") end
		for i = 2, #(b.levels or {}) do case(b.levels[i] > b.levels[i - 1], true, what .. ": levels go up") end
	end
	if b.camp then case(ns.CAMP[b.camp] ~= nil, true, what .. ": its camp buff") end
	if b.group then
		case(#b.group.ranks, #b.group.levels, what .. ": a level for each group rank")
		if b.group.reagents then case(#b.group.reagents, #b.group.ranks, what .. ": a reagent for each group rank") end
	end
end
for _, class in ipairs(ns.CLASSES) do
	local keys = {}
	for _, b in ipairs(ns.CLASS_BUFFS[class]) do
		case(keys[b.key], nil, class .. " " .. b.key .. ": one of its key")
		keys[b.key] = true
		case(b.spell ~= nil or b.family ~= nil or b.blessing == true or b.carry ~= nil, true, class .. " " .. b.key .. ": a spell")
		for i, row in ipairs(b.carry or {}) do case(#row >= 2, true, class .. " " .. b.key .. ": a spell and its item, rank " .. i) end
		whole(b, class .. " " .. b.key)
	end
end
for k, b in pairs(ns.BLESSINGS) do whole(b, k) end
for _, k in ipairs(ns.BLESS_STEPS) do case(k == "auto" or k == "none" or ns.BLESSINGS[k] ~= nil, true, "blessing step " .. k) end

print(bad == 0 and ("ALL " .. n .. " UNIT CASES PASS") or (bad .. " OF " .. n .. " UNIT CASE(S) FAILED"))
if bad > 0 then error("unit cases failed") end
