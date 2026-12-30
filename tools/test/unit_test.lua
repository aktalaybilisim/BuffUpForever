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

-- how long what an item's Use: does lasts
case(P.useLasts("use: increases damage and healing done by magical spells and effects by up to 175 for 15 sec. (1 min, 30 sec cooldown)"), 15, "for 15 sec, not its cooldown")
case(P.useLasts("use: absorbs 750 to 1250 damage. lasts 20 sec."), 20, "lasts 20 sec")
case(P.useLasts("use: heals 300 damage over 9 sec."), 9, "over 9 sec")
case(P.useLasts("equip: restores 6 mana per 5 sec.\nuse: transform all enemies within 10 yds into scarabs, slowing movement speed by 45% for 10 sec. qiraji and silithid targets are stunned for 5 sec. (7 min cooldown)"), 10, "the longest of two (Theka's Last Breath)")
case(P.useLasts("use: your next 5 spells within 20 sec cost less. the next 1.5 min you glow."), 90, "minutes")
case(P.useLasts("equip: chance to do something for 10 sec.\nuse: gives 60 mana."), nil, "not its Equip:")
case(P.useLasts("benutzen: erhöht den schaden 15 sek. lang."), nil, "another language: not known")
case(P.useLasts(nil), nil, "no text")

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
case(nxt({ ending, miss, barrier }, { gNext }), "barrier", "the one for a fight first, before a missing buff (Dampen Magic)")
case(nxt({ ending, miss }, { gNext }), "miss", "then yours")
case(nxt({ ending }, { gFar, gNext }), "g", "then the others' within reach")
case(nxt({ ending }, { gFar, gEnding }), "ending", "then yours about to end")
case(nxt({}, { gEnding }), "ge", "then theirs about to end")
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
case(nxt({ meal, ending }, { gEnding }, true), "ending", "what is about to end before food")
case(nxt({ meal, barrier }, {}, true), "barrier", "Ice Barrier before food")
case(nxt({ meal }, { gFar }, true), "meal", "food when nobody else can be reached")
case(nxt({ stale, meal }, {}, true), "meal", "a missing one before one about to end, food too")
case(nxt({ meal }, {}), nil, "food only when the key may use items")
local water = { k = "water", item = 4, sit = true, beside = true }
case(P.meal("use: restores 2148 health over 30 sec. must remain seated while eating."), 2148, "what a food gives back")
case(P.meal("use: restores 3,180 health over 30 sec."), 3180, "with a comma")
case(P.meal("use: restores 2148 health and 4410 mana over 30 sec."), 2148, "one that gives mana too")
case(P.meal("use: restores 1992 mana over 30 sec."), nil, "a water gives none")
case(nxt({ water, { k = "bread", item = 6, sit = true, beside = true } }, {}, true), "water", "the water before the food for your health")
case(nxt({ stale, water }, {}, true), "stale", "a food about to end before the water beside it")
case(nxt({ water }, {}, true), "water", "a water alone")
water.first, meal.first = true, true
case(nxt({ water, meal, miss, barrier }, { gNext }, true), "water", "your mana is gone: you drink before any buff")
case(nxt({ water, meal, barrier }, {}, true), "water", "and before Ice Barrier: only that comes before it")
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
-- The rescue buttons
case(P.healing("use: restores 1050 to 1750 health."), 1400, "a healing potion: the middle of what it gives")
case(P.healing("use: restores 1,440 to 1,760 mana and health."), nil, "not what speaks of something else")
case(P.healing("use: restores 2148 health over 30 sec. must remain seated while eating."), nil, "food is no potion")
case(P.healing(nil), nil, "no text yet")
case(table.concat(P.tiers(3, 5), " "), "3 2 1", "few ranks: all of them, the highest first")
case(table.concat(P.tiers(11, 5), " "), "11 9 6 4 1", "many: spread from the highest to the lowest")
local function presses(...) return table.concat(P.presses(...), " | ") end
local one, two, shield = { macro = "/use item:1", item = true }, { macro = "/use item:2", item = true }, { macro = "/cast B" }
case(presses({ one, two }, "/cast A"), "/use item:1\n/cast A | /use item:2\n/cast A", "a key's presses: one item with each, and the heal")
case(presses({ one, shield }, "/cast A"), "/use item:1\n/cast A | /cast B", "a spell has a press of its own, without the heal")
case(presses({ shield }, "/cast A"), "/cast B | /cast A", "no item: the heal comes after it")
case(presses({ one }), "/use item:1", "only an item")
case(presses({}, "/cast A"), "/cast A", "only a heal")
case(#P.presses({}), 0, "nothing")
case(P.healing("use: instantly restores 1,440 life."), 1440, "a Healthstone")
case(P.healing("use: restores 400 health over 10 sec."), nil, "not at once")
case(table.concat(P.fightPresses("Ice Barrier", {}, "Evocation"), " | "), "/cast [@player,nochanneling:Evocation] Ice Barrier", "only Ice Barrier, not into Evocation")
case(P.fightPresses("Ice Barrier", {}), nil, "a fight, nothing else missing: no macro")
case(table.concat(P.fightPresses("Ice Barrier", { "Arcane Intellect", "Ice Armor" }), " | "),
	"/cast [@player] Ice Barrier | /castsequence [@player] reset=combat Arcane Intellect, Ice Armor, null", "Ice Barrier and the others in turn, never two casts in one press")
local long = {}
for i = 1, 20 do long[i] = "A Spell With A Long Name " .. i end
case(#P.fightPresses("Ice Barrier", long)[2] <= 255, true, "no longer than a macro may be")
case(P.fightPresses("Ice Barrier", long)[2]:sub(-6), ", null", "and it still ends")
case(table.concat(P.fightTurns({ "Blessing of Might", "Righteous Fury" }), " | "),
	"/castsequence [@player] reset=combat Blessing of Might, null | /castsequence [@player] reset=combat Righteous Fury, null", "no Ice Barrier: a press for each, one refused holds up no other")
case(table.concat(P.fightTurns({ "Mark of the Wild" }, "form:0"), " | "), "/castsequence [@player,form:0] reset=combat Mark of the Wild, null", "a druid's: in no form only")
case(#P.fightTurns({}), 0, "nothing missing")
case(select(2, P.itemKind("use: increase the damage of a blunt weapon by 2 for 30 minutes.")), "blunt", "a weightstone")
case(select(2, P.itemKind("use: increase sharp weapon damage by 2 for 30 minutes.")), "sharp", "a sharpening stone")
case(select(2, P.itemKind("use: while applied to target weapon it restores 5 mana to the caster every 5 seconds. lasts for 30 minutes.")), nil, "an oil goes on any")
case(P.says("You must reach level %d to use that item.", "You must reach level 20 to use that item."), true, "a text of the game with a number in it")
case(P.says("Must have a %1$s equipped", "Must have a Two-Handed Mace (any) equipped"), true, "with a word in it")
case(P.says("You must reach level %d to use that item.", "You must reach level 20 to use that item. Now."), false, "not one that goes on")
case(P.says(nil, "x"), false, "a text this client does not have")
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
case(P.plain("Lasts for 1 |4hour:hrs;."), "Lasts for 1 hour.", "the game's raw text: one hour")
case(P.plain("|cff00ff00for 2 |4hour:hrs;|r, then 3\194\160min"), "for 2 hrs, then 3 min", "two, with a color and a space that does not break")
case(P.plain("no number |4day:days; here: 5 min"), "no number days here: 5 min", "nothing else is changed")
case(P.itemKind("use: increases the player's maximum mana by 2000 for 2 hrs.", o), "elixir", "a flask")
case(P.itemKind("use: allows the imbiber to breathe water for 3 hrsx.", o), nil, "a whole word only")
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

-- paladins: what they tell each other, and who gives what
do
	local keys, classes = ns.BLESS_KEYS, ns.CLASSES
	local s = { id = "Player-4-0ABC", on = true, rank = { might = 7, wisdom = 6, kings = 1 }, extra = { might = 5 }, choice = { WARRIOR = "might", DRUID = "none" } }
	local text = P.packShare(s, keys, classes, true)
	case(text, "1:Player-4-0ABC:1:756010000000:1-------0:?", "a message")
	local back, asks = P.readShare(text, keys, classes)
	case(back.id == s.id and back.on and asks and back.rank.might == 7 and back.extra.might == 5 and back.rank.kings == 1 and back.rank.light == 0, true, "read again")
	case(back.choice.WARRIOR .. " " .. back.choice.DRUID .. " " .. tostring(back.choice.MAGE), "might none nil", "with what they chose")
	case(select(2, P.readShare(P.packShare(s, keys, classes), keys, classes)), false, "no question")
	for _, t in ipairs({ "", "hello", "2:A-1:1:756010000000:1-------0:", "1:A-1:1:75:1-------0:", "1:A-1:1:756010000000:1:", "1:A-1:x:756010000000:1-------0:",
		"1::1:756010000000:1-------0:" }) do
		case(P.readShare(t, keys, classes), nil, "not a message: " .. t)
	end
	case(P.readShare(nil, keys, classes), nil, "nor is nothing")
	case(P.readShare("1:A-1:1:7560100000009911:1-------0---:?more", keys, classes) ~= nil, true, "a newer version's longer one is read")

	-- PallyPower's messages
	local pk, pc = ns.PALLY.keys, ns.PALLY.classes
	case(P.packPally(s, { WARRIOR = "might", MAGE = "wisdom", SHAMAN = "kings" }, pk, pc), "SELF 607510nnnnnn@2nnnnn1n3", "yours, as PallyPower writes it")
	local era = {}
	for i = 1, 8 do era[i] = pc[i] end
	case(P.packPally(s, { WARRIOR = "might", SHAMAN = "kings" }, pk, era), "SELF 607510nnnnnn@2nnnnnnnn", "Classic Era: nothing for the ninth, the pets")
	case(P.changePally("SELF 607510nnnnnn@2nnnnn1n3", { WARRIOR = "kings", ROGUE = "might", MAGE = false }, pk, pc), "SELF 607510nnnnnn@32nnnnnn3", "changed by a leader")
	local r = P.readPally("SELF 6075101030nn@22133211n", pk, pc)
	case(r.kind .. r.rank.wisdom .. r.rank.might .. r.extra.might .. r.rank.kings .. r.rank.salvation .. r.rank.light .. r.rank.sanctuary, "self6751130", "theirs: the ranks")
	case(tostring(r.choice.WARRIOR) .. " " .. tostring(r.choice.PRIEST) .. " " .. tostring(r.choice.DRUID) .. " " .. tostring(r.choice.SHAMAN), "might wisdom kings false", "and what each class gets")
	case(P.readPally("REQ", pk, pc).kind, "ask", "a question")
	case(P.readPally("CLEAR SKIP", pk, pc).kind, "clear", "cleared")
	r = P.readPally("ASSIGN Ali Veli 5 1", pk, pc)
	case(r.name .. " " .. r.choice.PALADIN .. " " .. tostring(r.choice.MAGE), "Ali Veli wisdom nil", "one class")
	case(P.readPally("ASSIGN Ali 1 0", pk, pc).choice.WARRIOR, false, "none for it")
	r = P.readPally("PASSIGN Ali-Realm@22133211n", pk, pc)
	case(r.name .. " " .. r.choice.ROGUE .. " " .. tostring(r.choice.SHAMAN), "Ali-Realm might false", "every class")
	r = P.readPally("MASSIGN Ali Veli 3", pk, pc)
	case(r.name .. " " .. r.choice.WARRIOR .. " " .. r.choice.SHAMAN, "Ali Veli kings kings", "one for all")
	case(P.readPally("FREEASSIGN YES | SYMCOUNT 40 | COOLDOWNS:n:n:n:n", pk, pc).yes, true, "others may change theirs")
	case(P.readPally("FREEASSIGN NO", pk, pc).yes, false, "or not")
	for _, t in ipairs({ "", "SELF", "SELF 6070", "SELF 607010nnnnnn", "SELF @123", "ASSIGN Ali x 1", "ASSIGN Ali 1 7", "NASSIGN Ali 1 Can 3", "AASSIGN Ali 1", "ASELF nnnnnnnnnnnnnn@0", "PPLEADER Ali", "PASSIGN Ali" }) do
		case(P.readPally(t, pk, pc), nil, "nothing of use: " .. t)
	end
	case(P.readPally(nil, pk, pc), nil, "nor is nothing")

	local function plan(pals, order)
		local out, got = {}, P.shareBlessings(pals, order)
		for _, p in ipairs(pals) do out[#out + 1] = p.key .. "=" .. tostring(got[p.key]) end
		return table.concat(out, " ")
	end
	local K, M, W = { kings = 1 }, { might = 100 }, { wisdom = 30 }
	local function can(...)
		local out = {}
		for _, t in ipairs({ ... }) do for k, v in pairs(t) do out[k] = v end end
		return out
	end
	local WAR, MAGE = { "kings", "might" }, { "kings", "wisdom" }
	case(plan({ { key = "a", can = can(K, M) } }, WAR), "a=kings", "one paladin: the first wanted")
	case(plan({ { key = "a", can = can(K, M) }, { key = "b", can = can(K, M) } }, WAR), "a=kings b=might", "two: one each")
	case(plan({ { key = "a", can = can(K, M) }, { key = "b", can = M } }, WAR), "a=kings b=might", "only one knows Kings: theirs")
	case(plan({ { key = "a", can = M }, { key = "b", can = can(K, M) } }, WAR), "a=might b=kings", "the same the other way round")
	case(plan({ { key = "a", can = can(K, { might = 120 }) }, { key = "b", can = can(K, M) } }, WAR), "a=might b=kings", "the better Might gives Might")
	case(plan({ { key = "a", can = can(K, M), pick = "kings" }, { key = "b", can = can(K, M) } }, WAR), "a=kings b=might", "chosen: theirs")
	case(plan({ { key = "a", can = can(K, M) }, { key = "b", can = can(K, M), pick = "kings" } }, WAR), "a=might b=kings", "chosen by the other: the next one")
	case(plan({ { key = "a", can = can(K, M), pick = "might" }, { key = "b", can = can(K, { might = 120 }), pick = "might" } }, WAR), "a=kings b=might", "both chose Might: the stronger")
	case(plan({ { key = "a", can = can(K, M), pick = "might" }, { key = "b", can = can(K, M), pick = "might" } }, WAR), "a=might b=kings", "as strong: the first")
	case(plan({ { key = "a", can = can(K, M, W) }, { key = "b", can = can(K, M, W) }, { key = "c", can = can(K, M, W) } }, MAGE), "a=kings b=wisdom c=nil", "more paladins than blessings")
	case(plan({ { key = "a", can = {} }, { key = "b", can = can(K, M) } }, WAR), "a=nil b=kings", "one who knows none")
	case(plan({ { key = "a", can = can(M, W), pick = "kings" }, { key = "b", can = can(K, M) } }, WAR), "a=might b=kings", "chose one they do not know: auto")
	case(plan({ { key = "a", can = can(M, W) }, { key = "b", can = can(K, M) }, { key = "c", can = can(K, W) } }, { "kings", "might", "wisdom" }),
		"a=might b=kings c=wisdom", "three, each what only they can")
	case(plan({ { key = "a", can = can(K, M), pick = "wisdom" }, { key = "b", can = can(K, M, W), pick = "wisdom" } }, WAR), "a=kings b=wisdom", "chosen, though the class does not want it")
	local LOW = { might = 14 }
	case(plan({ { key = "a", can = LOW }, { key = "b", can = can(K, M, { light = 1 }) }, { key = "c", can = can(K, M, { light = 1 }) } }, { "kings", "might", "light" }),
		"a=nil b=kings c=might", "a low level one's Might does not take the place of a strong one")
	case(plan({ { key = "a", can = LOW }, { key = "b", can = can(K, M) } }, WAR), "a=might b=kings", "but counts when nobody else is left to give it")
	case(plan({ { key = "a", can = can(K, { might = 120 }), pick = "might" }, { key = "b", can = M, pick = "might", fixed = true } }, WAR), "a=kings b=might", "fixed: theirs, though yours is stronger")
	case(plan({ { key = "a", can = {}, pick = "kings", fixed = true }, { key = "b", can = can(K, M) }, { key = "c", can = {}, pick = "kings", fixed = true } }, WAR), "a=kings b=might c=kings", "two fixed on the same")
	for class, order in pairs(ns.BLESS_ORDER) do
		for _, k in ipairs(order) do case(ns.BLESSINGS[k] ~= nil, true, "wanted by " .. class .. ": " .. k) end
	end
	for _, k in ipairs(keys) do case(ns.BLESSINGS[k] ~= nil, true, "in the messages: " .. k) end
end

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
