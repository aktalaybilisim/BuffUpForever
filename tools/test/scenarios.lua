-- The scenarios (sim.js puts this file into sim.lua): one block for each feature, each with a game of its own.

local MAGE = { 1459, 1460, 1461, 10156, 10157, 168, 7300, 7301, 7302, 7320, 10219, 10220 }
local PRIEST = { 1243, 1244, 1245, 2791, 10937, 10938, 588, 7128 }
local PALADIN = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 19742, 19850, 19852, 19853, 19854, 25290, 465 }
local function plus(list, ...)
	local out = {}
	for _, v in ipairs(list) do out[#out + 1] = v end
	for _, v in ipairs({ ... }) do out[#out + 1] = v end
	return out
end

print("-- alone: yours on the screen, a click casts it on you")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE })
	is(mine(), "Arcane Intellect>player | Ice Armor>player", "both missing: two buttons, cast on you")
	expect(BuffUpForeverBar._w == 2 * 2 + 2 * 41 - 5 and BuffUpForeverMine1.count._text == "" and BuffUpForeverMine1.label._text == "",
		"side by side, nothing written on them")
	expect(tip(BuffUpForeverMine1):find("Sende eksik") and tip(BuffUpForeverMine1):find("kendine at"), "its tooltip says so")
	click(BuffUpForeverMine1)
	wait(0.5)
	is(mine(), "Ice Armor>player", "cast: its button goes, the other moves up")
	click(BuffUpForeverMine1)
	wait(0.5)
	is(mine(), "", "nothing missing: nothing on the screen")
	expect(not BuffUpForeverBar:IsShown(), "the bar is hidden")
	-- the last minutes
	onUnit("player", "Arcane Intellect").exp = G.clock + 301
	fire("UNIT_AURA", "player", {})
	wait(0.5)
	is(mine(), "", "over 5 minutes left: not yet")
	wait(2)
	is(mine(), "Arcane Intellect>player", "5 minutes left: it comes back (no event: the clock does it)")
	expect(BuffUpForeverMine1.time._cd and math.abs(BuffUpForeverMine1.time._cd[2] - 299) < 3, "with the time left on it")
	expect(tip(BuffUpForeverMine1):find("Bitmesine"), "its tooltip says how long")
	ns.db.soon = 0
	changed("player")
	is(mine(), "", "turned off: only once it is gone")
	ns.db.soon = 5
	click(BuffUpForeverNext)
	wait(0.5)
	is(mine(), "", "the key renews it")
	expect(onUnit("player", "Arcane Intellect").exp > G.clock + 3000, "a whole hour again")
	-- an armor: the one used last
	take("player", "Ice Armor")
	G.known[6117] = true
	fire("SPELLS_CHANGED")
	cast("Mage Armor", "player")
	take("player", "Mage Armor")
	changed("player")
	wait(2)
	is(mine(), "Mage Armor>player", "the armor you used last is the one offered")
	clean("alone")
end

print("-- a party: theirs beside their party frames")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PRIEST" }, { name = "Veli", class = "WARRIOR" },
		{ name = "Ayse", class = "DRUID", far = true } } })
	is(party(1), "Arcane Intellect>party1", "the priest's: cast on that one")
	local pt = BuffUpForeverParty1_1._pt
	expect(pt[2] == PartyFrame.MemberFrame1 and pt[1] == "LEFT" and pt[3] == "RIGHT", "right beside that party frame")
	expect(BuffUpForeverParty1_1._w == 28 and pt[4] == 5, "big enough for that frame")
	is(party(2), "", "not for the warrior")
	expect(party(3) == "Arcane Intellect>party3" and BuffUpForeverParty3_1._alpha == 0.45, "the druid is out of reach: faded")
	is(group(), "", "nothing on the group's buttons")
	G.units.party3.far = nil
	wait(1.5)
	expect(BuffUpForeverParty3_1._alpha == 1, "in reach again: bright, within a second")
	click(BuffUpForeverParty1_1)
	wait(0.5)
	expect(party(1) == "" and party(3) ~= "" and mine():find("Arcane Intellect"), "cast on the priest: only that icon goes")
	expect(tip(BuffUpForeverParty3_1):find("Ayse"), "the tooltip names who")
	-- a phase icon of the game's right there: ours move over
	PartyFrame.MemberFrame3.NotPresentIcon = newFrame("NotPresent", PartyFrame.MemberFrame3)
	wait(1.5)
	expect(BuffUpForeverParty3_1._pt[4] == 33, "the game's phase icon stays clear")
	-- low level: the rank that lands
	G.units.party3.level = 20
	fire("UNIT_LEVEL", "party3")
	wait(0.5)
	is(party(3), "Arcane Intellect(Rank 3)>party3", "a level 20 gets rank 3 (28 lands up to 10 levels lower)")
	click(BuffUpForeverParty3_1)
	wait(0.5)
	expect(onUnit("party3", "Arcane Intellect").id == 1461 and party(3) == "", "the game takes it")
	-- dead, offline
	wait(2)
	take("party1")
	G.units.party1.dead = true
	changed("party1")
	is(party(1), "", "a dead one: nothing")
	G.units.party1.dead = nil
	G.units.party1.off = true
	fire("UNIT_CONNECTION", "party1", false)
	wait(0.5)
	is(party(1), "", "an offline one: nothing")
	G.units.party1.off = nil
	-- Shift + right click: no longer tracked
	wait(1.5)
	click(BuffUpForeverParty1_1, "RightButton", "shift")
	wait(0.5)
	expect(ns.db.track.intellect == false and party(1) == "" and not mine():find("Intellect"), "Shift + right click: not tracked any more")
	expect(chatHas("takip edilmiyor: Arcane Intellect"), "and it says how to get it back")
	ns.db.track.intellect = true
	ns.db.party = false
	wait(1.5)
	expect(party(1) == "" and mine():find("Intellect"), "the party turned off: only yours")
	ns.db.party, ns.db.partyOnBar = true, true
	wait(1.5)
	expect(party(1) == "" and group() == "Arcane Intellect>party1", "or on the group's buttons, when you like that better")
	ns.Window.toggle(4)
	local beside = ns.Window.frame.pages[4].beside
	expect(not beside._checked, "the Look tab: no icon beside each member")
	beside._checked = true
	beside._OnClick(beside)
	wait(1.5)
	expect(ns.db.partyOnBar == false and party(1) == "Arcane Intellect>party1" and group() == "", "ticked: beside each one's frame again, gone from the group's buttons")
	ns.Window.toggle(4)
	PartyFrame:Hide()
	wait(1.5)
	is(group(), "Arcane Intellect>party1", "party frames hidden (or another addon's): on the group's buttons")
	clean("party")
end

print("-- raid-style party frames; side by side: the icons go under them")
do
	newGame({ class = "MAGE", known = MAGE, compact = true, party = { { name = "Ali", class = "PRIEST" } } })
	expect(party(1) == "Arcane Intellect>party1" and BuffUpForeverParty1_1._pt[1] == "LEFT"
		and BuffUpForeverParty1_1._pt[2] == CompactPartyFrameMember2, "raid-style: beside that member's frame")
	expect(BuffUpForeverParty1_1._w == 20 and BuffUpForeverParty1_1._pt[4] == 3, "small there")
	newGame({ class = "MAGE", known = MAGE, compact = true, sideBySide = true, party = { { name = "Ali", class = "PRIEST" }, { name = "Ece", class = "PRIEST" } } })
	expect(BuffUpForeverParty1_1._pt[1] == "TOPLEFT" and BuffUpForeverParty1_1._pt[3] == "BOTTOMLEFT", "side by side: under it")
	clean("compact")
end

print("-- PWui Forever's party frames: the icons beside them, past the stone and under the debuffs")
do
	-- As PWui's Party.lua makes them: four of 198 x 71 in a parent at 0.85, their unit an attribute only, the game's party
	-- frame still there but see-through. No gap between them: the worst case.
	local ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PRIEST" }, { name = "Ece", class = "DRUID" } },
		before = function()
			local box = newFrame("PWuiForeverParty", UIParent)
			box:SetScale(0.85)
			box:SetSize(198, 71 * 4)
			box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 800)
			_G.PWuiForeverParty = box
			for i = 1, 4 do
				local f = newFrame("PWuiForeverParty" .. i, box)
				f:SetSize(198, 71)
				f:SetAttribute("unit", "party" .. i)
				f:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -(i - 1) * 71)
				_G["PWuiForeverParty" .. i] = f
			end
			PartyFrame:SetAlpha(0)
		end })
	G.geometry = true
	local S = 0.85
	local function onScreen(f, extra)
		local l, b, w, h = f:GetRect()
		local s, e = f:GetEffectiveScale(), extra or 0
		return { l * s - e, b * s - e, (l + w) * s + e, (b + h) * s + e }
	end
	local function over(a, b) return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] end
	-- Is an icon on anything of PWui's: a member, a member's debuffs (four of 24 px, their borders 29), the stone?
	local function covers(icon, right)
		local all
		for i = 1, 4 do
			local f = onScreen(_G["PWuiForeverParty" .. i])
			if over(icon, f) then return "member " .. i end
			local y = (f[2] + f[4]) / 2 + 5 * S
			for n = 0, 3 do
				local from = (6 + n * 30 - 2.5) * S
				local x = right and f[3] + from or f[1] - from - 29 * S
				if over(icon, { x, y - 14.5 * S, x + 29 * S, y + 14.5 * S }) then return "member " .. i .. "'s debuff " .. (n + 1) end
			end
			all = all and { all[1], f[2], all[3], all[4] } or f
		end
		if over(icon, { all[1] - 7 * S, all[2] - 7 * S, all[3] + 7 * S, all[4] + 7 * S }) then return "the stone" end
		return "nothing"
	end
	local b = BuffUpForeverParty1_1
	expect(party(1) == "Arcane Intellect>party1" and party(2) == "Arcane Intellect>party2" and b._pt[2] == PWuiForeverParty1,
		"beside PWui's frame, not the game's see-through one")
	expect(b._pt[1] == "BOTTOMLEFT" and b._pt[3] == "BOTTOMRIGHT" and b._w == 21, "on its right, sized to the frame")
	for k = 1, 2 do
		is(covers(onScreen(_G["BuffUpForeverParty" .. k .. "_1"], 1), true), "nothing", "member " .. k .. "'s icon covers nothing of PWui's")
	end
	-- in the right half of the screen PWui puts the debuffs on the left: ours go there too
	UIParent.GetCenter = function() return 960, 540 end
	PartyFrame.GetCenter = function() return 1700, 540 end
	wait(1.5)
	expect(b._pt[1] == "BOTTOMRIGHT" and b._pt[3] == "BOTTOMLEFT", "party on the right of the screen: on the frame's left")
	is(covers(onScreen(b, 1), false), "nothing", "and nothing of PWui's covered there")
	-- PWui's party frames switched off: its own are hidden, the game's are seen again
	PWuiForeverParty:Hide()
	PartyFrame:SetAlpha(1)
	wait(1.5)
	expect(b._pt[2] == PartyFrame.MemberFrame1 and b._pt[1] == "LEFT" and b._pt[3] == "RIGHT" and b._pt[4] == 5 and b._w == 28,
		"switched off: beside the game's frame, as before")
	clean("pwui party")
end

print("-- the group version: 3 or more miss it and its reagent is in the bags")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 23028), party = { { name = "Ali", class = "PRIEST" }, { name = "Ece", class = "DRUID" },
		{ name = "Can", class = "HUNTER" } } })
	expect(mine():find("^Arcane Intellect>player"), "no Arcane Powder: the single one")
	G.bags[1] = { id = 17020, n = 2 }
	fire("BAG_UPDATE_DELAYED")
	wait(0.5)
	expect(mine():find("^Arcane Brilliance>player") and BuffUpForeverMine1.label._text == "Grup" and party(2) == "Arcane Brilliance>player",
		"with it: Arcane Brilliance, for theirs too")
	expect(tip(BuffUpForeverMine1):find("Arcane Powder: 2"), "the tooltip counts the reagent")
	click(BuffUpForeverParty2_1)
	wait(0.5)
	expect(party(1) == "" and party(2) == "" and party(3) == "" and not mine():find("Arcane"), "one cast: everyone has it")
	wait(2)
	take("party1")
	take("party2")
	changed("party1")
	changed("party2")
	is(party(1), "Arcane Intellect>party1", "two miss it: the single one")
	-- too low for it: not counted among the three
	take("party3")
	G.units.party3.level = 30
	changed("party3")
	expect(party(1) == "Arcane Intellect>party1" and party(3) == "Arcane Intellect(Rank 3)>party3",
		"the third is level 30, too low for it: single ones")
	clean("group")
end

print("-- in a fight: nothing moves; WoW Forever hides the auras")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031), party = { { name = "Ali", class = "PRIEST" } } })
	give("player", 7302)
	changed("player")
	is(mine(), "Arcane Intellect>player | Ice Barrier>player", "Ice Barrier is among yours while it is not on you")
	give("player", 13031, { left = 20 })
	changed("player")
	is(mine(), "Arcane Intellect>player", "on you: not (nor in its last seconds)")
	give("player", 19506).secret = true
	changed("player")
	is(mine(), "Arcane Intellect>player", "one buff the game always hides does not blind it to the others")
	take("player", "Trueshot Aura")
	changed("player")
	fight(true)
	is(mine(), "Arcane Intellect>player | Ice Barrier>player", "a fight starts: Ice Barrier comes among yours")
	is(BuffUpForeverNext:GetAttribute("press1") .. " | " .. BuffUpForeverNext:GetAttribute("press2"), "/cast [@player] Ice Barrier | /castsequence [@player] reset=combat Arcane Intellect, null", "the key casts it now, then the other")
	click(BuffUpForeverMine1)
	wait(0.5)
	expect(BuffUpForeverMine1:IsShown() and BuffUpForeverMine1._alpha == 0.35, "Arcane Intellect cast in the fight: its button fades")
	click(BuffUpForeverParty1_1)
	wait(0.5)
	expect(BuffUpForeverParty1_1._alpha == 0.35, "the priest's too")
	G.hideTarget = true -- (the game may hide whom a cast went on)
	click(BuffUpForeverNext)
	wait(0.5)
	expect(onUnit("player", "Ice Barrier").exp > G.clock + 50 and BuffUpForeverMine2._alpha == 1, "Ice Barrier stays bright: it can break unseen")
	fire("SPELL_UPDATE_COOLDOWN")
	expect(BuffUpForeverMine2.cd._durObj ~= nil, "its cooldown shows (the game's duration object)")
	-- in a fight the group changes and nothing protected is touched
	G.units.party1 = nil
	fire("GROUP_ROSTER_UPDATE")
	wait(2)
	expect(BuffUpForeverParty1_1._alpha == 0, "the priest left: the icon fades out")
	fight(false)
	wait(1)
	expect(mine() == "" and party(1) == "", "the fight is over: all in order again")
	G.known[11426], G.known[13031] = nil, nil
	fire("SPELLS_CHANGED")
	fight(true)
	is(mine(), "", "Ice Barrier not known: nothing comes")
	fight(false)
	clean("fight")
end

print("-- Ice Barrier gone: the key casts it before any other buff; only a drink for no mana comes first")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 604) })
	ns.db.track.dampen = true
	give("player", 7302)
	give("player", 10157)
	changed("player")
	is(mine(), "Ice Barrier>player | Dampen Magic>player", "Dampen Magic and Ice Barrier missing: Ice Barrier in front")
	click(BuffUpForeverNext)
	wait(0.5)
	expect(onUnit("player", "Ice Barrier") and not onUnit("player", "Dampen Magic"), "the key casts Ice Barrier first, not Dampen Magic")
	click(BuffUpForeverNext)
	wait(0.5)
	expect(onUnit("player", "Dampen Magic"), "then Dampen Magic")
	is(mine(), "", "nothing missing")
	clean("barrier first")
end

print("-- the one key in a fight, for a class with no Ice Barrier")
do
	local function presses(n) for _ = 1, n do click(BuffUpForeverNext) wait(2) end end
	local function since(n) return table.concat(G.casts, " | ", n + 1) end
	local ns, G = newGame({ class = "PALADIN", known = plus(PALADIN, 25780), party = { { name = "Veli", class = "WARRIOR" } }, bags = { { 20749, 1 } } })
	ns.db.track.fury = true
	ns.db.keyItems = true
	ns.Core.addItem(20749)
	G.bindings["SHIFT-F"] = ns.NEXT_COMMAND
	fire("UPDATE_BINDINGS")
	give("player", 465)
	changed("player")
	wait(1)
	local before = mine()
	expect(before:find("Blessing of %a+>player") and before:find("Righteous Fury>player", 1, true) and before:find("item:20749", 1, true), "a blessing, Righteous Fury and an oil are missing")
	fight(true)
	is(mine(), before, "a fight starts: nothing moves")
	expect(BuffUpForeverMine1.key._text == "S-F" and BuffUpForeverMine2.key._text == "", "the key's name on the first")
	local n = #G.casts
	click(BuffUpForeverNext)
	wait(2)
	expect(since(n):find("^Blessing of %a+>player$"), "the key casts your blessing in the fight")
	expect(BuffUpForeverMine1._alpha == 0.35 and BuffUpForeverMine1.key._text == "" and BuffUpForeverMine2.key._text == "S-F", "it fades, the key's name goes to the next")
	presses(6)
	expect(since(n):find("^Blessing of %a+>player | Righteous Fury>player$"), "then the other one, each once; no oil, and nothing for the group")
	expect(BuffUpForeverMine2.key._text == "", "all done: its name is on none")
	click(BuffUpForeverParty1_1)
	expect(G.casts[#G.casts]:find(">party1$"), "the warrior's has its own button, in the fight too")
	fight(false)
	wait(1)
	is(mine(), "item:20749>16", "after the fight: the oil")
	click(BuffUpForeverNext)
	is(G.casts[#G.casts], "item:20749>16", "and the key goes on with it")
	fight(true)
	n = #G.casts
	presses(3)
	is(since(n), "", "nothing missing as a fight starts: the key does nothing")
	fight(false)
	clean("a paladin's key in a fight")

	-- one the game refuses holds up none of the others; what is about to end comes after what is missing
	ns, G = newGame({ class = "PRIEST", known = PRIEST })
	give("player", 588, { left = 60 })
	changed("player")
	wait(1)
	G.units.player.auras[#G.units.player.auras + 1] = nil
	fight(true)
	expect(BuffUpForeverNext:GetAttribute("press1"):find("Fortitude") and BuffUpForeverNext:GetAttribute("press2"):find("Inner Fire") and BuffUpForeverNext:GetAttribute("presses") == 2,
		"Fortitude is missing, Inner Fire about to end")
	cools("Power Word: Fortitude", 60)
	n = #G.casts
	presses(4)
	is(since(n), "Inner Fire>player", "Fortitude cannot go: Inner Fire does")
	cools(nil, 0)
	presses(2)
	is(since(n), "Inner Fire>player | Power Word: Fortitude>player", "it is tried again")
	fight(false)
	clean("one refused")

	-- a druid: not out of a form
	ns, G = newGame({ class = "DRUID", known = { 1126 } })
	G.stance = 1
	fight(true)
	n = #G.casts
	presses(2)
	is(since(n), "", "a bear stays a bear")
	G.stance = 0
	presses(2)
	is(since(n), "Mark of the Wild>player", "in no form it goes")
	fight(false)
	clean("a druid's key in a fight")

	-- a warlock: no Healthstone is made in a fight
	ns, G = newGame({ class = "WARLOCK", known = { 687, 6201 }, bags = { { 6265, 2 } } })
	fight(true)
	n = #G.casts
	presses(4)
	is(since(n), "Demon Skin>player", "Demon Skin, no Healthstone")
	fight(false)
	clean("a warlock's key in a fight")
end

print("-- items your level is too low for")
do
	local ns, G = newGame({ class = "PALADIN", level = 16, known = {}, bags = { { 20747, 2 }, { 20749, 2 }, { 13452, 1 } }, before = function() ITEMS[20747].level = 20 end })
	ns.db.water, ns.db.autoFood, ns.db.keyItems = false, false, true
	expect(not table.concat(ns.Core.itemsToAdd(18), " "):find("20747"), "not offered to add")
	local ok, why = ns.Core.addItem(20747)
	expect(not ok and why:find("seviye 20", 1, true), "not taken on your list: it says which level")
	ns.db.items = { { id = 20747, kind = "weapon" }, { id = 20749, kind = "weapon" }, { id = 13452, kind = "elixir" } } -- (on it from before)
	wait(2)
	is(mine(), "item:20749>16 | item:13452", "passed over: the next one on your list comes in its place")
	expect(ns.Core.spareOf(2) == nil and ns.Core.spareOf(1) == nil, "it keeps nothing waiting")
	ns.Window.toggle(2)
	local page = ns.Window.frame.pages[2]
	local r = page.rows[1]
	expect(r.kind:IsShown() and r.kind._text == "Seviye 20" and not r.hand:IsShown() and r.icon._grey, "its row: grey, with its level")
	expect(tip(r):find("atlanir", 1, true), "and its tooltip says why")
	expect(page.rows[2].hand:IsShown() and not page.rows[2].icon._grey and page.rows[3].kind._text == "Iksir", "the others as ever")
	G.units.player.level = 20
	fire("UNIT_LEVEL", "player")
	wait(2)
	is(mine(), "item:20747>16 | item:13452", "level 20: it comes")
	expect(r.hand:IsShown() and not r.icon._grey, "its row too")
	ns.Window.toggle(2)

	-- one whose level the game does not tell: refused once, then passed over until yours goes up
	ITEMS[20747].scales = 30
	click(BuffUpForeverMine1)
	expect(#G.casts == 0, "the game refuses it")
	wait(1)
	is(mine(), "item:20749>16 | item:13452", "passed over from then on")
	click(BuffUpForeverNext)
	wait(1)
	is(table.concat(G.casts, " | "), "item:20749>16", "the key is not stuck")
	G.enchants[1] = {}
	G.units.player.level = 30
	fire("UNIT_LEVEL", "player")
	wait(2)
	expect(mine():find("^item:20747>16"), "a level up: tried again")
	ITEMS[20747].level, ITEMS[20747].scales = nil, nil
	clean("items and your level")
end

print("-- stones that do not go on your weapon")
do
	local ns, G = newGame({ class = "PALADIN", known = {}, bags = { { 3239, 2 }, { 2862, 2 }, { 13452, 1 }, { 20749, 1 } } })
	ns.db.water, ns.db.autoFood, ns.db.keyItems = false, false, true
	G.equipped[16] = 104
	local adds = " " .. table.concat(ns.Core.itemsToAdd(18), " ") .. " "
	expect(adds:find(" 2862 ") and not adds:find(" 3239 "), "a sword in hand: the sharpening stone is offered to add, the weightstone not")
	ns.db.items = { { id = 3239, kind = "weapon" }, { id = 2862, kind = "weapon" }, { id = 13452, kind = "elixir" } }
	wait(2)
	is(mine(), "item:2862>16 | item:13452", "the weightstone is passed over, the next one comes")
	expect(ns.Core.spareOf(2) == nil, "it keeps nothing waiting")
	ns.Window.toggle(2)
	local r = ns.Window.frame.pages[2].rows
	expect(r[1].icon._grey and r[1].hand:IsShown() and tip(r[1]):find("silahina sürülmez", 1, true) and not r[2].icon._grey, "grey on your list, which says why; its hand can still be chosen")
	ns.Window.toggle(2)
	click(BuffUpForeverNext)
	wait(2)
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:2862>16 | item:13452", "the key goes through")
	G.enchants[1] = {}
	G.equipped[16] = 105
	fire("UNIT_INVENTORY_CHANGED", "player")
	wait(2)
	is(mine(), "item:3239>16", "a mace in hand: the weightstone, not the sharpening stone")
	clean("stones")

	-- one whose text does not tell (another language, a new item): the game refuses it once, then it is passed over with that weapon
	ITEMS[20749].fits = { [10] = true }
	ns.db.items = { { id = 20749, kind = "weapon" }, { id = 3239, kind = "weapon" } }
	wait(2)
	is(mine(), "item:20749>16", "the first of the list")
	local n = #G.casts
	for _ = 1, 3 do
		click(BuffUpForeverNext)
		wait(1)
	end
	is(table.concat(G.casts, " | ", n + 1), "item:3239>16", "refused: the next press uses the next one")
	G.enchants[1] = {}
	G.equipped[16] = 100
	fire("UNIT_INVENTORY_CHANGED", "player")
	wait(2)
	is(mine(), "item:20749>16", "another weapon: tried again")
	ITEMS[20749].fits = nil
	clean("refused for the weapon")
end

print("-- only items are left: the key asks once whether it uses them")
do
	local function start()
		local ns, G = newGame({ class = "PALADIN", known = {}, bags = { { 10309, 2 }, { 13452, 1 } } })
		ns.db.water, ns.db.autoFood = false, false
		ns.Core.addItem(10309)
		wait(1)
		click(BuffUpForeverNext)
		return ns, G
	end
	local ns, G = start()
	expect(#G.casts == 0 and G.popup and G.popup.which == "BUFFUPFOREVER_ITEMS", "asked at the first press; nothing used yet")
	StaticPopupDialogs.BUFFUPFOREVER_ITEMS.OnAccept()
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:10309", "yes: the key uses the scroll")
	expect(ns.db.keyItems == true, "the box on the Items tab is ticked")
	clean("yes")
	ns, G = start()
	G.popup = nil
	click(BuffUpForeverNext)
	expect(#G.casts == 0 and G.popup == nil and saidLast():find("dügmesine tikla", 1, true), "no: not asked again, it says what to do")
	clean("no")
	ns, G = newGame({ class = "PALADIN", known = {}, bags = {} })
	click(BuffUpForeverNext)
	expect(G.popup == nil and saidLast() == "Eksik buff yok", "nothing at all missing: not asked")
	clean("nothing")
end

print("-- a /reload in a fight")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), before = function(g) g.combat = true end })
	expect(BuffUpForeverNext == nil or G.ns.Buttons.next == nil, "no button can be made in it")
	SlashCmdList.BUFFUPFOREVER("")
	ns.Buttons.setSkin("cooldown")
	SlashCmdList.BUFFUPFOREVER("")
	fight(false)
	wait(1)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player", "it ends: all there")
	expect(BuffUpForeverMine1.skin == "cooldown", "in the skin chosen meanwhile")
	clean("reload in a fight")
end

print("-- you die in a fight")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE })
	give("player", 10157)
	give("player", 7302)
	changed("player")
	is(mine(), "", "all on you")
	fight(true)
	take("player")
	G.units.player.dead = true
	fire("PLAYER_DEAD")
	fight(false)
	wait(1)
	is(mine(), "", "dead: nothing on the screen")
	G.units.player.dead = nil
	fire("PLAYER_ALIVE")
	wait(0.5)
	is(mine(), "Arcane Intellect>player | Ice Armor>player", "alive again: both are missing")
	clean("death")
end

print("-- a battleground on WoW Forever: the auras are hidden all along; only what is sure is offered")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PRIEST" } } })
	give("player", 10157)
	give("player", 7302)
	give("party1", 10157)
	changed("player")
	changed("party1")
	G.battleground = true
	fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
	wait(1)
	expect(mine() == "" and party(1) == "", "as last seen: all on")
	take("party1")
	changed("party1")
	is(party(1), "", "the priest's went unseen: no guess")
	-- you die and rise
	local function die()
		take("player")
		G.units.player.dead = true
		fire("PLAYER_DEAD")
		wait(1)
		G.units.player.dead = nil
		fire("PLAYER_ALIVE")
		wait(0.5)
	end
	die()
	is(mine(), "Arcane Intellect>player | Ice Armor>player", "you died: both are gone for sure")
	G.hideTarget = true
	cast("Arcane Intellect", "party1")
	wait(3)
	is(mine(), "Arcane Intellect>player | Ice Armor>player", "one cast on someone else, and the game hides on whom: not taken for yours")
	take("party1")
	click(BuffUpForeverNext)
	click(BuffUpForeverNext)
	wait(3)
	is(mine(), "", "cast again, unseen: counted as on you")
	click(BuffUpForeverNext)
	expect(saidLast():find("gizliyor"), "the key says why nothing more shows")
	-- another mage in the group may have buffed you: not sure
	G.units.party2 = { name = "Ece", class = "MAGE", auras = {}, level = 60 }
	fire("GROUP_ROSTER_UPDATE")
	die()
	is(mine(), "Ice Armor>player", "with a second mage: only what nobody else can give you")
	G.battleground = false
	fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	wait(1)
	expect(mine() == "Arcane Intellect>player | Ice Armor>player" and party(1) == "Arcane Intellect>party1", "out of it: all as it is")
	-- logged in inside one: never seen anything
	ns, G = newGame({ class = "MAGE", known = { 1459 }, before = function(g) g.battleground = true end })
	G.units.player.dead = true
	fire("PLAYER_DEAD")
	G.units.player.dead = false
	fire("PLAYER_ALIVE")
	wait(1)
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", "drink", 430)
	wait(10)
	click(BuffUpForeverNext)
	expect(#G.casts == 0 and saidLast():find("bitince"), "you drink: the key does not have you stand up, though the buff is hidden")
	fire("PLAYER_STARTED_MOVING")
	click(BuffUpForeverNext)
	is(#G.casts, 1, "you walk off: it casts again")
	newGame({ class = "MAGE", known = MAGE, before = function(g) g.battleground = true end })
	is(mine(), "", "a /reload in a battleground: nothing is claimed missing")
	cast("Ice Armor", "player")
	wait(3)
	is(mine(), "", "one cast seen says nothing about the others")
	clean("battleground")
end

print("-- the one key")
do
	local ns, G = newGame({ class = "PRIEST", known = PRIEST, party = { { name = "Ali", class = "MAGE" }, { name = "Veli", class = "WARRIOR", far = true },
		{ name = "Ece", class = "DRUID" } } })
	G.bindings["SHIFT-F"] = ns.NEXT_COMMAND
	fire("UPDATE_BINDINGS")
	wait(0.5)
	expect(BuffUpForeverMine1.key._text == "S-F" and BuffUpForeverMine2.key._text == "", "its key is written on the one it casts next")
	for _ = 1, 4 do click(BuffUpForeverNext) end
	is(table.concat(G.casts, " | "), "Power Word: Fortitude>player | Inner Fire>player | Power Word: Fortitude>party1 | Power Word: Fortitude>party3",
		"pressed four times: yours, then theirs within reach, without waiting")
	click(BuffUpForeverNext)
	expect(#G.casts == 4 and saidLast() == "Eksik buff yok", "the far one is not tried; it says nothing is missing")
	G.units.party2.far = nil
	click(BuffUpForeverNext)
	is(G.casts[5], "Power Word: Fortitude>party2", "the far one came near")
	-- a key with Shift, Ctrl or Alt
	take("player", "Power Word: Fortitude")
	changed("player")
	for _, mod in ipairs({ "shift", "ctrl", "alt" }) do
		take("player", "Power Word: Fortitude")
		changed("player")
		wait(3)
		local n = #G.casts
		click(BuffUpForeverNext, "LeftButton", mod)
		expect(G.casts[n + 1] == "Power Word: Fortitude>player", "it casts with " .. mod .. " held too")
	end
	-- on cooldown: passed over
	take("player", "Inner Fire")
	changed("player")
	wait(3)
	G.cdStart, G.cdDur = G.clock, 30
	click(BuffUpForeverNext)
	is(G.casts[#G.casts], "Power Word: Fortitude>player", "what is on cooldown is passed over")
	G.cdStart, G.cdDur = 0, 0
	-- a fight: what is missing as it starts, once
	wait(3)
	is(mine(), "Inner Fire>player", "Inner Fire is still missing")
	fight(true)
	local n = #G.casts
	for _ = 1, 4 do
		click(BuffUpForeverNext)
		wait(2)
	end
	is(table.concat(G.casts, " | ", n + 1), "Inner Fire>player", "in a fight the key casts it, not over and over")
	fight(false)
	expect(BuffUpForeverNext:GetAttribute("useOnKeyDown") == false and #BuffUpForeverNext._clicks == 1, "it casts as the key comes up (the wheel and /click work)")
	clean("key")
end

print("-- a camp's buffs (WoW Forever) and casts the game refuses")
do
	local ns, G = newGame({ class = "MAGE", known = { 1459, 1460, 1461, 7302 }, party = { { name = "Ali", class = "PRIEST" } } })
	give("player", 7302)
	give("player", 1229513, { by = "party1" })
	changed("player")
	is(mine(), "", "a camp's intellect (25) on you, yours gives 15: not nagging")
	G.known[10156], G.known[10157] = true, true
	fire("SPELLS_CHANGED")
	wait(0.5)
	is(mine(), "Arcane Intellect>player", "rank 5 gives 31: offered")
	-- a refusal of something not known beforehand
	SP[10157].camp, SP[10157].points = 1230124, 1
	give("party1", 1230124, { by = "party1" })
	changed("party1")
	is(party(1), "Arcane Intellect>party1", "offered")
	click(BuffUpForeverParty1_1)
	wait(0.5)
	is(party(1), "", "refused (a more powerful one is on): not offered again for a while")
	fire("PLAYER_ENTERING_WORLD", false, false)
	wait(1)
	is(party(1), "Arcane Intellect>party1", "a new zone: tried again")
	SP[10157].camp, SP[10157].points = 1229513, 31
	clean("camp")

	-- someone behind a wall does not hold up the others
	for _, where in ipairs({ "raid", "party" }) do
		ns, G = newGame({ class = "MAGE", known = { 1459 }, [where] = { { name = "Ali", class = "PRIEST", wall = true }, { name = "Ece", class = "DRUID" } } })
		give("player", 1459)
		changed("player")
		local first = where == "raid" and "raid2" or "party1"
		for _ = 1, 3 do
			click(BuffUpForeverNext)
			wait(0.5)
		end
		is(G.casts[1] .. " | " .. G.casts[2], "Arcane Intellect>" .. first .. " | Arcane Intellect>" .. (where == "raid" and "raid3" or "party2"), "behind a wall (" .. where .. "): the next one")
		is(#G.casts, 2, "then nobody is within reach")
		wait(5)
		G.units[first].wall = nil
		click(BuffUpForeverNext)
		wait(0.5)
		expect(onUnit(first, "Arcane Intellect"), "a moment later: tried again")
	end
	clean("wall")
end

print("-- a paladin: each class its blessing; another paladin's; greater ones by class")
do
	local ns, G = newGame({ class = "PALADIN", known = PALADIN, party = { { name = "Ali", class = "PRIEST" }, { name = "Veli", class = "WARRIOR" } } })
	is(mine(), "Blessing of Wisdom>player | Devotion Aura>player", "Wisdom for you, and an aura")
	expect(party(1) == "Blessing of Wisdom>party1" and party(2) == "Blessing of Might>party2", "Wisdom for the priest, Might for the warrior")
	G.known[20217] = true
	fire("SPELLS_CHANGED")
	wait(0.5)
	expect(party(1) == "Blessing of Kings>party1" and party(2) == "Blessing of Kings>party2", "Kings known: Kings")
	give("party1", 20217, { by = "party2" })
	changed("party1")
	is(party(1), "Blessing of Wisdom>party1", "another paladin's Kings is on the priest: Wisdom from you")
	give("party1", 19742)
	changed("party1")
	is(party(1), "", "one of yours on the priest: that is enough")
	give("party1", 19742, { left = 100 })
	changed("party1")
	is(party(1), "Blessing of Wisdom>party1", "about to end: the same one again")
	ns.db.bless.WARRIOR = "might"
	wait(1.5)
	is(party(2), "Blessing of Might>party2", "Might chosen for warriors")
	ns.db.bless.WARRIOR = "salvation"
	wait(1.5)
	is(party(2), "Blessing of Kings>party2", "Salvation chosen, but this game has none: auto")
	ns.db.bless.WARRIOR = "none"
	wait(1.5)
	is(party(2), "", "none for warriors")
	ns.db.bless.WARRIOR = nil
	give("party2", 25782)
	changed("party2")
	is(party(2), "", "a greater blessing counts")
	clean("paladin")

	-- what comes after one of yours that is about to end
	ns, G = newGame({ class = "PALADIN", known = PALADIN, party = { { name = "Veli", class = "WARRIOR" }, { name = "Can", class = "ROGUE" } } })
	give("player", 465)
	give("player", 19740, { left = 100 })
	give("party1", 19740, { left = 100 })
	give("party2", 19740)
	changed("player")
	changed("party1")
	changed("party2")
	is(mine() .. " / " .. party(1), "Blessing of Might>player / Blessing of Might>party1", "Kings not learned: the Might you gave again, for you too")
	G.known[20217] = true
	fire("SPELLS_CHANGED")
	wait(0.5)
	is(mine() .. " / " .. party(1), "Blessing of Kings>player / Blessing of Kings>party1", "learned: Kings comes after it")
	is(party(2), "", "one that lasts stays")
	expect(tip(BuffUpForeverParty1_1):find("Might bitmesine", 1, true), "the tooltip says what is about to end")
	local n = #G.casts
	mouse(BuffUpForeverParty1_1)
	wait(1)
	is(table.concat(G.casts, " | ", n + 1) .. " / " .. party(1), "Blessing of Kings>party1 / ", "a click gives it")
	give("party1", 20217, { left = 100 })
	changed("party1")
	is(party(1), "Blessing of Kings>party1", "Kings about to end: Kings again")
	ns.db.bless.WARRIOR = "might"
	wait(1.5)
	is(party(1), "Blessing of Might>party1", "Might chosen for warriors: Might comes after it")
	ns.db.bless.WARRIOR = "none"
	wait(1.5)
	is(party(1), "", "none for warriors: nothing comes after it")
	ns.db.bless.WARRIOR = nil
	G.units.party1.auras = {}
	give("party1", 20217, { by = "party2" })
	give("party1", 19740, { left = 100 })
	changed("party1")
	is(party(1), "Blessing of Might>party1", "another paladin's Kings is on them: your Might again")
	G.units.party1.auras = {}
	G.units.party1.level = 8
	give("party1", 19740, { left = 100 })
	changed("party1")
	is(party(1), "Blessing of Might(Rank 2)>party1", "too low a level for Kings: Might again")
	G.units.party1.auras = {}
	changed("party1")
	is(party(1), "Blessing of Might(Rank 2)>party1", "and Might when nothing is on them")
	G.units.party1.level = 60
	give("party1", 19740, { left = 100 })
	changed("party1")
	fight(true)
	wait(0.5)
	is(party(1), "Blessing of Kings>party1", "a fight changes no button")
	fight(false)
	wait(1)
	is(party(1), "Blessing of Kings>party1", "nor its end")
	clean("after one of yours")

	-- another paladin's are not yours
	ns, G = newGame({ class = "PALADIN", known = PALADIN, party = { { name = "Ali", class = "PALADIN" } } })
	give("player", 25290, { by = "party1", left = 100 })
	give("player", 465, { by = "party1" })
	changed("player")
	is(mine(), "Blessing of Might>player | Devotion Aura>player", "their Wisdom and aura on you: yours are still missing")
	G.forms, G.form = { 465 }, 465
	wait(1.5)
	is(mine(), "Blessing of Might>player", "your own aura is on under theirs: the game says which stance you are in")
	clean("two paladins")

	-- the one you chose is on them from another paladin: the next one that is missing
	ns, G = newGame({ class = "PALADIN", known = plus(PALADIN, 20217), party = { { name = "Ali", class = "PALADIN" }, { name = "Can", class = "PALADIN" }, { name = "Veli", class = "WARRIOR" } } })
	give("player", 465)
	changed("player")
	ns.db.bless.PALADIN, ns.db.bless.WARRIOR = "might", "might"
	wait(1.5)
	is(mine() .. " / " .. party(3), "Blessing of Might>player / Blessing of Might>party3", "Might chosen, nothing on you")
	give("player", 19836, { by = "party1" })
	give("party3", 19836, { by = "party1" })
	changed("player")
	changed("party3")
	is(mine() .. " / " .. party(3), "Blessing of Kings>player / Blessing of Kings>party3", "Ali's Might is on you: Kings, the next one; the warrior too")
	give("player", 20217, { by = "party2" })
	changed("player")
	is(mine(), "Blessing of Wisdom>player", "and Can's Kings: Wisdom, the third")
	give("player", 19742, { by = "party2" })
	give("player", 20217, { by = "party1" })
	give("player", 19836, { by = "party3" })
	changed("player")
	is(mine(), "", "all three are there: nothing")
	G.units.player.auras = {}
	give("player", 465)
	give("player", 20217)
	changed("player")
	is(mine(), "", "yours is on you: it stays, though the one you chose is missing now")
	give("player", 20217, { left = 100 })
	changed("player")
	is(mine(), "Blessing of Might>player", "about to end: the one you chose comes after it")
	-- a camp's buff that gives as much holds no place either
	G.units.player.auras = {}
	give("player", 465)
	give("player", 1230164, { by = "party1", points = 200 })
	changed("player")
	is(mine(), "Blessing of Kings>player", "a camp gives more than your Might: Kings")
	give("player", 1230098, { by = "party1", points = 10 })
	changed("player")
	is(mine(), "Blessing of Wisdom>player", "and as much as Kings: Wisdom")
	clean("the next blessing")

	-- the game hides the buffs (a battleground), and refuses the one a stronger one is on for: only that one is out
	ns, G = newGame({ class = "PALADIN", known = plus(PALADIN, 20217), party = { { name = "Ali", class = "PALADIN" } } })
	give("player", 465)
	changed("player")
	ns.db.bless.PALADIN = "might"
	wait(1.5)
	G.battleground = true
	local best = SP[25291]
	local camp, points = best.camp, best.points
	best.camp, best.points = 1230164, 1
	give("player", 1230164, { by = "party1" })
	changed("player")
	expect(mine():find("^Blessing of Might>player"), "hidden: nobody can tell that Ali's is on you")
	click(BuffUpForeverMine1)
	wait(1)
	expect(mine():find("^Blessing of Kings>player") and not mine():find("Might", 1, true), "refused: Kings, not nothing at all")
	click(BuffUpForeverMine1)
	wait(2)
	expect(not mine():find("Blessing", 1, true), "Kings went on: done")
	best.camp, best.points = camp, points
	clean("a blessing refused")
end
do
	local raid = {}
	for i = 1, 5 do raid[i] = { name = "War" .. i, class = "WARRIOR", sub = i } end
	raid[6] = { name = "Pri", class = "PRIEST", sub = 2 }
	local ns, G = newGame({ class = "PALADIN", known = plus(PALADIN, 25782, 25916, 25894, 25918), raid = raid, bags = { { 21177, 5 } } })
	give("player", 19742)
	give("player", 465)
	changed("player")
	is(group(), "Greater Blessing of Might>raid2 | Blessing of Wisdom>raid7", "a raid: the greater one for five warriors, a single one for the priest")
	expect(BuffUpForeverGroup1.count._text == "5" and BuffUpForeverGroup2.count._text == "1", "with how many miss it")
	click(BuffUpForeverGroup1)
	wait(0.5)
	is(group(), "Blessing of Wisdom>raid7", "one cast: all five have it")
	clean("greater blessings")
end

print("-- the minimap button")
math.atan2 = math.atan2 or math.atan -- (the game's Lua 5.1 has it)
for _, client in ipairs({ "forever", "classic" }) do
	local ns = newGame({ client = client, class = "MAGE", known = MAGE })
	local b, root = BuffUpForeverMinimapButton, ns.root
	local function isOpen() return ns.Window.frame ~= nil and ns.Window.frame:IsShown() end
	expect(b and b:GetParent() == Minimap and b:IsShown(), client .. ": there is a button at the minimap")
	click(b)
	expect(isOpen(), "a click opens the window")
	click(b, "RightButton")
	expect(not isOpen(), "a right click closes it")
	expect(tip(b):find("Shift + sol tik: bu dügmeyi gizle", 1, true), "its tooltip says how to hide it")
	local cursor = GetCursorPosition
	Minimap.GetCenter = function() return 500, 500 end
	Minimap.GetEffectiveScale = function() return 1 end
	GetCursorPosition = function() return 500, 900 end
	b._OnDragStart(b)
	b._OnUpdate(b)
	b._OnDragStop(b)
	GetCursorPosition = cursor
	local _, _, _, x, y = b:GetPoint()
	expect(math.abs(root.minimapAngle - 90) < 0.01 and math.abs(x) < 0.01 and y > 50 and b._OnUpdate == nil, "dragged, it stays there")
	ns.Window.toggle(5)
	local box = ns.Window.frame.pages[5].minimap
	expect(box:GetChecked(), "its box on the General tab is ticked")
	ns.Window.toggle()
	local shift = IsShiftKeyDown
	IsShiftKeyDown = function() return true end
	click(b)
	IsShiftKeyDown = shift
	expect(not b:IsShown() and not isOpen() and root.minimap == false, "Shift + left click hides it and opens nothing")
	SlashCmdList.BUFFUPFOREVER("minimap")
	expect(b:IsShown() and root.minimap == true, "the slash command brings it back")
	SlashCmdList.BUFFUPFOREVER("minimap")
	expect(not b:IsShown(), "and hides it")
	ns.Window.toggle(5)
	expect(not box:GetChecked(), "the box knows")
	box:SetChecked(true)
	click(box)
	expect(b:IsShown() and root.minimap == true, "ticked: it is back")
	clean("minimap button, " .. client)
end

print("-- paladins of the group agree on the blessings")
do
	local KNOWS = plus(PALADIN, 20217)
	local function told(ns, who, o, asks) -- a paladin's message: o.rank, o.choice, o.off
		return ns.Parser.packShare({ id = "guid-" .. who, on = not o.off, rank = o.rank or { might = 7, wisdom = 6, kings = 1 }, extra = o.extra or {}, choice = o.choice or {} },
			ns.BLESS_KEYS, ns.CLASSES, asks)
	end
	local function from(ns, who, o, asks)
		fire("CHAT_MSG_ADDON", "BuffUpForever", told(ns, who, o or {}, asks), "PARTY", who .. " Surname-Realm")
		wait(1.5)
	end

	-- nobody to talk to
	local ns, G = newGame({ class = "PALADIN", known = KNOWS, party = { { name = "Veli", class = "WARRIOR" } } })
	wait(5)
	is(#G.sent, 0, "no other paladin: nothing is sent")
	ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PALADIN" } } })
	wait(5)
	is(#G.sent, 0, "not a paladin: nothing is sent")
	fire("CHAT_MSG_ADDON", "BuffUpForever", "1:guid-Ali:1:706010000000:---------:?", "PARTY", "Ali")
	wait(3)
	is(#G.sent, 0, "nor answered")
	clean("no paladins")

	ns, G = newGame({ class = "PALADIN", known = KNOWS, party = { { name = "Ali", class = "PALADIN" }, { name = "Veli", class = "WARRIOR" }, { name = "Oya", class = "MAGE" } } })
	wait(5)
	expect(#G.sent == 1 and G.prefix == "BuffUpForever" and G.sent[1][3] == "PARTY", "another paladin: one message to the party")
	is(G.sent[1][2], "1:guid-Me:1:706010000000:---------:?", "what you know, and a question")
	is(party(2), "Blessing of Kings>party2", "no answer: Kings for the warrior, as before")
	give("player", 465)
	from(ns, "Ali", {})
	is(party(2) .. " " .. party(3), "Blessing of Might>party2 Blessing of Wisdom>party3", "Ali answered: Ali gives Kings, you Might and Wisdom")
	expect(tip(BuffUpForeverParty2_1):find("Ali: Kings, sen: Might", 1, true), "the tooltip says who gives what")
	is(#G.sent, 1, "no question from them: no answer")
	from(ns, "Ali", {}, true)
	expect(#G.sent == 2 and G.sent[2][2] == "1:guid-Me:1:706010000000:---------:", "they ask: you answer, and ask nothing")
	wait(10)
	is(#G.sent, 2, "nothing changed: nothing more is sent")

	-- what you choose
	ns.db.bless.WARRIOR = "kings"
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(3)
	expect(#G.sent == 3 and G.sent[3][2]:find(":3--------:", 1, true), "your choice is told")
	is(party(2) .. " " .. party(3), "Blessing of Kings>party2 Blessing of Wisdom>party3", "and Kings on the warrior is yours")
	from(ns, "Ali", { choice = { WARRIOR = "kings" } })
	is(party(2), "Blessing of Might>party2", "Ali chose the same, as strong: the first of you gives it, the other the next one")
	ns.db.bless.WARRIOR = nil
	ns.Core.forgetPlan()
	from(ns, "Ali", { extra = { might = 5 }, choice = { MAGE = "none" } })
	is(party(2), "Blessing of Kings>party2", "Ali's Might is better: Kings is yours")
	is(party(3), "Blessing of Kings>party3", "Ali gives mages nothing: the first one is yours")

	-- what is on them stays, and the others go around it
	from(ns, "Ali", {})
	give("party2", 20217)
	changed("party2")
	is(party(2), "", "your Kings is on the warrior, though Ali gives Kings: it stays")
	give("party2", 20217, { left = 100 })
	changed("party2")
	is(party(2), "Blessing of Kings>party2", "about to end: the same one again")
	give("party2", 19740)
	give("party2", 20217, { by = "party1" })
	changed("party2")
	is(party(2), "", "each gave theirs: nothing is missing")
	G.units.party2.auras = {}
	give("party2", 25291, { by = "party1" })
	changed("party2")
	is(party(2), "Blessing of Kings>party2", "Ali gave Might, yours to give: you give Ali's Kings")
	expect(not tip(BuffUpForeverParty2_1):find("Ali: Kings", 1, true), "and the tooltip does not say Ali gives it")
	wait(1) -- (what is known of the warrior is from before the change, and stays)
	G.units.party1, G.units.party3 = G.units.party3, G.units.party1
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	is(party(2), "Blessing of Kings>party2", "the group's order changes: it is still Ali's Might")
	G.units.party1, G.units.party3 = G.units.party3, G.units.party1
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	G.units.party2.auras = {}
	give("party2", 25291, { by = "party3" })
	changed("party2")
	is(party(2), "", "someone else's Might: Kings is Ali's, and nothing else is wanted")

	-- Ali knows nothing but Might
	from(ns, "Ali", { rank = { might = 4 } })
	G.units.party2.auras = {}
	give("party2", 25291)
	changed("party2")
	is(party(2), "Blessing of Kings>party2", "your Might is there and Ali can give no other: you change to Kings now")
	fight(true)
	fight(false)
	give("party2", 20217)
	changed("party2")
	is(party(2), "", "changed")
	from(ns, "Ali", {})
	G.units.party2.auras = {}
	give("party2", 20217, { by = "party1" })
	changed("party2")
	is(party(2), "Blessing of Might>party2", "Ali gave Kings: Might is yours")

	-- too far away to count
	G.units.party1.unseen = true
	wait(3)
	G.units.party2.auras = {}
	changed("party2")
	is(party(2), "Blessing of Kings>party2", "Ali is far away: Kings is yours")
	G.units.party1.unseen = nil
	wait(3)
	is(party(2), "Blessing of Might>party2", "near again")

	-- someone chose, or left, or stopped
	local n
	G.units.party1.off = true
	fire("UNIT_CONNECTION", "party1", false)
	wait(1)
	G.units.party2.auras = {}
	changed("party2")
	is(party(2), "Blessing of Kings>party2", "Ali is offline: Kings is yours again")
	G.units.party1.off = nil
	n = #G.sent
	fire("UNIT_CONNECTION", "party1", true)
	wait(3)
	expect(#G.sent == n + 1 and G.sent[n + 1][2]:find("%?$") and party(2) == "Blessing of Kings>party2", "back: asked again, for the addon may be gone")
	from(ns, "Ali", {})
	is(party(2), "Blessing of Might>party2", "it is there: shared again")
	from(ns, "Ali", { off = true })
	is(party(2), "Blessing of Kings>party2", "Ali stopped sharing: as without the addon")
	from(ns, "Ali", {})
	n = #G.sent
	ns.db.share = false
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(3)
	expect(#G.sent == n + 1 and G.sent[n + 1][2]:find("^1:guid%-Me:0:"), "you stop sharing: the others are told")
	is(party(2), "Blessing of Kings>party2", "and nothing is shared")
	ns.db.share = true
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(3)
	is(party(2), "Blessing of Might>party2", "on again")

	-- what is not a paladin's message
	for _, t in ipairs({ { "Other", told(ns, "Ali", { off = true }) }, { "BuffUpForever", "junk" }, { "BuffUpForever", told(ns, "Veli", { off = true }) },
		{ "BuffUpForever", told(ns, "Stranger", { off = true }) }, { "BuffUpForever", told(ns, "Me", { off = true }) }, { SECRET, SECRET }, { "BuffUpForever", SECRET } }) do
		fire("CHAT_MSG_ADDON", t[1], t[2], "PARTY", "Ali")
	end
	wait(1)
	is(party(2), "Blessing of Might>party2", "others' messages change nothing")

	-- the window
	SlashCmdList.BUFFUPFOREVER("")
	ns.Window.toggle(1)
	if not ns.Window.frame:IsShown() then ns.Window.toggle(1) end
	local page = ns.Window.frame.pages[1]
	is(page.bless.WARRIOR._text .. " | " .. page.bless.MAGE._text, "Warrior: otomatik (Might) | Mage: otomatik (Wisdom)", "the window says what your share is")
	expect(page.shared._text:find("Paylastiklarin: Ali", 1, true), "and with whom")
	G.units.party1.unseen = true
	wait(3)
	expect(page.shared._text == "Uzakta: Ali. " and page.bless.WARRIOR._text == "Warrior: otomatik", "Ali is too far away: said so")
	G.units.party1.unseen = nil
	wait(3)
	expect(tip(page.bless.WARRIOR):find("Ali: Kings, sen: Might", 1, true), "and who gives what")
	page.share:SetChecked(false)
	click(page.share)
	wait(3)
	expect(page.bless.WARRIOR._text == "Warrior: otomatik" and page.shared._text == "", "not shared: as before")
	clean("paladins agree")

	-- the game takes no messages now; a battleground's group
	ns, G = newGame({ class = "PALADIN", known = KNOWS, party = { { name = "Ali", class = "PALADIN" } }, before = function(g) g.mute = true g.instanceGroup = true end })
	wait(5)
	is(#G.sent, 0, "refused")
	fire("CHAT_MSG_ADDON", "BuffUpForever", told(ns, "Ali", {}), "INSTANCE_CHAT", "Ali")
	wait(1)
	expect(not ns.Core.sharers(), "Ali told, but does not know of you: not shared yet")
	G.mute = nil
	wait(25)
	expect(#G.sent == 1 and G.sent[1][3] == "INSTANCE_CHAT", "sent a while later, to the battleground's group")
	wait(1)
	is(#(ns.Core.sharers() or {}), 2, "now it is")
	local plan = ns.Core.blessPlan("WARRIOR")["guid-Me"]
	G.mute = true
	ns.db.bless.WARRIOR = "kings"
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(5)
	expect(plan == "might" and ns.Core.blessPlan("WARRIOR")["guid-Me"] == "might", "a choice the others cannot hear of yet: the plan stays the same for all")
	G.mute = nil
	wait(25)
	is(ns.Core.blessPlan("WARRIOR")["guid-Me"], "kings", "told: now it counts")
	expect(G.sent[#G.sent][2]:find("%?$"), "with a question: their messages may have been lost meanwhile")
	clean("refused messages")

	-- PallyPower users: Ali leads, Can is another one
	local function says(who, text) fire("CHAT_MSG_ADDON", "PLPWR", text, "PARTY", who) wait(3) end
	local function last() -- what PallyPower heard last
		for i = #G.sent, 1, -1 do if G.sent[i][1] == "PLPWR" then return "PLPWR " .. G.sent[i][2] end end
	end
	ns, G = newGame({ class = "PALADIN", known = KNOWS, party = { { name = "Ali", full = "Ali Tas", class = "PALADIN" }, { name = "Veli", full = "Veli Kaya", class = "WARRIOR" },
		{ name = "Oya", full = "Oya Su", class = "MAGE" }, { name = "Ali", full = "Ali Can", class = "ROGUE" } }, before = function(g) g.units.player.full = "Me Ben" g.leader = "party1" end })
	G.units.party4.name = "Rog"
	fire("GROUP_ROSTER_UPDATE")
	give("player", 465)
	wait(9)
	expect(#G.sent == 2 and last() == "PLPWR REQ", "no answer from the other paladin: PallyPower is asked")
	wait(60)
	expect(#G.sent == 3 and last() == "PLPWR REQ", "once more, and no more")
	is(party(2), "Blessing of Kings>party2", "nobody answers: Kings is yours")
	says("Ali Tas-Realm", "SELF 607010nnnnnn@3333nnn3n")
	is(party(2) .. " " .. party(3), "Blessing of Might>party2 Blessing of Kings>party3", "Ali gives warriors Kings and mages nothing: Might and Kings are yours")
	is(last(), "PLPWR SELF 607010nnnnnn@221133313", "PallyPower is told what you know and give")
	n = #G.sent
	wait(20)
	is(#G.sent, n, "and not again")
	says("Ali Tas", "REQ")
	expect(#G.sent == n + 1 and last() == "PLPWR SELF 607010nnnnnn@221133313", "asked: told again")
	expect(tip(BuffUpForeverParty2_1):find("Ali: Kings, sen: Might", 1, true), "the tooltip says what Ali gives")
	ns.db.bless.WARRIOR = "kings"
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(5)
	is(party(2), "Blessing of Might>party2", "you choose Kings too: theirs stays, for PallyPower does not know better")
	ns.db.bless.WARRIOR = nil

	-- Ali leads: gives you another one. What you tell takes the place of your whole row at theirs, and their clicks come late:
	-- nothing is told that they know, and nothing at all while they assign
	local function told2()
		local c = 0
		for _, m in ipairs(G.sent) do if m[1] == "PLPWR" then c = c + 1 end end
		return c
	end
	wait(5)
	n = told2()
	says("Ali Tas", "ASSIGN Me Ben 7 1")
	is(party(3), "Blessing of Wisdom>party3", "Wisdom for mages is assigned to you")
	wait(10)
	is(told2(), n, "they know: nothing is told")
	ns.db.bless.ROGUE = "wisdom"
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(1)
	for _, c in ipairs({ 1, 2, 3, 4, 2 }) do says("Ali Tas", "ASSIGN Me Ben " .. c .. " 2") end
	is(told2(), n, "they assign one class after another: nothing is told in between")
	wait(5)
	expect(told2() == n + 1 and last() == "PLPWR SELF 607010nnnnnn@212233113", "only after the last one, what you give in another way")
	ns.db.bless.ROGUE = nil
	says("Ali Tas", "PASSIGN Me Ben@nnnnnn1nn")
	wait(5)
	give("party3", 19742, { left = 900 })
	changed("party3")
	is(party(3), "", "given")
	says("Ali Tas", "ASSIGN Me Ben 7 3")
	is(party(3), "Blessing of Kings>party3", "another one now: changed at once")
	give("party3", 19742)
	changed("party3")
	is(party(3), "", "by your own hand after that: it stays")
	says("Rog", "ASSIGN Me Ben 7 2")
	says("Oya Su", "ASSIGN Me Ben 7 2")
	says("Oya Su", "CLEAR")
	is(ns.Core.assigned("MAGE"), "kings", "who does not lead changes nothing")
	says("Oya Su", "ASSIGN Ali Tas 1 0")
	is(ns.Core.blessPlan("WARRIOR")["guid-Ali"], "kings", "nor what Ali gives")
	says("Ali Tas", "FREEASSIGN YES")
	says("Oya Su", "ASSIGN Ali Tas 1 2")
	expect(ns.Core.blessPlan("WARRIOR")["guid-Ali"] == "might" and party(2) == "Blessing of Kings>party2", "but Ali lets everyone: Ali gives Might, you Kings")
	ns.db.bless.MAGE = "wisdom"
	says("Ali Tas", "MASSIGN Me Ben 3")
	wait(5)
	expect(ns.Core.blessPlan("MAGE")["guid-Me"] == "wisdom" and last():find("@......1", 1), "what you chose yourself stays, and they are told so")
	ns.db.bless.MAGE = nil
	fire("CHAT_MSG_ADDON", "PLPWR", "CLEAR", "PARTY", "Ali Tas")
	fire("CHAT_MSG_ADDON", "PLPWR", "PASSIGN Ali Tas@3n3n3333n", "PARTY", "Ali Tas")
	says("Ali Tas", "PASSIGN Me Ben@2n1n1211n")
	expect(ns.Core.assigned("WARRIOR") == "might" and ns.Core.assigned("ROGUE") == nil and ns.Core.blessPlan("WARRIOR")["guid-Ali"] == "kings", "assigned anew, both of you")
	says("Ali Tas", "PASSIGN Me Ben@5nnnnnnnn")
	is(ns.Core.assigned("WARRIOR"), nil, "one you do not know: not yours")
	says("Ali Tas", "ASSIGN Me Ben 1 2")

	-- the window
	SlashCmdList.BUFFUPFOREVER("")
	ns.Window.toggle(1)
	if not ns.Window.frame:IsShown() then ns.Window.toggle(1) end
	page = ns.Window.frame.pages[1]
	expect(page.shared._text:find("Paylastiklarin: Ali (PallyPower)", 1, true) and page.bless.WARRIOR._text == "Warrior: otomatik (Might)", "the window says with whom")
	expect(tip(page.bless.WARRIOR):find("PallyPower ile sana atanan: Might", 1, true), "and what was assigned to you")

	local report = table.concat(ns.Core.reportLines(), "\n")
	expect(report:find("party1: Buff Up Forever - · PallyPower +", 1, true) and report:find("WARRIOR: player Might, party1 Kings · atanan Might", 1, true)
		and report:find("tanınmayan 1", 1, true) and not report:find("Ali", 1, true), "the report says how the sharing goes, without names")
	fire("CHAT_MSG_ADDON", "PLPWR", "REQ", "PARTY", "Some Body")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("tanınmayan 2", 1, true), "and how many messages came from someone it does not find")

	-- my Might is on them, Ali keeps to Might
	G.units.party2.auras = {}
	give("party2", 25291)
	says("Ali Tas", "PASSIGN Ali Tas@2nnnnnnnn")
	says("Ali Tas", "ASSIGN Me Ben 1 0")
	is(party(2), "Blessing of Kings>party2", "your Might is there and Ali will not give another: Kings now")

	-- you stop sharing; what others send; you leave
	wait(5)
	expect(not last():find("@nnnnnnnnn", 1, true), "they are told what you give now")
	ns.db.share = false
	ns.Core.forgetPlan()
	ns.Buttons.queue()
	wait(5)
	is(last(), "PLPWR SELF 607010nnnnnn@nnnnnnnnn", "you stop sharing: PallyPower shows nothing for you")
	is(ns.Core.assigned("WARRIOR"), nil, "and nobody assigns to you")
	ns.db.share = true
	for _, t in ipairs({ "SELF", "junk", "ASSIGN x", SECRET }) do fire("CHAT_MSG_ADDON", "PLPWR", t, "PARTY", "Ali Tas") end
	fire("CHAT_MSG_ADDON", "PLPWR", "SELF 607010nnnnnn@3333nnn3n", "PARTY", SECRET)
	fire("CHAT_MSG_ADDON", "PLPWR", "SELF 607010nnnnnn@3333nnn3n", "WHISPER", "Someone Else")
	fire("CHAT_MSG_ADDON", "PLPWR", "SELF 607010nnnnnn@111111111", "PARTY", "Me Ben-Realm")
	says("Veli Kaya", "SELF 607010nnnnnn@111111111")
	says("Ali Tas", "ASSIGN Me Ben 1 2")
	is(ns.Core.assigned("WARRIOR"), "might", "assigned")
	n = #G.sent
	fight(true)
	says("Ali Tas", "REQ")
	wait(3)
	expect(#G.sent == n + 1 and last():find("SELF"), "asked in a fight: answered")
	fight(false)
	G.units.party1.off = true
	fire("UNIT_CONNECTION", "party1", false)
	wait(3)
	G.units.party1.off = nil
	fire("UNIT_CONNECTION", "party1", true)
	wait(3)
	n = told2()
	says("Ali Tas", "SELF 607010nnnnnn@3333nnn3n")
	is(told2(), n + 1, "Ali was away and has nothing of you: told")
	fire("GROUP_LEFT")
	wait(0.5)
	expect(ns.Core.assigned("WARRIOR") == nil and next(ns.db.assigned) == nil, "you left the group: over")
	n = #G.sent
	wait(3)
	expect(#G.sent == n + 1 and G.sent[#G.sent][1] == "BuffUpForever" and G.sent[#G.sent][2]:find("%?$"), "the next group: all told and asked anew")
	wait(4)
	is(last(), "PLPWR REQ", "PallyPower too")
	says("Ali Tas", "SELF 607010nnnnnn@3333nnn3n")
	local was = { G.units.party1, G.units.party2, G.units.party3, G.units.party4 }
	for i = 1, 4 do G.units["party" .. i] = nil end
	changed("player")
	fire("GROUP_LEFT")
	fire("GROUP_ROSTER_UPDATE")
	n = #G.sent
	wait(60)
	is(#G.sent, n, "alone: nothing is sent")
	for i = 2, 4 do G.units["party" .. i] = was[i] end
	fire("GROUP_JOINED")
	fire("GROUP_ROSTER_UPDATE")
	wait(60)
	is(#G.sent, n, "nor in a group without another paladin")
	clean("PallyPower")

	-- a warrior leads with PallyPower, you are the only paladin
	ns, G = newGame({ class = "PALADIN", known = KNOWS, party = { { name = "Veli", class = "WARRIOR" } }, before = function(g) g.leader = "party1" end })
	give("player", 465)
	wait(8)
	is(#G.sent, 0, "nobody to ask")
	says("Veli", "REQ")
	expect(#G.sent == 1 and last() == "PLPWR SELF 607010nnnnnn@333333333", "asked: told")
	says("Veli", "ASSIGN Me 1 2")
	wait(5)
	expect(party(1) == "Blessing of Might>party1" and #G.sent == 1, "and Might assigned")
	clean("a leader who is no paladin")

	-- not a paladin: nothing is ever sent
	ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PALADIN" } } })
	fire("UNIT_CONNECTION", "party1", false)
	fire("UNIT_CONNECTION", "party1", true)
	wait(60)
	is(#G.sent, 0, "a mage asks nobody")
	clean("a mage beside a paladin")

	-- a raid on Classic Era: Salvation is assigned to you, and one of them is the main tank
	ns, G = newGame({ client = "classic", class = "PALADIN", known = plus(KNOWS, 1038), raid = { { name = "Tank", class = "WARRIOR", role = "MAINTANK" }, { name = "Veli", class = "WARRIOR" } },
		before = function(g) g.leader = "raid3" end })
	give("player", 465)
	wait(3)
	says("Veli", "ASSIGN Me 1 4")
	local function offered(u)
		local out = {}
		for _, need in ipairs(ns.Core.look().others) do for _, en in ipairs(need.entries) do if en.m.unit == u then out[#out + 1] = need.blessing end end end
		return table.concat(out, " ")
	end
	is(offered("raid3") .. " / " .. offered("raid2"), "salvation / kings", "not for the main tank")
	give("raid2", 1038)
	fire("UNIT_AURA", "raid2", {})
	wait(1)
	is(offered("raid2"), "kings", "nor does it stay on them")
	clean("the main tank")

	-- you use PallyPower too: it does the telling
	ns, G = newGame({ class = "PALADIN", known = KNOWS, party = { { name = "Ali", class = "PALADIN" }, { name = "Veli", class = "WARRIOR" } }, before = function(g) g.pallyPower = true end })
	give("player", 465)
	wait(8)
	says("Ali", "SELF 607010nnnnnn@333333333")
	says("Ali", "REQ")
	expect(#G.sent == 2 and G.sent[1][1] == "BuffUpForever" and last() == "PLPWR REQ", "PallyPower answers for you; the others are asked")
	says("Me-Realm", "SELF 607010nnnnnn@1nnnnnnnn")
	is(party(2), "Blessing of Wisdom>party2", "and what it says you give counts")
	clean("both addons")

	-- Classic Era: names with realms
	ns, G = newGame({ client = "classic", class = "PALADIN", known = KNOWS, party = { { name = "Ali", full = "Ali-OtherRealm", class = "PALADIN" }, { name = "Veli", class = "WARRIOR" } },
		before = function(g) g.leader = "party1" end })
	give("player", 465)
	wait(3)
	says("Ali-OtherRealm", "SELF 607010nnnnnn@3333nnn3n")
	is(party(2), "Blessing of Might>party2", "someone of another realm")
	says("Ali-OtherRealm", "ASSIGN Ali 1 2")
	is(party(2), "Blessing of Kings>party2", "a bare name is one of the sender's realm")
	says("Ali-OtherRealm", "ASSIGN Me 1 1")
	is(ns.Core.assigned("WARRIOR"), nil, "so this one is not you")
	says("Ali-OtherRealm", "ASSIGN Me-Realm 1 1")
	wait(5)
	is(ns.Core.assigned("WARRIOR"), "wisdom", "this one is")
	expect(last():find("^PLPWR SELF 607010nnnnnn@%d%d%d%d%d%d%d%dn$"), "nothing is told for the pets")
	clean("realms")

	-- Classic Era: the talents
	ns, G = newGame({ client = "classic", class = "PALADIN", known = plus(KNOWS, 20042, 20045, 20046, 20244), party = { { name = "Ali", class = "PALADIN" } } })
	wait(3)
	is(G.sent[1][2], "1:guid-Me:1:736110000000:---------:?", "three points in Improved Might, one in Improved Wisdom")
	clean("talents")

	-- a raid: three paladins, one without the addon
	local raid = { { name = "Ali", class = "PALADIN" }, { name = "Can", class = "PALADIN" } }
	for i = 1, 4 do raid[#raid + 1] = { name = "War" .. i, class = "WARRIOR", sub = i } end
	ns, G = newGame({ client = "classic", class = "PALADIN", known = plus(KNOWS, 25782, 25916, 25898), raid = raid, bags = { { 21177, 5 } } })
	give("player", 465)
	wait(3)
	is(G.sent[1][3], "RAID", "a raid: to the raid")
	from(ns, "Ali", {})
	for i = 1, 4 do
		give("raid" .. (i + 3), 25291, { by = "raid3" }) -- Can's Might
		fire("UNIT_AURA", "raid" .. (i + 3), {})
	end
	wait(1)
	expect(not group():find("Might", 1, true) and not group():find("Greater Blessing of Kings", 1, true), "Can gave Might without the addon, Ali gives Kings: neither from you")
	G.units.raid2 = nil
	fire("GROUP_ROSTER_UPDATE")
	wait(2)
	expect(group() == "Blessing of Kings>raid3" and BuffUpForeverGroup1.count._text == "5", "Ali left: Kings is yours, for Can and the four warriors")
	clean("a raid of paladins")
end

print("-- a raid: one button for each buff")
do
	local raid = {}
	for i = 1, 39 do raid[i] = { name = "P" .. i, class = i % 4 == 0 and "WARRIOR" or "PRIEST", sub = math.floor(i / 5) + 1 } end
	raid[1].far, raid[38].unseen = true, true
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 23028), raid = raid })
	give("player", 10157)
	give("player", 7302)
	changed("player")
	is(group(), "Arcane Intellect>raid3", "the first within reach is next")
	is(BuffUpForeverGroup1.count._text, "29", "how many miss it: not the warriors, nor the one in another zone")
	expect(party(1) == "" and tip(BuffUpForeverGroup1):find("P1") and tip(BuffUpForeverGroup1):find("uzakta"), "the tooltip has their names")
	click(BuffUpForeverGroup1)
	wait(0.5)
	expect(group() == "Arcane Intellect>raid4" and BuffUpForeverGroup1.count._text == "28", "cast: the next one")
	wait(2)
	G.bags[1] = { id = 17020, n = 1 }
	fire("BAG_UPDATE_DELAYED")
	wait(0.5)
	is(group(), "Arcane Brilliance>player", "with Arcane Powder: the whole raid around you at once (WoW Forever)")
	local reads = G.reads
	wait(3)
	expect(G.reads == reads, "nothing changed: no buffs are read again")
	click(BuffUpForeverGroup1)
	wait(2)
	is(group(), "", "everyone has it")
	ns.db.raid = false
	take("raid6")
	changed("raid6")
	wait(1)
	is(group(), "", "the raid turned off: nothing")
	ns.db.raid = true
	wait(1.5)
	is(group(), "Arcane Intellect>raid6", "on again")
	fight(true)
	click(BuffUpForeverGroup1)
	wait(0.5)
	expect(BuffUpForeverGroup1._alpha == 0.35, "cast in a fight: it fades")
	fight(false)
	wait(1)
	is(group(), "", "after it: gone")
	clean("raid")
end

print("-- priest, druid, hunter, warlock, shaman, warrior: their own rules")
do
	local ns, G = newGame({ class = "PRIEST", race = "Scourge", known = plus(PRIEST, 2652, 14752, 14818, 14819, 27841, 976), party = { { name = "Veli", class = "WARRIOR" } } })
	is(mine(), "Power Word: Fortitude>player | Divine Spirit>player | Inner Fire>player | Touch of Weakness>player",
		"an undead priest: its own four; Shadow Protection starts off")
	is(party(1), "Power Word: Fortitude>party1", "no Divine Spirit for a warrior")
	ns.db.track.shadow = true
	wait(1.5)
	expect(party(1):find("Shadow Protection>party1"), "Shadow Protection ticked: there")

	ns, G = newGame({ class = "DRUID", known = { 1126, 5232, 16864 } })
	is(mine(), "Mark of the Wild>player", "a druid: Omen of Clarity is passive on WoW Forever")
	ns, G = newGame({ client = "classic", class = "DRUID", known = { 1126, 5232, 16864 } })
	is(mine(), "Mark of the Wild>player | Omen of Clarity>player", "on Classic Era it is cast")
	clean("priest and druid")

	ns, G = newGame({ class = "HUNTER", known = { 13165, 5118, 883, 982, 19506 } })
	is(mine(), "Aspect of the Hawk>player | Trueshot Aura>player | Call Pet>player", "a hunter: aspect, aura, pet")
	expect(BuffUpForeverMine3:GetAttribute("*spell2") == "Revive Pet", "the pet's button: right click revives")
	click(BuffUpForeverMine3)
	wait(0.5)
	expect(G.units.pet and not mine():find("Pet"), "called: it goes")
	G.units.pet.dead = true
	fire("UNIT_PET", "player")
	wait(1)
	expect(mine():find("Revive Pet>player"), "a dead one: Revive Pet")
	G.units.pet = nil
	G.mounted = true
	fire("PLAYER_MOUNT_DISPLAY_CHANGED")
	wait(0.5)
	expect(not mine():find("Pet"), "riding: the pet is away, no nagging")
	G.mounted = nil
	cast("Aspect of the Cheetah", "player")
	wait(1)
	expect(not mine():find("Aspect"), "Cheetah counts as an aspect while it is on")
	take("player", "Aspect of the Cheetah")
	changed("player")
	wait(2)
	expect(mine():find("Aspect of the Hawk"), "but Hawk is the one offered after it")
	ns, G = newGame({ class = "HUNTER", known = { 13165, 883, 982 }, party = { { name = "Ali", class = "PRIEST" } }, before = function(g)
		g.petGone = "You do not have a pet to summon"
	end })
	click(BuffUpForeverNext)
	click(BuffUpForeverNext)
	wait(0.5)
	is(mine(), "", "a hunter without a pet to call: the game says so, not offered again for a while")
	G.units.pet = { name = "Pet", auras = {} }
	fire("UNIT_PET", "player")
	G.units.pet, G.petGone = nil, "Your pet is dead."
	fire("UNIT_PET", "player")
	wait(0.5)
	is(mine(), "Call Pet>player", "one was tamed and is gone: offered again")
	click(BuffUpForeverMine1)
	wait(0.5)
	is(mine(), "Revive Pet>player", "it is dead, says the game: Revive Pet")
	click(BuffUpForeverMine1)
	wait(0.5)
	is(mine(), "", "revived")
	clean("hunter")

	ns, G = newGame({ class = "WARLOCK", known = { 687, 706, 688, 697, 5697 } })
	is(mine(), "Demon Armor>player | Summon Imp>player", "a warlock: Demon Armor, and the Imp without a Soul Shard")
	cast("Summon Voidwalker", "player")
	G.units.pet = nil
	fire("UNIT_PET", "player")
	wait(1)
	expect(mine():find("Summon Imp"), "Voidwalker used last, but no Soul Shard: the Imp")
	G.bags[1] = { id = 6265, n = 3 }
	fire("BAG_UPDATE_DELAYED")
	wait(0.5)
	expect(mine():find("Summon Voidwalker"), "with a Soul Shard: the one used last")
	give("player", 18789)
	changed("player")
	expect(not mine():find("Summon"), "sacrificed (Burning Wish on you): no demon is missing")
	clean("warlock")

	-- what a class carries: made by a spell, or only bought
	ns, G = newGame({ class = "MAGE", level = 52, locale = "enUS", known = { 1459, 3552, 10053 }, bags = { { 5513, 1 } } })
	is(mine(), "Arcane Intellect>player | Conjure Mana Citrine>player", "a mage without the best gem: a button for it, after the buffs (the Jade there is no Citrine)")
	expect(tip(BuffUpForeverMine2):find("Mana Citrine\nNot in your bags\nLeft click: make it (Conjure Mana Citrine)", 1, true), "its tooltip")
	click(BuffUpForeverNext)
	wait(0.5)
	click(BuffUpForeverNext)
	wait(0.5)
	is(table.concat(G.casts, " | "), "Arcane Intellect>player | Conjure Mana Citrine>player", "the one key: the buff, then the gem")
	is(mine(), "", "made: gone, though it is not in the bags yet")
	click(BuffUpForeverNext)
	is(#G.casts, 2, "pressed again at once: not made twice")
	wait(5)
	is(mine(), "", "in the bags")
	G.bags[2].n = 0
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	is(mine(), "Conjure Mana Citrine>player", "used up: back")
	G.bagsFull = true
	click(BuffUpForeverNext)
	wait(1)
	is(mine(), "", "the bags are full: it waits a minute, not in the way of the rest")
	G.bagsFull = nil
	wait(61)
	is(mine(), "Conjure Mana Citrine>player", "then it is back")
	fight(true)
	click(BuffUpForeverMine1)
	wait(3)
	expect(BuffUpForeverMine1:IsShown() and BuffUpForeverMine1._alpha < 1, "made in a fight: it fades")
	fight(false)
	wait(1)
	is(mine(), "", "after it: gone")
	G.bags[3].n = 0
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	click(BuffUpForeverMine1, "RightButton", "shift")
	wait(1)
	expect(mine() == "" and ns.db.track.gem == false, "Shift + right click: not tracked any more")
	clean("gem")

	ns, G = newGame({ class = "WARLOCK", level = 52, known = { 6201, 6202, 5699, 11729, 693, 20752, 20755, 20756 }, bags = { { 6265, 2 } },
		party = { { name = "Rahip", class = "PRIEST" } } })
	is(mine(), "Create Healthstone>player | Create Soulstone>player", "a warlock: both stones")
	click(BuffUpForeverMine1)
	wait(3)
	is(mine(), "Create Soulstone>player", "a Healthstone with Improved Healthstone's item counts")
	click(BuffUpForeverMine1)
	wait(3)
	is(mine(), "", "both there")
	for _, e in ipairs(G.bags) do if e.id == 16895 then e.n = 0 end end
	G.bags[1].n = 1
	give("party1", 20764)
	fire("BAG_UPDATE_DELAYED")
	changed("party1")
	is(mine(), "", "the Soulstone is on the priest: no new one yet")
	take("party1")
	changed("party1")
	is(mine(), "Create Soulstone>player", "it ended: a new one")
	G.bags[1].n = 0
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	is(mine(), "", "no Soul Shard: nothing to make it from")
	clean("stones")

	-- Classic Era names each rank ("Create Healthstone (Greater)"): cast by its ID
	local plain = SP[11729].name
	SP[11729].name = "Create Healthstone (Greater)"
	ns, G = newGame({ client = "classic", class = "WARLOCK", level = 52, known = { 5699, 11729 }, bags = { { 6265, 2 } } })
	expect(BuffUpForeverMine1:GetAttribute("*spell1") == 11729, "its ID on the button")
	click(BuffUpForeverMine1)
	wait(3)
	expect(#G.casts == 1 and mine() == "", "made")
	SP[11729].name = plain
	clean("Classic Era's stones")

	ns, G = newGame({ class = "SHAMAN", locale = "enUS", known = { 20608 }, bags = {} })
	expect(BuffUpForeverMine1:IsShown() and BuffUpForeverMine1:GetAttribute("*type1") == nil, "a shaman without an Ankh: told, nothing to cast")
	expect(tip(BuffUpForeverMine1):find("Ankh\nNot in your bags\nReincarnation needs it", 1, true), "its tooltip")
	click(BuffUpForeverMine1)
	click(BuffUpForeverNext)
	is(#G.casts, 0, "the key has nothing to do")
	G.bags[1] = { id = 17030, n = 5 }
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	expect(not BuffUpForeverMine1:IsShown(), "bought: gone")
	ns, G = newGame({ class = "DRUID", known = { 20484, 20739 }, bags = { { 17034, 5 } } })
	expect(BuffUpForeverMine1:IsShown() and BuffUpForeverMine1.need.lack == 17035, "a druid: the seed of the rank they know, an older one does not count")
	ns, G = newGame({ class = "ROGUE", known = { 1856 }, bags = { { 5140, 1 } } })
	expect(not BuffUpForeverMine1:IsShown(), "a rogue with Flash Powder: nothing")
	clean("what a class carries")

	ns, G = newGame({ class = "SHAMAN", known = { 324, 325, 8017, 8232, 131 } })
	is(mine(), "Lightning Shield>player | Windfury Weapon>player", "a shaman: shield and weapon")
	G.enchants[1] = { { left = 1800, type = 2 } }
	fire("WEAPON_ENCHANT_CHANGED")
	wait(0.5)
	expect(mine():find("Windfury"), "a wizard oil is no imbue (WoW Forever tells them apart)")
	click(BuffUpForeverMine2)
	wait(0.5)
	is(mine(), "Lightning Shield>player", "imbued")
	G.enchants[1][1].left = 200
	wait(1.5)
	expect(mine():find("Windfury Weapon"), "about to end: back")
	fight(true)
	click(BuffUpForeverMine2, "LeftButton", "ctrl")
	wait(0.5)
	expect(BuffUpForeverMine2._alpha == 0.35, "renewed in a fight: its button fades")
	fight(false)
	ns, G = newGame({ client = "classic", class = "SHAMAN", known = { 8232 } })
	click(BuffUpForeverMine1)
	wait(0.5)
	is(mine(), "", "on Classic Era an imbue lasts 5 minutes: a new one is not about to end")
	G.enchants[1][1].left = 50
	wait(1.5)
	is(mine(), "Windfury Weapon>player", "in its last minute it is")
	G.equipped[16] = nil
	fire("UNIT_INVENTORY_CHANGED", "player")
	wait(0.5)
	expect(not mine():find("Windfury"), "no weapon: nothing to imbue")
	clean("shaman")

	ns, G = newGame({ class = "WARRIOR", known = { 6673 } })
	is(mine(), "", "a warrior: Battle Shout starts off")
	ns.db.track.shout = true
	wait(1.5)
	is(mine(), "", "no rage: not offered")
	G.power = 20
	wait(1.5)
	is(mine(), "Battle Shout>player", "with the rage for it: offered (WoW Forever hides how much there is)")
	give("player", 6673, { by = "party1" })
	changed("player")
	is(mine(), "", "another warrior's shout counts")
	clean("warrior")
end

print("-- elixirs that last an hour or more are offered too")
for _, client in ipairs({ "forever", "classic" }) do
	local ns, G = newGame({ client = client, class = "MAGE", known = { 1459 }, bags = { { 10309, 3 }, { 250342, 10 }, { 13511, 1 }, { 13446, 1 } }, before = function()
		ITEMS[250342] = { name = "Lesser Arcane Elixir", spell = 17538, tip = "Use: Drink to increase spell damage by up to 15. Lasts for 1 hour." }
		ITEMS[13511] = { name = "Flask of Distilled Wisdom", spell = 17538, tip = "Use: Increases the player's maximum mana by 2000 for 2 hours." }
	end })
	ns.Window.toggle(2)
	local adds, ids = ns.Window.frame.pages[2].adds, {}
	for _, b in ipairs(adds) do if b:IsShown() then ids[#ids + 1] = b.id end end
	is(table.concat(ids, " "), "10309 250342 13511", client .. ": the scroll (30 min), the elixir (1 hour) and the flask (2 hours), not the healing potion")
	click(adds[2])
	wait(1)
	expect(ns.db.items[1].id == 250342 and ns.db.items[1].kind == "elixir" and mine():find("item:250342"), "a click: on the list, and its button shows")
	clean("an hour")
end

print("-- food, elixirs, scrolls, oils and poisons")
do
	local ns, G = newGame({ class = "MAGE", known = { 1459 }, bags = { { 13931, 5 }, { 8932, 5 }, { 13452, 2 }, { 10309, 3 }, { 20749, 2 }, { 13446, 5 } } })
	give("player", 1459)
	changed("player")
	local add = ns.Core.addItem
	expect(add(13931) and add(13452) and add(10309) and add(20749), "a soup, an elixir, a scroll and an oil go on the list")
	expect(not add(8932) and not add(13446) and not add(13931), "plain food and a healing potion do not; nothing twice")
	wait(1)
	is(mine(), "item:13452 | item:10309 | item:20749>16 | item:13931", "all missing: four buttons, the oil on the main hand, the food last though it is first on the list")
	expect(BuffUpForeverNext:GetAttribute("*type1") == nil, "the one key leaves them alone")
	click(BuffUpForeverMine4)
	wait(1)
	expect(not mine():find("13931"), "eating: its button is gone")
	give("player", 19709, { name = "Mana Regeneration" })
	changed("player")
	wait(30)
	expect(not mine():find("13931"), "Well Fed under another name (by its spell): not offered")
	click(BuffUpForeverMine1)
	wait(2)
	is(mine(), "item:10309 | item:20749>16", "the elixir drunk")
	click(BuffUpForeverMine2)
	wait(1)
	is(mine(), "item:10309", "the oil is on the weapon")
	G.resting = true
	fire("PLAYER_UPDATE_RESTING")
	wait(0.5)
	is(mine(), "", "in a city: the items wait")
	ns.db.itemsWhere = "always"
	wait(1.5)
	is(mine(), "item:10309", "unless you want them everywhere")
	ns.db.itemsWhere = "instance"
	G.resting = nil
	wait(1.5)
	is(mine(), "", "or only in a dungeon")
	G.instance = true
	wait(1.5)
	is(mine(), "item:10309", "in one: there")
	ns.db.keyItems = true
	wait(1.5)
	click(BuffUpForeverNext)
	wait(2)
	is(mine(), "", "the one key may use them when you say so")
	take("player", "Mana Regeneration")
	G.bags[1].n = 0
	fire("BAG_UPDATE_DELAYED")
	changed("player")
	is(mine(), "", "none in the bags: nothing to offer")
	-- an elixir whose buff has another name: learned from its first use
	ITEMS[13452].gives = 17038
	take("player", "Elixir of the Mongoose")
	changed("player")
	is(mine(), "item:13452", "the elixir again")
	click(BuffUpForeverMine1)
	wait(3)
	expect(mine() == "" and ns.db.itemAura[13452] == "Winterfall Firewater", "its buff has another name: learned")
	-- a buff that lands right after it is not the elixir's
	ITEMS[13452].gives, ns.db.itemAura[13452] = nil, nil
	take("player", "Winterfall Firewater")
	changed("player")
	click(BuffUpForeverMine1)
	give("player", 1243, { by = "party1" })
	changed("player")
	wait(3)
	is(ns.db.itemAura[13452], nil, "Fortitude came right after it: not what it gives")
	ns.Buttons.untrack({ item = 13452, name = "Elixir of the Mongoose" })
	expect(#ns.db.items == 3, "untracked: off the list")
	clean("items")

	-- WoW Forever's food ("Nutritious Food"), by itself: nothing is on the list
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459 }, bags = { { 8932, 5 }, { 902, 5 }, { 901, 5 }, { 903, 5 } } })
	give("player", 1459)
	changed("player")
	is(mine(), "item:901", "no Well Fed: the best food in the bags for a mage of level 52, though the list is empty")
	click(BuffUpForeverMine1)
	wait(2)
	is(mine(), "", "eating: gone")
	take("player", "Nutritious Food")
	give("player", 19705)
	changed("player")
	is(mine(), "", "Well Fed")
	take("player", "Well Fed")
	changed("player")
	is(mine(), "item:901", "it ended: back")
	fight(true)
	is(mine(), "", "a fight starts: nobody eats in one")
	fight(false)
	wait(1)
	is(mine(), "item:901", "after it: back")
	expect(ns.Core.addItem(902), "another food on the list")
	wait(1)
	is(mine(), "item:902", "the list comes first")
	G.bags[2].n = 0
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	is(mine(), "item:901", "that one ran out: the one eaten last")
	ns.Buttons.untrack(BuffUpForeverMine1.need)
	wait(1)
	is(mine(), "", "Shift + right click: no food by itself")
	clean("food")

	-- a buff that lands while you eat is not what the food gave
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459, 7302 }, bags = { { 901, 5 } } })
	click(BuffUpForeverMine3)
	wait(3)
	give("player", 1230124) -- (a camp's, as from yourself)
	changed("player")
	give("player", 1243, { by = "party1" })
	changed("player")
	click(BuffUpForeverMine2) -- (you stand up and cast one)
	wait(3)
	is(next(ns.db.fedNames), nil, "a camp's, a priest's, your own: none of them counts as Well Fed")
	take("player", "Nutritious Food")
	changed("player")
	expect(mine():find("item:901", 1, true), "still hungry: the food is offered")
	clean("a buff while eating")

	-- a client in another language: the items' texts cannot be read
	ITEMS[906] = { name = "Elixier des Mungos", spell = 17538, tip = "Benutzen: Erhoht Beweglichkeit um 25 fur 1 Stunde." }
	ITEMS[907] = { name = "Wurzige Suppe", spell = 433, level = 45, tip = "Benutzen: Werdet Ihr well fed und erhaltet 10 Ausdauer." }
	ns, G = newGame({ class = "MAGE", level = 52, locale = "deDE", known = { 1459 }, bags = { { 906, 2 }, { 907, 2 } } })
	give("player", 1459)
	changed("player")
	is(mine(), "item:907", "a German client: the food with its name of Well Fed")
	expect(ns.Core.addItem(906), "an elixir you drag there is taken")
	wait(1)
	is(mine(), "item:906 | item:907", "and offered")
	click(BuffUpForeverMine1)
	wait(1)
	is(mine(), "item:907", "its buff is known by its spell")
	ITEMS[906], ITEMS[907] = nil, nil
	clean("another language")

	-- the key while you eat: no cast would leave you sitting
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459, 7302 }, bags = { { 901, 5 }, { 8766, 5 }, { 905, 5 } } })
	ns.db.keyItems = true
	wait(1)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | item:901+8766 | item:8766", "food after your buffs, water beside it")
	for _ = 1, 3 do click(BuffUpForeverNext) end
	is(table.concat(G.casts, " | "), "Arcane Intellect>player | Ice Armor>player | item:901 | item:8766",
		"the key: buffs first, then you sit down to eat and drink, one press")
	take("player", "Nutritious Food") -- (the game did not show them yet)
	take("player", "Drink")
	click(BuffUpForeverNext)
	is(#G.casts, 4, "pressed again at once: neither is used twice")
	table.remove(G.casts)
	give("player", 1248377)
	give("player", 1137)
	take("player", "Ice Armor")
	changed("player")
	wait(3)
	expect(mine() == "Ice Armor>player" and BuffUpForeverNext:GetAttribute("*type1") == nil, "a buff ends while you eat: its button is there, the key waits")
	click(BuffUpForeverNext)
	expect(#G.casts == 3 and saidLast():find("Yiyip"), "pressed: nothing is cast, it says why")
	take("player", "Nutritious Food")
	take("player", "Drink")
	give("player", 19705)
	changed("player")
	wait(1)
	click(BuffUpForeverNext)
	is(G.casts[4], "Ice Armor>player", "done eating: the key casts again")
	take("player", "Ice Armor")
	give("player", 1137)
	changed("player")
	wait(1)
	click(BuffUpForeverNext)
	is(#G.casts, 4, "while you drink too")
	fight(true)
	fight(false)
	take("player", "Drink")
	changed("player")
	wait(1)
	expect(ns.Core.addItem(905), "a drink that gives a buff goes on the list")
	give("player", 7302)
	changed("player")
	wait(1)
	is(mine(), "item:905", "missing")
	click(BuffUpForeverMine1)
	wait(27)
	is(mine(), "", "while you drink it, to the end: no button")
	clean("eating")

	-- water beside the food, for who has mana
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459 }, bags = { { 901, 5 }, { 1645, 5 }, { 3772, 5 }, { 8079, 5 } } })
	ns.db.keyItems = true
	give("player", 1459)
	changed("player")
	wait(1)
	is(mine(), "item:901+3772 | item:3772", "the best water for your level, the conjured one of two as good")
	G.mana = { 4000, 4000 }
	wait(1)
	is(mine(), "item:901", "your mana is full: only the food")
	G.mana = { 2500, 4000 }
	wait(1)
	is(mine(), "item:901+3772 | item:3772", "it is not: the water too")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("Conjured Spring Water · mana 2500/4000", 1, true), "the report names it and the mana")
	click(BuffUpForeverMine2)
	is(table.concat(G.casts, " | "), "item:3772", "the water by its own button")
	wait(2)
	is(mine(), "item:901", "while you drink: the food alone")
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:3772 | item:901", "the key: you eat too, still sitting")
	click(BuffUpForeverNext)
	wait(2)
	click(BuffUpForeverNext)
	is(#G.casts, 2, "both: nothing more")
	take("player", "Drink")
	changed("player")
	wait(1)
	is(mine(), "item:3772", "you eat and the drink is over: the water")
	click(BuffUpForeverNext)
	is(G.casts[3], "item:3772", "the key has you drink while you eat")
	take("player", "Drink")
	take("player", "Nutritious Food")
	give("player", 433)
	changed("player")
	wait(2)
	is(mine(), "item:3772", "any food you eat")
	take("player", "Food")
	give("player", 18071)
	G.bags[#G.bags + 1] = { id = 13724, n = 2 }
	fire("BAG_UPDATE_DELAYED")
	changed("player")
	wait(1)
	is(mine(), "", "not one that gives mana too")
	take("player", "Enriched Manna Biscuit")
	give("player", 19705)
	changed("player")
	wait(1)
	is(mine(), "", "Well Fed and not sitting: no water by itself")
	take("player", "Well Fed")
	changed("player")
	wait(1)
	click(BuffUpForeverMine2, "RightButton", "shift")
	wait(1)
	is(mine(), "item:901", "Shift + right click on the water: the food alone")
	expect(ns.db.water == false and ns.db.autoFood, "and only the water is turned off")
	ns.db.water = true
	fight(true)
	is(mine(), "", "a fight starts: neither")
	fight(false)
	clean("water")

	-- a food about to end: the food first all the same
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459 }, bags = { { 901, 5 }, { 1645, 5 } } })
	ns.db.keyItems = true
	give("player", 1459)
	give("player", 19705)
	G.units.player.auras[2].exp = G.clock + 60
	changed("player")
	wait(1)
	is(mine(), "item:901+1645 | item:1645", "Well Fed ends in a minute")
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:901 | item:1645", "the key: the food and the water with it")
	clean("water, about to end")

	-- no mana, no water; Classic Era tells the mana
	ns, G = newGame({ class = "WARRIOR", level = 52, bags = { { 902, 5 }, { 1645, 5 } } })
	wait(1)
	is(mine(), "item:902", "a warrior: only food")
	clean("no mana")
	ns, G = newGame({ client = "classic", class = "PRIEST", known = {}, bags = { { 13931, 5 }, { 1645, 5 } }, before = function(g) g.mana = { 900, 5000 } end })
	wait(1)
	is(mine(), "item:13931+1645 | item:1645", "Classic Era: the same")
	G.mana = { 5000, 5000 }
	wait(1)
	is(mine(), "item:13931", "full there")
	clean("water on Classic Era")

	-- a drink you track takes the water's place; a battleground hides the buffs
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459 }, bags = { { 901, 5 }, { 905, 5 }, { 1645, 5 } } })
	give("player", 1459)
	changed("player")
	expect(ns.Core.addItem(905), "a tea on your list")
	wait(1)
	is(mine(), "item:905 | item:901+905", "a drink you track is the one you drink with the food")
	clean("tea")
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459 }, bags = { { 8932, 5 }, { 1645, 5 } }, before = function(g) g.battleground = true end })
	ns.db.keyItems = true
	wait(1)
	is(mine(), "", "a battleground: no water by itself")
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", "food", 1131)
	wait(3)
	is(mine(), "item:1645", "you eat there: the water")
	click(BuffUpForeverNext)
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:1645", "the key: once")
	clean("water in a battleground")

	-- a food and a scroll that imbues, both on the list as elixirs (as an earlier version saved them)
	ns, G = newGame({ class = "MAGE", level = 52, known = { 1459 }, bags = { { 901, 5 }, { 904, 2 }, { 20749, 2 } } })
	give("player", 1459)
	ns.db.items = { { id = 901, kind = "elixir" }, { id = 904, kind = "elixir" } }
	give("player", 19705)
	changed("player")
	wait(1)
	is(mine(), "item:904>16", "Well Fed: the food is not missing; the scroll goes on the staff")
	expect(ns.db.items[1].kind == "food" and ns.db.items[2].kind == "weapon", "their kinds are put right")
	click(BuffUpForeverMine1)
	wait(1)
	is(mine(), "", "the staff is imbued: gone")
	expect(ns.Core.addItem(20749), "an oil too")
	wait(1)
	is(mine(), "item:20749>16", "an oil and a scroll both fit on a weapon")
	G.enchants[1] = {}
	G.equipped[16] = 101
	wait(1.5)
	is(mine(), "item:20749>16", "a staff's scroll is not offered with a dagger in hand")
	clean("scrolls")

	-- what goes on a weapon takes 3 seconds to put on: one press, one use, whatever else is pressed meanwhile
	local function coats(o)
		ns, G = newGame({ client = o.client, class = o.class or "MAGE", known = { 1459 }, bags = o.bags })
		give("player", 1459)
		changed("player")
		G.slow, G.noImbues = true, o.noImbues
		ns.db.water, ns.db.autoFood, ns.db.keyItems = false, false, true
		for _, id in ipairs(o.list) do ns.Core.addItem(id) end
		wait(1)
	end
	coats({ bags = { { 904, 3 }, { 277494, 3 }, { 20749, 3 }, { 20747, 3 } }, list = { 904, 277494, 20749, 20747 } })
	is(mine(), "item:904>16 | item:20749>16", "two scrolls and two oils: the first scroll and the first oil")
	expect(ns.Core.spareOf(1) == nil and ns.Core.spareOf(2) == 904 and ns.Core.spareOf(3) == nil and ns.Core.spareOf(4) == 20749,
		"the second scroll and the second oil are spares")
	click(BuffUpForeverMine1)
	wait(0.2)
	is(mine(), "item:20749>16", "the scroll is being put on: no scroll is offered, the other one neither")
	for _ = 1, 40 do
		click(BuffUpForeverNext)
		wait(0.2)
	end
	is(table.concat(G.casts, " | "), "item:904>16 | item:20749>16", "the key pressed all the time: each once, none wiped")
	is(#G.enchants[1], 2, "both are on")
	is(mine(), "", "nothing more to put on")
	for _, e in ipairs(G.enchants[1]) do if e.type == 3 then e.left = 100 end end
	wait(1.5)
	is(mine(), "item:904>16", "the scroll is about to end: back")
	G.bags[1].n = 0
	fire("BAG_UPDATE_DELAYED")
	wait(1.5)
	is(mine(), "item:277494>16", "none left in the bags: the next one on your list")
	click(BuffUpForeverMine1)
	wait(1)
	fire("UNIT_SPELLCAST_FAILED", "player", "other", 1302306)
	wait(0.5)
	is(mine(), "", "a press that was refused does not bring it back")
	fire("UNIT_SPELLCAST_INTERRUPTED", "player", G.coating.guid, 1302306)
	G.coating = nil
	wait(0.5)
	is(mine(), "item:277494>16", "you moved: offered again at once")
	clean("one press, one use")

	-- the game puts the scroll in the oils' place (or its text could not be read): seen once, remembered
	coats({ bags = { { 904, 3 }, { 20747, 3 } }, list = { 904, 20747 }, noImbues = true })
	click(BuffUpForeverMine1)
	wait(8)
	is(mine(), "", "it is on, in the oils' place: no oil is offered over it, nor the scroll again")
	expect(ns.db.itemImbues[904] == false, "the place it took is remembered")
	coats({ class = "WARLOCK", bags = { { 277900, 1 } }, list = { 277900 } })
	click(BuffUpForeverMine1)
	wait(6)
	is(mine(), "", "a warlock's stone imbues too")
	expect(next(ns.db.itemImbues) == nil, "its text says so")

	coats({ client = "classic", bags = { { 20749, 3 }, { 20747, 3 } }, list = { 20749, 20747 } })
	is(mine(), "item:20749>16", "Classic Era: one place on a weapon")
	for _ = 1, 40 do
		click(BuffUpForeverNext)
		wait(0.2)
	end
	is(table.concat(G.casts, " | "), "item:20749>16", "put on once")
	is(mine(), "", "on")
	clean("one place")

	-- a rogue's two poisons
	ns, G = newGame({ class = "ROGUE", bags = { { 8928, 5 }, { 3775, 5 } }, before = function(g) g.equipped = { [16] = 101, [17] = 101 } end })
	ns.Core.addItem(8928)
	wait(1)
	is(mine(), "item:8928>16 | item:8928>17", "one poison: both hands")
	expect(BuffUpForeverMine1.label._text == "Ana el" and BuffUpForeverMine2.label._text == "Yan el", "each says which hand")
	ns.Core.addItem(3775)
	ns.db.items[1].hand, ns.db.items[2].hand = 1, 2
	wait(1.5)
	is(mine(), "item:8928>16 | item:3775>17", "two poisons, a hand each")
	click(BuffUpForeverMine2)
	wait(0.5)
	is(mine(), "item:8928>16", "put on the off hand")
	G.enchants[2][1].left = 100
	wait(1.5)
	is(mine(), "item:8928>16 | item:3775>17", "about to end: back")
	G.equipped[17] = 102
	wait(1.5)
	is(mine(), "item:8928>16", "a shield takes no poison")
	clean("poisons")
end

print("-- quiet: dead, on a flight, riding or resting when you want that")
do
	local ns, G = newGame({ class = "MAGE", known = { 1459 } })
	G.taxi = true
	wait(1.5)
	is(mine(), "", "on a flight: nothing")
	G.taxi, G.mounted = nil, true
	wait(1.5)
	is(mine(), "Arcane Intellect>player", "riding: shown")
	ns.db.hideMounted = true
	wait(1.5)
	is(mine(), "", "unless hidden while riding")
	click(BuffUpForeverNext)
	expect(saidLast():find("Binektesin"), "the key says why")
	G.mounted, G.resting, ns.db.hideResting = nil, true, true
	wait(1.5)
	is(mine(), "", "the same for resting")
	clean("quiet")
end

print("-- a scroll, a mana gem and food wait for every buff, Ice Barrier too")
do
	local ns, G = newGame({ class = "MAGE", level = 52, known = plus(MAGE, 11426, 10053), bags = { { 10309, 2 }, { 901, 5 } } })
	ns.Core.addItem(10309)
	ns.db.keyItems = true
	ns.Buttons.setLayout("mine", "next")
	wait(1)
	is(mine(), "Ice Barrier>player | Arcane Intellect>player | Ice Armor>player | Conjure Mana Citrine>player | item:10309 | item:901", "on the screen, Ice Barrier first")
	local n0 = #G.casts
	for _ = 1, 3 do
		click(BuffUpForeverNext)
		wait(2)
	end
	is(table.concat(G.casts, " | ", n0 + 1), "Ice Barrier>player | Arcane Intellect>player | Ice Armor>player", "the key: Ice Barrier, then the buffs")
	is(mine(), "Conjure Mana Citrine>player | item:10309 | item:901", "all on: the gem next")
	take("player", "Ice Barrier")
	changed("player")
	cools("Ice Barrier", 30)
	ns.Buttons.queue()
	wait(1)
	is(BuffUpForeverNext.need and BuffUpForeverNext.need.key, "gem", "it broke and is on cooldown: the key goes on")
	is(mine(), "Ice Barrier>player | Conjure Mana Citrine>player | item:10309 | item:901", "but the gem does not take its place: Ice Barrier stays the big one")
	expect(BuffUpForeverMine1.box._w == 52 and BuffUpForeverMine2.box._w == 22, "big, the gem small")
	for _ = 1, 2 do
		click(BuffUpForeverNext)
		wait(2)
	end
	is(mine(), "Ice Barrier>player | item:901", "the gem made, the scroll read: still")
	G.bags[3].n = 0
	take("player", "Agility")
	fire("BAG_UPDATE_DELAYED")
	changed("player")
	wait(30)
	local n = #G.casts
	is(mine(), "Ice Barrier>player | Conjure Mana Citrine>player | item:10309 | item:901", "the cooldown is over: Ice Barrier first again")
	for _ = 1, 4 do
		click(BuffUpForeverNext)
		wait(2)
	end
	is(table.concat(G.casts, " | ", n + 1), "Ice Barrier>player | Conjure Mana Citrine>player | item:10309 | item:901", "the key: Ice Barrier, the gem, the scroll, food")
	clean("items last")
end

print("-- no mana: faded")
do
	local ns, G = newGame({ class = "MAGE", level = 52, locale = "enUS", known = plus(MAGE, 11426, 10053), bags = { { 901, 5 } },
		party = { { name = "Ali", class = "PRIEST" } } })
	local one, two, three = BuffUpForeverMine1, BuffUpForeverMine2, BuffUpForeverMine3
	local ali = BuffUpForeverParty1_1
	give("player", 1459)
	give("player", 7302)
	changed("player")
	wait(1)
	is(mine(), "Ice Barrier>player | Conjure Mana Citrine>player | item:901", "with mana")
	expect(one._alpha == 1 and not one.icon._grey and two._alpha == 1 and ali._alpha == 1, "bright")
	G.broke = true
	wait(1.5)
	expect(one._alpha == 0.45 and one.icon._grey and two._alpha == 0.45 and two.icon._grey, "no mana: faded")
	expect(ali._alpha == 0.45 and ali.icon._grey, "your party's too")
	expect(three._alpha == 1 and not three.icon._grey, "food costs none: bright")
	expect(tip(two):find("Not enough mana", 1, true), "its tooltip says why")
	G.broke = false
	wait(1.5)
	expect(one._alpha == 1 and not one.icon._grey and ali._alpha == 1 and not tip(two):find("Not enough mana", 1, true), "mana again: bright")
	take("player", "Arcane Intellect")
	changed("player")
	wait(1)
	fight(true)
	is(mine(), "Arcane Intellect>player | Ice Barrier>player", "a fight")
	click(one)
	wait(2)
	G.broke = true
	wait(1.5)
	expect(one._alpha == 0.35 and two._alpha == 0.45 and two.icon._grey, "no mana in it: Ice Barrier faded; what you cast stays faded as cast")
	G.broke = false
	wait(1.5)
	expect(one._alpha == 0.35 and two._alpha == 1 and not two.icon._grey, "and bright again")
	fight(false)
	clean("no mana")
end

print("-- no mana for a spell: the key goes on")
do
	local ns, G = newGame({ class = "MAGE", level = 52, locale = "enUS", known = plus(MAGE, 11426, 10053), bags = { { 901, 5 }, { 1645, 5 } } })
	local key, host = BuffUpForeverNext, BuffUpForeverShown
	ns.db.keyItems = true
	give("player", 1459)
	give("player", 7302)
	give("player", 19705)
	changed("player")
	wait(1)
	is(mine(), "Ice Barrier>player | Conjure Mana Citrine>player", "Well Fed, with mana: no water")
	G.broke = true
	wait(1.5)
	is(mine(), "Ice Barrier>player | Conjure Mana Citrine>player | item:1645", "no mana for a missing buff: the water, Well Fed or not")
	expect(tip(BuffUpForeverMine3):find("Not enough mana for a missing buff", 1, true), "its tooltip says why")
	click(key)
	is(table.concat(G.casts, " | "), "item:1645", "the key: you drink")
	wait(2)
	G.broke = false
	wait(1)
	click(key)
	is(#G.casts, 1, "mana again, still drinking: you stay seated")
	take("player", "Drink")
	changed("player")
	wait(1)
	is(mine(), "Ice Barrier>player | Conjure Mana Citrine>player", "over, with mana: no water")
	click(key)
	is(G.casts[2], "Ice Barrier>player", "the key goes on with the buffs")

	-- a buff missing: "next first" keeps it big; food too when you are not Well Fed
	take("player", "Ice Barrier")
	take("player", "Arcane Intellect")
	take("player", "Well Fed")
	cools(nil, 0)
	ns.Buttons.setLayout("mine", "next")
	G.broke = true
	changed("player")
	wait(1.5)
	expect(BuffUpForeverMine1.need.key == "barrier" and BuffUpForeverMine1.box._w == 52 and BuffUpForeverMine1._alpha == 0.45, "Ice Barrier stays the big one, faded")
	expect(key.need and key.need.item == 901 and key.need.with == 1645, "the key: the food and the water with it")
	ns.db.keyItems = false
	wait(1.5)
	expect(key.need and key.need.key == "barrier", "the key uses no items: it waits at the spell")
	clean("no mana, the key")

	-- nothing to drink; a friend's buff
	ns, G = newGame({ class = "MAGE", level = 52, locale = "enUS", known = { 1459 }, bags = {}, party = { { name = "Ali", class = "PRIEST" } } })
	ns.db.keyItems = true
	give("player", 1459)
	changed("player")
	G.broke = true
	wait(1.5)
	is(mine(), "", "no water in the bags: none shown")
	expect(BuffUpForeverNext.need and BuffUpForeverNext.need.key == "intellect", "the key waits at the spell")
	G.bags[1] = { id = 1645, n = 5 }
	fire("BAG_UPDATE_DELAYED")
	wait(1.5)
	is(mine(), "item:1645", "too little mana for a friend's buff: the water")
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:1645", "the key has you drink")
	clean("no mana, a friend")
end

print("-- low mana: the best water")
do
	local function drinkers(o)
		o.class, o.level, o.locale, o.known = o.class or "MAGE", 52, "enUS", { 1459, 7302 }
		o.bags = { { 1645, 5 }, { 3772, 5 }, { 8079, 5 } }
		local ns, G = newGame(o)
		give("player", 1459)
		give("player", 7302)
		give("player", 19705)
		changed("player")
		wait(1)
		return ns, G
	end
	-- WoW Forever hides how much there is: a spell you cannot pay for tells
	local ns, G = drinkers({ before = function(g) g.pool, g.costs = { 4000, 4000 }, { [1459] = 60, [7302] = 700, [116] = 900 } end })
	ns.db.keyItems = true
	is(mine(), "", "all there, all your mana: nothing")
	local costs = G.costs
	G.costs = {}
	fire("SPELLS_CHANGED")
	wait(1)
	G.costs = costs -- (Clearcasting is over)
	G.pool[1] = 750
	wait(1)
	is(mine(), "", "enough for the dearest spell of a fifth: not low")
	G.pool[1] = 650
	wait(1)
	is(mine(), "item:3772", "too little for it: low, the best water for your level")
	expect(tip(BuffUpForeverMine1):find("Your mana is low", 1, true), "its tooltip says why")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("mana hidden [4000, 1/2] (low)", 1, true), "the report too")
	G.pool[1] = 900
	wait(5)
	is(mine(), "item:3772", "some came back by itself: the water stays a while")
	wait(16)
	is(mine(), "", "then it goes")
	G.pool[1] = 100
	fight(true)
	wait(2)
	is(mine(), "", "in a fight: no water")
	fight(false)
	wait(1)
	is(mine(), "item:3772", "the fight is over")
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:3772", "the key has you drink")
	wait(2)
	is(mine(), "", "while you drink: none")
	G.pool[1] = 3000
	take("player", "Drink")
	changed("player")
	wait(1)
	is(mine(), "", "you drank: none")
	G.resting, G.pool[1] = true, 100
	wait(1)
	is(mine(), "", "in a city none, as you chose for items")
	G.resting, ns.db.water = false, false
	wait(1)
	is(mine(), "", "nor with water turned off")
	clean("low mana")

	-- a twentieth of it: you drink first, then the buffs
	ns, G = drinkers({ before = function(g) g.pool, g.costs = { 4000, 4000 }, { [1459] = 60, [7302] = 700, [116] = 190 } end })
	local B = ns.Buttons
	ns.db.keyItems = true
	B.setLayout("mine", "next")
	take("player", "Arcane Intellect")
	changed("player")
	G.pool[1] = 400
	wait(1)
	is(mine(), "Arcane Intellect>player | item:3772", "a tenth: the buff first, the water after it")
	G.pool[1] = 180
	wait(1)
	is(mine(), "item:3772 | Arcane Intellect>player", "a twentieth: the water first, though there is mana for the buff")
	expect(BuffUpForeverMine1.box._w == 52 and tip(BuffUpForeverMine1):find("drink first, then the buffs", 1, true), "big, and it says why")
	G.pool[1] = 500
	wait(1)
	is(mine(), "item:3772 | Arcane Intellect>player", "a little came back by itself: still first")
	local n = #G.casts
	click(BuffUpForeverNext)
	is(G.casts[n + 1], "item:3772", "the key has you drink")
	wait(2)
	n = #G.casts
	click(BuffUpForeverNext)
	expect(G.casts[n + 1] == nil, "while you drink it casts nothing: you would stand up")
	take("player", "Drink")
	changed("player")
	wait(1)
	expect(mine():find("^item:3772"), "you stood up with a tenth: still the water")
	G.pool[1] = 3900
	give("player", 430)
	changed("player")
	wait(1)
	take("player", "Drink")
	changed("player")
	wait(1)
	is(mine(), "Arcane Intellect>player", "you drank: now the buff")
	n = #G.casts
	click(BuffUpForeverNext)
	expect(G.casts[n + 1]:find("^Arcane Intellect"), "the key casts it")
	G.pool[1] = 150
	take("player", "Arcane Intellect")
	changed("player")
	wait(1)
	expect(mine():find("^item:3772"), "gone again: the water first")
	G.pool[1] = 4000
	wait(1)
	expect(mine():find("^Arcane Intellect") and BuffUpForeverNext.need.key == "intellect", "Evocation, a potion: the buff first again at once")
	-- the key uses no items: the water is the big one all the same
	ns.db.keyItems = false
	take("player", "Arcane Intellect")
	changed("player")
	G.pool[1] = 100
	wait(1)
	expect(mine():find("^item:3772") and BuffUpForeverMine1.box._w == 52 and BuffUpForeverNext.need.key == "intellect", "the key without items: the water first on the screen")
	-- a fight does not start with it
	ns.db.keyItems = true
	wait(1)
	fight(true)
	expect(not mine():find("item:"), "in a fight: no water")
	fight(false)
	clean("no mana left")

	-- food missing too: the water, then the food, then the buff
	ns, G = drinkers({ before = function(g) g.pool, g.costs = { 100, 4000 }, { [1459] = 60, [116] = 190 } end })
	ns.db.keyItems = true
	G.bags[4] = { id = 901, n = 5 }
	take("player")
	give("player", 7302)
	fire("BAG_UPDATE_DELAYED")
	changed("player")
	wait(1)
	is(mine(), "item:3772 | item:901+3772 | Arcane Intellect>player", "hungry too: the water, the food, then the buff")
	clean("no mana left, hungry")

	-- its own warning, where no spell of yours tells
	ns, G = drinkers({ before = function(g) g.pool, g.costs = { 700, 4000 }, { [1459] = 60 } end })
	is(mine(), "", "no spell tells")
	local on = true
	_G.CombatText = { lowMana = 1, IsEventRegistered = function(_, e) return on and e == "UNIT_POWER_UPDATE" end }
	wait(1)
	is(mine(), "item:3772", "the game's Low Mana warning")
	on = false
	wait(22)
	is(mine(), "", "its combat text turned off: the last warning counts no more")
	_G.CombatText = nil
	clean("the game's warning")

	-- a class without mana; Classic Era tells how much there is
	ns, G = drinkers({ class = "ROGUE", before = function(g) g.broke = true end })
	is(mine(), "", "a rogue: none")
	ns, G = drinkers({ client = "classic", class = "PRIEST", before = function(g) g.mana = { 2000, 5000 } end })
	ns.db.autoFood = false
	for _, b in ipairs(ns.CLASS_BUFFS.PRIEST) do ns.db.track[b.key] = false end
	wait(1)
	is(mine(), "", "Classic Era: two fifths")
	G.mana = { 1000, 5000 }
	wait(1)
	expect(mine():find("^item:"), "a fifth: the water")
	G.mana = { 5000, 5000 }
	wait(1)
	is(mine(), "", "full: none")
	clean("low mana on Classic Era")
end

print("-- you drink with your health under half: the best plain food with it")
do
	local FOODS = { { 1645, 5 }, { 3772, 5 }, { 4602, 5 }, { 8932, 5 }, { 8076, 5 }, { 22895, 5 }, { 902, 5 } }
	local function without(G, ...) -- (these out of the bags)
		for _, id in ipairs({ ... }) do
			for i = #G.bags, 1, -1 do if G.bags[i].id == id then table.remove(G.bags, i) end end
		end
		fire("BAG_UPDATE_DELAYED")
		wait(1)
	end
	-- Classic Era tells your health: one press does both
	local ns, G = newGame({ client = "classic", class = "PRIEST", level = 52, locale = "enUS", known = {}, bags = FOODS,
		before = function(g) g.mana, g.units.player.hp = { 500, 5000 }, 0.4 end })
	for _, b in ipairs(ns.CLASS_BUFFS.PRIEST) do ns.db.track[b.key] = false end
	ns.db.keyItems = true
	give("player", 19705)
	changed("player")
	wait(1)
	is(mine(), "item:3772+8076 | item:8076+3772", "low mana, two fifths of your health: the best plain food for your level, the conjured one of two as good")
	expect(tip(BuffUpForeverMine1):find("You eat with it: Conjured Sweet Roll", 1, true), "the water's tooltip names it")
	expect(tip(BuffUpForeverMine2):find("under half", 1, true) and tip(BuffUpForeverMine2):find("no food with the water", 1, true), "the food's says why")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("Conjured Sweet Roll · health low", 1, true), "the report too")
	G.units.player.hp = 0.5
	wait(1)
	is(mine(), "item:3772", "half of it: only the water")
	G.units.player.hp = 0.45
	wait(1)
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:3772 | item:8076", "the key: both in one press")
	wait(2)
	is(mine(), "", "while you eat and drink: nothing")
	take("player", "Drink")
	take("player", "Food")
	changed("player")
	wait(1)
	without(G, 8076, 8932)
	is(mine(), "item:3772+4602 | item:4602+3772", "those are gone: the next one")
	without(G, 4602)
	is(mine(), "item:3772+902 | item:902+3772", "no plain food for your level: the buff food, whatever it is good for")
	without(G, 902)
	is(mine(), "item:3772", "no food at all: the water")
	G.bags[#G.bags + 1] = { id = 4602, n = 2 }
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	G.mana = { 5000, 5000 }
	wait(22)
	is(mine(), "item:4602", "your mana is full: the food alone")
	give("player", 430)
	changed("player")
	wait(1)
	is(mine(), "item:4602", "you drink all the same: the food")
	take("player", "Drink")
	G.mana = { 500, 5000 }
	changed("player")
	wait(1)
	click(BuffUpForeverMine2, "RightButton", "shift")
	wait(1)
	is(mine(), "item:3772", "Shift + right click on the food: the water alone")
	expect(ns.db.meal == false and ns.db.water and ns.db.autoFood, "and only that is turned off")
	ns.db.meal = true
	wait(1)
	fight(true)
	is(mine(), "", "a fight starts: neither")
	fight(false)
	clean("food with the water")

	-- not Well Fed: the food for its buff is the one you eat
	ns, G = newGame({ client = "classic", class = "PRIEST", level = 52, locale = "enUS", known = {}, bags = { { 1645, 5 }, { 8932, 5 }, { 13931, 5 } },
		before = function(g) g.mana, g.units.player.hp = { 500, 5000 }, 0.3 end })
	for _, b in ipairs(ns.CLASS_BUFFS.PRIEST) do ns.db.track[b.key] = false end
	wait(1)
	is(mine(), "item:13931+1645 | item:1645", "not Well Fed: the buff food gives your health back too, no second food")
	expect(not table.concat(ns.Core.itemsToAdd(18), " "):find("8932"), "a plain food is still none to track")
	clean("food with the water, not Well Fed")

	-- WoW Forever hides your health
	ns, G = newGame({ class = "MAGE", level = 52, locale = "enUS", known = { 1459, 7302 }, bags = FOODS,
		before = function(g) g.pool, g.costs, g.units.player.hp = { 4000, 4000 }, { [1459] = 60, [7302] = 700 }, 1 end })
	ns.db.keyItems = true
	give("player", 1459)
	give("player", 7302)
	give("player", 19705)
	changed("player")
	G.pool[1] = 650
	wait(1)
	is(mine(), "item:3772", "it has not moved: full, only the water")
	local function moves(hp)
		G.units.player.hp = hp
		fire("UNIT_HEALTH", "player")
		wait(1)
	end
	fire("UNIT_HEALTH", "target")
	wait(1)
	is(mine(), "item:3772", "someone else's does not count")
	moves(0.7)
	is(mine(), "item:3772 | item:8076+3772", "it moves: the food's button is there")
	is(BuffUpForeverMine2._alpha, 0, "unseen above half")
	is(BuffUpForeverMine1._alpha, 1, "the water is seen")
	moves(0.45)
	is(BuffUpForeverMine2._alpha, 1, "under half the game shows it")
	local n = #G.casts
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | ", n + 1), "item:3772", "the key has you drink")
	wait(2)
	is(mine(), "item:8076", "while you drink: the food")
	click(BuffUpForeverNext)
	is(G.casts[#G.casts], "item:8076", "its next press has you eat")
	n = #G.casts
	click(BuffUpForeverNext)
	is(#G.casts, n, "both: nothing more")
	wait(2)
	is(mine(), "", "and nothing shows")
	take("player", "Drink")
	take("player", "Food")
	changed("player")
	-- the game's red flash: it is low for sure
	_G.LowHealthFrame = { IsShown = function() return true end }
	wait(2)
	is(mine(), "item:3772+8076 | item:8076+3772", "the game's own low health warning: one press for both")
	is(BuffUpForeverMine2._alpha, 1, "and the food is seen")
	n = #G.casts
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | ", n + 1), "item:3772 | item:8076", "the key does both")
	take("player", "Drink")
	take("player", "Food")
	changed("player")
	_G.LowHealthFrame = { IsShown = function() return false end }
	-- only a buff food: the key does not spend it on a guess
	without(G, 8076, 8932, 4602)
	moves(0.45)
	wait(1)
	is(mine(), "item:3772 | item:902+3772", "no plain food: the buff food's button")
	click(BuffUpForeverNext)
	wait(2)
	n = #G.casts
	click(BuffUpForeverNext)
	is(#G.casts, n, "the key does not eat it: your health is not known")
	click(BuffUpForeverMine1)
	is(G.casts[n + 1], "item:902", "its button does")
	take("player", "Drink")
	take("player")
	give("player", 1459)
	give("player", 7302)
	give("player", 19705)
	changed("player")
	wait(12)
	is(mine(), "item:3772", "still for a while: it is full, the water alone")
	_G.LowHealthFrame = nil
	clean("food with the water on WoW Forever")
end

print("-- after a fight: mana gone, health low")
do
	local BAGS = { { 3772, 5 }, { 8076, 5 }, { 901, 5 } }
	local PORTALS = { [10059] = 850, [11416] = 850, [11419] = 850 }
	local function beaten(before, o)
		o = o or {}
		o.class, o.level, o.locale, o.known, o.bags, o.before = o.class or "MAGE", 56, o.locale or "enUS", o.known or { 1459, 7302 }, o.bags or BAGS, before
		local ns, G = newGame(o)
		ns.db.keyItems = true
		give("player", 1459)
		give("player", 7302)
		give("player", 19705)
		changed("player")
		wait(1)
		return ns, G
	end
	local function moves(G, hp)
		G.units.player.hp = hp
		fire("UNIT_HEALTH", "player")
		wait(1)
	end
	-- the three dearest spells of a fifth are portals, and there is no rune in the bags
	local ns, G = beaten(function(g)
		g.pool, g.costs, g.lacks = { 4500, 4500 }, { [1459] = 60, [7302] = 700, [116] = 260 }, {}
		for id, cost in pairs(PORTALS) do g.costs[id], g.lacks[id] = cost, true end
	end)
	is(mine(), "", "all there: nothing")
	fight(true)
	G.pool[1] = 400
	fight(false)
	wait(1)
	is(mine(), "item:3772", "portals with no rune say nothing of your mana: the other spells tell it is low")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("mana hidden [4500, 1/6] (low)", 1, true), "the report: how many of them were refused")
	clean("portals with no rune")

	-- health alone, the game's own warning on: the food, and the water with it
	ns, G = beaten(function(g) g.pool, g.costs = { 4500, 4500 }, { [1459] = 60, [7302] = 700 } end)
	fight(true)
	moves(G, 0.3)
	is(mine(), "", "in the fight: none")
	fight(false)
	wait(1)
	is(mine(), "item:8076+3772 | item:3772", "out of it, health low: the food first, the water with it")
	expect(tip(BuffUpForeverMine1):find("under half: eat", 1, true), "its tooltip says why")
	click(BuffUpForeverNext)
	is(table.concat(G.casts, " | "), "item:8076 | item:3772", "the key: both")
	wait(2)
	is(mine(), "", "while you eat: none")
	clean("health low after a fight")

	-- between a third and half: its button, the game shows it; the key leaves it, it may be full
	ns, G = beaten(function(g) g.pool, g.costs = { 4500, 4500 }, { [1459] = 60, [7302] = 700 } end)
	fight(true)
	moves(G, 0.45)
	fight(false)
	wait(1)
	is(mine(), "item:8076", "two fifths: the food")
	is(BuffUpForeverMine1._alpha, 1, "seen")
	expect(BuffUpForeverMine1._clicksPass == true, "what is under it gets a click too")
	local n = #G.casts
	click(BuffUpForeverNext)
	is(#G.casts, n, "the key does not eat it: your health is not known")
	expect(G.said[#G.said]:find("Low health or mana? Click its button", 1, true), "and says what to do")
	click(BuffUpForeverMine1)
	is(G.casts[n + 1], "item:8076", "its button does")
	wait(2)
	is(mine(), "item:3772", "while you eat: the water")
	take("player", "Food")
	changed("player")
	moves(G, 0.8)
	is(mine(), "item:8076", "you stood up: its button again")
	is(BuffUpForeverMine1._alpha, 0, "over half: unseen")
	wait(12)
	is(mine(), "", "full, it moves no more: gone")
	ns.db.meal = false
	moves(G, 0.3)
	wait(1)
	is(mine(), "", "turned off: none")
	ns.db.meal, G.resting = true, true
	moves(G, 0.3)
	is(mine(), "", "in a city: none, as you chose for items")
	G.resting = false
	take("player", "Well Fed")
	changed("player")
	wait(1)
	is(mine(), "item:901+3772 | item:3772", "not Well Fed: the buff food, no second one")
	clean("the food by itself on WoW Forever")

	-- the game hides how much you can have: it shows the water itself
	local function flows(G, have)
		G.pool[1] = have
		fire("UNIT_POWER_UPDATE", "player", "MANA")
		wait(1)
	end
	for _, way in ipairs({ "hideMost", "mum" }) do -- (mum: it never says that a spell is refused for its mana)
		ns, G = beaten(function(g) g.pool, g.costs, g[way] = { 4500, 4500 }, { [1459] = 60, [7302] = 700 }, true end)
		is(mine(), "", way .. ": your mana has not moved: none")
		fire("UNIT_POWER_UPDATE", "player", "ENERGY")
		wait(1)
		is(mine(), "", "another power does not count")
		flows(G, 2000)
		is(mine(), "item:3772", "it moves: the water's button is there")
		is(BuffUpForeverMine1._alpha, 0, "unseen over a fifth")
		flows(G, 300)
		is(BuffUpForeverMine1._alpha, 1, "under a fifth the game shows it")
		n = #G.casts
		click(BuffUpForeverNext)
		is(#G.casts, n, "the key does not drink on a guess")
		click(BuffUpForeverMine1)
		is(G.casts[n + 1], "item:3772", "its button does")
		wait(2)
		is(mine(), "", "while you drink: none")
		clean("the water the game shows, " .. way)
	end
	-- once a spell was refused for its mana we know that the game tells
	ns, G = beaten(function(g) g.pool, g.costs = { 4500, 4500 }, { [1459] = 60, [7302] = 700, [10157] = 3400 } end)
	flows(G, 4000)
	is(mine(), "item:3772", "nothing refused so far: unseen")
	is(BuffUpForeverMine1._alpha, 0, "(the game knows it is not low)")
	flows(G, 3000)
	is(mine(), "", "the dearest spell is: no guess any more")
	flows(G, 600)
	is(mine(), "item:3772", "and a low one is known")
	is(BuffUpForeverMine1._alpha, 1, "seen")
	clean("the game tells")

	-- Classic Era tells both
	ns, G = beaten(function(g) g.mana, g.units.player.hp = { 5000, 5000 }, 0.4 end, { client = "classic", class = "PRIEST", known = {} })
	for _, b in ipairs(ns.CLASS_BUFFS.PRIEST) do ns.db.track[b.key] = false end
	wait(1)
	is(mine(), "item:8076", "Classic Era, mana full, health under half: the food alone")
	G.mana = { 3000, 5000 }
	wait(1)
	is(mine(), "item:8076+3772 | item:3772", "some mana gone: the water with it")
	ns, G = beaten(function(g) g.units.player.hp = 0.4 end, { client = "classic", class = "WARRIOR", known = {} })
	for _, b in ipairs(ns.CLASS_BUFFS.WARRIOR) do ns.db.track[b.key] = false end
	wait(1)
	is(mine(), "item:8076", "a warrior: the food")
	click(BuffUpForeverNext)
	is(G.casts[#G.casts], "item:8076", "the key eats it")
	clean("the food by itself on Classic Era")
end

print("-- what you cast is on the screen at once")
do
	local ns, G = newGame({ class = "MAGE", locale = "enUS", known = plus(MAGE, 11426, 13031) })
	local function runTimers()
		for i = #G.timers, 1, -1 do
			if G.timers[i].at <= G.clock then table.remove(G.timers, i).fn() end
		end
	end
	give("player", 1459)
	give("player", 7302)
	changed("player")
	wait(1)
	is(mine(), "Ice Barrier>player", "only the shield is missing")
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-x", 13031)
	G.clock = G.clock + 0.04
	runTimers()
	is(mine(), "", "cast: its button is gone with the next frames")
	give("player", 13031)
	fire("UNIT_AURA", "player", {})
	G.clock = G.clock + 0.04
	runTimers()
	expect(BuffUpForeverShown._alpha == 1 and big():find("^Ice Barrier"), "and the shield is there, big")
	local n = #G.timers
	fire("UNIT_AURA", "player", {})
	fire("UNIT_AURA", "player", {})
	fire("UNIT_CONNECTION", "party1")
	expect(#G.timers == n + 1, "many changes: one look")
	clean("at once")
end

print("-- in a fight the key goes on behind Ice Barrier")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031), bags = { { 20749, 1 } } })
	G.bindings["SHIFT-F"] = ns.NEXT_COMMAND
	fire("UPDATE_BINDINGS")
	ns.Core.addItem(20749)
	ns.db.keyItems = true
	wait(1)
	local one, two, three, key = BuffUpForeverMine1, BuffUpForeverMine2, BuffUpForeverMine3, BuffUpForeverNext
	local function casts(from) return table.concat(G.casts, " | ", from + 1) end
	fight(true)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player", "a fight starts")
	expect(three.key._text == "S-F" and one.key._text == "", "the key's name on Ice Barrier")
	local n = #G.casts
	click(key)
	cools("Ice Barrier", 30)
	wait(0.5)
	expect(one.key._text == "S-F" and three.key._text == "", "cast: its name moves to what comes next")
	for _ = 1, 4 do
		click(key)
		wait(2)
	end
	is(casts(n), "Ice Barrier>player | Arcane Intellect>player | Ice Armor>player", "Ice Barrier, then each of the others once")
	expect(one._alpha == 0.35 and two._alpha == 0.35, "those fade")
	expect(three.key._text == "S-F" and one.key._text == "" and two.key._text == "", "nothing else: its name is on Ice Barrier again")
	wait(30)
	click(key)
	click(key)
	is(G.casts[#G.casts], "Ice Barrier>player", "its cooldown is over: Ice Barrier again")
	fight(false)
	wait(1)
	click(key)
	is(G.casts[#G.casts], "item:20749>16", "after the fight: the oil")
	clean("the key in a fight")

	-- cast from its own button (or your action bar): the key goes on all the same
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426) })
	ns.Buttons.setLayout("mine", "next")
	wait(1)
	fight(true)
	click(BuffUpForeverMine1)
	cools("Ice Barrier", 30)
	wait(0.5)
	for _ = 1, 4 do
		click(BuffUpForeverNext)
		wait(2)
	end
	is(table.concat(G.casts, " | "), "Ice Barrier>player | Arcane Intellect>player | Ice Armor>player", "Ice Barrier clicked: the key casts the next with every second press")
	fight(false)
	clean("Ice Barrier clicked")

	-- refused in the fight: it is that one, not Ice Barrier, that is not offered for a while
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426) })
	fight(true)
	click(BuffUpForeverNext)
	cools("Ice Barrier", 30)
	wait(0.5)
	give("player", 1229513)
	click(BuffUpForeverNext)
	fight(false)
	take("player", "Ice Barrier")
	for i = #G.units.player.auras, 1, -1 do if G.units.player.auras[i].id == 1229513 then table.remove(G.units.player.auras, i) end end
	changed("player")
	wait(1)
	is(mine(), "Ice Armor>player | Ice Barrier>player", "a stronger Arcane Intellect was there: that one waits")
	clean("refused in a fight")
end

print("-- what Ice Barrier gives you, big, for as long as it lasts")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031), locale = "enUS" })
	local host, B = BuffUpForeverShown, ns.Buttons
	give("player", 1459)
	give("player", 7302)
	changed("player")
	is(big(), "", "nothing of it on you: nothing big")
	fight(true)
	is(mine(), "Ice Barrier>player", "a fight: its button")
	click(BuffUpForeverNext)
	cools("Ice Barrier", 30)
	wait(0.5)
	is(big(), "Ice Barrier 60 | Frigid Power 60", "cast: the shield and Frigid Power at once, with the time left, not the spell's cooldown")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("(on cooldown)", 1, true), "the report tells of that")
	wait(28)
	is(big(), "Ice Barrier 32 | Frigid Power 32", "all through its cooldown")
	wait(2)
	is(big(), "Ice Barrier 30 | Frigid Power 30", "and after it")
	expect(host._pt[2] == BuffUpForeverBar and host._pt[4] - 2 == 2 + 36 / 2 and host._pt[5] == -(2 - 8), "their middle on its button's, bigger")
	expect(BuffUpForeverMine1.box._pt[4] == 28, "the button's own picture is under the shield, not between the two")
	expect(host._level > BuffUpForeverMine1:GetFrameLevel() and host._mouse == false and B.shown.arts[1]._mouse == false, "over it, without the mouse: a click goes to the button")
	cools(nil, 1.5)
	wait(0.5)
	expect(big():find("^Ice Barrier"), "the global cooldown does not hide them")
	cools(nil, 8)
	wait(0.5)
	expect(big():find("^Ice Barrier"), "nor does a lockout: you were interrupted")
	wait(2.5)
	take("player", "Ice Barrier")
	fire("UNIT_AURA", "player", {})
	wait(0.5)
	expect(big():find("^Frigid Power 2%d$"), "the shield broke: Frigid Power is still on you")
	expect(BuffUpForeverMine1.box._pt[4] == 28, "its button is seen beside that, all of it")
	expect(BuffUpForeverMine1:IsShown() and BuffUpForeverMine1._alpha == 1, "its button, bright")
	click(BuffUpForeverMine1)
	cools("Ice Barrier", 30)
	wait(0.5)
	expect(big():find("^Ice Barrier 60"), "cast again: at once")
	take("player", "Ice Barrier")
	take("player", "Frigid Power")
	fire("UNIT_AURA", "player", {})
	wait(0.5)
	is(big(), "", "broken early: gone")
	expect(BuffUpForeverMine1:IsShown() and BuffUpForeverMine1._alpha == 1, "its button is seen")
	local cd = BuffUpForeverMine1.cd
	expect((cd._durObj and cd._durObj.of) or (cd._cd and cd._cd[2] == 30), "with the cooldown")
	cools("Ice Barrier", 0)
	click(BuffUpForeverMine1)
	cools("Ice Barrier", 30)
	wait(0.5)
	B.setSkin("cooldown")
	wait(31)
	expect(big():find("^Ice Barrier 2%d | Frigid Power 2%d$"), "again")
	fight(false)
	wait(1)
	expect(mine() == "" and big():find("^Ice Barrier"), "after the fight its button goes, these stay while they last")
	is(B.shown.arts[1].skin, "cooldown", "the skin chosen in the fight")
	wait(30)
	is(big(), "", "ended")
	is(mine(), "Ice Barrier>player", "missing again")
	click(BuffUpForeverMine1)
	cools("Ice Barrier", 30)
	wait(1)
	is(mine(), "", "cast out of a fight: its button goes")
	is(big(), "Ice Barrier 59 | Frigid Power 59", "and they show at once")
	fight(true)
	expect(mine() == "Ice Barrier>player" and big():find("^Ice Barrier 59"), "a fight starts, its button is back: they stay over it")
	fight(false)
	wait(1)
	expect(big():find("^Ice Barrier"), "and after it")
	G.resting, ns.db.hideResting = true, true
	wait(1.5)
	expect(big():find("^Ice Barrier"), "in a city too, where your buttons are off")
	G.resting, ns.db.hideResting = false, false
	G.mounted, ns.db.hideMounted = true, true
	wait(1.5)
	is(big(), "", "not while you ride and they are off")
	G.mounted = false
	wait(1.5)

	-- its place in the layouts
	take("player")
	give("player", 11426)
	give("player", 1326891)
	changed("player")
	wait(1)
	is(mine(), "Arcane Intellect>player | Ice Armor>player", "two missing")
	expect(host._pt[4] == 2 + 2 * 41, "a row: after the last button")
	B.setLayout("mine", "column")
	wait(1)
	expect(host._pt[4] == 2 and host._pt[5] == -(2 + 2 * 41), "a column: under the last one")
	B.setLayout("mine", "next")
	wait(1)
	local BIGX = (190 - 52) / 2 -- (the big one's left edge, in the middle of the box)
	expect(host._pt[4] == BIGX + 28 and host._pt[5] == -2 + 52 + 20 and B.shown.spots[2]._pt[1] == "RIGHT", "next first: over the big one and its name, their middle on its")
	expect(BuffUpForeverMine1._pt[4] == BIGX and BuffUpForeverMine2._pt[4] + 22 / 2 == 95 and BuffUpForeverMine2._pt[5] == -(2 + 52 + 5), "the small one under it, middle on middle")
	expect(BuffUpForeverMine1.name._pt[1] == "BOTTOM" and BuffUpForeverMine1.name._just == "CENTER", "its name over it")
	ns.db.align = "left"
	B.layout()
	expect(host._pt[4] == 2 - 59 and BuffUpForeverMine1._pt[4] == 2 and BuffUpForeverMine2._pt[4] == 2 + 59 and BuffUpForeverMine2._pt[5] == -(2 + 30), "from the left: the small ones to its right, the two to its left")
	ns.db.align = "right"
	B.layout()
	expect(BuffUpForeverMine1._pt[4] + 52 == 188 and BuffUpForeverMine2._pt[4] + 22 == 188 - 59 and host._pt[4] == 188 + 7, "from the right: the other way round")
	expect(BuffUpForeverMine1.name._pt[1] == "TOPRIGHT" and B.shown.spots[2]._pt[1] == "LEFT", "its name to its left")
	ns.db.align = "center"
	B.layout()
	-- nothing else is missing: the middle of the two is the middle of the button that was there
	local function middle() -- (from the bar's left edge)
		return host._pt[4] - 4 / 2
	end
	give("player", 1459)
	give("player", 7302)
	changed("player")
	wait(1)
	expect(mine() == "" and middle() == 95 and host._pt[5] == -2, "next first: in the middle of the big one's place")
	ns.db.align = "left"
	B.layout()
	expect(host._pt[4] == 2 and B.shown.spots[2]._pt[1] == "LEFT", "from the left: they start at the box's left end")
	ns.db.align = "right"
	B.layout()
	expect(host._pt[4] + 52 == 188 and B.shown.spots[2]._pt[1] == "RIGHT", "from the right: they end at its right end")
	ns.db.align = "center"
	G.bags[1] = { id = 901, n = 5 } -- food, with the shield on you
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	expect(mine() == "item:901" and middle() == 95, "food missing: the two keep the middle")
	expect(BuffUpForeverMine1.box._w == 22 and BuffUpForeverMine1._pt[4] + 11 == 95 and BuffUpForeverMine1._pt[5] == -59, "the food is small, under them")
	ns.db.align = "left"
	B.layout()
	expect(BuffUpForeverMine1._pt[4] >= host._pt[4] + 52 + 4 + 52, "from the left: beside them")
	ns.db.align = "right"
	B.layout()
	expect(BuffUpForeverMine1._pt[4] + 22 <= host._pt[4] - 4 - 52, "from the right: beside them, to the left")
	ns.db.align = "center"
	B.layout()
	local shield = onUnit("player", "Ice Barrier").exp
	take("player", "Ice Barrier")
	changed("player")
	wait(1)
	expect(mine() == "Ice Barrier>player | item:901" and BuffUpForeverMine1.box._w == 52 and BuffUpForeverMine1._pt[4] == BIGX, "the shield gone: its button there, big")
	give("player", 11426)
	onUnit("player", "Ice Barrier").exp = shield
	G.bags[1].n = 0
	fire("BAG_UPDATE_DELAYED")
	changed("player")
	wait(1)
	expect(mine() == "" and middle() == 95, "on you again")
	B.setLayout("mine", "row")
	wait(1)
	expect(middle() == 2 + 36 / 2, "a row: in the middle of the first one's")
	B.setLayout("mine", "next")
	take("player", "Arcane Intellect")
	take("player", "Ice Armor")
	changed("player")
	wait(1)
	fight(true)
	expect(middle() == 95 and BuffUpForeverMine1.need.key == "barrier", "in a fight its button is the big one: their middle on its")
	expect(BuffUpForeverMine2._pt[5] == -59 and BuffUpForeverMine2._pt[4] + BuffUpForeverMine3._pt[4] + 22 == 190, "the small ones are under them, in the middle too")
	expect(host._alpha == 1 and BuffUpForeverMine1.name._alpha == 0, "still on cooldown: the two all the same, and its name does not stick out")
	wait(17)
	expect(host._alpha == 1 and BuffUpForeverMine1.name._alpha == 0, "over: no change")
	click(BuffUpForeverNext)
	cools("Ice Barrier", 30)
	wait(1)
	expect(host._alpha == 1 and middle() == 95, "cast again: the two in the middle")
	fight(false)
	B.setLayout("mine", "list")
	wait(1)
	fight(true)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player", "a list")
	expect(host._pt[5] == -(2 + 3 * 32) and B.shown.spots[2]._pt[1] == "LEFT", "under its row")
	fight(false)
	B.setLayout("mine", "row")
	ns.db.track.barrier = false
	wait(2)
	is(big(), "", "Ice Barrier not tracked: none of it")
	clean("shown big")

	-- its button comes last as a fight starts
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), bags = { { 13452, 2 } } })
	ns.Core.addItem(13452)
	wait(1)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player | item:13452", "before")
	fight(true)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player", "in it: nothing is right of it for them to cover, no elixir comes before it")
	fight(false)
	wait(1)
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player | item:13452", "after it: the elixir again")
	clean("last")

	-- a battleground: WoW Forever hides the buffs also between the fights
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426) })
	G.battleground = true
	give("player", 11426)
	give("player", 1326891)
	ns.Buttons.setSkin("cooldown")
	wait(1)
	expect(big():find("^Ice Barrier 59 | Frigid Power 59$"), "drawn by the game")
	clean("battleground")
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), before = function(g)
		g.battleground, g.combat = true, false
		g.cdOf, g.cdStart, g.cdDur = "Ice Barrier", g.clock - 20, 30
	end })
	give("player", 11426)
	fight(true)
	expect(big():find("^Ice Barrier"), "a /reload there while it cools down: the shield all the same")
	wait(11)
	expect(big():find("^Ice Barrier"), "and after it")
	clean("reload in a battleground")

	-- a client without the game's aura container, and Classic Era: read
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), noContainer = true })
	click(BuffUpForeverMine3)
	wait(4)
	is(big(), "i11426 56 | i1326891 56", "without the container: read")
	clean("no container")
	ns, G = newGame({ client = "classic", class = "MAGE", known = plus(MAGE, 11426) })
	fight(true)
	click(BuffUpForeverMine3)
	cools("Ice Barrier", 30)
	changed("player")
	wait(0.5)
	is(big(), "i11426 59", "Classic Era: the shield, not the countdown")
	wait(30)
	is(big(), "i11426 29", "all through it")
	cools(nil, 8)
	wait(1)
	is(big(), "i11426 28", "interrupted: still there")
	take("player", "Ice Barrier")
	changed("player")
	is(big(), "", "broken")
	fight(false)
	clean("Classic Era's shield")
	ns, G = newGame({ class = "PRIEST", known = { 1243 } })
	expect(BuffUpForeverShown == nil, "other classes: none of this")
end

print("-- a Fire or Frost Ward beside Ice Barrier's big icons, and the button under them")
do
	local FIRE, FROST = 543, 6143
	-- left edge and right edge of what stands there, from the middle of the button's place: the two, the ward, the button's picture
	local function places(ns)
		G.geometry = true
		local s, b = ns.Buttons.shown, nil
		for i = 1, 12 do
			local m = _G["BuffUpForeverMine" .. i]
			if m and m:IsShown() and m.need and m.need.key == "barrier" then b = m end
		end
		local one, two, ward = ns.Snap.box(s.spots[1]), ns.Snap.box(s.spots[2]), ns.Snap.box(s.spots[3])
		return one, two, ward, b and ns.Snap.box(b.box), b and ns.Snap.box(b)
	end
	local function near(a, b) return math.abs(a - b) < 0.01 end
	for _, way in ipairs({ "next", "row" }) do
		local N = way .. ": "
		local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE, FROST), locale = "enUS" })
		local B = ns.Buttons
		B.setLayout("mine", way)
		give("player", 1459)
		give("player", 7302)
		changed("player")
		wait(1)
		fight(true)
		is(mine(), "Ice Barrier>player", N .. "a fight, nothing on you")
		local one, two, ward, pic, button = places(ns)
		expect(near(pic.l, button.l) and BuffUpForeverMine1.name._alpha == 1, N .. "the button as ever, with its name")
		give("player", FIRE)
		fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-f", FIRE)
		changed("player")
		is(big(), "Fire Ward 30", N .. "a Fire Ward in a fight: its icon, with its time")
		one, two, ward, pic, button = places(ns)
		expect(near(ward.l, button.r + 4) and near(ward.r - ward.l, 52), N .. "right beside the button, as big as the others")
		click(BuffUpForeverMine1)
		cools("Ice Barrier", 30)
		wait(0.5)
		is(big(), "Ice Barrier 60 | Frigid Power 60 | Fire Ward 29", N .. "Ice Barrier on top: the three")
		one, two, ward, pic, button = places(ns)
		expect(near((two.l + one.r) / 2, (button.l + button.r) / 2) and near(one.l, two.r + 4), N .. "the two have their middle on the button's, as before")
		expect(near(ward.l, one.r + 4) and near(ward.b, one.b), N .. "the ward to the right of them, in line")
		expect(pic.l >= one.l - 0.01 and pic.r <= one.r + 0.01 and BuffUpForeverMine1.name._alpha == 0, N .. "the button's picture is all under the shield")
		take("player", "Ice Barrier")
		changed("player")
		expect(big():find("^Frigid Power 5%d | Fire Ward 2%d$"), N .. "the shield breaks")
		one, two, ward, pic, button = places(ns)
		expect(pic.l >= two.r and pic.r <= ward.l, N .. "the button with its cooldown is seen whole, between the others")
		take("player", "Fire Ward")
		changed("player")
		wait(60)
		one, two, ward, pic, button = places(ns)
		expect(big() == "" and near(pic.l, button.l) and BuffUpForeverMine1.name._alpha == 1, N .. "Frigid Power's time is over: the button is in its place again")
		give("player", FROST)
		changed("player")
		is(big(), "Frost Ward 30", N .. "a Frost Ward has the same place")
		fight(false)
		wait(1)
		expect(big():find("^Frost Ward 2%d$"), N .. "and stays after the fight")
		clean(N .. "wards")
	end

	-- out of a fight, with no button there: a ward alone has the middle
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE), locale = "enUS" })
	ns.Buttons.setLayout("mine", "next")
	give("player", 1459)
	give("player", 7302)
	give("player", 11426)
	give("player", 1326891)
	give("player", FIRE)
	changed("player")
	wait(1)
	local one, two, ward = places(ns)
	expect(mine() == "" and near(ward.l, one.r + 4), "out of a fight: beside the two")
	G.resting, ns.db.hideResting = true, true
	take("player", "Ice Barrier")
	take("player", "Frigid Power")
	changed("player")
	wait(1.5)
	one, two, ward = places(ns)
	expect(big():find("^Fire Ward 2%d$"), "in a city, your buttons off: the ward alone")
	expect(near(ward.l + 26, one.l - 2), "in the middle, where the two had theirs")
	G.resting, ns.db.hideResting = false, false
	wait(1.5)
	local _, _, beside, pic = places(ns)
	expect(mine() == "Ice Barrier>player" and near(pic.r + 7, beside.l), "the button is back: beside it")
	clean("a ward alone")
	give("player", 11426)
	give("player", 1326891)
	changed("player")
	wait(1)
	EditModeManagerFrame:Show()
	wait(1)
	local g = ns.Buttons.mine.ghosts
	local mid = ns.Snap.box(g[1])
	expect(g[3]:IsShown() and near(ns.Snap.box(g[3]).l, mid.r + 4) and near(ns.Snap.box(g[2]).r, mid.l - 4), "Edit Mode: the three, side by side")
	EditModeManagerFrame:Hide()
	wait(1)
	clean("Edit Mode, wards")

	-- from the left and from the right: the small ones make room for it
	for _, side in ipairs({ "left", "right" }) do
		ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE), locale = "enUS" })
		ns.Buttons.setLayout("mine", "next")
		ns.db.align = side
		ns.Buttons.layout()
		wait(1)
		fight(true)
		click(BuffUpForeverMine1)
		give("player", FIRE)
		changed("player")
		expect(big():find("Ice Barrier") and big():find("Fire Ward"), side .. ": the three")
		one, two, ward = places(ns)
		local small = ns.Snap.box(BuffUpForeverMine2)
		expect(BuffUpForeverMine2:IsShown() and (side == "left" and near(ward.l, two.r + 4) and small.l >= ward.r or side == "right" and near(ward.r, two.l - 4) and small.r <= ward.l),
			side .. ": the ward after the two, the small ones after it")
		fight(false)
		clean(side .. ", wards")
	end

	-- a client that does not let the ward's place move in a fight: where it is free with the two, too
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE), locale = "enUS" })
	ns.Buttons.setLayout("mine", "next")
	give("player", 1459)
	give("player", 7302)
	changed("player")
	ns.Buttons.shown.spots[3].IsProtected = function() return true end
	wait(1)
	fight(true)
	one, two, ward = places(ns)
	expect(near(ward.l, one.r + 4), "a place that a fight holds: beside the two from the start")
	fight(false)
	clean("a held place")

	-- /reload in a battleground: the two may be on
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE), locale = "enUS", before = function(g) g.battleground = true end })
	give("player", 11426)
	give("player", FIRE)
	fight(true)
	one, two, ward = places(ns)
	expect(near(ward.l, one.r + 4), "a /reload where the buffs are hidden: the ward keeps clear of the two")
	clean("reload, wards")

	-- Classic Era: read, with no Frigid Power between them
	ns, G = newGame({ client = "classic", class = "MAGE", known = plus(MAGE, 11426, FROST) })
	ns.Buttons.setLayout("mine", "next")
	give("player", 1459)
	give("player", 7302)
	changed("player")
	wait(1)
	fight(true)
	click(BuffUpForeverMine1)
	give("player", FROST)
	wait(2)
	changed("player")
	expect(big():find("^i11426 5%d | i6143 2%d$"), "Classic Era: the shield and the Frost Ward, each with its own icon")
	one, two, ward = places(ns)
	expect(ward.l >= one.r and ward.l <= one.r + 8, "side by side")
	fight(false)
	clean("Classic Era's wards")
end

print("-- your shields from your own keys, Mana Shield among them")
do
	local FIRE, MANA = 543, 1463
	local BAR = { 13031, 1326891 } -- what Ice Barrier puts on you
	-- cast from the action bar: the addon's buttons have no part in it
	local function cast(id, ...)
		for _, aura in ipairs({ id, ... }) do give("player", aura) end
		fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-" .. id, id)
		fire("UNIT_AURA", "player", {})
	end
	local function near(a, b) return math.abs(a - b) < 0.01 end
	local function at(ns, i)
		G.geometry = true
		return ns.Snap.box(ns.Buttons.shown.spots[i])
	end
	for _, way in ipairs({ "next", "row" }) do
		local N = way .. ": "
		local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE, MANA), locale = "enUS" })
		ns.Buttons.setLayout("mine", way)
		give("player", 1459)
		give("player", 7302)
		changed("player")
		wait(1)
		fight(true)
		local clicks = #G.casts
		cast(MANA)
		is(big(), "Mana Shield 60", N .. "Mana Shield in a fight, at once")
		G.geometry = true
		local button = ns.Snap.box(BuffUpForeverMine1)
		expect(near(at(ns, 4).l, button.r + 4), N .. "beside the button: no hole where a ward would be")
		cast(FIRE)
		is(big(), "Fire Ward 30 | Mana Shield 60", N .. "a ward too")
		expect(near(at(ns, 3).l, button.r + 4) and near(at(ns, 4).l, at(ns, 3).r + 4), N .. "the ward, then Mana Shield")
		cast(BAR[1], BAR[2])
		cools("Ice Barrier", 30)
		is(big(), "Ice Barrier 60 | Frigid Power 60 | Fire Ward 30 | Mana Shield 60", N .. "Ice Barrier from the action bar: all four")
		expect(near((at(ns, 2).l + at(ns, 1).r) / 2, (button.l + button.r) / 2), N .. "the two in the middle as ever")
		expect(near(at(ns, 3).l, at(ns, 1).r + 4) and near(at(ns, 4).l, at(ns, 3).r + 4), N .. "the others to the right of them, one after another")
		is(#G.casts, clicks, N .. "none of it through the addon's buttons")
		wait(31)
		expect(big():find("^Ice Barrier 2%d | Frigid Power 2%d | Mana Shield 2%d$") and near(at(ns, 4).l, at(ns, 1).r + 4), N .. "the ward's time is over: Mana Shield closes up")
		wait(30)
		is(big(), "", N .. "all over")
		fight(false)
		clean(N .. "from your own keys")
	end

	-- out of a fight, your buttons off in a city: the two that are left have the middle
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE, MANA), locale = "enUS" })
	ns.Buttons.setLayout("mine", "next")
	give("player", 1459)
	give("player", 7302)
	changed("player")
	G.resting, ns.db.hideResting = true, true
	cast(FIRE)
	cast(MANA)
	wait(2)
	expect(big():find("^Fire Ward 2%d | Mana Shield 5%d$") and mine() == "", "a ward and Mana Shield alone")
	local middle = (at(ns, 2).r + at(ns, 1).l) / 2 -- (where the two would have theirs)
	expect(near((at(ns, 3).l + at(ns, 4).r) / 2, middle), "their middle in the middle")
	take("player", "Fire Ward")
	changed("player")
	wait(1)
	expect(near((at(ns, 4).l + at(ns, 4).r) / 2, middle), "Mana Shield alone has it")
	clean("alone, two of them")

	-- from a side: the small ones keep clear of all of them
	for _, side in ipairs({ "left", "right" }) do
		ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031, FIRE, MANA), locale = "enUS" })
		ns.Buttons.setLayout("mine", "next")
		ns.db.align = side
		ns.Buttons.layout()
		wait(1)
		fight(true)
		cast(BAR[1], BAR[2])
		cast(FIRE)
		cast(MANA)
		local last, small = at(ns, 4), ns.Snap.box(BuffUpForeverMine2)
		expect(BuffUpForeverMine2:IsShown() and (side == "left" and small.l >= last.r or side == "right" and small.r <= last.l), side .. ": the small ones are clear of the four")
		fight(false)
		clean(side .. ", four")
	end

	-- Classic Era: read
	ns, G = newGame({ client = "classic", class = "MAGE", known = plus(MAGE, 11426, MANA) })
	give("player", 1459)
	give("player", 7302)
	changed("player")
	wait(1)
	fight(true)
	cast(MANA)
	wait(0.5)
	expect(big():find("^i1463 %d+$"), "Classic Era: Mana Shield from your own key")
	fight(false)
	clean("Classic Era's Mana Shield")
end

print("-- Classic Era: its own API, auras read in a fight, group buffs go on one subgroup")
do
	local ns, G = newGame({ client = "classic", class = "MAGE", known = plus(MAGE, 11426, 23028), bags = { { 17020, 5 } },
		party = { { name = "Ali", class = "PRIEST" }, { name = "Ece", class = "DRUID" } } })
	give("player", 11426)
	changed("player")
	is(mine(), "Arcane Brilliance>player | Ice Armor>player", "three miss it: Arcane Brilliance")
	expect(party(1) == "Arcane Brilliance>player", "theirs too (raid-style frames)")
	click(BuffUpForeverMine1)
	wait(0.5)
	is(mine(), "Ice Armor>player", "cast")
	take("player", "Ice Barrier")
	fight(true)
	expect(mine() == "Ice Armor>player | Ice Barrier>player", "a fight: Ice Barrier")
	click(BuffUpForeverMine2)
	wait(0.5)
	expect(BuffUpForeverMine2._alpha == 0.35, "on you: faded (the auras can be read here)")
	wait(2)
	take("player", "Ice Barrier")
	changed("player")
	expect(BuffUpForeverMine2._alpha == 1, "it broke: bright again")
	fight(false)
	wait(0.5)
	-- an item's text from the tooltip
	G.bags[2] = { id = 13452, n = 1 }
	expect(ns.Core.addItem(13452), "an elixir is known by its tooltip")
	wait(0.5)
	is(mine(), "Ice Armor>player | Ice Barrier>player | item:13452", "and offered")
	clean("classic")

	local raid = {}
	for i = 1, 9 do raid[i] = { name = "P" .. i, class = "PRIEST", sub = i <= 4 and 1 or 2 } end
	ns, G = newGame({ client = "classic", class = "MAGE", known = plus(MAGE, 23028), bags = { { 17020, 5 } }, raid = raid })
	is(group(), "Arcane Brilliance>player", "two subgroups of five: the first one (yours)")
	click(BuffUpForeverGroup1)
	wait(2)
	expect(group() == "Arcane Brilliance>raid6" and BuffUpForeverGroup1.count._text == "5", "then the other")
	click(BuffUpForeverGroup1)
	wait(2)
	is(group(), "", "two casts: the raid has it")
	clean("classic raid")
end

print("-- the window: who has what, items, settings, key")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), bags = { { 13931, 5 }, { 13452, 2 }, { 13446, 5 } },
		party = { { name = "Ali", class = "PRIEST" }, { name = "Veli", class = "WARRIOR" } } })
	SlashCmdList.BUFFUPFOREVER("")
	expect(BuffUpForeverWindow:IsVisible() and ns.Window.frame.pages[1]:IsVisible() and UISpecialFrames[1] == "BuffUpForeverWindow",
		"/bu opens it on the buffs; Esc closes it")
	local ticks = ns.Window.frame.pages[1].checks
	expect(ticks.intellect:GetChecked() and ticks.barrier:GetChecked() and not ticks.dampen:GetChecked(), "its buffs are ticked, the situational ones not")
	ticks.intellect:SetChecked(false)
	click(ticks.intellect)
	wait(0.5)
	expect(not mine():find("Intellect"), "unticked: not on the screen")
	ticks.intellect:SetChecked(true)
	click(ticks.intellect)
	-- Dampen and Amplify Magic take each other's place
	local function tick(cb, on) cb:SetChecked(on) click(cb) end
	tick(ticks.dampen, true)
	expect(ticks.dampen:GetChecked() and not ticks.amplify:GetChecked(), "Dampen Magic ticked")
	tick(ticks.amplify, true)
	expect(ticks.amplify:GetChecked() and not ticks.dampen:GetChecked() and ns.db.track.dampen == false, "Amplify Magic ticked: Dampen goes off")
	tick(ticks.amplify, false)
	expect(not ticks.amplify:GetChecked() and not ticks.dampen:GetChecked(), "neither")
	ns.db.track.dampen, ns.db.track.amplify = true, true -- (saved by an older version)
	ns.Window.refresh()
	expect(ticks.dampen:GetChecked() and not ticks.amplify:GetChecked(), "both saved ticked: the first one counts")
	ns.db.track.dampen, ns.db.track.amplify = nil, nil
	ns.Window.refresh()
	-- items
	local win = ns.Window.frame
	win.select(2)
	expect(win.pages[2]:IsVisible() and ns.db.tab == 2 and win.pages[2].adds[1].id == 13931 and win.pages[2].adds[2].id == 13452
		and not win.pages[2].adds[3]:IsShown(), "the items tab offers the food and the elixir of your bags, not the healing potion")
	click(win.pages[2].adds[1])
	expect(ns.db.items[1].id == 13931 and win.pages[2].rows[1].name._text:find("Nightfin Soup"), "a click adds one")
	G.cursor = 13452
	win.pages[2]._OnReceiveDrag(win.pages[2])
	expect(ns.db.items[2].id == 13452 and G.cursor == nil, "dropped from the bags: added")
	G.cursor = 13446
	win.pages[2].rows[3]._OnMouseUp(win.pages[2].rows[3])
	expect(#ns.db.items == 2 and chatHas("buff vermiyor"), "a healing potion: refused, and said why")
	local r = win.pages[2].rows
	r[2]._OnDragStart(r[2])
	r[1]._over = true
	r[2]._OnDragStop(r[2])
	r[1]._over = nil
	expect(ns.db.items[1].id == 13452, "dragged onto the first: the order changes")
	click(r[1].remove)
	expect(#ns.db.items == 1 and ns.db.items[1].id == 13931, "the x takes it off")
	-- who has what
	give("party1", 10157, { left = 2500 })
	give("party2", 10938)
	give("party1", 19709)
	give("player", 17538, { left = 1000 })
	changed("party1")
	changed("party2")
	changed("player")
	win.select(3)
	local page = win.pages[3]
	local keys = {}
	for _, h in ipairs(page.heads) do if h:IsShown() then keys[#keys + 1] = h.col.key end end
	is(table.concat(keys, " "), "fortitude spirit intellect food", "columns: what the group can cast, and food")
	local function cells(i)
		local t = {}
		for c = 1, 4 do t[c] = page.lines[i].cells[c]._text end
		return table.concat(t, " ")
	end
	expect(page.lines[2].name._text:find("Ali"), "a row for each one")
	is(cells(2), "yok yok 41m 14m", "the priest: no Fortitude, Intellect for 41 minutes, food")
	is(cells(3), "59m - - -", "the warrior: Fortitude; Intellect and Spirit are of no use")
	expect(page.lines[1].extras[1]:IsShown() and page.lines[1].extras[1].aura.name == "Elixir of the Mongoose", "other lasting buffs as icons")
	expect(not page.lines[4].bg:IsShown(), "no empty rows")
	fight(true)
	wait(1.5)
	expect(page.status._text:find("son görülenler") and cells(2):find("yok yok 4"), "in a fight: the last ones seen, and it says so")
	fight(false)
	wait(1)
	-- general: the key
	SlashCmdList.BUFFUPFOREVER("")
	expect(not win:IsShown(), "/bu again closes it")
	ns.Window.toggle(5)
	expect(win.pages[5]:IsVisible() and not win.pages[3]:IsShown(), "opened on a tab")
	local key = win.pages[5].key
	is(key._text, "Tus yok", "no key yet")
	expect(not key.clear:IsShown() and key._w == 170, "nothing to remove")
	key._OnClick(key, "LeftButton")
	is(key._text, "Bir tusa bas...", "it waits for a key")
	key._OnKeyDown(key, "LSHIFT")
	G.shift = true
	key._OnKeyDown(key, "F")
	G.shift = false
	expect(G.bindings["SHIFT-F"] == ns.NEXT_COMMAND and G.savedKeys and key._text == "SHIFT-F", "Shift + F: bound and saved")
	G.bindings["X"] = "JUMP"
	key._OnClick(key, "LeftButton")
	key._OnKeyDown(key, "X")
	expect(G.popup.which == "BUFFUPFOREVER_BIND" and G.bindings["X"] == "JUMP", "a key the game uses: asked first")
	StaticPopupDialogs.BUFFUPFOREVER_BIND.OnAccept(nil, G.popup.data)
	expect(G.bindings["X"] == ns.NEXT_COMMAND and G.bindings["SHIFT-F"] == nil, "yes: taken, the old one let go")
	key._OnClick(key, "RightButton")
	expect(G.bindings["X"] == nil, "right click: cleared")
	key._OnClick(key, "LeftButton")
	key._OnKeyDown(key, "G")
	expect(G.bindings["G"] == ns.NEXT_COMMAND and key.clear:IsShown() and key._w == 146 and key.clear._pt[2] == key, "with a key there is an X beside it")
	key._OnClick(key, "LeftButton")
	click(key.clear)
	expect(G.bindings["G"] == nil and key._text == "Tus yok" and not key.clear:IsShown() and key._w == 170, "a click on it: no key, and it waits for none")
	G.bindings["G"] = ns.NEXT_COMMAND
	key.refresh()
	fight(true)
	click(key.clear)
	expect(G.bindings["G"] == ns.NEXT_COMMAND and key.clear:IsShown() and chatHas("tus atanamaz"), "in a fight keys do not change: it says so")
	fight(false)
	click(key.clear)
	expect(G.bindings["G"] == nil, "after it they do")
	local soon = win.pages[5].soon
	click(soon)
	expect(ns.db.soon == 10 and soon._text == "Bitmeden 10 dk önce çiksin", "the minutes step")
	SlashCmdList.BUFFUPFOREVER("kim")
	expect(win.pages[3]:IsVisible(), "/bu kim: who has what")
	for _, cmd in ipairs({ "rapor", "log", "lock", "lock", "reset", "lang", "x" }) do SlashCmdList.BUFFUPFOREVER(cmd) end
	expect(chatHas("WoW Forever") and chatHas("party1"), "/bu rapor tells what the addon sees")
	local had = #(ns.root.log or {})
	fire("ADDON_ACTION_FORBIDDEN", "PortalForever", "InviteUnit()")
	expect(#(ns.root.log or {}) == had, "another addon's refused call is not ours")
	fire("ADDON_ACTION_FORBIDDEN", "BuffUpForever", "SetRaidTarget()")
	expect(ns.root.log[#ns.root.log]:find("forbidden: SetRaidTarget() < ", 1, true), "what the game's popup does not say is in the log")
	SlashCmdList.BUFFUPFOREVER("log")
	expect(chatHas("SetRaidTarget()"), "/bu log shows it")
	BuffUpForever_OnAddonCompartmentClick()
	clean("window")
end
do
	local ns, G = newGame({ class = "PALADIN", locale = "enUS", known = PALADIN })
	SlashCmdList.BUFFUPFOREVER("")
	local page = ns.Window.frame.pages[1]
	is(page.bless.WARRIOR._text, "Warrior: auto", "a paladin sees a button for each class, in English on an English client")
	local seen = {}
	for _ = 1, 5 do
		click(page.bless.WARRIOR)
		seen[#seen + 1] = ns.db.bless.WARRIOR
	end
	is(table.concat(seen, " "), "might wisdom kings none auto", "it steps through the blessings this game has")
	clean("paladin's window")
	newGame({ class = "ROGUE" })
	SlashCmdList.BUFFUPFOREVER("")
	expect(BuffUpForeverWindow:IsVisible(), "a class without buffs: the window still opens")
	clean("rogue's window")
end

print("-- moving: Alt + drag, the game's Edit Mode, size")
do
	local ns, G = newGame({ class = "MAGE", known = { 1459 } })
	local c = BuffUpForeverBar.cover
	expect(not c:IsShown(), "nothing on the screen for moving")
	G.alt = true
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	expect(c:IsShown() and not c.tint:IsShown(), "Alt down: an unseen cover takes the mouse")
	c._OnDragStart(c)
	expect(BuffUpForeverBar._moving, "a drag moves it")
	BuffUpForeverBar:SetPoint("CENTER", UIParent, "CENTER", 10, 20)
	c._OnDragStop(c)
	expect(ns.db.places.mine[3] == 10 and ns.db.places.mine[4] == 20, "its place is kept")
	G.alt = false
	fire("MODIFIER_STATE_CHANGED", "LALT", 0)
	expect(not c:IsShown(), "Alt up: the cover goes")
	ns.db.locked, G.alt = true, true
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	expect(not c:IsShown(), "locked: no cover")
	ns.db.locked, G.alt = false, false
	-- Edit Mode: both bars have the game's box, also the empty one
	EditModeManagerFrame:Show()
	expect(BuffUpForeverBar.lem and BuffUpForeverGroupBar.lem and BuffUpForeverGroupBar:IsShown(), "Edit Mode: both bars are there to be moved")
	EditModeManagerFrame:Hide()
	wait(0.5)
	expect(not BuffUpForeverGroupBar:IsShown(), "closed: the empty one goes")
	ns.Buttons.setShare("mine", 1.2)
	expect(math.abs(ns.db.scale - 1.5) < 0.001 and BuffUpForeverBar:GetScale() == ns.db.scale, "120% of the action bar's 45 px buttons")
	expect(math.abs(BuffUpForeverBar._pt[4] - 10 / 1.5) < 0.001, "at the same place")
	ns.Buttons.resetPlaces()
	is(BuffUpForeverBar._pt[1], "BOTTOM", "reset: its first place")
	SlashCmdList.BUFFUPFOREVER("")
	ns.Window.toggle(4)
	if not BuffUpForeverWindow:IsShown() then ns.Window.toggle(4) end
	local way = BuffUpForeverWindow.pages[4].way.mine
	expect(way.row.on and not way.column.on and not way.list.on and not way.next.on, "the window shows the layouts, the one in use marked")
	click(way.column)
	expect(ns.db.layout == "column" and way.column.on and not way.row.on, "a column")
	G.known[168] = true
	fire("SPELLS_CHANGED")
	wait(1)
	expect(BuffUpForeverMine2._pt[4] == 2 and BuffUpForeverMine2._pt[5] == -(2 + 36 + 5), "a column, as tight as a row")
	expect(BuffUpForeverBar._pt[1] == "CENTER" and BuffUpForeverBar._pt[4] < 0, "beside the character, not over it")
	expect(BuffUpForeverMine1.label._pt[1] == "LEFT" and BuffUpForeverMine1.label:IsShown() and not BuffUpForeverMine1.name:IsShown(),
		"its words to the right")
	ns.db.places.mineV = { "CENTER", "CENTER", 50, 60 }
	ns.Buttons.setLayout("mine", "row")
	is(BuffUpForeverBar._pt[1], "BOTTOM", "as a row again: the row's place")
	ns.Buttons.setLayout("mine", "column")
	expect(math.abs(BuffUpForeverBar._pt[5] - 60 / ns.db.scale) < 0.001, "as a column: where the column was put")
	BuffUpForeverWindow:Hide()
	-- a fight while it is dragged
	G.alt = true
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	c._OnDragStart(c)
	fight(true)
	expect(not BuffUpForeverBar._moving and not c:IsShown(), "a fight starts: the drag ends")
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	expect(not c:IsShown(), "no cover in a fight")
	fight(false)
	-- the last missing one comes while you drag
	G.alt = true
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	c._OnDragStart(c)
	for _, n in ipairs({ 10157, 7302 }) do give("player", n) end
	changed("player")
	expect(not BuffUpForeverBar:IsShown() and not BuffUpForeverBar.moving, "nothing is missing any more: the drag ends with it")
	G.alt = false
	fire("MODIFIER_STATE_CHANGED", "LALT", 0)
	clean("moving")
end

print("-- Edit Mode: the grid and the magnets, left / center / right, when to show")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426) })
	local B, bar, lem = ns.Buttons, BuffUpForeverBar, ns.LibEditMode
	G.geometry = true
	G.layouts.activeLayout = 1
	EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
	local function near(a, b) return math.abs(a - b) < 0.01 end
	-- the box of a bar on the screen: its middle across, its left, right, bottom and top
	local function at(f)
		local box = ns.Snap.box(f)
		return (box.l + box.r) / 2, box.l, box.r, box.b, box.t
	end
	B.setLayout("mine", "next")
	wait(1)
	expect(near(at(bar), 960), "its first place: in the middle of the screen")
	EditModeManagerFrame:Show()
	local box = lem.frameSelections[bar]
	local function drag(f, x, y) -- dropped with its middle at x and its bottom at y
		local b = lem.frameSelections[f]
		f:SetMovable(true) -- (the click that picks it)
		b._OnDragStart(b)
		expect(f._moving, "dragged")
		f:ClearAllPoints()
		f:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x / f:GetScale(), y / f:GetScale())
		b._OnDragStop(b)
	end
	local function saved() return ns.db.places.layouts and ns.db.places.layouts[lem:GetActiveLayoutName()] or ns.db.places end
	drag(bar, 966, 444)
	local mid, _, _, low = at(bar)
	expect(near(mid, 960) and near(low, 440), "6 px from the middle and 4 from a line of the grid: on both")
	expect(saved().mineN[1] == "CENTER" and near(saved().mineN[3], 0), "saved there, by its middle")
	drag(bar, 935, 580)
	mid, _, _, low = at(bar)
	expect(near(mid, 935) and near(low, 580), "far from any: where you let it go")
	drag(bar, 1260 + 95 - 5, 600)
	expect(near(select(2, at(bar)), 1260), "its left side on a line of the grid")
	EditModeManagerFrame.Grid:Hide()
	drag(bar, 1260 + 95 - 5, 600)
	expect(near(at(bar), 1350), "no grid on the screen: no line to land on")
	drag(bar, 95 + 6, 600)
	expect(near(select(2, at(bar)), 0), "the screen's edge")
	G.snap = false
	drag(bar, 966, 444)
	expect(near(at(bar), 966), "the game's Snap box off: nothing pulls")
	G.snap = nil
	-- a frame of the game's, and the other bar
	local other = newFrame("SomeBar", UIParent)
	other:SetSize(300, 40)
	other:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 400, 200)
	EditModeMagnetismManager.magneticFrames[other] = true
	drag(bar, 546, 245)
	mid, _, _, low = at(bar)
	expect(near(low, 240) and near(mid, 550), "on top of the game's bar, in its middle")
	local other2 = BuffUpForeverGroupBar
	drag(other2, 1300, 700)
	local _, _, _, glow, gtop = at(other2)
	drag(bar, 1300, gtop + 5)
	expect(near(select(4, at(bar)), gtop), "on top of our other bar")
	-- the red lines
	box._OnDragStart(box)
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", 957, 700)
	local lines
	for _, f in ipairs(G.frames) do if rawget(f, "fit") then lines = f end end
	lines._OnUpdate(lines)
	expect(lines:IsShown() and lines.x:IsShown() and near(lines.x._pt[4], 960) and not lines.y:IsShown(), "a red line where it will land")
	box._OnDragStop(box)
	expect(not lines:IsShown() and near(at(bar), 960), "dropped: gone")
	box._OnDragStart(box)
	fight(true)
	expect(not lines:IsShown() and not bar._moving, "a fight starts: no line stays")
	fight(false)
	-- Esc in the middle of a drag: the library only hides its box
	drag(bar, 935, 470)
	box:Show()
	bar:SetMovable(true)
	box._OnDragStart(box)
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", 1500, 900)
	EditModeManagerFrame:Hide()
	box:Hide()
	expect(not bar._moving and near(at(bar), 935), "Edit Mode closed in a drag: it ends, back to where it was")
	EditModeManagerFrame:Show()

	-- left, center, right: the box stays, the buttons move in it
	local way, side, when, big
	for _, x in ipairs(lem.frameSettings[bar]) do
		if x.name == "Hizalama" then side = x elseif x.name == "Ne zaman görünsün" then when = x elseif x.name == "Ice Barrier" then big = x elseif x.name:find("^Dizili") then way = x end
	end
	expect(side and when and big and way, "Edit Mode offers them")
	local _, l, r, _, top = at(bar)
	is(side.get(), "center", "in the center")
	side.set(nil, "left")
	local _, l2, r2, _, top2 = at(bar)
	expect(near(l, l2) and near(r, r2) and near(top, top2) and BuffUpForeverMine1._pt[4] == 2, "left: the box stays, the big one at its left end")
	expect(saved().mineN[1]:find("LEFT") ~= nil, "hung by that side")
	side.set(nil, "right")
	_, l2, r2, _, top2 = at(bar)
	expect(near(l, l2) and near(r, r2) and near(top, top2) and BuffUpForeverMine1._pt[4] + 52 == 188, "right: at its right end")
	side.set(nil, "center")
	_, l2, r2, _, top2 = at(bar)
	expect(near(l, l2) and near(r, r2) and near(top, top2) and BuffUpForeverMine1._pt[4] == 69, "center again: where it was")
	way.set(nil, "column")
	expect(side.hidden(), "a column has no such choice")
	way.set(nil, "row")
	expect(not side.hidden(), "a row has")
	wait(1)
	-- a row grows from its side
	local function grows(s)
		for _, n in ipairs({ 10157, 7302 }) do take("player", n == 10157 and "Arcane Intellect" or "Ice Armor") end
		changed("player")
		wait(1)
		side.set(nil, s)
		local m1, a1, b1 = at(bar)
		give("player", 10157)
		changed("player")
		wait(1)
		local m2, a2, b2 = at(bar)
		expect(b2 - a2 < b1 - a1 - 30, "one less")
		return near(a1, a2), near(m1, m2), near(b1, b2)
	end
	local a, m, b = grows("left")
	expect(a and not m and not b, "a row from the left: its left end stays")
	a, m, b = grows("center")
	expect(m and not a and not b, "from the center: its middle stays")
	a, m, b = grows("right")
	expect(b and not a and not m, "from the right: its right end stays")
	-- also from its first place, and where it was saved with another alignment
	local function rowGrows()
		take("player", "Arcane Intellect")
		take("player", "Ice Armor")
		changed("player")
		wait(1)
		local _, l3 = at(bar)
		give("player", 10157)
		changed("player")
		wait(1)
		local _, l4 = at(bar)
		return near(l3, l4)
	end
	side.set(nil, "left")
	B.resetPlaces()
	expect(rowGrows(), "its place reset: a row from the left still grows from there")
	ns.db.places = { mine = { "BOTTOM", "BOTTOM", 100, 300 } }
	B.place()
	expect(rowGrows(), "a place saved by its middle too")
	side.set(nil, "center")
	clean("align")

	-- when they show
	EditModeManagerFrame:Hide()
	take("player")
	changed("player")
	wait(1)
	expect(mine() ~= "" and bar:IsShown(), "always, to begin with")
	when.set(nil, "combat")
	wait(1)
	expect(mine() == "" and not bar:IsShown() and BuffUpForeverNext.need, "in a fight only: nothing now, the key works all the same")
	EditModeManagerFrame:Show()
	expect(bar:IsShown() and mine() ~= "", "Edit Mode shows them, to be moved")
	EditModeManagerFrame:Hide()
	wait(1)
	expect(not bar:IsShown(), "closed: gone again")
	fight(true)
	expect(bar:IsShown() and mine():find("Ice Barrier") and mine():find("Arcane Intellect"), "a fight: there they are")
	fight(false)
	wait(1)
	expect(not bar:IsShown(), "over: gone")
	when.set(nil, "peace")
	wait(1)
	expect(bar:IsShown(), "out of a fight only: there")
	fight(true)
	expect(not bar:IsShown() and BuffUpForeverNext.need and BuffUpForeverNext.need.key == "barrier", "a fight: gone, the key casts Ice Barrier")
	fight(false)
	wait(1)
	when.set(nil, "group")
	wait(1)
	expect(not bar:IsShown(), "in a group only: you are alone")
	when.set(nil, "always")
	-- the shield's big icons
	give("player", 11426)
	give("player", 1326891)
	give("player", 10157)
	give("player", 7302)
	changed("player")
	wait(1)
	local host = B.shown.host
	expect(host._alpha == 1, "the two, always")
	big.set(nil, "combat")
	wait(1)
	expect(host._alpha == 0, "in a fight only: not now")
	when.set(nil, "peace") -- (no button there: no countdown to wait for)
	wait(1)
	fight(true)
	expect(host._alpha == 1, "a fight: they show")
	fight(false)
	wait(1)
	big.set(nil, "never")
	fight(true)
	expect(host._alpha == 0, "never")
	fight(false)
	big.set(nil, "always")
	when.set(nil, "always")
	wait(1)
	-- nothing missing: Edit Mode shows where they come
	B.setLayout("mine", "next")
	wait(1)
	expect(mine() == "" and not (bar.ghosts and bar.ghosts:IsShown()), "nothing is missing")
	EditModeManagerFrame:Show()
	expect(bar.ghosts:IsShown() and bar.ghosts[1]:IsShown() and bar.ghosts[2]:IsShown() and not bar.ghosts[3]:IsShown(), "Edit Mode: the two, as they come")
	big.set(nil, "never")
	wait(1)
	expect(bar.ghosts[3]:IsShown() and bar.ghosts[1]._w == 52 and bar.ghosts[2]._w == 22, "without them: a big one and two small")
	big.set(nil, "always")
	ns.db.track.barrier = false
	wait(1)
	expect(bar.ghosts[3]:IsShown() and bar.ghosts[1]._w == 52 and bar.ghosts[2]._w == 22, "Ice Barrier not tracked: not its two")
	ns.db.track.barrier = nil
	EditModeManagerFrame:Hide()
	wait(1)
	expect(not bar.ghosts:IsShown(), "closed: gone")
	EditModeManagerFrame:Show()
	expect(BuffUpForeverGroupBar.ghosts:IsShown(), "open again: the group's too")
	fight(true)
	EditModeManagerFrame:Hide()
	expect(not bar.ghosts:IsShown() and not BuffUpForeverGroupBar.ghosts:IsShown(), "closed in a fight: gone at once")
	fight(false)
	clean("when to show")
end
do -- a group's buttons: their own choice
	local raid = {}
	for i = 1, 6 do raid[i] = { name = "P" .. i, class = "PRIEST", sub = 1 } end
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE), raid = raid })
	ns.db.groupWhen = "combat"
	ns.Buttons.layout()
	expect(not BuffUpForeverGroupBar:IsShown() and BuffUpForeverBar:IsShown(), "the group's in a fight only")
	fight(true)
	expect(BuffUpForeverGroupBar:IsShown() and BuffUpForeverGroup1.entries and #BuffUpForeverGroup1.entries == 6, "a fight: with who misses it")
	fight(false)
	ns.db.groupWhen = "instance"
	wait(1)
	expect(not BuffUpForeverGroupBar:IsShown(), "in a dungeon or raid only")
	clean("the group's")
end
for _, c in ipairs({ -- every class has all of it, on both clients; without mana no water
	{ "MAGE", 1459 }, { "PRIEST", 1243 }, { "DRUID", 1126 }, { "PALADIN", 465 }, { "WARLOCK", 687 }, { "HUNTER", 13165 }, { "SHAMAN", 324 },
	{ "WARRIOR", 6673, true }, { "ROGUE", nil, true },
}) do
	for _, client in ipairs({ "forever", "classic" }) do
		local class, buff, dry = c[1], c[2], c[3]
		local ns, G = newGame({ class = class, client = client, level = 52, locale = "enUS", known = { buff }, bags = { { 1645, 5 }, { 13452, 2 } }, before = function(g)
			if client == "classic" then g.mana = { 100, 4000 } else g.pool, g.costs = { 100, 4000 }, { [116] = 190 } end
		end })
		local B, bar = ns.Buttons, BuffUpForeverBar
		ns.db.autoFood, ns.db.keyItems = false, true
		ns.Core.addItem(13452)
		B.setLayout("mine", "next")
		wait(1)
		local what = class .. ", " .. client .. ": "
		local list = mine()
		expect(list:find("item:13452", 1, true) and (dry and not list:find("item:1645", 1, true) or not dry and list:find("^item:1645")),
			what .. (dry and "no mana, no water" or "no mana left: the water first"))
		local names = {}
		for _, x in ipairs(ns.LibEditMode.frameSettings[bar]) do names[#names + 1] = x.name end
		expect(#names == (class == "MAGE" and 6 or 5) + (client == "classic" and 0 or 1) and bar.lem, what .. "Edit Mode has the box and its settings")
		local at = BuffUpForeverMine1._pt[4]
		B.setAlign("mine", "left")
		local left = BuffUpForeverMine1._pt[4]
		B.setAlign("mine", "right")
		expect(at == 69 and left == 2 and BuffUpForeverMine1._pt[4] == 136, what .. "center, left, right")
		ns.db.when = "combat"
		wait(1)
		local out = bar:IsShown()
		fight(true)
		expect(not out and (bar:IsShown() or mine() == ""), what .. "in a fight only")
		fight(false)
		ns.db.when = "always"
		for k in pairs(ns.db.track) do ns.db.track[k] = false end
		ns.db.items, ns.db.water = {}, false
		for _, b in ipairs(ns.CLASS_BUFFS[class] or {}) do ns.db.track[b.key] = false end
		wait(1)
		EditModeManagerFrame:Show()
		expect(mine() == "" and bar:IsShown() and bar.ghosts:IsShown() and bar.ghosts[1]:IsShown(), what .. "nothing missing: Edit Mode shows where they come")
		EditModeManagerFrame:Hide()
		clean(what .. "all of it")
	end
end
do -- a class with no buff for a fight
	local ns, G = newGame({ class = "PRIEST", known = { 1243 } })
	ns.db.when = "combat"
	wait(1)
	expect(not BuffUpForeverBar:IsShown(), "in a fight only: not now")
	fight(true)
	expect(BuffUpForeverBar:IsShown() and mine() ~= "", "a fight, no Ice Barrier to come: they show all the same")
	fight(false)
	ns.db.when = "peace"
	wait(1)
	expect(BuffUpForeverBar:IsShown(), "out of a fight only: there")
	fight(true)
	expect(not BuffUpForeverBar:IsShown(), "a fight: gone")
	fight(false)
	clean("no buff for a fight")
end
do -- the places of 0.1.3: the big one was at the left end of its box
	local function place(p, scale)
		local ns = newGame({ class = "MAGE", known = { 1459 }, saved = { chars = { ["guid-Me"] = { layout = "next", scale = scale, places = { layouts = { Mine = { mineN = p, mine = { "BOTTOM", "BOTTOM", 5, 6 } } } } } } } })
		local of = ns.db.places.layouts.Mine
		expect(of.mine[3] == 5 and ns.db.align == "center", "a row's place stays")
		return of.mineN[3], of.mineN[4]
	end
	local x, y = place({ "CENTER", "CENTER", 65.5, -135 }, 1)
	expect(x == -1 and y == -148.5, "the big one was in the middle of the screen: it stays there")
	x, y = place({ "BOTTOMLEFT", "BOTTOMLEFT", 300, 400 }, 2)
	expect(x == 300 - 133 and y == 400 - 54, "elsewhere: it stays where it was, the small ones under it")
	local ns = newGame({ class = "MAGE", known = { 1459 }, saved = { chars = { ["guid-Me"] = { groupLayout = "list", places = {
		mine = { "BOTTOMLEFT", "BOTTOMLEFT", 40, 300 }, group = { "RIGHT", "RIGHT", -40, 0 } } } } } })
	expect(ns.db.align == "left" and ns.db.groupAlign == "center", "a row at the left of the screen grew to the right: it still does")
	x = place({ "BOTTOM", "BOTTOM", 0.4, 400 }, 1)
	expect(x == 0.4, "the box had been put in the middle: it stays, the big one comes to the middle")
end

print("-- layouts: a list with names, the next one first")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 13031), party = { { name = "Ali", class = "PRIEST" } } })
	local B = ns.Buttons
	G.bindings["SHIFT-F"] = ns.NEXT_COMMAND
	fire("UPDATE_BINDINGS")
	B.setLayout("mine", "list")
	wait(1)
	local one, two, three = BuffUpForeverMine1, BuffUpForeverMine2, BuffUpForeverMine3
	is(mine(), "Arcane Intellect>player | Ice Armor>player | Ice Barrier>player", "a list casts the same, in the same order")
	expect(one.name:IsShown() and one.name._text == "Arcane Intellect" and one.state._text == "" and one._w == 190 and one.box._w == 28,
		"a row: the icon and the name; just missing: no word for that")
	expect(one.name._pt[1] == "LEFT" and one.name._pt[2] == one.box and one.name._w == 150, "the name in the middle, with the whole row for it")
	expect(one.strip:IsShown() and one.strip._grad[2].a > 0.5 and one.strip._grad[3].a == 0 and not one.strip._atlas, "behind it a shade that runs out, no box")
	expect(two._pt[4] == 2 and two._pt[5] == -(2 + 28 + 4) and BuffUpForeverBar._w == 4 + 190 and BuffUpForeverBar._h == 4 + 3 * 32 - 4, "row under row")
	expect(three.name._color[3] == 0 and one.name._color[3] == 1 and one.key._text == "", "the one the key casts next (Ice Barrier) has a gold name")
	expect(BuffUpForeverBar._pt[1] == "CENTER" and BuffUpForeverBar._pt[4] < 0, "beside the character")
	click(two)
	give("player", 10157)
	changed("player")
	onUnit("player", "Arcane Intellect").exp = G.clock + 200
	changed("player")
	wait(1)
	is(mine(), "Arcane Intellect>player | Ice Barrier>player", "one cast, one about to end")
	expect(one.state._text:find("^3:%d%d$") and not one.time._cd, "its time left is in the row, not on the icon")
	expect(one.name._pt[1] == "BOTTOMLEFT" and one.state._pt[1] == "TOPLEFT" and one.state._pt[2] == one.box, "under its name, which moves up")
	local was = one.state._text
	fight(true)
	wait(3)
	expect(one.state._text ~= was and one.state._text:find("^3:%d%d$"), "in a fight the time left goes on")
	expect(two.state._text == "" and two:IsShown(), "in a fight the game does not say whether Ice Barrier is on you: no word")
	fight(false)
	clean("list")

	-- the next one first
	take("player", "Arcane Intellect")
	take("player", "Ice Armor")
	take("player", "Ice Barrier") -- (if the list's key cast it)
	changed("player")
	B.setLayout("mine", "next")
	wait(1)
	is(mine(), "Ice Barrier>player | Arcane Intellect>player | Ice Armor>player", "next first: what the key casts is the big one")
	expect(one.box._w == 52 and one._w == 52 and two.box._w == 22 and three.box._w == 22 and one.key._text == "S-F", "one big, the rest small")
	expect(one.name:IsShown() and one.name._text == "Ice Barrier" and not two.name:IsShown() and not one.state:IsShown(), "its name beside it")
	expect(two._pt[4] + three._pt[4] + 22 == 190 and two._pt[5] == -(2 + 52 + 5) and three._pt[4] == two._pt[4] + 26, "the small ones under it, in the middle")
	local w, x = BuffUpForeverBar._w, BuffUpForeverBar._pt[4]
	click(BuffUpForeverNext)
	wait(1)
	expect(mine() == "Arcane Intellect>player | Ice Armor>player" and one.name._text == "Arcane Intellect" and one.box._w == 52, "cast: the next one is big")
	expect(BuffUpForeverBar._w == w and BuffUpForeverBar._pt[4] == x, "the big one stays where it is")
	click(BuffUpForeverNext)
	wait(1)
	onUnit("player", "Arcane Intellect").exp = G.clock + 200
	changed("player")
	wait(1)
	is(mine(), "Ice Armor>player | Arcane Intellect>player", "a missing one before one about to end, as the key goes")
	expect(two.count._text == "3m" and not two.time._cd, "minutes on a small icon")
	take("player", "Arcane Intellect")
	take("player", "Ice Barrier")
	changed("player")
	wait(1)
	fight(true)
	is(mine(), "Ice Barrier>player | Arcane Intellect>player | Ice Armor>player", "a fight starts: the big one is what the key casts in it")
	expect(one.key._text == "S-F", "with the key's name on it")
	wait(2)
	fight(false)
	B.setLayout("mine", "row")
	wait(1)
	expect(one.box._w == 36 and one._w == 36 and two.box._w == 36 and not one.name:IsShown() and one.label:IsShown() and BuffUpForeverBar._pt[1] == "BOTTOM",
		"a row again")
	clean("next first")

	-- in a fight a new layout waits
	fight(true)
	B.setLayout("mine", "list")
	expect(one._w == 36, "in a fight the layout waits")
	fight(false)
	wait(1)
	expect(one._w == 190, "the fight is over: a list")
	clean("layout in a fight")
end
do -- the group's buttons, a raid
	local raid = {}
	for i = 1, 6 do raid[i] = { name = "P" .. i, class = "PRIEST", sub = 1 } end
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 604, 8450), raid = raid })
	ns.db.track.dampen = true
	give("player", 10157)
	give("player", 7302)
	give("player", 8450)
	ns.Buttons.setLayout("group", "list")
	changed("player")
	wait(1)
	local one, two = BuffUpForeverGroup1, BuffUpForeverGroup2
	expect(one.name._text == "Arcane Intellect" and one.count._text == "6", "a raid's list: how many miss it, on the icon")
	expect(one.state._text:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "") == "P1, P2 +4" and one.need.unit == "raid2", "and who: the one it is cast on first")
	ns.Buttons.setLayout("group", "next")
	wait(1)
	expect(one.count._text == "6" and one.box._w == 52 and two.count._text == "6" and two.box._w == 22, "the number on the icons")
	local at = two.need.key
	expect(two.entries and #two.entries == 6 and tip(two):find("P1"), "each keeps its own names")
	local id = one.need.key == "intellect" and 10157 or 8450
	for i = 2, 7 do
		give("raid" .. i, id)
		changed("raid" .. i)
	end
	wait(1)
	expect(one.need.key == at and one.box._w == 52 and not two:IsShown(), "done: the other one is next")
	clean("group layouts")
end
do -- the group's list in a party: who it is for, and why it cannot be cast
	local colors = RAID_CLASS_COLORS
	RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, ROGUE = { r = 1, g = 0.96, b = 0.41 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
	local ns, G = newGame({ class = "PALADIN", level = 24, known = { 19740, 19742, 20217 }, saved = { lang = "en", chars = { ["guid-Me"] = { groupLayout = "list", partyOnBar = true } } },
		party = { { name = "Ada Lovelace", class = "WARRIOR", far = true }, { name = "Ali", class = "ROGUE" }, { name = "Can", class = "MAGE" } } })
	give("player", 20217)
	changed("player")
	wait(1.5)
	local one, two = BuffUpForeverGroup1, BuffUpForeverGroup2
	local function said(b) return (b.state._text:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "")) end
	is(group(), "Blessing of Kings>party2", "Kings for all three: cast on the rogue, the warrior is away")
	expect(one.name._text == "Blessing of Kings" and said(one) == "Ali, Ada +1" and one.count._text == "3", "whole name; under it who, that one first; first names only")
	expect(one.state._text:find("|cff", 1, true) and one._alpha == 1 and one.icon._alpha == 1 and not one.icon._grey, "in their class colors, bright")
	-- only the one who is away
	for i = 2, 3 do give("party" .. i, 20217) changed("party" .. i) end
	wait(1.5)
	expect(said(one) == "Ada · out of reach" and not one.state._text:find("|cff", 1, true) and one.count._text == "", "away: it says so, with no number for one")
	expect(one._alpha == 1 and one.icon._alpha == 0.65 and one.icon._grey and one.name._color[1] == 0.7 and one.state._color[1] == 0.7, "the icon and the words grey, not see-through")
	-- one about to end, the one who misses it is away
	onUnit("party2", "Blessing of Kings").exp = G.clock + 100
	changed("party2")
	wait(1.5)
	expect(one.need.unit == "party2" and said(one):find("^Ali 1:%d%d, Ada$"), "the time stands by the one whose it is")
	-- all in reach, no mana
	G.units.party1.far = nil
	G.broke = true
	wait(1.5)
	expect(said(one) == "Ada · not enough mana", "no mana: it says that")
	expect(one.icon._alpha == 0.65 and one.name._color[1] == 0.7, "grey too")
	G.broke = false
	wait(1.5)
	expect(one.icon._alpha == 1 and one.name._color[1] == 1 and not said(one):find("mana", 1, true), "mana again")
	local was = said(one)
	fight(true)
	wait(2)
	expect(said(one) == was, "in a fight the names stay")
	fight(false)
	-- another layout: nothing of it stays
	G.units.party1.far = true
	wait(1.5)
	ns.Buttons.setLayout("group", "row")
	wait(1.5)
	expect(one.box._w == 36 and not one.state:IsShown() and not one.strip:IsShown() and one.icon._alpha == 1, "a row again")
	RAID_CLASS_COLORS = colors
	clean("the group's list")
end

print("-- skins")
do
	local ns, G = newGame({ class = "MAGE", known = { 1459, 168 }, party = { { name = "Ali", class = "PRIEST" } } })
	local B, one, icon = ns.Buttons, BuffUpForeverMine1, BuffUpForeverParty1_1
	expect(B.skinNow("mine") == "game" and one.bg:IsShown() and one.icon._mask and not one.hl._mask and not icon.frame:IsShown() and icon.bg:IsShown(), "the game's own slot first")
	SlashCmdList.BUFFUPFOREVER("")
	ns.Window.toggle(4)
	if not BuffUpForeverWindow:IsShown() then ns.Window.toggle(4) end
	local page = BuffUpForeverWindow.pages[4]
	expect(page.skin.game.on and not page.skin.cooldown.on, "the window shows both")
	click(page.skin.cooldown)
	expect(ns.db.skin == "cooldown" and page.skin.cooldown.on and not page.skin.game.on, "picked")
	expect(not one.bg:IsShown() and one.frame._atlas == "UI-HUD-CoolDownManager-IconOverlay" and one.mask._atlas == "UI-HUD-CoolDownManager-Mask" and one.hl._mask,
		"the Cooldown Manager's icon")
	expect(icon.frame:IsShown() and icon.mask and icon.icon._mask and not icon.bg:IsShown(), "your party's icons too")
	click(page.way.mine.list)
	wait(1)
	expect(one.strip:IsShown() and one.kind == "list", "a list")
	local function texs(t) local o = {} for i, x in ipairs(t.pics) do o[i] = tostring(x._tex) end return table.concat(o, " ") end
	expect(texs(page.way.mine.row) == "i1459 i168 i11426 i604" and texs(page.way.mine.next) == texs(page.way.mine.row),
		"the layouts' pictures: your own buffs, each once, the ones you know first; no portrait")
	expect(texs(page.way.group.row) == "i1459 i23028 i604" and texs(page.way.group.list) == texs(page.way.group.row),
		"the group's: those you give others, the group version too; Dampen or Amplify Magic, not both")
	fight(true)
	click(page.skin.game)
	expect(one.bg:IsShown() and one.strip:IsShown() and not one.hl._mask and not icon.icon._mask, "back, in a fight too")
	fight(false)
	clean("skins")

	-- a client without that art
	ns, G = newGame({ class = "MAGE", known = { 1459 }, saved = { chars = { ["guid-Me"] = { skin = "cooldown", vertical = true } } }, before = function()
		local info = C_Texture.GetAtlasInfo
		C_Texture.GetAtlasInfo = function(n) if not n:find("CoolDown") then return info(n) end end
	end })
	expect(ns.Buttons.skinNow("mine") == "game" and #ns.Buttons.skins() == 1 and BuffUpForeverMine1.bg:IsShown(), "without its art: the game's slot")
	for _, bar in ipairs({ ns.Buttons.mine, ns.Rescue.bar, ns.Trinkets.bars[1], ns.Cures.bar }) do
		for _, x in ipairs(ns.LibEditMode.frameSettings[bar]) do expect(x.name ~= "Skin", "one skin: nothing to choose in Edit Mode") end
	end
	ns.Window.toggle(4)
	expect(ns.Window.frame.pages[4].skinOf == nil and ns.Window.frame.pages[4].skin.game.on, "nor whose it is")
	expect(ns.db.layout == "column" and ns.db.vertical == nil and ns.Buttons.layoutOf("mine") == "column", "a column of the version before stays one")
	clean("no art")
end

print("-- the one key's tooltip: Ice Barrier is a mage's")
for _, c in ipairs({ { "MAGE", true }, { "PRIEST" }, { "PALADIN" }, { "DRUID" }, { "SHAMAN" }, { "WARLOCK" }, { "HUNTER" }, { "ROGUE" }, { "WARRIOR" } }) do
	for _, locale in ipairs({ "enUS", "trTR" }) do
		local ns = newGame({ class = c[1], known = {}, locale = locale, saved = { chars = {}, lang = locale == "trTR" and "tr" or "en" } })
		ns.Window.toggle(5)
		local said = tip(ns.Window.frame.pages[5].key)
		expect(said ~= "" and (said:find("Ice Barrier", 1, true) ~= nil) == (c[2] or false), c[1] .. ", " .. locale .. ": " .. (c[2] and "told of Ice Barrier" or "no word about it"))
	end
end

print("-- settings: each character's own; Docks Forever's own missing buffs")
do
	local saved = { chars = { ["Other-Realm"] = { soon = 1 } }, lang = "en" }
	local ns, G = newGame({ class = "MAGE", known = { 1459 }, saved = saved })
	expect(ns.lang == "en" and ns.db.soon == 5 and BuffUpForeverDB.chars["Other-Realm"].soon == 1 and BuffUpForeverDB.chars["guid-Me"] == ns.db,
		"each character has its own settings, the language is for all")
	is(_G["BINDING_NAME_" .. ns.NEXT_COMMAND], "Cast the next missing buff", "the key binding has a name")
	ns.db.soon = 3
	ns, G = newGame({ class = "MAGE", known = { 1459 }, saved = BuffUpForeverDB, before = function()
		local guid = UnitGUID
		UnitGUID = function(u) if u ~= "player" or G.started then return guid(u) end end
	end })
	expect(ns.db.soon == 3, "the game does not tell the character's ID once: the same settings")
	wait(10)
	expect(not chatHas("Docks Forever"), "no word about Docks Forever when it is not there")
	ns, G = newGame({ class = "MAGE", known = { 1459 }, before = function()
		DocksForeverDB = { chars = { ["Me-Realm"] = { showBuffs = true } } }
		DocksForeverBuffBar = {}
	end })
	wait(10)
	expect(chatHas("Docks Forever"), "with it: told once how to turn its own off")
	DocksForeverBuffBar = nil
	clean("settings")
end

print("-- who has what: you in full when alone; in a group a strip of yours, the table, who misses what")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 3552), bags = { { 13452, 2 }, { 5513, 1 } } })
	ns.Core.addItem(13452)
	give("player", 10157, { left = 1300 })
	give("player", 17538, { left = 1000 })
	give("player", 10938, { left = 600 })
	changed("player")
	SlashCmdList.BUFFUPFOREVER("kim")
	local page = ns.Window.frame.pages[3]
	local function solo()
		page = ns.Window.frame.pages[3]
		local t = {}
		for _, l in ipairs(page.solo.lines) do
			if l.head._text ~= "" then t[#t + 1] = "[" .. l.head._text .. "]"
			elseif l.icon:IsShown() then t[#t + 1] = l.name._text .. "=" .. tostring(l.bar.text._text) end
		end
		return table.concat(t, " | ")
	end
	expect(page.solo:IsShown() and not page.party:IsShown(), "alone: you in full, not the table")
	is(solo(), "[Buff'larin] | Arcane Intellect=21m | Ice Armor=yok | Ice Barrier=savasta gelir | [Esyalarin] | "
		.. "Mana Jade=çantada 1 | Elixir of the Mongoose (2)=16m | Well Fed=yok | [Baskalarindan] | Power Word: Fortitude=10m",
		"each buff of yours, each thing you track, what others gave you: with the time left")
	expect(page.solo.lines[3].icon:IsShown() and page.solo.lines[4].bar.text._text == "savasta gelir", "Ice Barrier: it comes in a fight")
	give("player", 19709, { left = 800 })
	changed("player")
	page.refresh()
	expect(solo():find("Well Fed=13m", 1, true), "Well Fed shows with no food tracked")
	SlashCmdList.BUFFUPFOREVER("")
	clean("who, alone")

	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 604, 1008), bags = { { 901, 3 }, { 902, 5 } },
		saved = { chars = { ["guid-Me"] = { track = { dampen = true, amplify = true } } } } })
	expect(ns.db.track.dampen == true and ns.db.track.amplify == false, "both ticked in an older version: only the first stays")
	ns.Core.addItem(901)
	ns.Core.addItem(902)
	give("player", 19709, { left = 850 })
	changed("player")
	SlashCmdList.BUFFUPFOREVER("kim")
	expect(solo():find("Spicy Skewer (3)=14m | Hearty Roast (5)=14m", 1, true) and not solo():find("Well Fed"), "two foods: Well Fed counts for both")
	clean("who, two foods")

	ns, G = newGame({ class = "HUNTER", known = { 13165, 5118 } })
	give("player", 5118)
	changed("player")
	SlashCmdList.BUFFUPFOREVER("kim")
	expect(solo():find("Aspect of the Cheetah=", 1, true) and not solo():find("Hawk"), "the aspect that is on, by its own name")
	clean("who, an aspect")

	ns, G = newGame({ class = "PALADIN", known = { 7294, 19740 }, party = { { name = "Pal", class = "PALADIN" } } })
	give("player", 465, { by = "party1" })
	changed("player")
	local own = {}
	for _, r in ipairs(ns.Core.mine()) do own[#own + 1] = r.name .. "=" .. tostring(r.have) end
	expect(table.concat(own, " "):find("Retribution Aura=false", 1, true), "another paladin's aura is not yours")
	clean("who, an aura")

	ns, G = newGame({ class = "WARLOCK", known = { 706, 688, 6201, 6202, 5699 }, bags = { { 9421, 1 } } })
	SlashCmdList.BUFFUPFOREVER("kim")
	expect(solo():find("Major Healthstone=çantada 1", 1, true), "a better Healthstone than you can make counts")
	clean("who, a Healthstone")

	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), before = function(g) g.battleground = true end })
	SlashCmdList.BUFFUPFOREVER("kim")
	expect(solo():find("Arcane Intellect=? | Ice Armor=? | Ice Barrier=?", 1, true) and solo():find("Well Fed=?", 1, true), "hidden since you logged in: not called missing")
	clean("who, hidden")

	ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PRIEST" }, { name = "Veli", class = "WARRIOR" },
		{ name = "Ece", class = "DRUID" } } })
	give("player", 10157, { left = 1300 })
	give("party2", 10157, { left = 100 })
	give("party3", 10157, { left = 100 })
	changed("player")
	changed("party2")
	changed("party3")
	SlashCmdList.BUFFUPFOREVER("kim")
	page = ns.Window.frame.pages[3]
	expect(page.party:IsShown() and not page.solo:IsShown(), "in a group: the table")
	local strip = page.party.strip
	expect(strip[1]:IsShown() and strip[1].time._text == "21m" and strip[2].time._text == "yok", "yours in a strip on top: the time, or none")
	expect(page.lines[2].name._text:find("Ali") and page.lines[2].level._text == "60", "a row for each one, with the level")
	expect(strip[2]._pt[4] - strip[1]._pt[4] == 31 and page.party.missingHead._pt[5] == -62 - 4 * 20 - 8, "room between the times; who misses what right under the rows")
	local line
	for _, m in ipairs(page.party.missing) do if m.text:IsShown() and m.text._text:find("^Arcane Intellect") then line = m end end
	expect(page.party.missing[1].text._text:find("^Power Word: Fortitude: .*sen.*Ali.*Veli.*Ece"), "Fortitude: on none of them")
	expect(page.party.missingHead:IsShown() and line and line.text._text:find("Arcane Intellect: ", 1, true)
		and line.text._text:find("Ali") and line.text._text:find("Ece") and line.text._text:find("(1m)", 1, true) and not line.text._text:find("Veli"),
		"who misses what, and whose ends soon (not a warrior's Intellect)")
	SlashCmdList.BUFFUPFOREVER("")
	clean("who, in a group")
end

print("-- Edit Mode: a new layout starts where the one it comes from has the bars")
do
	local ACCOUNT, OWN = 1, 2
	-- as Blizzard's EditModeManager.lua does it: the account's layouts stand before a character's. source: of a copy only
	local function makes(G, name, kind, source)
		EditModeManagerFrame:ShowNewLayoutDialog(source)
		local list, at = G.layouts.layouts, 1
		while list[at] and list[at].layoutType <= kind do at = at + 1 end
		table.insert(list, at, { layoutName = name, layoutType = kind })
		EventRegistry:TriggerEvent("EditMode.SavedLayouts")
		G.layouts.activeLayout = 1 + at -- (1: Modern)
		EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
		wait(0.5)
	end
	local function x() return BuffUpForeverBar._pt[4] * BuffUpForeverBar:GetScale() end
	local function at(v) return { mine = { "CENTER", "CENTER", v, 50 } } end
	local function game(layouts, active, mine, alt)
		local ns, G = newGame({ class = "MAGE", known = MAGE, before = function(g) g.layouts = { layouts = layouts, activeLayout = active } end,
			saved = { chars = { ["guid-Me"] = { places = { layouts = mine } }, ["guid-Alt"] = { places = { layouts = alt } } } } })
		return ns, G, ns.db.places.layouts, BuffUpForeverDB.chars["guid-Alt"].places.layouts
	end

	local ns, G, me, alt = game({}, 1, { Modern = at(-300) }, { Modern = at(40) })
	expect(x() == -300, "moved on Modern")
	makes(G, "Mine", ACCOUNT)
	expect(x() == -300 and me.Mine and me.Mine.mine[3] == -300, "New Layout, or Save on Modern: the bars stay where they are")
	expect(alt.Mine and alt.Mine.mine[3] == 40, "your other characters' too")
	me.Mine.mine[3] = -200
	expect(me.Modern.mine[3] == -300, "a place of its own from then on")
	makes(G, "Solo", OWN, G.layouts.layouts[1])
	expect(me.Solo.mine[3] == -200 and alt.Solo == nil, "a copy for this character alone: nothing in the others' settings")

	-- The new account layout goes before the character's own one, and gets the number of the one in use
	ns, G, me, alt = game({ { layoutName = "All", layoutType = ACCOUNT }, { layoutName = "MyChar", layoutType = OWN } }, 3,
		{ All = at(111), MyChar = at(-222) }, { All = at(7), Twin = at(8) })
	expect(x() == -222, "a layout of this character")
	makes(G, "Copy", ACCOUNT, { layoutName = "All" })
	expect(me.MyChar.mine[3] == -222, "a copy of another layout: this one's places are not touched")
	expect(me.Copy and me.Copy.mine[3] == 111 and alt.Copy.mine[3] == 7, "the new one has the copied one's")
	expect(G.layouts.activeLayout == 3 and x() == 111, "and the bars go there, though it has the number of the last one")
	makes(G, "Twin", ACCOUNT)
	expect(me.Twin.mine[3] == 111 and alt.Twin.mine[3] == 8, "a name another character has places for: they stay")

	LAYOUT_STYLE_MODERN = "Moderno"
	ns, G, me = game({}, 1, { Modern = at(-300) }, {})
	makes(G, "Mio", ACCOUNT, { layoutName = "Moderno" })
	LAYOUT_STYLE_MODERN = nil
	expect(me.Mio and me.Mio.mine[3] == -300, "a copy of Modern under its name in another language")
	clean("a new layout")
end

print("-- Edit Mode: a number typed in its X box as a fight starts")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE, before = function(g) g.layouts.activeLayout = 1 end })
	local bar, lem = BuffUpForeverBar, ns.LibEditMode
	G.geometry = true
	EditModeManagerFrame:Show()
	local coords = lem.internal.dialog.Coords
	coords:Update(lem.frameSelections[bar]) -- (the bar is picked)
	local edit = coords.XEditBox
	local function types(v)
		edit:SetText(v)
		edit._OnEnterPressed(edit)
	end
	types("120")
	local was = bar._pt[4]
	expect(math.abs(was - 120) < 0.01, "typed: the bar goes there")
	fight(true)
	pcall(types, "300")
	expect(#G.blocked == 0 and bar._pt and bar._pt[4] == was, "in a fight: the bar stays, and the game has nothing to block")
	fight(false)
	types("300")
	expect(math.abs(bar._pt[4] - 300) < 0.01, "after it: it goes there")
	clean("typed in a fight")
end

print("-- a class with nothing for others: the raid's buffs are not read for it")
do
	local function raid()
		local list = {}
		for i = 1, 39 do list[i] = { name = "P" .. i, class = i % 2 == 0 and "WARRIOR" or "PRIEST", sub = math.floor(i / 5) + 1 } end
		return list
	end
	-- Classic Era: UnitBuff, counted for the others
	local ns, G = newGame({ client = "classic", class = "ROGUE", raid = raid(), before = function(g)
		local buff = UnitBuff
		UnitBuff = function(u, i) if u ~= "player" then g.others = (g.others or 0) + 1 end return buff(u, i) end
	end })
	local looks, look = 0, ns.Core.look
	ns.Core.look = function() looks = looks + 1 return look() end
	for _ = 1, 12 do
		for i = 2, 40 do
			give("raid" .. i, 10938)
			fire("UNIT_AURA", "raid" .. i, {})
		end
		wait(0.25)
	end
	expect((G.others or 0) == 0, "a rogue in a raid: nobody's buffs are read")
	expect(looks <= 4, "nor looked again each time one of them changes")
	SlashCmdList.BUFFUPFOREVER("kim")
	local line = ns.Window.frame.pages[3].lines[2]
	local function cells(l) local t = {} for _, c in ipairs(l.cells) do t[#t + 1] = c._text or "" end return table.concat(t, " ") end
	expect(G.others > 39 and cells(line):find("59m", 1, true), "Who has what opened: it reads them itself")
	SlashCmdList.BUFFUPFOREVER("kim")
	clean("a rogue's raid")

	-- WoW Forever hides them in a fight: two of the group are read each second, for the tab then
	ns, G = newGame({ class = "ROGUE", raid = raid() })
	for i = 2, 40 do give("raid" .. i, 10938) end
	wait(25)
	local reads = G.reads
	wait(5)
	expect(G.reads == reads, "nothing changed: nothing is read")
	for i = 2, 40 do fire("UNIT_AURA", "raid" .. i, {}) end
	wait(1)
	expect(G.reads - reads <= 8 and G.reads > reads, "they all changed: a few at a time")
	fight(true)
	SlashCmdList.BUFFUPFOREVER("kim")
	line = ns.Window.frame.pages[3].lines[9]
	expect(line.name._text:find("P8", 1, true) and cells(line):find("5%dm"), "the tab in a fight: the last ones seen")
	fight(false)
	SlashCmdList.BUFFUPFOREVER("kim")
	clean("a rogue's raid on WoW Forever")

	-- A warlock asks for the others' buffs only to find the own Soulstone
	ns, G = newGame({ class = "WARLOCK", known = { 706, 688, 693, 20752, 20755 }, party = { { name = "Ali", class = "PRIEST" } }, bags = { { 6265, 3 } } })
	give("player", 706)
	G.units.pet = { name = "Pet", auras = {} }
	give("party1", 20763)
	changed("player")
	changed("party1")
	is(mine(), "", "your Soulstone is on someone: no new one")
	take("party1")
	fire("UNIT_AURA", "party1", {})
	wait(1.5)
	expect(mine():find("Create Soulstone"), "used up: make one")
	ns.db.track.breath = true
	G.known[5697] = true
	fire("SPELLS_CHANGED")
	wait(1)
	is(party(1), "Unending Breath>party1", "a buff for others ticked: theirs show")
	give("party1", 5697)
	fire("UNIT_AURA", "party1", {})
	wait(0.5)
	is(party(1), "", "and are looked at as they change")
	clean("a warlock's group")
end

print("-- the group changes: read again once, and only who is new")
do
	local list = {}
	for i = 1, 39 do list[i] = { name = "P" .. i, class = "PRIEST", sub = math.floor(i / 5) + 1 } end
	local ns, G = newGame({ class = "MAGE", known = MAGE, raid = list, before = function(g)
		local guid = UnitGUID
		UnitGUID = function(u) g.guids = (g.guids or 0) + 1 return guid(u) end
	end })
	for _, id in ipairs({ 10157, 7302 }) do give("player", id) end
	for i = 2, 40 do
		give("raid" .. i, 10157)
		fire("UNIT_AURA", "raid" .. i, {})
	end
	changed("player")
	wait(1)
	is(group(), "", "everyone has it")
	local guids, reads = G.guids, G.reads
	for i = 2, 40 do fire("UNIT_NAME_UPDATE", "raid" .. i) end
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	expect(G.guids - guids <= 45, "40 events in a row: one reading of the group")
	expect(G.reads == reads, "nobody is new: no buffs are read again")
	-- raid40 leaves; someone new comes in their place
	local gone = G.units.raid40
	G.units.raid40 = { name = "New", class = "PRIEST", sub = 8, auras = {}, level = 60 }
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	is(group(), "Arcane Intellect>raid40", "someone new: their buffs are read")
	expect(G.reads - reads <= 4, "theirs alone")
	-- back a moment later, and the buff ran out meanwhile
	gone.auras = {}
	give("raid40", 10157)
	G.units.raid40 = gone
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	expect(group() == "Arcane Intellect>raid40" and tip(BuffUpForeverGroup1):find("P39"), "back in the group: what was seen of them is old")
	-- two change places, and a buff runs out before the group is read again
	give("raid40", 10157)
	changed("raid40")
	is(group(), "", "everyone has it again")
	G.units.raid5, G.units.raid6 = G.units.raid6, G.units.raid5
	fire("GROUP_ROSTER_UPDATE")
	take("raid5")
	fire("UNIT_AURA", "raid5", {})
	wait(1)
	expect(group() == "Arcane Intellect>raid5" and tip(BuffUpForeverGroup1):find("P5", 1, true), "a change that comes with it counts for who is there now")
	give("raid5", 10157)
	changed("raid5")
	-- they change back, and the game tells of the buff first
	is(group(), "", "everyone has it once more")
	G.units.raid5, G.units.raid6 = G.units.raid6, G.units.raid5
	take("raid5")
	fire("UNIT_AURA", "raid5", {})
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	expect(group() == "Arcane Intellect>raid5" and tip(BuffUpForeverGroup1):find("P4", 1, true), "a change told just before it counts for who is there now")
	give("raid5", 10157)
	changed("raid5")
	-- once more, with a look between the two: it reads one player in the other's name
	is(group(), "", "everyone has it, the fourth time")
	G.units.raid5, G.units.raid6 = G.units.raid6, G.units.raid5
	take("raid5")
	fire("UNIT_AURA", "raid5", {})
	wait(0.3)
	is(group(), "Arcane Intellect>raid5", "a look before the game tells of the group")
	fire("GROUP_ROSTER_UPDATE")
	wait(1)
	local names = tip(BuffUpForeverGroup1)
	expect(names:find("P5", 1, true) and not names:find("P4", 1, true), "both are read again: P5 misses it, P4 has it")
	give("raid5", 10157)
	changed("raid5")
	G.units.raid5.off = true
	fire("UNIT_CONNECTION", "raid5", false)
	wait(1)
	G.units.raid5.off, G.units.raid5.auras = nil, {}
	fire("UNIT_CONNECTION", "raid5", true)
	wait(1)
	is(group(), "Arcane Intellect>raid5", "online again: their buffs are read")
	clean("the group changes")

	-- those who left are forgotten
	local function known(i) return ns.Core.auras({ key = "guid-P" .. i, unit = "nobody" }) end
	expect(known(20), "one of the group")
	G.units.raid21.off = true
	for i = 22, 40 do G.units["raid" .. i] = nil end
	fire("GROUP_ROSTER_UPDATE")
	wait(5)
	expect(known(30), "they left: kept for a moment (a loading screen)")
	wait(30)
	expect(not known(30) and not known(39), "half a minute later: forgotten")
	expect(known(5) and known(20), "those who are here stay, offline too")
	clean("they left")
end

print("-- how long a buff lasts is kept only for what you cast")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PRIEST" } }, bags = { { 13452, 1 } },
		saved = { chars = { ["guid-Me"] = { items = { { id = 13452, kind = "elixir" } },
			lasts = { ["Arcane Intellect"] = 3000, ["Arcane Brilliance"] = 3601, ["Elixir of the Mongoose"] = 3602, ["Inner Fire"] = 600, ["Some Trinket"] = 90 } } } } })
	wait(10)
	local l = ns.db.lasts
	expect(l["Inner Fire"] == nil and l["Some Trinket"] == nil, "others' from before: dropped")
	expect(l["Arcane Intellect"] == 3000 and l["Arcane Brilliance"] == 3601 and l["Elixir of the Mongoose"] == 3602, "your class's and your elixirs': kept")
	give("party1", 588, { by = "party1" })
	give("party1", 10938, { by = "party1" })
	give("party1", 10157)
	changed("party1")
	expect(l["Inner Fire"] == nil and l["Power Word: Fortitude"] == nil, "what others cast is not kept")
	expect(l["Arcane Intellect"] == 3600, "what you cast is")
	-- the game has not loaded the elixir yet
	ns, G = newGame({ class = "MAGE", known = MAGE, saved = { chars = { ["guid-Me"] = { items = { { id = 999, kind = "elixir" } }, lasts = { ["Unknown Draught"] = 1200 } } } },
		before = function()
			local spell = C_Item.GetItemSpell
			C_Item.GetItemSpell = function(id) if id ~= 999 then return spell(id) end end
			local info = C_TooltipInfo.GetItemByID
			C_TooltipInfo.GetItemByID = function(id) if id ~= 999 then return info(id) end end
		end })
	wait(10)
	expect(ns.db.lasts["Unknown Draught"] == 1200, "an elixir whose spell is not known yet: nothing is dropped")
	clean("how long")
end

print("-- Who has what asks once what Well Fed is called")
do
	local list = {}
	for i = 1, 39 do list[i] = { name = "P" .. i, class = "PRIEST", sub = math.floor(i / 5) + 1 } end
	local ns, G = newGame({ class = "MAGE", known = MAGE, raid = list, before = function(g)
		local name = C_Spell.GetSpellName
		C_Spell.GetSpellName = function(id) if id == 19705 then g.fed = (g.fed or 0) + 1 end return name(id) end
	end })
	for i = 2, 40 do
		for _, id in ipairs({ 10157, 10938, 588 }) do give("raid" .. i, id) end
		fire("UNIT_AURA", "raid" .. i, {})
	end
	SlashCmdList.BUFFUPFOREVER("kim")
	local fed = G.fed
	wait(3)
	expect(G.fed - fed <= 1, "not for each buff of the raid")
	fire("SPELLS_CHANGED")
	wait(2)
	expect(G.fed - fed >= 1 and G.fed - fed <= 2, "again when your spells change")
	SlashCmdList.BUFFUPFOREVER("kim")
	clean("Well Fed's name")
end

-- The rescue buttons. What is on the screen of them: "item:13446" for each button one can see; faint or unseen: left out.
local function seen(row)
	local out = {}
	for _, c in ipairs(G.ns.Rescue.rows[row]) do
		if c.b:IsVisible() and c.host._alpha == 1 and (c.b._alpha or 1) > 0 then
			local id = c.need.item
			if not c.b.icon._tex or (id and c.b.icon._tex ~= select(4, G.ns.Core.itemInfo(id))) then
				error("not its own icon on " .. tostring(id or c.need.spell) .. ": " .. tostring(c.b.icon._tex))
			end
			out[#out + 1] = (c.need.item and "item:" .. c.need.item or SP[c.need.spell].name) .. (c.b._alpha == 1 and "" or "~") .. (c.b.count._text ~= "" and " " .. c.b.count._text or "")
		end
	end
	return table.concat(out, " | ")
end
local function hurt(u, share)
	G.units[u].hp = share
	fire("UNIT_HEALTH", u)
end
local function castsFrom(n) return table.concat(G.casts, " | ", n + 1) end
local HEALER = { 2061, 9472, 9473, 9474, 10915, 10916, 10917, 2050, 2052, 2053, 2060, 10963, 13908 }
local COSTS = { [2061] = 125, [9472] = 155, [9473] = 185, [9474] = 215, [10915] = 265, [10916] = 315, [10917] = 380 }

for _, client in ipairs({ "forever", "classic" }) do
	print("-- health low in a fight: the best potion and Healthstone show (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "WARRIOR", known = { 12975 }, bags = { { 1710, 5 }, { 13446, 2 }, { 19013, 1 } } })
	expect(not BuffUpForeverRescueBar:IsShown(), "out of a fight: nothing")
	fight(true)
	wait(0.5)
	expect(BuffUpForeverRescueBar:IsVisible(), "a fight: they are in their place")
	is(seen("health"), "", "with full health unseen")
	hurt("player", 0.21)
	is(seen("health"), "", "21%: not yet")
	hurt("player", 0.19)
	is(seen("health"), "item:13446 2", "19%: the best potion, alone")
	click(BuffUpForeverRescueButton1)
	wait(0.5)
	expect(G.casts[#G.casts] == "item:13446", "it was the best one")
	is(seen("health"), "item:19013", "drunk: it goes, the Healthstone comes")
	click(BuffUpForeverRescueButton2)
	wait(0.5)
	is(seen("health"), "Last Stand", "used too: Last Stand")
	G.itemCD[13446] = 0
	wait(0.5)
	is(seen("health"), "item:13446", "the potion ready again: that one first")
	G.itemCD[13446] = G.clock + 60
	click(BuffUpForeverRescueButton3)
	cools("Last Stand", 480)
	wait(0.5)
	is(seen("health"), "", "all used: none of them")
	cools("Last Stand", 0)
	wait(2)
	is(seen("health"), "Last Stand", "its cooldown over")
	hurt("player", 0.6)
	is(seen("health"), "", "better: unseen again")
	fight(false)
	wait(1)
	expect(not BuffUpForeverRescueBar:IsShown(), "the fight over: gone")
	clean("health low")
end

print("-- the key for your health: one item with each press")
do
	local ns, G = newGame({ class = "WARRIOR", known = { 12975 }, bags = { { 13446, 2 }, { 19013, 1 } }, before = function(g) g.units.player.hp = 0.1 end })
	fight(true)
	local n = #G.casts
	click(BuffUpForeverRescue)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | item:19013", "the potion, then the Healthstone, never both at once")
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | item:19013 | Last Stand>player", "Last Stand only after those")
	fight(false)
	wait(1)
	-- the potion used with its own button: the key goes on to the next one, no press is wasted
	G.itemCD = {}
	G.bags[1].n, G.bags[2].n = 1, 1
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	n = #G.casts
	click(BuffUpForeverRescueButton1)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | item:19013", "used by its button: the first press goes on to the Healthstone")
	fight(false)
	wait(1)
	-- one that is not the key's next: the key leaves nothing out for it
	G.itemCD = {}
	G.bags[1].n, G.bags[2].n = 1, 1
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	n = #G.casts
	click(BuffUpForeverRescueButton2)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:19013 | item:13446", "the Healthstone out of turn: the key still has the potion")
	fight(false)
	wait(1)
	-- the potion still on cooldown as the next fight starts
	G.bags[1].n, G.bags[2].n = 1, 1
	fire("BAG_UPDATE_DELAYED")
	G.itemCD[19013] = 0
	fight(true)
	n = #G.casts
	click(BuffUpForeverRescue)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:19013 | Last Stand>player", "what is ready comes first")
	clean("the key")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- the keys for your health and mana work in a fight only (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11958, 12051), bags = { { 13446, 5 }, { 8008, 1 } }, locale = "enUS",
		before = function(g) g.units.player.hp = 0.1 end })
	wait(1)
	local function press()
		local n = #G.casts
		click(BuffUpForeverRescue)
		click(BuffUpForeverRescue)
		click(BuffUpForeverMana)
		return castsFrom(n)
	end
	is(press(), "", "before a fight: they do nothing, with your health low too")
	expect(saidLast():find("in a fight only", 1, true), "and it says why")
	fight(true)
	is(press(), "item:13446 | Ice Block>player | item:8008", "in a fight: both, from the first press on")
	fight(false)
	is(press(), "", "it is over: nothing again, at once")
	G.itemCD = {}
	G.bags[1].n = 4 -- (your bags change out of a fight: still nothing)
	fire("BAG_UPDATE_DELAYED")
	wait(1)
	is(press(), "", "nor later")
	fight(true)
	expect(press():find("^item:13446"), "the next fight: again")
	clean("the keys out of a fight")

	-- nor while your health is not low
	ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11958), bags = { { 13446, 9 } }, locale = "enUS" })
	local function keys(times)
		local n = #G.casts
		for _ = 1, times do click(BuffUpForeverRescue) end
		return castsFrom(n)
	end
	fight(true)
	is(keys(4), "", "in a fight with full health: no potion, no Ice Block")
	expect(saidLast():find("not low: nothing was used", 1, true), "and it says why")
	do
		local n = #G.casts
		hurt("player", 0.9)
		expect(not mouse(BuffUpForeverRescueButton1) and not mouse(BuffUpForeverRescueButton2), "a click on their places goes to the world")
		is(castsFrom(n), "", "and uses nothing")
		expect(mouse(BuffUpForeverRescueButton1, "LeftButton", "alt"), "with Alt held they take it")
		is(castsFrom(n), "item:13446", "and it is used")
		expect(not mouse(BuffUpForeverRescueButton1), "Alt let go: the world's again")
		G.itemCD = {}
	end
	hurt("player", 0.6)
	is(keys(3), "", "three fifths: still nothing")
	hurt("player", 0.3)
	is(keys(2), "Ice Block>player | item:13446", "the game's low health warning is on: the potion was used with its button, so Ice Block, then round again")
	hurt("player", 0.9)
	is(keys(2), "", "healed in the same fight: nothing again")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("only while it is low", 1, true), "the report says how the key works")
	fight(false)
	wait(1)
	-- a box turns that off
	SlashCmdList.BUFFUPFOREVER("")
	G.itemCD = {}
	ns.db.rescueLow = false
	ns.Rescue.touch()
	fight(true)
	is(keys(2), "item:13446 | Ice Block>player", "with the box off: at any health")
	fight(false)
	wait(1)
	-- a mark above the warning's: the button shows sooner than the warning, the key must work then
	ns.db.rescueLow, ns.db.rescueAt = true, 60
	ns.Rescue.touch()
	G.itemCD = {}
	fight(true)
	hurt("player", 0.5)
	is(keys(1), "item:13446", "your mark at 60%: the key does not wait for the warning")
	fight(false)
	wait(1)
	-- Alt: use it anyway, unless the key itself has Alt in it
	ns.db.rescueAt = 20
	ns.Rescue.touch()
	G.itemCD = {}
	hurt("player", 0.9)
	fight(true)
	local alt = #G.casts
	click(BuffUpForeverRescue, "LeftButton", "alt")
	is(castsFrom(alt), "item:13446", "with Alt held: at any health")
	fight(false)
	wait(1)
	G.itemCD = {}
	G.bindings["ALT-R"] = ns.RESCUE_COMMAND
	fire("UPDATE_BINDINGS")
	fight(true)
	alt = #G.casts
	click(BuffUpForeverRescue, "LeftButton", "alt")
	is(castsFrom(alt), "", "bound to Alt + R: only while your health is low")
	fight(false)
	wait(1)
	G.bindings["ALT-R"] = nil
	fire("UPDATE_BINDINGS")
	-- another addon hides the warning: the key must not wait for it
	LowHealthFrame:SetParent(CreateFrame("Frame"))
	ns.Rescue.touch()
	fight(true)
	is(keys(1), "item:13446", "another addon hid the warning: the key always works")
	fight(false)
	wait(1)
	LowHealthFrame:SetParent(nil)
	G.itemCD = {}
	-- another addon's fault keeps the game from showing it: never a dead key
	ns.db.rescueAt = 20
	ns.Rescue.touch()
	hurt("player", 1)
	fight(true)
	is(keys(2), "", "back to 20%: nothing")
	fire("ADDON_ACTION_BLOCKED", "SomeAddon", "LowHealthFrame:Show()")
	expect(saidLast():find("hold Alt", 1, true), "you are told what helps in this fight")
	fight(false)
	wait(1)
	G.itemCD = {}
	hurt("player", 0.9)
	fight(true)
	is(keys(1), "item:13446", "the warning could not be shown: from the next fight on the key always works")
	clean("the key only while your health is low")
	ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11958), bags = { { 13446, 5 } }, noFlash = true, before = function(g) g.units.player.hp = 0.9 end })
	fight(true)
	local n = #G.casts
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446", "the warning turned off in the game's settings: the key always works")
	clean("no warning")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- a mage's Ice Block: when there is nothing to drink (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11958), bags = { { 13446, 2 } } })
	fight(true)
	wait(0.5)
	is(seen("health"), "", "full health: nothing")
	hurt("player", 0.1)
	is(seen("health"), "item:13446 2", "low: the potion, Ice Block waits")
	click(BuffUpForeverRescueButton1)
	wait(0.5)
	is(seen("health"), "Ice Block", "the potion on cooldown: Ice Block")
	hurt("player", 0.9)
	is(seen("health"), "", "better: unseen again")
	fight(false)
	wait(1)
	G.itemCD = {}
	G.bags[1].n = 1
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "item:13446", "the last potion")
	local n = #G.casts
	click(BuffUpForeverRescue)
	wait(0.5)
	is(seen("health"), "Ice Block", "drunk: Ice Block in its place")
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | Ice Block>player", "the key: the potion, then Ice Block, never both at once")
	fight(false)
	wait(1)
	G.bags = {}
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "Ice Block", "none in the bags: at once")
	n = #G.casts
	click(BuffUpForeverRescue)
	is(castsFrom(n), "Ice Block>player", "and the key casts it")
	clean("Ice Block")
	ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11958), bags = { { 19013, 1 }, { 13446, 1 } } })
	ns.db.rescueFaint = true
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "item:13446", "all through the fight chosen: the potion alone, Ice Block waits")
	click(BuffUpForeverRescueButton1)
	wait(0.5)
	is(seen("health"), "item:19013", "the potion gone: the Healthstone")
	click(BuffUpForeverRescueButton2)
	wait(0.5)
	is(seen("health"), "Ice Block", "both gone: Ice Block")
	ns.Window.toggle(6)
	clean("Ice Block, all through the fight")
	ns, G = newGame({ client = client, class = "MAGE", known = MAGE })
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "", "without the talent: nothing")
	clean("no Ice Block")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- the trinkets you wear: each on a bar of its own, always there (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11958), bags = { { 13446, 9 } }, before = function(g)
		g.equipped[13], g.equipped[14] = 18820, 11122
		g.bindings["R"] = "CLICK BuffUpForeverRescue:LeftButton"
	end })
	wait(0.5)
	local bar, bar2, one = BuffUpForeverTrinketBar1, BuffUpForeverTrinketBar2, BuffUpForeverTrinketButton1
	local function glows(b) return b.glow:IsShown() and (not b.glow.moves or b.glow.ProcStartAnim:IsPlaying() or b.glow.ProcLoop:IsPlaying()) end
	local function there()
		local out = {}
		for i = 1, 2 do
			local b = _G["BuffUpForeverTrinketButton" .. i]
			if b and b:IsVisible() and b._alpha ~= 0 then out[#out + 1] = b.need.item .. (glows(b) and "*" or "") .. (b.icon._grey and "~" or "") end
		end
		return table.concat(out, " | ")
	end
	local function keys(times)
		local n = #G.casts
		for _ = 1, times do click(BuffUpForeverRescue) end
		return castsFrom(n)
	end
	expect((one.glow.moves == true) == (client == "forever"), "the game's glow, where it has one")
	is(there(), "18820", "no fight, full health: the one with a Use: is there, not the carrot")
	expect(not BuffUpForeverRescueBar:IsShown() and one:GetParent() == bar and not bar2:IsShown(), "apart from the rescue buttons")
	local n = #G.casts
	expect(mouse(one), "it takes the click")
	is(castsFrom(n), "item:18820", "and is used, nothing else")
	is(there(), "18820*", "it glows at once")
	expect((not one.glow.moves or one.glow.ProcStartAnim:IsPlaying()) and one.cd._cd ~= nil, "with the burst, and its cooldown on it")
	wait(1)
	expect(not one.glow.moves or one.glow.ProcLoop:IsPlaying(), "then the loop")
	wait(13)
	is(there(), "18820*", "for the 15 seconds its text says")
	wait(1.5)
	is(there(), "18820~", "over: grey for the rest of its cooldown, and still there")
	expect(not (one.glow.moves and one.glow.ProcLoop:IsPlaying()) and (one._alpha or 1) == 1, "nothing plays on, and it is not faint")
	wait(106)
	is(there(), "18820", "ready again")

	-- in a fight
	fight(true)
	wait(0.5)
	is(there(), "18820", "a fight, full health: there")
	is(seen("health"), "", "the rescue buttons are not")
	n = #G.casts
	expect(mouse(one), "it takes the click with full health")
	is(castsFrom(n), "item:18820", "and is used")
	is(there(), "18820*", "and glows in the fight too")
	hurt("player", 0.1)
	is(seen("health"), "item:13446 9", "your health low: the potion, no trinket among the rescue buttons")
	expect(BuffUpForeverRescueButton1.key._text == "R" and (one.key._text or "") == "", "the key's name on the potion")
	is(keys(2), "item:13446 | Ice Block>player", "the key leaves the trinket alone")
	fight(false)
	wait(1)

	-- on the key too
	local function again()
		fight(false)
		wait(1)
		G.itemCD = {}
		ns.Rescue.touch()
		fight(true)
		hurt("player", 0.1)
	end
	ns.db.trinketKey = true
	again()
	is(keys(3), "item:13446 | item:18820 | Ice Block>player", "chosen for the key: after the potion, before Ice Block")
	expect(there():find("18820*", 1, true), "pressed with the key it glows as well")
	fight(false)
	wait(1)
	G.itemCD[13446] = 0
	fight(true)
	is(keys(2), "item:13446 | Ice Block>player", "still on cooldown as the fight starts: no press for nothing")
	-- hidden, it stays on the key
	fight(false)
	wait(130)
	ns.db.trinketWhen = "never"
	again()
	is(there(), "", "hidden: no button")
	is(keys(3), "item:13446 | item:18820 | Ice Block>player", "the key uses it all the same")
	fight(false)
	wait(1)
	G.itemCD = {}
	local worn, bag = GetInventoryItemCooldown, C_Container.GetItemCooldown
	GetInventoryItemCooldown, C_Container.GetItemCooldown = function() end, function() end
	fight(true)
	expect(not keys(3):find("18820", 1, true), "with its cooldown hidden by the game: it knows of its own that it was used")
	GetInventoryItemCooldown, C_Container.GetItemCooldown = worn, bag
	ns.db.trinketWhen = "always"
	fight(false)
	wait(1)
	G.itemCD = {}
	wait(130)

	-- another one put on, both with a Use:
	G.equipped[14] = 19024
	fire("PLAYER_EQUIPMENT_CHANGED", 14, true)
	is(there(), "18820 | 19024", "another one put on: both, at once")
	expect(BuffUpForeverTrinketButton2:GetParent() == bar2 and bar2:IsShown() and one:GetParent() == bar, "each on its own bar")
	local arts = { one.art._tex, BuffUpForeverTrinketButton2.art._tex }
	expect(one.art:IsShown() and arts[1] and arts[2] and arts[1] ~= arts[2], "each in a frame of the game's, not the same one")
	n = #G.casts
	click(BuffUpForeverTrinketButton2)
	is(castsFrom(n), "item:19024", "each uses its own")
	is(there(), "18820 | 19024*", "and only that one glows")

	-- its buff tells better than its text, where the game shows it
	give("player", 23506, { left = 20, dur = 20 })
	fire("UNIT_AURA", "player", {})
	wait(2)
	is(there(), "18820 | 19024*", "its buff is on you")
	take("player", "Aura of Protection")
	fire("UNIT_AURA", "player", {})
	wait(0.5)
	is(there(), "18820 | 19024~", "the shield broke: no glow any more")

	-- taken off
	G.equipped[13] = nil
	fire("PLAYER_EQUIPMENT_CHANGED", 13, false)
	is(there(), "19024~", "one taken off: the other alone")
	n = #G.casts
	G.itemCD = {}
	click(one)
	is(castsFrom(n), "", "its button uses nothing")
	expect(not bar:IsShown() and bar2:IsShown(), "the other one stays in its place")
	G.equipped[14] = nil
	fire("PLAYER_EQUIPMENT_CHANGED", 14, false)
	expect(there() == "" and not bar:IsShown() and not bar2:IsShown(), "none on: no bar")
	G.equipped[13] = 18820
	fire("PLAYER_EQUIPMENT_CHANGED", 13, true)
	wait(20)

	-- when to show, and off
	ns.db.trinketWhen = "combat"
	ns.Buttons.layout()
	is(there(), "", "in a fight only: not now")
	G.itemCD = {}
	fight(true)
	is(there(), "18820", "in one")
	fight(false)
	wait(1)
	is(there(), "", "and gone after it")
	-- each has its own choice
	G.equipped[14] = 19024
	fire("PLAYER_EQUIPMENT_CHANGED", 14, true)
	is(there(), "19024", "the other one is there all the time")
	ns.db.trinketWhen, ns.db.trinket2When = "always", "never"
	ns.Buttons.layout()
	is(there(), "18820", "the lower one hidden, the upper one not")
	fight(true)
	is(there(), "18820", "in a fight too")
	fight(false)
	wait(1)
	expect(table.concat(ns.Core.reportLines(), "\n"):find("Trinket: Talisman of Ephemeral Power (13), Arena Grand Master (14, ", 1, true), "in the report")
	G.equipped[14] = nil
	fire("PLAYER_EQUIPMENT_CHANGED", 14, false)
	ns.db.rescue = false
	ns.Rescue.touch()
	ns.Buttons.layout()
	is(there(), "18820", "the rescue buttons turned off: it stays")
	ns.db.trinketWhen = "never"
	ns.Buttons.layout()
	is(there(), "", "hidden: none")
	click(one)
	fight(true)
	is(there(), "", "in a fight neither")
	fight(false)
	clean("trinkets")
end

print("-- a trinket on a client without the game's glow; one whose text says no time; one the game does not know yet")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE, before = function(g)
		g.equipped[13] = 18820
		ITEMS[18820].was, ITEMS[18820].tip = ITEMS[18820].tip, "Use: Does something."
		local info = C_Texture.GetAtlasInfo
		C_Texture.GetAtlasInfo = function(name) if not name:find("Proc") then return info(name) end end
	end })
	wait(0.5)
	local b = BuffUpForeverTrinketButton1
	expect(b.glow and not b.glow.moves and not b.glow:IsShown(), "the bright edge in its place")
	click(b)
	expect(b.glow:IsShown(), "used: it shows")
	wait(2)
	expect(b.glow:IsShown(), "for a moment")
	wait(1.5)
	expect(not b.glow:IsShown(), "and goes")
	ITEMS[18820].tip = ITEMS[18820].was
	local info, late = ns.Core.itemInfo, true
	ns.Core.itemInfo = function(id) if id == 19024 and late then return nil end return info(id) end
	G.equipped[14] = 19024
	fire("PLAYER_EQUIPMENT_CHANGED", 14, true)
	expect(not BuffUpForeverTrinketButton2, "not known yet: not there")
	late = false
	wait(2.5)
	expect(BuffUpForeverTrinketButton2 and BuffUpForeverTrinketButton2:IsVisible(), "asked again: there")
	ns.Core.itemInfo = info
	clean("a trinket's glow")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- a trinket's frame, and what its tooltip says (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "MAGE", known = MAGE, before = function(g)
		g.equipped[13], g.equipped[14] = 21685, 18820
		UnitFactionGroup = function() return "Horde", "Horde" end
	end })
	wait(0.5)
	local a, b, bar = BuffUpForeverTrinketButton1, BuffUpForeverTrinketButton2, BuffUpForeverTrinketBar1
	local byFile, n = {}, 0
	for _, f in ipairs(ns.TRINKET_FRAMES) do
		expect(not byFile[f.file], "each frame once: " .. f.key)
		byFile[f.file], n = f, n + 1
	end
	is(n, 25, "the 25 of the game")
	is(#ns.Trinkets.frames(), client == "forever" and 25 or 18, "those this client has")
	-- the tooltip: its name and its Use:, not the whole item, which the game would compare with what you wear
	local whole = false
	GameTooltip.SetInventoryItem = function() whole = true end
	GameTooltip.SetItemByID, GameTooltip.SetHyperlink = GameTooltip.SetInventoryItem, GameTooltip.SetInventoryItem
	is(tip(a), "Theka's Last Breath\nUse: Transform all enemies within 10 yds into scarabs, slowing movement speed by 45% for 10 sec. Qiraji and Silithid targets are stunned for 5 sec. (7 Min Cooldown)\nSag tik: göster / gizle",
		"its name and what a click does")
	fight(true)
	expect(not tip(a):find("Sag tik", 1, true), "in a fight there is no menu to speak of")
	fight(false)
	wait(1)
	expect(not whole, "no item in the tooltip: nothing to compare")
	-- random: one of this client's, never the other faction's, two different ones
	local seenArt = {}
	for _ = 1, 200 do
		local before = b.art._tex
		ns.Trinkets.setFrame("trinket", "random")
		if b.art._tex ~= before and a.art._tex ~= before then error("the other one's changed too") end
		ns.Trinkets.setFrame("trinket2", "random")
		local x, y = byFile[a.art._tex], byFile[b.art._tex]
		if not (x and y) or x == y or x.camp == "Alliance" or y.camp == "Alliance" or client == "classic" and (x.new or y.new) then error("a wrong frame") end
		seenArt[x.key], seenArt[y.key] = true, true
	end
	local kinds = 0
	for _ in pairs(seenArt) do kinds = kinds + 1 end
	expect(kinds > 10, "random ones: " .. kinds)
	expect(not a.frame:IsShown() and not a.bg:IsShown() and a.art:IsShown(), "in place of the skin's")
	local was = a.art._tex
	ns.Buttons.layout()
	fight(true)
	fight(false)
	wait(1)
	is(a.art._tex, was, "it stays the same until the next login")
	for _, skin in ipairs({ "cooldown", "game" }) do
		ns.Buttons.setSkin(skin)
		expect(not a.frame:IsShown() and not a.bg:IsShown() and a.art:IsShown() and a.art._tex == was, "another skin for all: they keep their frame")
		ns.Buttons.layout()
		expect(not a.frame:IsShown() and a.art._tex == was, "also with the next layout")
	end
	click(a)
	wait(11)
	expect(a.icon._grey and a.art._grey and not b.art._grey, "on cooldown the frame is grey too")
	-- one you choose
	for _ = 1, 60 do
		ns.Trinkets.setFrame("trinket", "random")
		ns.Trinkets.setFrame("trinket2", "soulcage")
		if a.art._tex == 1589183 then error("the one you chose for the other trinket") end
	end
	expect(b.art._tex == 1589183, "the one you choose, on that trinket alone")
	ns.Trinkets.setFrame("trinket", "soulcage")
	expect(a.art._tex == 1589183 and b.art._tex == 1589183, "or on both")
	local w = bar:GetWidth()
	ns.Trinkets.setFrame("trinket", "none")
	expect(not a.art:IsShown() and a.bg:IsShown() and b.art:IsShown() and BuffUpForeverTrinketBar2:GetWidth() == w, "none: as your buffs' buttons, the other one as it was")
	is(bar:GetWidth(), 2 * 2 + 36, "with no more room than one takes")
	ns.Trinkets.setFrame("trinket", "nonsense")
	expect(a.art:IsShown(), "one this client does not have: a random one")
	clean("a trinket's frame")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- a right click on a trinket: its menu (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "MAGE", known = MAGE, before = function(g) g.equipped[13], g.equipped[14] = 18820, 19024 end })
	wait(0.5)
	local a, b = BuffUpForeverTrinketButton1, BuffUpForeverTrinketButton2
	local open
	MenuResponse = { CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, fill)
		open = { owner = owner, rows = {} }
		local function add(kind) return function(_, text, x, y, data) open.rows[#open.rows + 1] = { kind = kind, text = text, x = x, y = y, data = data } end end
		fill(owner, { CreateTitle = add("title"), CreateRadio = add("radio"), CreateDivider = add("line"), CreateButton = add("button") })
	end }
	local function row(text) for _, r in ipairs(open.rows) do if r.text == text then return r end end end
	local function pick(text) local r = row(text) return r.y(r.data) end
	local n = #G.casts
	click(b, "RightButton")
	is(castsFrom(n), "", "it is not used")
	expect(open and open.owner == b, "the game's menu opens, once for the press and the release")
	local texts = {}
	for _, r in ipairs(open.rows) do texts[#texts + 1] = r.text or "-" end
	is(table.concat(texts, ", "), "Arena Grand Master, Her zaman göster, Savasta göster, Gizle, -, Buff Up Forever ayarlari", "what it offers")
	local r = row("Her zaman göster")
	expect(r.x(r.data) and not row("Gizle").x("never"), "the one chosen now is marked")
	is(pick("Savasta göster"), 4, "a choice closes it")
	wait(0.5)
	expect(ns.db.trinket2When == "combat" and ns.db.trinketWhen == "always" and a:IsVisible() and not b:IsVisible(), "in a fight only: that one goes, the other one stays")
	n = #G.casts
	fight(true)
	expect(b:IsVisible() and a:IsVisible(), "both in the fight")
	open = nil
	click(b, "RightButton")
	expect(open == nil and castsFrom(n) == "", "no menu in a fight, and nothing used")
	fight(false)
	wait(1)
	click(a, "RightButton")
	pick("Gizle")
	wait(0.5)
	expect(not a:IsVisible() and chatHas("Trinket gizlendi (geri: /bu > Acil)"), "hidden, and it says how to get it back")
	-- the settings, and a client without that menu
	ns.db.trinketWhen = "always"
	ns.Buttons.layout()
	click(a, "RightButton")
	row("Buff Up Forever ayarlari").x()
	expect(ns.Window.frame:IsShown() and ns.Window.frame.pages[6]:IsVisible(), "the settings: the Rescue tab")
	ns.Window.toggle(1)
	click(a, "RightButton")
	row("Buff Up Forever ayarlari").x()
	expect(ns.Window.frame.pages[6]:IsVisible(), "from another tab too")
	ns.Window.toggle(6)
	MenuUtil = nil
	click(a, "RightButton")
	expect(ns.Window.frame:IsShown() and ns.Window.frame.pages[6]:IsVisible(), "without the game's menu: the Rescue tab")
	MenuResponse = nil
	clean("a trinket's menu")
end

print("-- the trinkets' own boxes in Edit Mode")
do
	local ns, G = newGame({ class = "MAGE", known = MAGE, before = function(g) g.equipped[13], g.equipped[14] = 18820, 19024 end })
	local bar, bar2, lem = BuffUpForeverTrinketBar1, BuffUpForeverTrinketBar2, ns.LibEditMode
	G.geometry, G.snap = true, false
	G.layouts.activeLayout = 1
	EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
	wait(1.1)
	local function box(f) local b = ns.Snap.box(f) return math.floor((b.l + b.r) / 2 + 0.5) .. " " .. math.floor(b.b + 0.5) end
	local function saved() return ns.db.places.layouts and ns.db.places.layouts[lem:GetActiveLayoutName()] or ns.db.places end
	-- (its first place: beside yours, level with it)
	local mine, half = ns.Snap.box(BuffUpForeverBar), (36 + 5) * 7 / 2
	local b, b2 = ns.Snap.box(bar), ns.Snap.box(bar2)
	expect(b.l > (mine.l + mine.r) / 2 + half and b2.r < UIParent:GetWidth() and b.b < mine.t and b.t > mine.b, "at first beside a row of seven of your buffs")
	local i1, i2 = ns.Snap.box(BuffUpForeverTrinketButton1), ns.Snap.box(BuffUpForeverTrinketButton2)
	expect(math.abs(b2.b - b.b) < 0.5 and i2.l - i1.r > 100, "side by side, room for a frame between them")
	EditModeManagerFrame:Show()
	expect(bar.lem and lem.frameSelections[bar] and bar:IsShown() and bar2.lem and lem.frameSelections[bar2] and bar2:IsShown(), "a box for each")
	expect(not mouse(BuffUpForeverTrinketButton1), "a click there uses none")
	local names = {}
	for _, x in ipairs(lem.frameSettings[bar]) do names[#names + 1] = x.name end
	is(table.concat(names, ", "), "Ne zaman görünsün, Çerçeve, Skin, Boyut", "with its own settings")
	local when = {}
	for _, x in ipairs(lem.frameSettings[bar2][1].values) do when[#when + 1] = x.text end
	is(table.concat(when, ", "), "Her zaman göster, Savasta göster, Gizle", "when: these three")
	local still, sel = box(bar2), lem.frameSelections[bar]
	bar:SetMovable(true)
	sel._OnDragStart(sel)
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", 300, 600)
	sel._OnDragStop(sel)
	is(box(bar), "300 600", "put elsewhere")
	is(box(bar2), still, "the other one stays")
	expect(saved().trinket and not saved().trinket2 and not saved().rescue and not saved().mine, "saved for it alone")
	sel = lem.frameSelections[bar2]
	bar2:SetMovable(true)
	sel._OnDragStart(sel)
	bar2:ClearAllPoints()
	bar2:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", 900, 200)
	sel._OnDragStop(sel)
	expect(box(bar2) == "900 200" and box(bar) == "300 600" and saved().trinket2, "and goes where you put it")
	ns.Buttons.setShare("trinket", 1.5)
	expect(ns.db.trinketSize ~= 1 and ns.db.trinket2Size == 1 and ns.db.scale == 1 and ns.db.rescueSize == 1 and bar:GetScale() > bar2:GetScale(), "its own size")
	lem.frameSettings[bar][2].set(nil, "gears")
	expect(ns.db.trinketFrame == "gears" and ns.db.trinket2Frame == "random" and BuffUpForeverTrinketButton1.art._tex == 774879, "its own frame")
	lem.frameSettings[bar][1].set(nil, "never")
	ns.Buttons.layout()
	expect(ns.db.trinketWhen == "never" and ns.db.trinket2When == "always" and bar:IsShown(), "hidden: Edit Mode shows it all the same")
	expect(BuffUpForeverTrinketButton1._alpha == 0.4 and (BuffUpForeverTrinketButton2._alpha or 1) == 1, "faint")
	EditModeManagerFrame:Hide()
	wait(1)
	expect(not bar:IsShown() and bar2:IsShown(), "and gone with Edit Mode, the other one not")
	EditModeManagerFrame:Show()
	lem.frameSettings[bar][1].set(nil, "combat")
	ns.Buttons.layout()
	expect(BuffUpForeverTrinketButton1._alpha == 1 and bar:IsShown(), "in a fight only: not faint")
	G.equipped[13], G.equipped[14] = nil, nil
	fire("PLAYER_EQUIPMENT_CHANGED", 13, false)
	expect(bar:IsShown() and bar.ghost:IsShown(), "none on: an empty slot, to be moved")
	EditModeManagerFrame:Hide()
	wait(1)
	expect(not bar:IsShown() and not bar.ghost:IsShown(), "gone with Edit Mode")
	clean("the trinkets' box")
end

print("-- the rescue key's name: on the first button that key uses")
do
	local ns, G = newGame({ class = "PALADIN", known = { 633, 19750, 635 }, before = function(g) g.bindings["R"] = "CLICK BuffUpForeverRescue:LeftButton" end })
	fight(true)
	hurt("player", 0.1)
	is(seen("health") .. " + " .. seen("heal"), "Lay on Hands + Flash of Light", "no potion: Lay on Hands, and Flash of Light on you once, not twice")
	expect(BuffUpForeverRescueButton1.key._text == "" and BuffUpForeverRescueButton2.key._text == "R", "which the key never casts: its name is on Flash of Light")
	clean("the key's name")
end

print("-- which Healthstone: by what its text says (WoW Forever's numbers)")
do
	local ns, G = newGame({ class = "ROGUE", bags = { { 19012, 1 }, { 9421, 1 } }, before = function()
		ITEMS[19012] = { name = "Major Healthstone", spell = 23475, tip = "Use: Instantly restores 1650 life." }
		ITEMS[9421] = { name = "Major Healthstone", spell = 23475, tip = "Use: Instantly restores 1800 life." }
	end })
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "item:9421", "the one that gives more, though a talent made the other")
	clean("which Healthstone")
end

print("-- what your level can use")
do
	local ns, G = newGame({ class = "ROGUE", level = 30, bags = { { 1710, 1 }, { 13446, 1 } }, before = function() ITEMS[13446].level = 45 end })
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "item:1710", "not the Major one")
	ITEMS[13446].level = nil
	G.units.player.dead = true
	fire("UNIT_HEALTH", "player")
	wait(0.5)
	is(seen("health"), "", "dead: nothing")
	clean("level")
end

print("-- a mage's mana: the gem, then Evocation")
for _, client in ipairs({ "forever", "classic" }) do
	local ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 11426, 12051), bags = { { 8007, 1 }, { 8008, 1 }, { 13446, 1 } }, locale = "enUS" })
	G.mana = client == "classic" and { 1000, 1000 } or nil
	G.pool = { 1000, 1000 }
	local function mana(v)
		G.pool[1] = v
		if G.mana then G.mana[1] = v end
		fire("UNIT_POWER_UPDATE", "player", "MANA")
	end
	fight(true)
	wait(0.5)
	is(seen("mana") .. seen("health"), "", client .. ": full, nothing")
	mana(90)
	is(seen("mana"), "item:8008", "9%: the best gem")
	mana(30)
	is(seen("mana"), "item:8008 | Evocation", "gone: Evocation beside it")
	expect(seen("health") == "", "your health is fine: no potion")
	mana(90)
	click(BuffUpForeverManaButton1)
	wait(0.5)
	is(seen("mana"), "Evocation", "the gem used up: Evocation at 10% already")
	local n = #G.casts
	mouse(BuffUpForeverManaButton2)
	is(castsFrom(n), "", "one click on it: not yet")
	expect(saidLast():find("click again", 1, true), "and you are told")
	mouse(BuffUpForeverManaButton2)
	is(castsFrom(n), "Evocation>player", "the second casts it")
	-- while it goes on nothing of ours for mana, nor the one key, breaks it off
	G.channel = "Evocation"
	n = #G.casts
	click(BuffUpForeverNext)
	click(BuffUpForeverMana)
	mouse(BuffUpForeverManaButton2)
	mouse(BuffUpForeverManaButton2)
	is(castsFrom(n), "", "Evocation goes on")
	G.channel = nil
	click(BuffUpForeverNext)
	click(BuffUpForeverNext)
	is(castsFrom(n), "Arcane Intellect>player | Ice Barrier>player", "it is over: the one key goes on with its turn")
	fight(false)
	wait(1)
	clean("mana")
end

print("-- the key for your mana")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 12051), bags = { { 8008, 1 } } })
	fight(true)
	click(BuffUpForeverMana)
	is(castsFrom(0), "item:8008", "first the gem")
	click(BuffUpForeverMana)
	is(castsFrom(1), "Evocation>player", "then Evocation")
	clean("the mana key")

	-- a press too many with your mana full wastes neither
	local function start(o)
		o.class, o.locale, o.known = "MAGE", "enUS", plus(MAGE, 12051)
		local ns, G = newGame(o)
		G.pool = { 4000, 4000 }
		local function keys(times)
			local n = #G.casts
			for _ = 1, times do click(BuffUpForeverMana) end
			return castsFrom(n)
		end
		return ns, G, keys
	end
	local keys
	ns, G, keys = start({ bags = { { 8008, 3 } } })
	fight(true)
	is(keys(5), "", "full: the game refuses the gem, and Evocation waits for that")
	G.pool[1] = 300
	is(keys(1), "item:8008", "low: the gem")
	is(keys(1), "Evocation>player", "the next press: Evocation")
	fight(false)
	wait(1)
	G.itemCD = {}
	G.pool[1] = 4000
	fight(true)
	is(keys(3), "", "the next fight starts anew: full, nothing")
	-- the gem used with its button once the key was pressed: the key knows
	G.pool[1] = 300
	click(BuffUpForeverManaButton1)
	is(keys(1), "Evocation>player", "the gem used with its button: the key goes on to Evocation")
	fight(false)
	wait(1)
	-- used before the first press: the key cannot know, and says so
	G.itemCD = {}
	fight(true)
	click(BuffUpForeverManaButton1)
	wait(1)
	is(keys(1), "", "used before the key was ever pressed: it stays at the gem")
	expect(saidLast():find("cast Evocation with its button", 1, true), "and tells you where Evocation is")
	clean("the mana key, full mana")

	-- no gem to go first: a second press
	ns, G, keys = start({ bags = {} })
	G.pool[1] = 100
	fight(true)
	is(keys(1), "", "no gem: the first press does nothing")
	expect(saidLast():find("press again for Evocation", 1, true), "and says so")
	is(keys(1), "Evocation>player", "the second casts it")
	fight(false)
	wait(1)
	-- as you chose
	ns.db.evoKey = "never"
	fight(true)
	is(keys(3), "", "Evocation never on the key, no gem: nothing")
	expect(saidLast():find("No mana gem to use", 1, true), "and it says why")
	fire("UNIT_POWER_UPDATE", "player", "MANA")
	is(seen("mana"), "Evocation", "its button is there all the same")
	fight(false)
	wait(1)
	G.bags[1] = { id = 8008, n = 2 }
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	is(keys(3), "item:8008", "with a gem: only that")
	fight(false)
	wait(1)
	G.itemCD, ns.db.evoKey = {}, "turn"
	G.pool[1] = 4000
	fight(true)
	is(keys(2), "Evocation>player", "every second press: also with your mana full, as you chose")
	clean("Evocation on the key")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- the abilities you add to the rescue buttons (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PALADIN", race = "Scourge", level = 16, known = { 498, 1022, 853, 633, 19750, 7744, 585, 591, 20577 }, locale = "enUS",
		bags = { { 13446, 5 } }, party = { { name = "Wolf", class = "WARRIOR", foe = true }, { name = "Ali", class = "PRIEST" } } })
	local function chatLast() return G.chat[#G.chat] or "" end
	expect(ns.db.savers == nil, "nothing chosen yet")
	hurt("player", 0.1)
	fight(true)
	wait(0.5)
	is(seen("health"), "item:13446 5", "the potion first")
	local n = #G.casts
	click(BuffUpForeverRescue)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | Flash of Light>player | Flash of Light>player", "the key leaves your abilities out at first")
	wait(0.5)
	is(seen("health"), "Divine Protection", "the potion drunk, until you choose: the first one of your class that you know")
	n = #G.casts
	G.target = "party2" -- (a friend)
	click(BuffUpForeverRescueButton2)
	is(castsFrom(n), "Divine Protection>player", "its button casts it on you, whoever your target is")
	G.target = nil
	wait(0.5)
	is(seen("health"), "Lay on Hands", "the shield used: Lay on Hands, last of all")
	fight(false)
	wait(1)

	ns.Window.toggle(6)
	local page = ns.Window.frame.pages[6]
	local function row()
		local out = {}
		for _, b in ipairs(page.savers) do
			if b:IsShown() then out[#out + 1] = b.saver and b.saver.name .. (b.place._text ~= "" and " " .. b.place._text or "") or "+" end
		end
		return table.concat(out, ", ")
	end
	is(row(), "Divine Protection 1, Blessing of Protection, Hammer of Justice, Will of the Forsaken, +", "the tab: those of your class and your race that you know, then an empty place")
	click(page.savers[3])
	click(page.savers[2])
	is(row(), "Divine Protection 1, Blessing of Protection 3, Hammer of Justice 2, Will of the Forsaken, +", "a click adds one, they keep their places here")
	is(table.concat(ns.db.savers, " "), "498 853 1022", "kept in the order you chose")
	G.held = 591 -- (its second rank, from the spellbook)
	page.savers[5]._OnReceiveDrag(page.savers[5])
	expect(G.held == nil, "taken from the pointer")
	is(row(), "Divine Protection 1, Blessing of Protection 3, Hammer of Justice 2, Will of the Forsaken, Smite 4, +", "any other spell can be dropped there")
	click(page.savers[4])
	expect(chatLast():find("4 abilities at most", 1, true) and #ns.db.savers == 4, "a fifth is refused, and it says why")
	G.held = 7744
	click(page.savers[4])
	expect(#ns.db.savers == 4 and chatLast():find("at most", 1, true), "dropped on one: the same")
	G.held = 633
	click(page.savers[6])
	expect(chatLast():find("Lay on Hands is among the rescue buttons already", 1, true), "one that is there anyway: said so")
	G.cursor = 13446
	click(page.savers[6])
	expect(chatLast():find("Drag a spell here", 1, true) and G.cursor == 13446, "an item is no spell, and stays on the pointer")
	G.cursor = nil
	click(page.savers[6])
	expect(chatLast():find("Drag a spell here", 1, true), "a click on the empty place says what it is for")
	expect(tip(page.savers[1]):find("take it off", 1, true) and tip(page.savers[4]):find("add it to", 1, true) and tip(page.savers[6]):find("Drag a spell here", 1, true), "the tooltips")
	wait(1)

	G.itemCD = {}
	wait(60) -- (Forbearance)
	fight(true)
	wait(0.5)
	is(seen("health"), "item:13446 4", "in a fight: the potion")
	G.itemCD[13446] = G.clock + 120
	wait(0.5)
	is(seen("health"), "Divine Protection | Hammer of Justice | Blessing of Protection | Smite", "on cooldown: your abilities, in your order, Lay on Hands waits")
	n = #G.casts
	click(BuffUpForeverRescueButton3)
	is(castsFrom(n), "", "the Hammer with no enemy targeted: not on you")
	G.target = "party1"
	click(BuffUpForeverRescueButton3)
	click(BuffUpForeverRescueButton5)
	is(castsFrom(n), "Hammer of Justice>party1 | Smite>party1", "at your target, one you dropped too")
	-- Forbearance: after one shield the game lets you cast none of the others for a minute
	click(BuffUpForeverRescueButton4)
	is(castsFrom(n + 2), "Blessing of Protection>player", "a shield")
	wait(2)
	is(seen("health"), "Hammer of Justice | Smite | Lay on Hands", "the other shield goes with it, Lay on Hands comes; the Hammer does not hold it up")
	wait(60)
	is(seen("health"), "Divine Protection | Hammer of Justice | Blessing of Protection | Smite", "a minute later: the shields again")
	-- from your action bars, on someone else: no Forbearance on you
	G.itemCD[13446] = G.clock + 120
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", "bar", 1022)
	wait(2)
	is(seen("health"), "Divine Protection | Hammer of Justice | Blessing of Protection | Smite", "Blessing of Protection from your bars, for someone else: your shields stay")
	fight(false)
	wait(1)

	click(page.savers[5])
	is(row(), "Divine Protection 1, Blessing of Protection 3, Hammer of Justice 2, Will of the Forsaken, +", "one you dropped goes with a click")
	page.saverKey._checked = true
	page.saverKey._OnClick(page.saverKey)
	expect(ns.db.saverKey == true, "the box beside them: on the key too")
	G.itemCD = {}
	fight(true)
	n = #G.casts
	for _ = 1, 4 do click(BuffUpForeverRescue) end
	is(castsFrom(n), "item:13446 | Flash of Light>player | Divine Protection>player | Hammer of Justice>party1 | Blessing of Protection>player", "the key: the potion with your heal, then yours in turn")
	fight(false)
	wait(61)
	G.cdOf, G.cdStart, G.cdDur = "Divine Protection", G.clock, 300
	G.itemCD = {}
	ns.Rescue.touch()
	fight(true)
	n = #G.casts
	click(BuffUpForeverRescue)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | Flash of Light>player | Hammer of Justice>party1", "one still on cooldown as the fight starts: the key passes it over")
	wait(1.5)
	is(seen("health"), "Hammer of Justice | Blessing of Protection", "nor is its button there")
	fight(false)
	wait(1)
	G.cdOf, G.cdStart, G.cdDur = nil, nil, nil

	for _ = 1, 3 do -- (none at all)
		for _, b in ipairs(page.savers) do
			if b.saver and ns.Rescue.saverPlace(b.saver.id) then click(b) break end
		end
	end
	is(#ns.db.savers, 0, "all taken off")
	fight(true)
	wait(0.5)
	expect(not seen("health"):find("Divine Protection", 1, true), "then none comes, the first one neither")
	fight(false)
	wait(1)
	ns.db.savers = nil
	G.known[642] = true
	fire("SPELLS_CHANGED")
	wait(1)
	is(row(), "Divine Shield 1, Divine Protection, Blessing of Protection, Hammer of Justice, Will of the Forsaken, +", "nothing chosen and a better one learned: that one")
	ns.db.rescue = false
	ns.Window.refresh()
	expect(not page.savers[1].on:IsShown() and page.savers[1].icon._grey, "with the rescue buttons off: grey")
	clean("your abilities")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- a paladin with four abilities, there all through the fight: what is on the screen (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PALADIN", race = "Scourge", known = { 633, 19750, 853, 7744, 498, 1022 }, bags = { { 13446, 3 }, { 19013, 1 } },
		locale = "enUS", before = function(g)
			g.units.player.hp = 0.79
			g.target = "player"
			g.bindings["ALT-SPACE"] = "CLICK BuffUpForeverRescue:LeftButton"
		end })
	ns.db.savers, ns.db.rescueFaint = { 853, 7744, 498, 1022 }, true
	ns.Rescue.touch()
	fight(true)
	local function all() -- all one can see, and what is only pale of it
		wait(0.5)
		local pale = {}
		for _, row in pairs(ns.Rescue.rows) do
			for _, c in ipairs(row) do if c.host._alpha * c.b._alpha > 0 and c.host._alpha * c.b._alpha < 1 then pale[#pale + 1] = c.b._name end end
		end
		is(table.concat(pale, ", "), "", "none is pale")
		return seen("health") .. " + " .. seen("heal")
	end
	local function named()
		local out = {}
		for _, c in ipairs(ns.Rescue.rows.health) do if c.b._alpha == 1 and (c.b.key._text or "") ~= "" then out[#out + 1] = c.need.key end end
		return table.concat(out, ", ")
	end
	is(all(), "item:13446 3 + Flash of Light", "79%: the potion alone, of all eight, and the heal")
	is(named(), "potion", "the key's name on it")
	-- no gap between those that stay: the heal, then the potion
	local cells = ns.Rescue.rows
	expect(cells.health[1].col == cells.heal[#cells.heal].col + 1, "the potion right beside the heal")
	hurt("player", 0.15)
	expect(cells.health[1].b.glow._alpha == 1, "low: it glows")
	click(BuffUpForeverRescue)
	is(all(), "item:19013 + Flash of Light", "the potion drunk: the Healthstone")
	is(named(), "stone", "with the key's name")
	click(BuffUpForeverRescue)
	is(all(), "Hammer of Justice | Will of the Forsaken | Divine Protection | Blessing of Protection + Flash of Light", "that used: the shields and the others you chose")
	click(BuffUpForeverRescueButton5)
	is(G.casts[#G.casts], "Divine Protection>player", "a shield")
	is(all(), "Hammer of Justice | Will of the Forsaken | Lay on Hands + Flash of Light", "after it: Lay on Hands, the last")
	fight(false)
	clean("the line of a paladin")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- there all through the fight: what one sees takes a click, what one does not see casts nothing (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PALADIN", race = "Scourge", known = { 633, 19750, 19939, 853, 7744, 498, 1022 }, bags = { { 13446, 3 }, { 19013, 1 } },
		locale = "enUS", before = function(g)
			g.bindings["ALT-SPACE"] = "CLICK BuffUpForeverRescue:LeftButton"
			g.units.boss = { name = "Boss", foe = true, auras = {} }
			g.target = "boss"
		end })
	ns.db.savers, ns.db.rescueFaint = { 853, 7744, 498, 1022 }, true
	ns.Rescue.touch()
	-- a click on each place: { what those seen cast, what the others cast }
	local function each()
		wait(0.5)
		local dead, unseen = {}, {}
		for _, row in ipairs({ "health", "heal" }) do
			for _, c in ipairs(ns.Rescue.rows[row]) do
				local sees = c.host._alpha > 0 and c.b._alpha > 0
				if sees and (c.b._mouse == false or c.lid:IsVisible()) then dead[#dead + 1] = c.b._name end
				if not sees then
					local n = #G.casts
					if mouse(c.b) or #G.casts > n then unseen[#unseen + 1] = c.b._name end
				end
			end
		end
		is(table.concat(dead, ", "), "", "none is seen and dead")
		is(table.concat(unseen, ", "), "", "none is unseen and takes a click")
	end
	hurt("player", 1)
	fight(true)
	each()
	local n = #G.casts
	expect(mouse(BuffUpForeverHeal1), "100%, an enemy as your target: the heal takes a click")
	is(castsFrom(n), "Flash of Light>player", "and heals you")
	hurt("player", 0.79)
	each()
	n = #G.casts
	click(BuffUpForeverRescue)
	is(castsFrom(n), "", "79%: the key, pressed unseeing, still spends nothing")
	expect(mouse(BuffUpForeverRescueButton1), "a click on the potion one sees")
	is(castsFrom(n), "item:13446", "drinks it")
	each()
	n = #G.casts
	expect(not mouse(BuffUpForeverRescueButton1), "its place, empty now")
	expect(mouse(BuffUpForeverRescueButton2), "the Healthstone in its turn")
	is(castsFrom(n), "item:19013", "used, and no more")
	each()
	mouse(BuffUpForeverRescueButton5)
	is(G.casts[#G.casts], "Divine Protection>player", "a shield")
	each()
	-- the box changed in a fight: nothing one sees is dead until the next one
	ns.db.rescueFaint = false
	each()
	fight(false)
	wait(1)
	G.itemCD = {}
	ns.Rescue.touch()
	hurt("player", 0.9)
	fight(true)
	ns.db.rescueFaint = true
	each()
	hurt("player", 0.1)
	each()
	-- nothing left for a button as the fight ends: no lid stays in its place
	ns.db.savers, G.bags = {}, {}
	fire("BAG_UPDATE_DELAYED")
	fight(false)
	wait(1)
	fight(true)
	wait(0.5)
	local left = {}
	for i = 1, 8 do
		local b = _G["BuffUpForeverRescueButton" .. i]
		for f in pairs(b and not b:IsVisible() and rawget(b, "_hung") or {}) do if rawget(f, "_mouse") == true and f:IsVisible() then left[#left + 1] = b._name end end
	end
	is(table.concat(left, ", "), "", "a button gone takes its lid along")
	EditModeManagerFrame:Show()
	wait(0.5)
	for _, c in ipairs(ns.Rescue.rows.health) do expect(not c.lid:IsShown(), "none in Edit Mode") end
	EditModeManagerFrame:Hide()
	fight(false)
	clean("seen, and it takes a click (" .. client .. ")")
end

print("-- a warrior's stance, a class with nothing else, a druid's bear, a warlock's Voidwalker")
do
	local ns, G = newGame({ class = "WARRIOR", known = { 871, 71, 2457 }, locale = "enUS", before = function(g) g.stance = 1 g.units.player.hp = 0.1 end })
	fight(true)
	wait(0.5)
	is(seen("health"), "Shield Wall", "Shield Wall")
	local n = #G.casts
	click(BuffUpForeverRescueButton1)
	click(BuffUpForeverRescueButton1)
	is(castsFrom(n), "Defensive Stance>player | Shield Wall>player", "the first press takes the stance, the second casts it")
	fight(false)
	ns.Window.toggle(6)
	expect(tip(ns.Window.frame.pages[6].savers[1]):find("It wants Defensive Stance", 1, true), "its tooltip says so")
	clean("a stance")

	ns, G = newGame({ class = "ROGUE", known = { 5277, 1856 }, before = function(g) g.units.player.hp = 0.1 end })
	fight(true)
	wait(0.5)
	is(seen("health"), "Evasion", "a rogue has a rescue button of its own now")
	is(BuffUpForeverRescueButton1.key._text or "", "", "no key's name on it: the key leaves it out")
	fight(false)
	clean("a rogue")

	ns, G = newGame({ class = "DRUID", known = { 5487 } })
	local function names()
		local out = {}
		for _, s in ipairs(ns.Rescue.savers()) do out[#out + 1] = s.name end
		return table.concat(out, ", ")
	end
	is(names(), "Bear Form", "the bear a druid knows")
	G.known[9634] = true
	fire("SPELLS_CHANGED")
	is(names(), "Dire Bear Form", "the better one takes its place")
	ns.Rescue.pickSaver(9634, true)
	hurt("player", 0.1)
	fight(true)
	n = #G.casts
	click(BuffUpForeverRescueButton1)
	G.stance = 1
	click(BuffUpForeverRescueButton1)
	is(castsFrom(n), "Dire Bear Form>player", "a second press does not leave it")
	fight(false)
	clean("a druid")

	-- what a fight does not let you cast on Classic Era; WoW Forever's own talent
	for client, want in pairs({ forever = "Freezing Trap, Shadowmeld", classic = "" }) do
		ns, G = newGame({ client = client, class = "HUNTER", known = { 1499, 20580 } })
		is(names(), want, "a trap and Shadowmeld (" .. client .. ")")
	end
	ns, G = newGame({ class = "PALADIN", known = { 498, 1311015 } })
	is(names(), "Templar's Bulwark, Divine Protection", "a paladin's talent on WoW Forever")
	expect(ns.Rescue.saverPlace(1311015) == 1, "it comes before Divine Protection")

	-- from a pet's bar
	ns, G = newGame({ class = "WARLOCK", known = { 6358 }, locale = "enUS" })
	ns.Window.toggle(6)
	local slots = ns.Window.frame.pages[6].savers
	G.heldPet = 3 -- (Follow)
	click(slots[1])
	expect(ns.db.savers == nil and G.chat[#G.chat]:find("Drag a spell here", 1, true), "a pet's command is no spell")
	G.heldPet = 6358
	click(slots[1])
	is(names(), "Seduction", "a pet's spell can be dropped too")
	expect(slots[1].saver and slots[1].place._text == "1", "and is a button")
	clean("a pet's spell")

	-- what the lists hold: none that is a button anyway, and none twice
	for class, list in pairs(ns.SAVERS) do
		local has = {}
		for _, h in ipairs(ns.SELF_HEALS[class] or {}) do for _, id in ipairs(h.ranks) do has[id] = true end end
		for _, e in ipairs(list) do
			for i, id in ipairs(e.ranks) do
				if has[id] then error(class .. " has " .. id .. " twice") end
				has[id] = true
				if i > 1 and id < e.ranks[i - 1] then error(class .. ": the ranks of " .. e.ranks[1] .. " are not in order") end
			end
		end
	end
	expect(true, "every class's list")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- a healer: the target, the focus, you (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PRIEST", known = HEALER, bags = { { 13446, 1 } }, party = { { name = "Ali", class = "WARRIOR" }, { name = "Veli", class = "MAGE" } } })
	G.units.boss = { name = "Boss", foe = true, auras = {} }
	G.target, G.focus = "party1", "party2"
	fight(true)
	wait(0.5)
	is(seen("heal"), "", "nobody hurt: nothing")
	hurt("party1", 0.45)
	fire("UNIT_HEALTH", "target")
	is(seen("heal"), "Flash Heal", "the target under half: the fastest heal")
	expect(BuffUpForeverHeal1.label._text == "Ali", "with the name of whom it goes to")
	local n = #G.casts
	click(BuffUpForeverHeal1)
	is(castsFrom(n), "Flash Heal>party1", "a press heals the target, once")
	G.target = "boss"
	fire("PLAYER_TARGET_CHANGED")
	is(seen("heal"), "", "the boss is your target and the focus is well")
	hurt("party2", 0.3)
	fire("UNIT_HEALTH", "focus")
	is(seen("heal"), "Flash Heal", "the focus is hurt")
	n = #G.casts
	click(BuffUpForeverHeal1)
	is(castsFrom(n), "Flash Heal>party2", "with an enemy as your target the focus is healed")
	G.focus = nil
	fire("PLAYER_FOCUS_CHANGED")
	n = #G.casts
	click(BuffUpForeverHeal1)
	is(castsFrom(n), "Flash Heal>player", "neither: you")
	hurt("player", 0.1)
	is(seen("health") .. " + " .. seen("heal"), "item:13446 + Flash Heal", "your own health low: the potion, and Flash Heal, which goes to you, once")
	G.bags = {}
	fire("BAG_UPDATE_DELAYED")
	wait(0.5)
	is(seen("health"), "Desperate Prayer", "nothing to drink: Desperate Prayer")
	G.target = "party1"
	fire("PLAYER_TARGET_CHANGED")
	is(seen("health"), "Desperate Prayer | Flash Heal", "the heals go to someone else: Flash Heal on you has its own button")
	clean("a healer")
end

print("-- too little mana: a lower rank")
do
	local ns, G = newGame({ class = "PRIEST", known = HEALER, party = { { name = "Ali", class = "WARRIOR" } } })
	G.costs, G.pool, G.target = COSTS, { 1000, 1000 }, "party1"
	fight(true)
	hurt("party1", 0.2)
	fire("UNIT_HEALTH", "target")
	wait(0.5)
	is(seen("heal"), "Flash Heal", "enough mana: the highest")
	click(BuffUpForeverHeal1)
	is(castsFrom(0), "Flash Heal>party1", "and it is cast")
	G.pool[1] = 300
	wait(0.5)
	is(seen("heal"), "Flash Heal R4", "300 mana: the rank you can pay for, in a place of its own")
	click(BuffUpForeverHeal1R2)
	is(castsFrom(1), "Flash Heal(Rank 4)>party1", "a click casts it")
	click(BuffUpForeverHeal1, "LeftButton", "shift")
	is(castsFrom(2), "Flash Heal(Rank 4)>party1", "and so does the key with Shift")
	G.pool[1] = 130
	wait(0.5)
	is(seen("heal"), "Flash Heal R1", "130: the lowest")
	click(BuffUpForeverHeal1, "LeftButton", "ctrl")
	is(castsFrom(3), "Flash Heal(Rank 1)>party1", "with Ctrl")
	G.pool[1] = 20
	wait(0.5)
	is(seen("heal"), "Flash Heal~", "no mana for any: the first one, paler")
	click(BuffUpForeverHeal1)
	expect(#G.casts == 4, "nothing comes of it")
	-- your own health: the same
	G.pool[1] = 300
	hurt("player", 0.1)
	wait(0.5)
	is(seen("health"), "Desperate Prayer | Flash Heal R4", "your own heal too")
	fight(false)
	wait(1)
	-- a key that has Shift in it itself: the highest rank, not the one Shift stands for
	G.pool[1] = 1000
	G.bindings["SHIFT-R"] = ns.healCommand(1)
	fire("UPDATE_BINDINGS")
	fight(true)
	local n = #G.casts
	click(BuffUpForeverHeal1, "LeftButton", "shift")
	is(castsFrom(n), "Flash Heal>party1", "bound to Shift + R: the highest rank")
	click(BuffUpForeverHeal1, "LeftButton", "ctrl")
	is(castsFrom(n + 1), "Flash Heal(Rank 1)>party1", "Ctrl still the lowest")
	clean("a lower rank")
end

print("-- which heals: your choice")
do
	local ns, G = newGame({ class = "PRIEST", known = HEALER })
	local R = ns.Rescue
	expect(R.picked("flash") and not R.picked("greater") and not R.picked("heal"), "until you choose: the fastest")
	R.pick("greater", true)
	ns.Rescue.touch()
	wait(1.5)
	expect(R.picked("flash") and R.picked("greater"), "one more: the first stays")
	G.bindings["F"] = ns.healCommand(2)
	fire("UPDATE_BINDINGS")
	fight(true)
	wait(0.5)
	hurt("player", 0.3)
	is(seen("heal"), "Flash Heal | Greater Heal", "two buttons")
	expect(BuffUpForeverHeal2.key._text == "F", "with its key on it")
	click(BuffUpForeverHeal2)
	is(castsFrom(0), "Greater Heal>player", "each casts its own")
	fight(false)
	R.pick("flash", false)
	ns.Rescue.touch()
	wait(1.5)
	click(BuffUpForeverHeal1)
	is(G.casts[#G.casts], "Greater Heal>player", "out of a fight the key works too, and the first button is the one left")
	clean("your choice")
end

print("-- a druid in bear form, a paladin, a warlock")
do
	local ns, G = newGame({ class = "DRUID", known = { 8936, 8938, 22842 } })
	fight(true)
	hurt("player", 0.1)
	is(seen("health") .. seen("heal"), "Regrowth", "a druid: Regrowth, on you, once")
	G.stance = 1
	fire("UPDATE_SHAPESHIFT_FORM")
	is(seen("health"), "Regrowth", "a bear: that button comes back for it")
	expect(BuffUpForeverRescueButton1.icon._tex == "i22842", "a bear: Frenzied Regeneration's icon")
	click(BuffUpForeverRescueButton1)
	is(castsFrom(0), "Frenzied Regeneration>player", "and that is cast, the form is kept")
	G.stance = 0
	click(BuffUpForeverRescueButton1)
	is(castsFrom(1), "Regrowth>player", "out of it the heal")
	G.stance = 1
	click(BuffUpForeverRescue)
	is(castsFrom(2), "Frenzied Regeneration>player", "the key as well")
	clean("a druid")
	ns, G = newGame({ class = "PALADIN", known = { 19750, 19939, 633, 2800 } })
	fight(true)
	hurt("player", 0.1)
	is(seen("health") .. " | " .. seen("heal"), "Lay on Hands | Flash of Light", "a paladin: both")
	click(BuffUpForeverRescue)
	is(castsFrom(0), "Flash of Light>player", "the key leaves Lay on Hands to its own button")
	click(BuffUpForeverRescueButton1)
	is(castsFrom(1), "Lay on Hands>player", "which casts it")
	clean("a paladin")
	ns, G = newGame({ class = "WARLOCK", known = { 6789 }, bags = { { 19013, 1 } } })
	G.units.boss = { name = "Boss", foe = true, auras = {} }
	fight(true)
	hurt("player", 0.1)
	click(BuffUpForeverRescueButton2)
	is(castsFrom(0), "", "a warlock's Death Coil: no enemy, no cast")
	G.target = "boss"
	click(BuffUpForeverRescueButton2)
	is(castsFrom(0), "Death Coil>boss", "on your enemy")
	clean("a warlock")
end

print("-- what is not seen does not take the mouse's clicks")
for _, client in ipairs({ "forever", "classic" }) do
	local function on(row, ns)
		local t = {}
		for _, c in ipairs(ns.Rescue.rows[row]) do if c.b:IsVisible() and c.b._mouse ~= false then t[#t + 1] = c.b._name end end
		return #t
	end
	local ns, G = newGame({ client = client, class = "PRIEST", known = HEALER, bags = { { 13446, 5 } }, party = { { name = "Ali", class = "WARRIOR" }, { name = "Veli", class = "MAGE" } }, locale = "enUS" })
	G.units.boss = { name = "Boss", foe = true, auras = {} }
	G.target = "boss"
	fight(true)
	wait(0.5)
	local health, heals = #ns.Rescue.rows.health, #ns.Rescue.rows.heal
	expect(health >= 3 and heals == 3, client .. ": the potion and the priest's own heals, a heal and its lower ranks")
	is(on("health", ns) .. on("heal", ns), "00", "full health, an enemy as your target: every place is the world's")
	local n = #G.casts
	expect(not mouse(BuffUpForeverHeal1) and not mouse(BuffUpForeverRescueButton1), "a click there")
	is(castsFrom(n), "", "casts nothing")
	click(BuffUpForeverHeal1)
	is(castsFrom(n), "Flash Heal>player", "the heal's key works all the same")
	-- you, with nobody to heal: the heal shows when it takes clicks, not before
	hurt("player", 0.45)
	is(seen("heal") .. on("heal", ns), "0", "45%: not seen yet, though the mark is 50%")
	hurt("player", 0.3)
	expect(seen("heal"):find("Flash Heal", 1, true) and on("heal", ns) == heals and on("health", ns) == health, "30%: seen, and all take clicks")
	n = #G.casts
	expect(mouse(BuffUpForeverHeal1), "a click is the button's")
	is(castsFrom(n), "Flash Heal>player", "and heals you")
	hurt("player", 0.9)
	is(on("health", ns) .. on("heal", ns), "00", "better, in the same fight: the world's again")
	-- someone to heal: the heals, not what is for you
	G.target = "party1"
	fire("PLAYER_TARGET_CHANGED")
	is(on("health", ns) .. on("heal", ns), "03", "a friend as your target: the heals only")
	expect(BuffUpForeverHeal1._passes, "the pointer itself goes through them")
	n = #G.casts
	mouse(BuffUpForeverHeal1)
	is(castsFrom(n), "Flash Heal>party1", "a click heals them")
	G.units.party1.dead = true
	wait(0.5)
	is(on("heal", ns), 0, "dead: the world's")
	G.units.party1.dead, G.target, G.focus = nil, "boss", "party2"
	fire("PLAYER_TARGET_CHANGED")
	is(on("heal", ns), 3, "an enemy as your target, a friend as your focus")
	G.target, G.focus = nil, nil
	fire("PLAYER_TARGET_CHANGED")
	is(on("heal", ns), 0, "neither")
	-- at no health and with no target is one of them seen that does not take a click
	local dead, idle = {}, {}
	for _, who in ipairs({ "boss", "party1", "player" }) do
		G.target = who
		fire("PLAYER_TARGET_CHANGED")
		for share = 2, 100, 7 do
			hurt("player", share / 100)
			hurt("party1", share / 100)
			fire("UNIT_HEALTH", "target")
			wait(0.25)
			for _, row in ipairs({ "health", "heal" }) do
				for _, c in ipairs(ns.Rescue.rows[row]) do
					if c.host._alpha > 0 and c.b._mouse == false then dead[#dead + 1] = who .. " " .. share .. "% " .. c.b._name end
					if c.b._mouse ~= false and share > 35 and (row == "health" or who == "boss") then idle[#idle + 1] = who .. " " .. share .. "% " .. c.b._name end
				end
			end
		end
	end
	is(table.concat(dead, ", "), "", "none is seen and dead")
	is(table.concat(idle, ", "), "", "none is in the way without need")
	fight(false)
	wait(1)
	-- the mark raised in a fight: none is seen before it takes clicks, until the next fight
	G.target = nil
	fire("PLAYER_TARGET_CHANGED")
	hurt("player", 0.9)
	fight(true)
	ns.db.rescueAt = 60
	hurt("player", 0.5)
	is(seen("health") .. on("health", ns), "0", "your mark raised to 60% in the fight: at 50% not seen, as it takes no click yet")
	hurt("player", 0.3)
	expect(seen("health") ~= "" and on("health", ns) == health, "30%: seen, and takes clicks")
	fight(false)
	wait(1)
	hurt("player", 0.5)
	ns.Rescue.touch()
	fight(true)
	expect(seen("health") ~= "" and on("health", ns) == health, "the next fight: at 50% seen and takes clicks")
	ns.db.rescueAt = 20
	fight(false)
	wait(1)
	-- in Edit Mode neither Alt nor a target turns them on
	G.target = nil
	fire("PLAYER_TARGET_CHANGED")
	EditModeManagerFrame:Show()
	G.target = "party1"
	fire("PLAYER_TARGET_CHANGED")
	expect(not mouse(BuffUpForeverHeal1) and not mouse(BuffUpForeverRescueButton1, "LeftButton", "alt"), "in Edit Mode: none")
	EditModeManagerFrame:Hide()
	-- the box off: as your mark says, and every click is theirs
	ns.db.rescueLow = false
	ns.Rescue.touch()
	G.target = "boss"
	hurt("player", 0.9)
	fight(true)
	is(on("health", ns) .. on("heal", ns), health .. heals, "the box off: they take all")
	hurt("player", 0.45)
	expect(seen("heal"):find("Flash Heal", 1, true), "and a heal for you shows at your mark, 50%")
	fight(false)
	wait(1)
	-- only the heals turned on
	ns.db.rescueLow, ns.db.rescue = true, false
	ns.Rescue.touch()
	hurt("player", 0.9)
	fight(true)
	is(on("heal", ns), 0, "the heals without the potion's: the same")
	hurt("player", 0.2)
	is(on("heal", ns), heals, "low")
	-- another addon's fault kept the game from showing its warning
	hurt("player", 0.9)
	fire("ADDON_ACTION_BLOCKED", "SomeAddon", "LowHealthFrame:Show()")
	expect(saidLast():find("hold Alt", 1, true), "the warning could not show: you are told of Alt")
	expect(not mouse(BuffUpForeverHeal1) and mouse(BuffUpForeverHeal1, "LeftButton", "alt"), "with which they work")
	fight(false)
	wait(1)
	fight(true)
	is(on("heal", ns), heals, "from the next fight on they take all")
	clean("unseen, not in the way")
end

print("-- Evocation's button: two clicks")
for _, client in ipairs({ "forever", "classic" }) do
	local ns, G = newGame({ client = client, class = "MAGE", known = plus(MAGE, 12051), bags = { { 8008, 1 } }, locale = "enUS" })
	fight(true)
	local function clicks(n)
		local from = #G.casts
		for _ = 1, n do mouse(BuffUpForeverManaButton2) end
		return castsFrom(from)
	end
	is(clicks(1), "", client .. ": a click meant for the world starts nothing")
	expect(saidLast():find("Evocation: click again", 1, true), "it says what was there")
	G.pointer = nil
	wait(4)
	is(clicks(1), "", "much later another one: still nothing")
	G.pointer = nil
	wait(1)
	is(clicks(1), "Evocation>player", "soon after it: Evocation")
	G.pointer = nil
	wait(4)
	is(clicks(1), "", "later on it starts anew")
	wait(6)
	is(clicks(1), "Evocation>player", "the pointer still there: it waits for you")
	G.pointer = nil
	wait(4)
	-- refused (the global cooldown): the next click tries again, it does not start anew
	clicks(1)
	local said = #G.said
	G.cdStart, G.cdDur = G.clock, 1.5
	is(clicks(1), "", "the second click on the global cooldown: refused")
	G.cdStart, G.cdDur = 0, 0
	is(clicks(1), "Evocation>player", "a third one casts it")
	is(#G.said, said, "and nothing more is said")
	fight(false)
	wait(1)
	fight(true)
	is(clicks(1), "", "nor does one of the last fight count")
	local n = #G.casts
	mouse(BuffUpForeverManaButton1)
	is(castsFrom(n), "item:8008", "the gem: one click")
	fight(false)
	wait(1)
	-- without a gem Evocation has the first button, with one again the second
	G.bags = {}
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	n = #G.casts
	mouse(BuffUpForeverManaButton1)
	is(castsFrom(n), "", "no gem, Evocation on the first button: one click is not enough")
	mouse(BuffUpForeverManaButton1)
	is(castsFrom(n), "Evocation>player", "two are")
	fight(false)
	wait(1)
	G.bags, G.itemCD = { { id = 8008, n = 1 } }, {}
	fire("BAG_UPDATE_DELAYED")
	fight(true)
	n = #G.casts
	mouse(BuffUpForeverManaButton1)
	is(castsFrom(n), "item:8008", "a gem there again: one click")
	clean("Evocation's button")
end

print("-- off, faint, Edit Mode")
do
	local ns, G = newGame({ class = "PRIEST", known = HEALER, bags = { { 13446, 1 } } })
	ns.db.rescue, ns.db.heal = false, false
	ns.Rescue.touch()
	fight(true)
	hurt("player", 0.05)
	wait(0.5)
	expect(not BuffUpForeverRescueBar:IsShown(), "off: nothing is there at all")
	expect(BuffUpForeverRescue:GetAttribute("*macrotext1") == nil and BuffUpForeverHeal1:GetAttribute("*macrotext1") == nil, "nor does a key do anything")
	fight(false)
	ns.db.rescue, ns.db.heal, ns.db.rescueFaint = true, true, true
	ns.Rescue.touch()
	wait(1.5)
	hurt("player", 1)
	fight(true)
	wait(0.5)
	local potion, prayer = ns.Rescue.rows.health[1], ns.Rescue.rows.health[2]
	expect(potion.host._alpha == 1 and potion.b._alpha == 1 and not potion.b.icon._grey, "all through the fight chosen: the potion is there with no need, not faint")
	expect(prayer.b._alpha == 0, "that one alone, the next one waits")
	expect(potion.b.glow:IsShown() and potion.b.glow._alpha == 0, "no glow yet")
	hurt("player", 0.1)
	expect(potion.host._alpha == 1 and potion.b.glow._alpha == 1, "needed: it glows")
	hurt("player", 0.9)
	expect(potion.host._alpha == 1 and potion.b.glow._alpha == 0, "better: no more")
	hurt("player", 0.1)
	click(potion.b)
	wait(0.5)
	expect(potion.b._alpha == 0 and prayer.b._alpha == 1 and prayer.b.glow._alpha == 1, "drunk: Desperate Prayer in its place, glowing")
	G.itemCD = {}
	G.bags[1].n = 1
	fire("BAG_UPDATE_DELAYED")
	fight(false)
	wait(1)
	EditModeManagerFrame:Show()
	expect(BuffUpForeverRescueBar:IsShown() and ns.Rescue.rows.health[1].host._alpha == 1, "Edit Mode shows them, over your buffs' buttons")
	expect(BuffUpForeverRescueButton1._mouse == false and BuffUpForeverHeal1._mouse == false, "a click there drinks no potion")
	expect(BuffUpForeverHeal1R3:IsVisible() and BuffUpForeverHeal1R3._alpha == 1, "with the lower ranks' places")
	EditModeManagerFrame:Hide()
	expect(not BuffUpForeverRescueBar:IsShown(), "and lets go of them")
	hurt("player", 0.1)
	fight(true)
	expect(BuffUpForeverRescueButton1._mouse == true, "in a fight, your health low, they take clicks")
	fight(false)
	clean("off")
	ns, G = newGame({ class = "WARRIOR" })
	EditModeManagerFrame:Show()
	expect(BuffUpForeverRescueBar:IsShown() and BuffUpForeverRescueBar.ghost:IsShown(), "nothing in the bags: a potion to see what one moves")
	EditModeManagerFrame:Hide()
	clean("a ghost")
end

print("-- a /reload in a fight: the window, then the buttons")
do
	local ns, G = newGame({ class = "PRIEST", known = HEALER, bags = { { 13446, 1 } }, before = function(g) g.combat = true end })
	ns.Window.toggle(6)
	local page = ns.Window.frame.pages[6]
	expect(page:IsVisible() and page.heals[1]._checked and page.heals[3].label._text == "Greater Heal", "the tab knows your heals, though there are no buttons yet")
	fight(false)
	wait(1)
	fight(true)
	hurt("player", 0.1)
	is(seen("health") .. " + " .. seen("heal"), "item:13446 + Flash Heal", "the next fight has them")
	clean("a reload in a fight")
end

print("-- the rescue buttons stand over your buffs' buttons, on none of them")
for _, client in ipairs({ "forever", "classic" }) do
	local function over(a, b) return a and b and a.l < b.r - 0.01 and b.l < a.r - 0.01 and a.b < b.t - 0.01 and b.b < a.t - 0.01 end
	-- what is on the screen of yours and the group's, and the rescue buttons' places: wrong = the ones on one another
	local function look(ns)
		local theirs, ours, wrong = {}, {}, {}
		for _, bar in ipairs({ ns.Buttons.mine, ns.Buttons.group }) do
			for _, b in ipairs(bar.buttons) do if b:IsVisible() then theirs[#theirs + 1] = b end end
		end
		if ns.Buttons.shown then for _, spot in ipairs(ns.Buttons.shown.spots) do theirs[#theirs + 1] = spot end end
		for _, row in pairs(ns.Rescue.rows) do for _, c in ipairs(row) do ours[#ours + 1] = c.host end end
		for i, c in ipairs(ours) do
			local box = ns.Snap.box(c)
			if not box or box.l < 0 or box.r > 1920 or box.b < 0 or box.t > 1080 then wrong[#wrong + 1] = "off the screen" end
			for _, o in ipairs(theirs) do if over(box, ns.Snap.box(o)) then wrong[#wrong + 1] = "on a buff's" end end
			for j = i + 1, #ours do if over(box, ns.Snap.box(ours[j])) then wrong[#wrong + 1] = "on another rescue button" end end
		end
		return table.concat(wrong, ", "), #ours
	end
	for _, who in ipairs({
		{ class = "MAGE", known = plus(MAGE, 11426, 12051), bags = { { 8008, 1 }, { 13446, 1 }, { 19013, 1 } }, n = 4 },
		{ class = "PRIEST", known = plus(HEALER, 1243, 21562), bags = { { 13446, 1 }, { 19013, 1 } }, n = 9 }, -- (with the lower ranks)
	}) do
		local ns, G = newGame({ client = client, class = who.class, known = who.known, bags = who.bags, party = { { name = "Ali", class = "WARRIOR" }, { name = "Veli", class = "PRIEST" } } })
		G.geometry = true
		local bad, most = {}, 0
		for _, way in ipairs({ "row", "column", "list", "next" }) do
			for _, side in ipairs({ "left", "center", "right" }) do
				for _, at in ipairs({ { "BOTTOM", 0, 310 }, { "CENTER", 0, -200 }, { "TOP", 0, -4 }, { "TOPRIGHT", -2, -300 } }) do
					ns.db.layout, ns.db.groupLayout, ns.db.align, ns.db.scale = way, way, side, at[1] == "CENTER" and 0.9 or 1
					ns.db.places = {}
					for _, key in ipairs({ "mine", "mineV", "mineL", "mineN" }) do ns.db.places[key] = { at[1], at[1], at[2], at[3] } end
					ns.Buttons.place()
					wait(1.1)
					fight(true)
					wait(0.3)
					local wrong, n = look(ns)
					most = math.max(most, n)
					if wrong ~= "" then bad[#bad + 1] = way .. " " .. side .. " " .. at[1] .. ": " .. wrong end
					local bar, mine = ns.Snap.box(BuffUpForeverRescueBar), ns.Snap.box(BuffUpForeverBar)
					local near = at[1] == "TOP" and mine.b - bar.t or bar.b - mine.t
					if near < -0.01 or (at[1] == "CENTER" and near > 80) then bad[#bad + 1] = way .. " " .. side .. " " .. at[1] .. ": " .. near .. " away" end
					fight(false)
					wait(1.1)
				end
			end
		end
		is(table.concat(bad, "\n"), "", client .. ", " .. who.class .. ": every layout, side and place")
		is(most, who.n, "all of them were there")
		ns.db.layout, ns.db.align, ns.db.places = "next", "center", { mineN = { "CENTER", "CENTER", 0, -200 } }
		ns.Buttons.place()
		EditModeManagerFrame:Show()
		local before = ns.Snap.box(BuffUpForeverRescueBar)
		ns.Buttons.setShare("mine", 1.5)
		wait(1.1)
		local after = ns.Snap.box(BuffUpForeverRescueBar)
		is(table.concat({ after.l - before.l, after.r - before.r, after.b - before.b, after.t - before.t }, " "):gsub("%.0", "") .. "", "0 0 0 0", "your buffs' buttons grow: they stay as and where they are")
		EditModeManagerFrame:Hide()
		clean("their place")
	end
end

print("-- the rescue buttons' own box in Edit Mode")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426, 12051), bags = { { 8008, 1 }, { 13446, 1 } } })
	local bar, mine, lem = BuffUpForeverRescueBar, BuffUpForeverBar, ns.LibEditMode
	G.geometry, G.snap = true, false
	G.layouts.activeLayout = 1
	EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
	wait(1.1)
	local function mid(f) local b = ns.Snap.box(f) return math.floor((b.l + b.r) / 2 + 0.5) .. " " .. math.floor(b.b + 0.5) end
	local function drag(f, x, y, meanwhile)
		local b = lem.frameSelections[f]
		f:SetMovable(true)
		b._OnDragStart(b)
		f:ClearAllPoints()
		f:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x / f:GetScale(), y / f:GetScale())
		if meanwhile then meanwhile() end
		b._OnDragStop(b)
	end
	local function saved() return ns.db.places.layouts and ns.db.places.layouts[lem:GetActiveLayoutName()] or ns.db.places end
	EditModeManagerFrame:Show()
	expect(bar.lem and lem.frameSelections[bar] and bar:IsShown(), "a box of their own")
	local names = {}
	for _, x in ipairs(lem.frameSettings[bar]) do names[#names + 1] = x.name end
	is(table.concat(names, ", "), "Dizilis, Hizalama, Skin, Boyut", "with their own settings")
	is(#lem.frameSettings[bar][1].values, 2, "a row or a column")
	local home = mid(bar)
	expect(saved().rescue == nil and not ForeverSnapFrames[bar], "over your buffs' buttons, nothing saved for them")
	drag(mine, 700, 400, function()
		wait(2.2)
		is(mid(bar), home, "yours on the mouse: they do not go with them")
	end)
	is(mid(bar), home, "yours are elsewhere: they stay")
	expect(saved().rescue and ForeverSnapFrames[bar], "that is their place now")
	drag(bar, 300, 700, function()
		wait(2.2)
		is(mid(bar), "300 700", "dragged: what goes on meanwhile leaves them on the mouse")
	end)
	is(mid(bar), "300 700", "put elsewhere")
	expect(saved().rescue and ForeverSnapFrames[bar], "saved")
	drag(mine, 900, 300)
	ns.Buttons.setShare("mine", 1.2)
	wait(2.2)
	is(mid(bar), "300 700", "your buffs' buttons move and grow: they stay")
	local w = ns.Snap.box(bar).r - ns.Snap.box(bar).l
	ns.Buttons.setShare("rescue", 0.6)
	expect(ns.Snap.box(bar).r - ns.Snap.box(bar).l < w * 0.9 and ns.db.scale > 1, "their own size")
	ns.Buttons.setLayout("rescue", "column")
	expect(bar:GetHeight() > bar:GetWidth() and mine:GetHeight() < mine:GetWidth(), "a column, yours still a row")
	expect(ns.Snap.box(BuffUpForeverRescueButton1:GetParent()).t < ns.Snap.box(BuffUpForeverManaButton1:GetParent()).b, "one under another, the line for your health last")
	ns.Buttons.setLayout("rescue", "row")
	ns.Buttons.setAlign("rescue", "left")
	expect(saved().rescue[1]:find("LEFT") and ns.db.align == "center", "their own side")
	local at = mid(bar)
	EditModeManagerFrame:Hide()
	fight(true)
	hurt("player", 0.1)
	expect(BuffUpForeverRescueButton1:IsVisible() and BuffUpForeverRescueButton1:GetParent()._alpha == 1 and mid(bar) == at, "in a fight they come there")
	fight(false)
	wait(1.1)
	EditModeManagerFrame:Show()
	-- Reset Position, as the library does it
	local d = lem:GetFrameDefaultPosition(bar)
	lem.internal:MoveParentToPoint(lem.frameSelections[bar], d.point, d.x, d.y)
	expect(saved().rescue == nil and mid(bar) ~= at, "Reset Position: over your buffs' buttons again")
	expect(ns.Snap.box(bar).b >= ns.Snap.box(mine).t and ns.Snap.box(bar).b < ns.Snap.box(mine).t + 40, "right over them")
	at = mid(bar)
	drag(mine, 1200, 500)
	is(mid(bar), at, "yours go on: they stay there")
	EditModeManagerFrame:Hide()
	clean("their own box")
end

print("-- the icons beside the party frames have a box of their own in Edit Mode: seen where they are, moved, sized, dressed")
do
	-- as in the user's picture: PWui's frames, one member there, the other three only Edit Mode's examples
	local function start(o)
		o.before = function()
			local box = newFrame("PWuiForeverParty", UIParent)
			box:SetScale(0.85)
			box:SetSize(198, 90 * 4)
			box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 800)
			_G.PWuiForeverParty = box
			for i = 1, 4 do
				local f = newFrame("PWuiForeverParty" .. i, box)
				f:SetSize(198, 71)
				f:SetAttribute("unit", "party" .. i)
				f:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -(i - 1) * 90)
				f._shown = G.units["party" .. i] ~= nil
				_G["PWuiForeverParty" .. i] = f
			end
			PartyFrame:SetAlpha(0)
			for i = 1, 4 do PartyFrame["MemberFrame" .. i]._shown = true end -- (see-through, and still "shown")
		end
		local ns, G = newGame(o)
		G.geometry, G.snap = true, false
		G.layouts.activeLayout = 1
		EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
		wait(1.1)
		return ns, G
	end
	local function edit(on)
		for i = 1, 4 do
			local f, real = _G["PWuiForeverParty" .. i], G.units["party" .. i] ~= nil
			f:SetAttribute("unit", (real or not on) and "party" .. i or "player")
			f:SetShown(on or real)
		end
		if on then EditModeManagerFrame:Show() else EditModeManagerFrame:Hide() end
		wait(1.1)
	end
	local function at(ns, f) local b = ns.Snap.box(f) return ("%.1f %.1f %.1f %.1f"):format(b.l, b.r, b.b, b.t) end
	local function from(ns, icon, k) -- its middle from the middle of that member's frame
		local a, f = ns.Snap.box(icon), ns.Snap.box(_G["PWuiForeverParty" .. k])
		return ("%.1f %.1f"):format((a.l + a.r - f.l - f.r) / 2, (a.b + a.t - f.b - f.t) / 2)
	end

	local ns, G = start({ class = "MAGE", known = MAGE, party = { { name = "Ali", class = "PRIEST" } }, saved = { lang = "en" } })
	local lem, bar, icon = ns.LibEditMode, BuffUpForeverPartyBar, BuffUpForeverParty1_1
	local sel = lem.frameSelections[bar]
	local function saved() return ns.db.places.layouts[lem:GetActiveLayoutName()].party end
	expect(party(1) == "Arcane Intellect>party1" and not sel:IsVisible() and not bar.ghosts, "out of Edit Mode: the icon, nothing around it")
	edit(true)
	expect(bar.lem and sel:IsVisible() and sel._mouse ~= false, "in Edit Mode: a box to click")
	is(at(ns, bar), at(ns, icon), "right over the icon")
	is(sel.system:GetSystemName(), "Buff Up Forever · Party icons", "its name")
	is(lem.frameSelections[ns.Buttons.group].system:GetSystemName(), "Buff Up Forever · Raid", "the group's bar says what it is for")
	expect(sel:GetFrameLevel() > lem.frameSelections[ns.Buttons.group]:GetFrameLevel(), "over the other boxes")
	local g = bar.ghosts
	expect(not g[1]:IsVisible() and g[2]:IsVisible() and g[3]:IsVisible() and g[4]:IsVisible(), "an example by each frame that has none")
	for k = 2, 4 do is(from(ns, g[k], k), from(ns, icon, 1), "example " .. k .. " where that one's would be") end
	local names = {}
	for _, x in ipairs(lem.frameSettings[bar]) do names[#names + 1] = x.name end
	is(table.concat(names, ", "), "Party: beside each member, Skin, Size", "its settings")

	-- dragged: they go with it, before you let go too
	local home, groupAt = from(ns, icon, 1), at(ns, ns.Buttons.group)
	local function drag(x, y, meanwhile)
		bar:SetMovable(true) -- (the library, at the click)
		sel._OnDragStart(sel)
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
		bar._OnUpdate(bar, 0.02)
		is(at(ns, icon), at(ns, bar), "the icon goes with the box")
		is(from(ns, g[3], 3), from(ns, icon, 1), "the examples too")
		if meanwhile then meanwhile() end
		sel._OnDragStop(sel)
	end
	drag(330, 700, function()
		local b = at(ns, bar)
		wait(2.2)
		is(at(ns, bar), b, "what goes on meanwhile leaves it on the mouse")
		is(at(ns, icon), b, "and the icon with it")
	end)
	expect(at(ns, bar):find("^330.0 ") and saved() and saved()[1] == "LEFT", "let go: there, and saved for this layout")
	is(at(ns, icon), at(ns, bar), "the icon in it")
	is(at(ns, ns.Buttons.group), groupAt, "the group's bar has not moved")
	local put = from(ns, icon, 1)
	expect(put ~= home, "another place")
	edit(false)
	is(from(ns, icon, 1), put, "Edit Mode closed: it stays there")
	expect(not g:IsVisible() and not sel:IsVisible(), "nothing but the icon")
	-- one more comes: the same place by that one's frame
	G.units.party2 = { name = "Ece", class = "DRUID", level = 60, auras = {} }
	PWuiForeverParty2:Show()
	fire("GROUP_ROSTER_UPDATE")
	wait(2)
	expect(party(2) == "Arcane Intellect>party2", "the second member's")
	is(from(ns, BuffUpForeverParty2_1, 2), put, "by that one's frame in the same place")
	-- PWui's frames elsewhere: they go with the frames
	PWuiForeverParty:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 900, 700)
	wait(1.1)
	is(from(ns, icon, 1), put, "the frames moved: still beside them")

	-- on the frame's left the row grows to the left
	edit(true)
	drag(700, 560)
	expect(saved()[1] == "RIGHT", "on the left of the frame: held by its right side")
	-- the keys and the numbers of its window
	local was = ns.Snap.box(icon)
	lem.internal:MoveParent(sel, 0, 10)
	local now = ns.Snap.box(icon)
	is(("%.1f %.1f"):format(now.l - was.l, now.b - was.b), "0.0 10.0", "an arrow key: the icon goes up")
	-- its own size and skin
	local function setting(b, name) for _, x in ipairs(lem.frameSettings[b]) do if x.name == name then return x end end end
	local size, skin = setting(bar, "Size"), setting(bar, "Skin")
	is(size.get(), 100, "at first the size that fits the frame")
	local theirs = ns.Buttons.share("group")
	size.set(nil, 150)
	wait(1.1)
	is(icon._w .. " " .. size.get(), "32 150", "bigger")
	is(ns.Buttons.share("group"), theirs, "the group's bar as it was")
	is(at(ns, bar), at(ns, icon), "the box as well")
	size.set(nil, 100)
	skin.set(nil, "cooldown")
	expect(icon.skin == "cooldown" and g[3].skin == "cooldown" and ns.db.groupSkin == "game" and ns.db.skin == "game", "its own skin")
	-- Reset Position, as the library does it
	local d = lem:GetFrameDefaultPosition(bar)
	lem.internal:MoveParentToPoint(sel, d.point, d.x, d.y)
	expect(saved() == nil, "Reset Position: no place of their own")
	is(from(ns, icon, 1), home, "beside the frame, as at first")
	is(at(ns, bar), at(ns, icon), "the box with it")

	-- a fight begins in the middle of a drag
	drag(1200, 500, function()
		fight(true)
		is(#G.blocked, 0, "a fight in the middle of a drag: nothing the game blocks")
		wait(1.1)
		fight(false)
		wait(1.1)
	end)
	is(at(ns, bar), at(ns, icon), "after it the box and the icon are together")

	-- Esc in the middle of a drag: back to where they were
	local before = from(ns, icon, 1)
	bar:SetMovable(true)
	sel._OnDragStart(sel)
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 300, 300)
	bar._OnUpdate(bar, 0.02)
	expect(from(ns, icon, 1) ~= before, "on the mouse")
	EditModeManagerFrame:Hide()
	wait(0.1)
	is(from(ns, icon, 1), before, "Esc in the middle of a drag: where they were")
	edit(true)
	is(at(ns, bar), at(ns, icon), "and the box over them")

	-- not beside their frames: on the group's buttons, and the boxes say so
	local beside = setting(ns.Buttons.group, "Party: beside each member")
	expect(beside.get() == true, "the group's bar: said there too")
	beside.set(nil, false)
	wait(1.1)
	expect(ns.db.partyOnBar and party(1) == "" and group():find("Arcane Intellect") and not sel:IsVisible() and not g:IsVisible(), "off: on the group's bar, no box for icons that never come")
	is(lem.frameSelections[ns.Buttons.group].system:GetSystemName(), "Buff Up Forever · Group", "and that is the group's now")
	setting(bar, "Party: beside each member").set(nil, true)
	wait(1.1)
	expect(party(1) ~= "" and sel:IsVisible(), "on again: beside them, with their box")
	ns.db.party = false
	wait(1.1)
	expect(not sel:IsVisible(), "the party's turned off: no box")
	ns.db.party = true
	edit(false)

	-- Alt + drag, as every bar
	G.alt = true
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	local c = bar.cover
	expect(c:IsVisible(), "Alt held: the icons can be taken")
	c._OnDragStart(c)
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 1300, 600)
	bar._OnUpdate(bar, 0.02)
	is(at(ns, icon), at(ns, bar), "they come along")
	c._OnDragStop(c)
	G.alt = false
	fire("MODIFIER_STATE_CHANGED", "LALT", 0)
	wait(1.1)
	expect(at(ns, icon):find("^1300.0 ") and saved(), "and stay there")
	-- Look tab, Reset their place
	ns.Buttons.resetPlaces()
	is(from(ns, icon, 1), home, "Reset their place: theirs too")
	clean("the party icons' box")

	-- nothing missing: the examples show where they come
	ns, G = start({ class = "MAGE", known = MAGE, party = { { name = "Can", class = "WARRIOR" } }, saved = { lang = "en" } })
	bar = BuffUpForeverPartyBar
	expect(party(1) == "" and not bar:IsShown(), "no icon: nothing")
	edit(true)
	expect(ns.LibEditMode.frameSelections[bar]:IsVisible() and bar.ghosts[1]:IsVisible(), "in Edit Mode: a box and examples")
	is(at(ns, bar), at(ns, bar.ghosts[1]), "over the first one")
	edit(false)
	expect(not bar:IsShown(), "closed: gone")
	clean("only examples")

	-- a class with no buff for others: no box that means nothing
	ns, G = start({ class = "WARRIOR", party = { { name = "Can", class = "PRIEST" } }, saved = { lang = "en" } })
	edit(true)
	expect(not BuffUpForeverPartyBar:IsShown(), "a warrior: no box for the party's icons")
	clean("no buff for others")

	-- the skin of who comes from an older version: the group's
	ns = newGame({ class = "MAGE", known = MAGE, saved = { chars = { ["guid-Me"] = { skin = "game", groupSkin = "cooldown" } } } })
	expect(ns.db.partySkin == "cooldown" and ns.db.partySize == 1, "from before: the skin they had")
	clean("party skin")
end

print("-- six bars, each with its own place and size: a change of one is none of the others")
for _, way in ipairs({ "row", "column", "list", "next" }) do
	local ns, G = newGame({ class = "PRIEST", known = plus(HEALER, 1243, 21562), bags = { { 13446, 1 } }, party = { { name = "Ali", class = "WARRIOR" } },
		before = function(g) g.equipped[13], g.equipped[14] = 18820, 19024 end })
	local B, lem = ns.Buttons, ns.LibEditMode
	G.geometry, G.snap = true, false
	G.layouts.activeLayout = 1
	EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
	B.setLayout("mine", way)
	B.setLayout("group", way)
	wait(1.1)
	local bars = { mine = B.mine, group = B.group, rescue = ns.Rescue.bar, trinket = ns.Trinkets.bars[1], trinket2 = ns.Trinkets.bars[2], cure = ns.Cures.bar }
	local order = { "mine", "group", "rescue", "trinket", "trinket2", "cure" }
	local function look(but)
		local out = {}
		for _, key in ipairs(order) do
			local b = ns.Snap.box(bars[key])
			if key ~= but then out[#out + 1] = ("%s %.1f %.1f %.1f %.1f"):format(key, b.l, b.r, b.b, b.t) end
		end
		return table.concat(out, " | ")
	end
	EditModeManagerFrame:Show()
	wait(1.1)
	for i, key in ipairs(order) do
		local bar, others = bars[key], look(key)
		local was = ns.Snap.box(bar)
		local size = lem.frameSettings[bar]
		size = size[#size]
		is(size.name, "Boyut", key .. ": a size in its own window")
		size.set(nil, 90 + i * 5)
		wait(1.1)
		is(look(key), others, way .. ", " .. key .. " resized: the others as they were")
		is(size.get(), 90 + i * 5, "its own size")
		local now = ns.Snap.box(bar)
		expect(math.abs((now.r - now.l) - (was.r - was.l)) > 1, "and it is seen")
		local b = lem.frameSelections[bar]
		bar:SetMovable(true)
		b._OnDragStart(b)
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", (300 + i * 200) / bar:GetScale(), (600 - i * 30) / bar:GetScale())
		wait(1.1)
		is(look(key), others, way .. ", " .. key .. " on the mouse: the others stay")
		b._OnDragStop(b)
		wait(1.1)
		is(look(key), others, way .. ", " .. key .. " moved: the others stay")
	end
	-- the side and the layout of yours: the rescue buttons keep their own
	local others = look("mine")
	B.setAlign("mine", "right")
	B.setLayout("mine", way == "row" and "list" or "row")
	wait(1.1)
	is(look("mine"), others, way .. ": another side and layout for yours, the others as they were")
	EditModeManagerFrame:Hide()
	clean("apart, " .. way)
end

print("-- six bars, each with its own skin")
do
	local ns, G = newGame({ class = "PRIEST", known = plus(HEALER, 1243, 21562), bags = { { 13446, 1 }, { 6452, 1 } }, party = { { name = "Ali", class = "WARRIOR" } },
		saved = { chars = { ["guid-Me"] = { trinketFrame = "none", trinket2Frame = "none", partyOnBar = true } } },
		before = function(g) g.equipped[13], g.equipped[14] = 18820, 19024 end })
	local B, lem = ns.Buttons, ns.LibEditMode
	local order = { "mine", "group", "rescue", "trinket", "trinket2", "cure" }
	local bars = { mine = B.mine, group = B.group, rescue = ns.Rescue.bar, trinket = ns.Trinkets.bars[1], trinket2 = ns.Trinkets.bars[2], cure = ns.Cures.bar }
	-- what is seen on each bar: "game", "cooldown"; both: "mixed". A picture must look like the skin it says it has.
	local function of(list)
		local skin
		for _, b in pairs(list) do
			local is = b.frame._atlas == "UI-HUD-CoolDownManager-IconOverlay" and b.frame:IsShown() and not b.bg:IsShown() and "cooldown" or "game"
			if is == "game" and not b.bg:IsShown() then is = "naked" end
			skin = (skin == nil or skin == is) and is or "mixed"
		end
		return skin or "none"
	end
	local function look()
		local rescue, cure = { BuffUpForeverRescueButton1, bars.rescue.ghost }, { bars.cure.ghost, BuffUpForeverCureButton1 and BuffUpForeverCureButton1.face }
		local out = { of(B.mine.buttons), of(B.group.buttons), of(rescue), of(bars.trinket.buttons), of(bars.trinket2.buttons), of(cure) }
		return table.concat(out, " ")
	end
	EditModeManagerFrame:Show()
	wait(1.1)
	is(look(), "game game game game game game", "at first the game's own")
	local function setting(key, name)
		for _, x in ipairs(lem.frameSettings[bars[key]]) do if x.name == name then return x end end
	end
	for i, key in ipairs(order) do -- one at a time, in its own window; then back
		local s = setting(key, "Skin")
		expect(s and #s.values == 2 and not s.hidden() and s.get() == "game", key .. ": its skin in its own window")
		s.set(nil, "cooldown")
		local want = {}
		for k = 1, 6 do want[k] = k == i and "cooldown" or "game" end
		is(look(), table.concat(want, " "), key .. " alone, at once")
		wait(1.1)
		is(look(), table.concat(want, " "), key .. " alone, after the next layout")
		is(s.get(), "cooldown", key .. ": chosen")
		s.set(nil, "game")
	end
	is(look(), "game game game game game game", "all back")
	EditModeManagerFrame:Hide()
	wait(1.1)

	-- the window: for all of them, or for the one you choose
	ns.Window.toggle(4)
	local page = ns.Window.frame.pages[4]
	local function pick(key) for _, e in ipairs(page.skinOf:entries()) do if e.data == key then return e end end end
	local names = {}
	for _, e in ipairs(page.skinOf:entries()) do names[#names + 1] = e.text .. (e.off and " -" or "") .. (e.on and " *" or "") end
	is(table.concat(names, " | "), "Bütün barlar * | Benimkiler | Grubunkiler | Parti simgeleri | Acil dügmeleri | Trinket 1 | Trinket 2 | Zehir ve kanama", "whose skin")
	expect(page.skin.game.on and not page.skin.cooldown.on, "all have the game's")
	pick("trinket2").pick()
	expect(pick("trinket2").on and not pick("all").on and page.skin.game.on, "the second trinket's")
	click(page.skin.cooldown)
	is(look(), "game game game game cooldown game", "only that one")
	expect(page.skin.cooldown.on and not page.skin.game.on, "its tile")
	pick("mine").pick()
	expect(page.skin.game.on and not page.skin.cooldown.on, "yours still have the game's")
	pick("all").pick()
	expect(not page.skin.game.on and not page.skin.cooldown.on, "not all the same: neither is lit")
	click(page.skin.cooldown)
	is(look(), "cooldown cooldown cooldown cooldown cooldown cooldown", "all of them")
	is(ns.db.partySkin, "cooldown", "the party's icons too")
	expect(page.skin.cooldown.on, "lit")
	fight(true)
	pick("rescue").pick()
	click(page.skin.game)
	is(look(), "cooldown cooldown game cooldown cooldown cooldown", "one in a fight")
	fight(false)
	wait(1.1)
	is(look(), "cooldown cooldown game cooldown cooldown cooldown", "after it")

	-- a trinket with one of the game's frames around it
	pick("trinket").pick()
	ns.Trinkets.setFrame("trinket", "soulcage")
	ns.Window.refresh()
	expect(pick("all").on and pick("trinket").off and pick("trinket").text == "Trinket 1 (çerçevesi var)" and not pick("trinket2").off, "its frame is in place of a skin: not to choose")
	expect(setting("trinket", "Skin").hidden() and not setting("trinket2", "Skin").hidden(), "nor in Edit Mode")
	click(page.skin.game)
	local b = bars.trinket.buttons[1]
	expect(b.art:IsShown() and not b.bg:IsShown() and not b.frame:IsShown() and not b.icon._mask, "all changed: its frame stays")
	ns.Trinkets.setFrame("trinket", "none")
	expect(not b.art:IsShown(), "taken off")
	is(look(), "game game game game game game", "it has the skin chosen meanwhile")
	clean("their skins")

	-- settings of 0.2.3: one skin for all
	local function skins(c)
		local db = newGame({ class = "MAGE", known = MAGE, saved = { chars = { ["guid-Me"] = c } } }).db
		return table.concat({ db.skin, db.groupSkin, db.rescueSkin, db.trinketSkin, db.trinket2Skin, db.cureSkin }, " ")
	end
	is(skins({ skin = "cooldown", align = "center" }), "cooldown cooldown cooldown cooldown cooldown cooldown", "they keep the one they had")
	is(skins({ skin = "cooldown", groupSkin = "game", align = "center" }), "cooldown game cooldown cooldown cooldown cooldown", "but for what was chosen since")
	is(skins({}), "game game game game game game", "a new character")
	clean("their skins of before")
end

print("-- the big button's name: shown or not, each bar its own")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), party = { { name = "Ali", class = "PRIEST" } },
		saved = { chars = { ["guid-Me"] = { partyOnBar = true, layout = "next", groupLayout = "next" } } } })
	local B, lem = ns.Buttons, ns.LibEditMode
	local one, theirs = BuffUpForeverMine1, BuffUpForeverGroup1
	wait(1)
	local function seen() return (one.name:IsShown() and "mine" or "-") .. " " .. (theirs.name:IsShown() and "group" or "-") end
	expect(one.box._w == 52 and theirs.box._w == 52 and one.name._text ~= "" and theirs.name._text ~= "", "two big ones, each with a name")
	is(seen(), "mine group", "both seen at first")
	local function setting(bar)
		for _, x in ipairs(lem.frameSettings[bar]) do if x.name == "Adini göster" then return x end end
	end
	local s = setting(B.mine)
	expect(s and not s.hidden() and s.get() == true, "in Edit Mode, in the bar's own window")
	expect(not setting(ns.Rescue.bar), "not for the rescue buttons: they have none")
	s.set(nil, false)
	is(seen(), "- group", "yours gone at once, the group's stays")
	wait(1.1)
	is(seen(), "- group", "after the next layout too")
	expect(one:IsShown() and one.need and tip(one):find(one.name._text, 1, true), "the button is there, its tooltip has the name")
	expect(ns.db.names == false and ns.db.groupNames == true, "saved")

	-- the window: the same, and only where there is a big one
	ns.Window.toggle(4)
	local page = ns.Window.frame.pages[4]
	expect(not page.named.mine:GetChecked() and page.named.group:GetChecked(), "the window says so")
	page.named.group:SetChecked(false)
	page.named.group:GetScript("OnClick")(page.named.group)
	is(seen(), "- -", "the group's off")
	page.named.mine:SetChecked(true)
	page.named.mine:GetScript("OnClick")(page.named.mine)
	is(seen(), "mine -", "yours back")
	wait(1.1)
	is(seen(), "mine -", "each its own")
	fight(true)
	B.setNamed("mine", false)
	is(seen(), "- -", "in a fight too: only a text goes")
	B.setNamed("mine", true)
	fight(false)
	wait(1.1)

	-- a list has its names always; a row has none
	B.setNamed("mine", false)
	B.setLayout("mine", "list")
	wait(1)
	expect(one.name:IsShown() and s.hidden(), "a list: names, and nothing to choose")
	ns.Window.refresh()
	expect(page.named.mine._off and not page.named.group._off, "grey in the window")
	B.setLayout("mine", "row")
	wait(1)
	expect(not one.name:IsShown(), "a row: none")
	B.setLayout("mine", "next")
	wait(1)
	is(seen(), "- -", "next first again: still off")
	clean("the big button's name")

	-- what stands over the name comes closer: the rescue buttons; a shield still on you, with another buff missing
	ns, G = newGame({ class = "PRIEST", known = plus(HEALER, 1243, 588), bags = { { 13446, 1 } }, saved = { chars = { ["guid-Me"] = { layout = "next" } } } })
	G.geometry = true
	changed("player")
	wait(1.1)
	local function gap() return ns.Snap.box(ns.Rescue.bar).b - ns.Snap.box(ns.Buttons.mine).t end
	local before = gap()
	ns.Buttons.setNamed("mine", false)
	wait(1.1)
	is(math.floor(before - gap() + 0.5), 18, "the rescue buttons")
	clean("over the big button")

	-- (with something else to cast first a shield still on you stands over the big one)
	ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), saved = { chars = { ["guid-Me"] = { layout = "next" } } } })
	G.geometry = true
	local function over()
		wait(1.1)
		return math.floor(ns.Snap.box(ns.Buttons.shown.spots[1]).b - ns.Snap.box(BuffUpForeverMine1.box).t + 0.5)
	end
	give("player", 11426)
	changed("player")
	is(over(), 20, "over its name")
	ns.Buttons.setNamed("mine", false)
	is(over(), 5, "no name: right over the button")
	ns.Buttons.setNamed("mine", true)
	is(over(), 20, "and back")
	clean("a shield over the big button")
end

print("-- six bars: Alt + drag, all places reset, and the sizes of 0.2.3")
do
	local ns, G = newGame({ class = "MAGE", known = plus(MAGE, 11426), bags = { { 8008, 1 }, { 13446, 1 } } })
	G.geometry, G.snap = true, false
	G.layouts.activeLayout = 1
	EventRegistry:TriggerEvent("EDIT_MODE_LAYOUTS_UPDATED", C_EditMode.GetLayouts())
	wait(1.1)
	local mine, bar = BuffUpForeverBar, ns.Rescue.bar
	local function at(f) local b = ns.Snap.box(f) return ("%.1f %.1f"):format(b.l, b.b) end
	local home = at(bar)
	G.alt = true
	fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	mine.cover._OnDragStart(mine.cover)
	mine:ClearAllPoints()
	mine:SetPoint("CENTER", UIParent, "CENTER", -300, 120)
	wait(2.2)
	mine.cover._OnDragStop(mine.cover)
	G.alt = false
	fire("MODIFIER_STATE_CHANGED", "LALT", 0)
	wait(1.1)
	is(at(bar), home, "Alt + drag of yours: the rescue buttons stay")
	ns.Buttons.resetPlaces()
	is(at(bar), home, "all places reset: over yours, as at first")
	clean("Alt + drag")
	-- settings of 0.2.3, where the size of the others was yours until you changed it
	local function sizes(c)
		local ns = newGame({ class = "MAGE", known = MAGE, saved = { chars = { ["guid-Me"] = c } } })
		local db = ns.db
		return table.concat({ db.scale, db.groupScale, db.rescueSize, db.trinketSize, db.trinket2Size, db.cureSize }, " "):gsub("(%d)%.0", "%1") .. ""
	end
	is(sizes({ scale = 0.8, groupScale = 0.7, trinket2Size = 1.3, align = "center" }), "0.8 0.7 0.8 0.8 1.3 0.8", "they keep the size they had")
	is(sizes({}), "1 1 1 1 1 1", "a new character")
	clean("their sizes")
end

print("-- Edit Mode closed in a fight")
do
	local ns, G = newGame({ class = "WARRIOR" })
	EditModeManagerFrame:Show()
	expect(BuffUpForeverRescueBar.ghost:IsShown(), "nothing in the bags: the sample potion")
	fight(true)
	EditModeManagerFrame:Hide()
	expect(not BuffUpForeverRescueBar.ghost:IsShown(), "Edit Mode closed in a fight: the sample goes at once")
	fight(false)
	clean("the sample")
end

print("-- a potion whose text comes late")
do
	local whole
	local ns, G = newGame({ class = "ROGUE", bags = { { 1710, 1 }, { 13446, 1 } }, before = function()
		whole = ITEMS[13446].tip
		ITEMS[13446].tip = "Requires Level 45"
	end })
	wait(1)
	ITEMS[13446].tip = whole
	wait(4)
	fight(true)
	hurt("player", 0.1)
	is(seen("health"), "item:13446", "read again: it is the better one after all")
	clean("a late text")
end

print("-- two keys: one waits at a time")
do
	local ns, G = newGame({ class = "PRIEST", known = HEALER })
	ns.Rescue.pick("lesser", true)
	ns.Window.toggle(6)
	local page = ns.Window.frame.pages[6]
	page.healKeys[1]._OnClick(page.healKeys[1], "LeftButton")
	page.healKeys[2]._OnClick(page.healKeys[2], "LeftButton")
	expect(page.healKeys[1]._text == "Tus yok" and page.healKeys[2]._text == "Bir tusa bas...", "the second click lets go of the first")
	page.healKeys[1]._OnKeyDown(page.healKeys[1], "W")
	expect(G.bindings["W"] == nil, "which takes no key any more")
	page.healKeys[2]._OnKeyDown(page.healKeys[2], "H")
	expect(G.bindings["H"] == ns.healCommand(2), "the second one does")
	clean("two keys")
end

print("-- every check box's name fits its line")
for _, locale in ipairs({ "enUS", "trTR" }) do
	for _, class in ipairs({ "PRIEST", "MAGE" }) do
		local ns = newGame({ class = class, locale = locale, known = class == "PRIEST" and HEALER or plus(MAGE, 12051) })
		ns.Window.toggle(6)
		for i, page in ipairs(ns.Window.frame.pages) do
			for _, f in ipairs(rawget(page, "_kids") or {}) do
				local label = f._kind == "CheckButton" and rawget(f, "label")
				local name = label and rawget(label, "_text") or ""
				if name ~= "" and label._w then expect(label:GetStringWidth() <= label._w, locale .. ", tab " .. i .. ", in full: " .. name) end
			end
		end
		clean("names " .. locale .. " " .. class)
	end
end

print("-- the Rescue tab")
for _, class in ipairs({ "PRIEST", "MAGE", "WARRIOR" }) do
	local ns, G = newGame({ class = class, known = class == "PRIEST" and HEALER or class == "MAGE" and plus(MAGE, 12051) or {} })
	ns.Window.toggle(6)
	local page = ns.Window.frame.pages[6]
	expect(page:IsVisible() and page.rescue:GetChecked(), class .. ": the tab")
	click(page.rescueAt)
	expect(ns.db.rescueAt == 25 and page.rescueAt._text == "%25 altinda", "the mark steps")
	local t1, t2 = page.trinkets[1], page.trinkets[2]
	is(t1._text .. " | " .. t2._text, "Trinket 1: her zaman | Trinket 2: her zaman", "the trinkets: each its own line")
	click(t1)
	expect(ns.db.trinketWhen == "combat" and ns.db.trinket2When == "always" and t1._text == "Trinket 1: savasta", "a click: in a fight only, that one alone")
	click(t1)
	expect(ns.db.trinketWhen == "never" and t1._text == "Trinket 1: gizli", "hidden")
	click(t1)
	expect(ns.db.trinketWhen == "always", "and round again")
	G.equipped[13], G.equipped[14] = 18820, 11122
	fire("PLAYER_EQUIPMENT_CHANGED", 13, true)
	expect(t1.art._tex == "item18820" and not t1.art._grey and t2.art._tex == "item11122" and t2.art._grey, "with the icons of those you wear, grey: it has no Use:")
	expect(tip(t1):find("Trinket 1: Talisman of Ephemeral Power\n", 1, true) and tip(t2):find("Trinket 2: Carrot on a Stick (", 1, true), "and their names")
	page.trinketKey._checked = true
	page.trinketKey._OnClick(page.trinketKey)
	expect(ns.db.trinketKey == true, "on the health key too")
	page.rescue._checked = false
	page.rescue._OnClick(page.rescue)
	expect(ns.db.rescue == false and page.rescueAt._off and not t1._off, "off: its mark greyed out, the trinkets are apart")
	expect((page.mana ~= nil) == (class == "MAGE") and (page.heal ~= nil) == (class == "PRIEST"), "only what the class has")
	if class == "PRIEST" then
		is(page.heals[1].label._text, "Flash Heal (en hizli)", "the heals you know")
		expect(page.heals[1]._checked and not page.heals[2]._checked and page.heals[3].label._text == "Greater Heal" and not page.heals[4]:IsShown(), "the first is ticked")
		expect(page.healKeys[1]:IsShown() and not page.healKeys[2]:IsShown(), "one heal, one key")
		page.heals[3]._checked = true
		page.heals[3]._OnClick(page.heals[3])
		expect(ns.db.heals.flash and ns.db.heals.greater and page.heals[3].slot == 2, "another one: button 2")
		local function line(f) return select(5, unpack(f._pt, 1, 5)) end
		expect(page.healKeys[2]:IsShown() and not page.healKeys[3]:IsShown() and line(page.healKeys[2]) == line(page.heals[3]) and line(page.healKeys[1]) == line(page.heals[1]),
			"a button's key stands in the line of its own heal, not beside Lesser Heal")
		local key = page.healKeys[2]
		key._OnClick(key, "LeftButton")
		key._OnKeyDown(key, "G")
		expect(G.bindings["G"] == ns.healCommand(2) and G.bindings["G"] ~= ns.NEXT_COMMAND, "its key")
		page.heals[1]._checked = false
		page.heals[1]._OnClick(page.heals[1])
		expect(page.heals[3].slot == 1 and line(page.healKeys[1]) == line(page.heals[3]) and not page.healKeys[2]:IsShown(), "it is button 1 now: that one's key comes to its line")
	end
	clean("the tab")
end

-- The buttons for a poison, a bleeding...: what one can see of them, "*": it glows, "~": on cooldown. In a fight on WoW Forever the
-- game's container draws them.
local DEBUFFS = {
	poison = { name = "Poison", id = 744, kind = "Poison" }, strong = { name = "Deadly Poison", id = 2818, kind = "Poison", level = 60 },
	bleed = { name = "Rend", id = 772 }, disease = { name = "Rabies", id = 3150, kind = "Disease" }, curse = { name = "Curse of Agony", id = 980, kind = "Curse" },
	weakened = { name = "Weakened Soul", id = 6788 },
}
local lastOne = 0
local function ail(...)
	G.debuffs = {}
	for _, n in ipairs({ ... }) do
		local d = {}
		for k, v in pairs(DEBUFFS[n]) do d[k] = v end
		lastOne = lastOne + 1
		d.level, d.which = d.level or 10, lastOne
		G.debuffs[#G.debuffs + 1] = d
	end
	fire("UNIT_AURA", "player", {})
	wait(0.4)
end
local function drawn(f) -- (no parent of it is hidden or see-through)
	while f do
		if rawget(f, "_shown") == false or (rawget(f, "_alpha") or 1) == 0 then return false end
		f = rawget(f, "_parent")
	end
	return true
end
local function cures()
	local out, had = {}, {}
	local function see(a, glows)
		if not a.need or not drawn(a) then return end
		if a.icon._tex ~= (a.need.spell and G.ns.Core.spellIcon(a.need.spell) or select(4, G.ns.Core.itemInfo(a.need.item))) then error("not its own icon") end
		local s = (a.need.item or SP[a.need.spell].name) .. (glows and "*" or "") .. (a.icon._grey and "~" or "")
		if not had[s] then out[#out + 1] = s end -- (one item for two kinds: two pictures in one place)
		had[s] = true
	end
	for i = 1, 4 do
		local b = _G["BuffUpForeverCureButton" .. i]
		if b and b:IsVisible() then for _, k in ipairs(b._kids) do if rawget(k, "cd") then see(k, k.glow:IsShown()) end end end
	end
	for _, f in ipairs(G.frames) do
		if f._kind == "AuraContainer" then
			for _, slot in ipairs(f.slots) do
				local on = false
				for _, d in ipairs(slot.kinds and G.debuffs or {}) do on = on or slot.kinds[d.kind] == true end
				if on then for _, k in ipairs(rawget(slot.frame, "_kids") or {}) do if rawget(k, "cd") then see(k, k.glow:IsShown() and k.glow._alpha == 1 and k.glow.ProcLoop:IsPlaying()) end end end
			end
		end
	end
	return table.concat(out, " | ")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- what takes a poison, a bleeding, a disease off you (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PALADIN", known = { 19740 }, level = 16, bags = { { 6452, 3 }, { 6453, 1 }, { 255720, 2 }, { 255716, 1 }, { 13462, 1 } } })
	wait(0.5)
	is(cures(), "", "nothing on you: no button")
	expect(not BuffUpForeverCureBar:IsShown(), "nor its bar")
	ail("weakened")
	is(cures(), "", "another debuff: none")
	ail("poison")
	is(cures(), "6452*", "a poison: the Anti-Venom you can use shows and glows, not the one of too high a level")
	local b = BuffUpForeverCureButton1
	local n = #G.casts
	expect(mouse(b), "it takes the click")
	is(castsFrom(n), "item:6452", "and is used")
	wait(0.5)
	is(cures(), "", "the poison is gone: so is the button")
	ail("bleed")
	is(cures(), "255720~", "a bleeding: the tourniquet, grey while First Aid's things are on cooldown")
	wait(61)
	is(cures(), "255720*", "ready: it glows")
	n = #G.casts
	mouse(b)
	is(castsFrom(n), "item:255720", "used")
	wait(62)
	is(cures(), "", "gone")
	ail("poison", "bleed", "disease")
	is(cures(), "6452* | 255720* | 255716*", "three at once: a button for each")
	n = #G.casts
	click(BuffUpForeverCureButton2, "RightButton")
	is(castsFrom(n), "", "the right button uses none")

	-- in a fight
	ail()
	fight(true)
	wait(0.5)
	is(cures(), "", "a fight, nothing on you: nothing to see")
	ail("poison")
	is(cures(), "6452*", "a poison in the fight: it shows and glows")
	n = #G.casts
	expect(mouse(b), "it takes the click")
	is(castsFrom(n), "item:6452", "and is used")
	wait(0.5)
	is(cures(), "", "gone in the fight too")
	ail("poison")
	is(cures(), "6452~" , "poisoned again: grey until it is ready")
	wait(61)
	is(cures(), "6452*", "then it glows again")
	ail("bleed", "disease")
	is(cures(), "", "a bleeding and a disease: what helps cannot be used in a fight")
	for _, e in ipairs(G.bags) do if e.id == 6452 then e.n = 0 end end
	ail("poison")
	is(cures(), "", "none left: no button for nothing")
	ail("bleed")
	fight(false)
	wait(0.5)
	is(cures(), "255720*", "the fight is over: the tourniquet")
	clean("cures")

	-- off
	ns.db.cure = false
	wait(1.2)
	is(cures(), "", "turned off")
	fight(true)
	ail("poison")
	is(cures(), "", "in a fight too")
	fight(false)
	clean("cures off")
end

do
	print("-- what does not help is passed over, one item for two kinds, a client without the container")
	-- used, and the poison is still there
	local ns, G = newGame({ class = "ROGUE", known = { 5277 }, bags = { { 6453, 5 }, { 6452, 5 }, { 13462, 2 } } })
	wait(0.5)
	ail("strong")
	is(cures(), "6453*", "the best Anti-Venom first")
	mouse(BuffUpForeverCureButton1)
	wait(2.5)
	is(cures(), "13462*", "it took nothing off: the next one that is ready")
	ail("poison")
	is(cures(), "13462*", "against another poison it is on cooldown only")
	wait(61)
	is(cures(), "6453*", "and is offered again")
	ail("strong")
	is(cures(), "6452*", "against that first one: not that one")
	-- the game says there is nothing for it to take off
	G.tellsLevel = true
	local n = #G.casts
	mouse(BuffUpForeverCureButton1)
	wait(0.5)
	is(castsFrom(n), "", "refused")
	is(cures(), "13462*", "the next one at once")
	mouse(BuffUpForeverCureButton1)
	wait(0.5)
	is(cures(), "", "that one helped")

	-- one item for all of them
	ail("curse", "disease", "strong")
	wait(61)
	is(cures(), "13462*", "one button for three kinds")
	ail()
	fight(true)
	expect(BuffUpForeverCureButton1:IsShown() and BuffUpForeverCureButton2:IsShown(), "a fight: the Anti-Venom for a poison, the potion for the others")
	ail("curse")
	is(cures(), "13462*", "a curse: the potion")
	expect(not next(G.blocked) and not next(G.errors), "nothing refused by the game")
	fight(false)
	wait(1)
	clean("one that does not help")

	-- a level too low, told by the game only
	ns, G = newGame({ class = "ROGUE", known = { 5277 }, level = 16, bags = { { 6452, 5 } } })
	ail("poison")
	fire("UI_ERROR_MESSAGE", 50, SPELL_FAILED_NOTHING_TO_DISPEL)
	wait(0.5)
	is(cures(), "6452*", "a word of the game that is not about it changes nothing")

	-- hidden one by one, out of a fight
	G.debuffs[1].secret = true
	wait(1.2)
	is(cures(), "", "one the game hides is passed over")
	clean("hidden one by one")

	ns, G = newGame({ class = "ROGUE", known = { 5277 }, bags = { { 6452, 5 } }, noContainer = true })
	wait(0.5)
	fight(true)
	wait(0.5)
	local face
	for _, k in ipairs(BuffUpForeverCureButton1._kids) do if rawget(k, "cd") then face = k end end
	expect(face._alpha == 0.25 and not face.glow:IsShown(), "without the game's container: faint all through the fight")
	fight(false)
	wait(1)
	expect(not BuffUpForeverCureBar:IsShown(), "and gone after it")
	clean("no container")

	-- a battleground: hidden all along
	ns, G = newGame({ class = "ROGUE", known = { 5277 }, bags = { { 6452, 5 } }, before = function(g) g.battleground = false end })
	wait(0.5)
	G.battleground = true
	fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
	wait(1.5)
	is(cures(), "", "a battleground: nothing on you")
	ail("poison")
	is(cures(), "6452*", "a poison: the game shows it, out of a fight too")
	G.battleground = false
	wait(1.5)
	is(cures(), "6452*", "and we do once it can be read")
	clean("a battleground")
end

do
	print("-- the cures' box in Edit Mode, their menu and their setting")
	local ns, G = newGame({ class = "ROGUE", known = { 5277 }, bags = { { 6452, 5 } } })
	wait(0.5)
	local bar = BuffUpForeverCureBar
	EditModeManagerFrame:Show()
	wait(0.5)
	expect(bar:IsShown() and bar.ghost:IsShown() and not (BuffUpForeverCureButton1 and BuffUpForeverCureButton1:IsShown()), "Edit Mode: an icon to see where they come, no button")
	EditModeManagerFrame:Hide()
	wait(1.2)
	expect(not bar:IsShown(), "gone with it")
	local open
	MenuUtil = { CreateContextMenu = function(owner, fill)
		open = {}
		local function add(_, text, fn) open[#open + 1] = { text, fn } end
		fill(owner, { CreateTitle = add, CreateDivider = function() end, CreateButton = add })
	end }
	ail("poison")
	click(BuffUpForeverCureButton1, "RightButton")
	expect(open and open[1][1] == "Anti-Venom" and open[2][1] == "Bu dügmeleri gösterme", "a right click: its menu")
	open[2][2]()
	wait(0.5)
	expect(ns.db.cure == false and cures() == "", "off")
	ns.Window.toggle(6)
	local cb = ns.Window.frame.pages[6].cure
	expect(cb and not cb._checked, "the box on the Rescue tab says so")
	cb._checked = true
	cb._OnClick(cb)
	wait(0.5)
	is(cures(), "6452*", "back")
	MenuUtil = nil
	clean("the cures' menu")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- your own spell takes it off before any item (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PALADIN", known = { 19740, 1152 }, bags = { { 6453, 3 }, { 13462, 1 }, { 255720, 1 } } })
	wait(0.5)
	ail("poison")
	is(cures(), "Purify*", "a poison: Purify, not the Anti-Venom")
	local b = BuffUpForeverCureButton1
	local n = #G.casts
	mouse(b)
	is(castsFrom(n), "Purify>player", "cast on you, whoever your target is")
	wait(0.5)
	is(cures(), "", "gone")
	ail("poison", "disease", "curse", "bleed")
	is(cures(), "Purify* | 255720* | 13462*", "one button for the poison and the disease; items for what it does not take")
	G.fails = true
	mouse(b)
	wait(2.5)
	expect(cures():find("Purify*", 1, true), "it failed: it stays, it may help the next time")
	G.fails = nil
	mouse(b)
	wait(0.5)
	is(cures(), "255720* | 13462*", "and does")

	-- too little mana
	ail("poison")
	G.broke = true
	wait(1.2)
	is(cures(), "6453*", "no mana: the Anti-Venom")
	for _, e in ipairs(G.bags) do if e.id == 6453 or e.id == 13462 then e.n = 0 end end
	fire("BAG_UPDATE_DELAYED")
	wait(1.2)
	is(cures(), "Purify~", "nor any item: Purify, grey")
	G.broke = nil
	wait(1.2)
	is(cures(), "Purify*", "the mana is back")

	-- in a fight
	ail()
	fight(true)
	wait(0.5)
	is(cures(), "", "a fight, nothing on you: nothing to see")
	ail("disease")
	is(cures(), "Purify*", "a disease: it shows")
	n = #G.casts
	mouse(b)
	is(castsFrom(n), "Purify>player", "and is cast")
	wait(0.5)
	is(cures(), "", "gone")
	fight(false)
	clean("Purify")
end

do
	print("-- a spell only for its class, a better one before it, a race's ability after First Aid's items")
	local ns, G = newGame({ class = "PALADIN", known = { 19740, 1152, 4987 }, bags = {} })
	ail("poison")
	is(cures(), "Cleanse*", "Cleanse before Purify")
	GameTooltip.SetSpellByID = function(_, id) G.tipSpell = id end
	hover(0)
	BuffUpForeverCureButton1._OnEnter(BuffUpForeverCureButton1)
	expect(G.tipSpell == 4987, "the spell's own tooltip")
	GameTooltip.SetSpellByID = nil
	clean("Cleanse")

	ns, G = newGame({ class = "MAGE", known = { 1459, 475 }, bags = { { 13462, 1 } } })
	ail("curse", "poison")
	is(cures(), "13462* | Remove Lesser Curse*", "a mage: the curse only, the potion for the poison")
	clean("Remove Lesser Curse")

	ns, G = newGame({ class = "WARRIOR", race = "Dwarf", known = { 6673, 20594 }, bags = { { 255720, 1 } } })
	ail("bleed")
	is(cures(), "255720*", "a dwarf bleeds: the tourniquet first")
	mouse(BuffUpForeverCureButton1)
	wait(0.5)
	ail("bleed")
	is(cures(), "Stoneform*", "none left: Stoneform")
	mouse(BuffUpForeverCureButton1)
	G.cdOf, G.cdStart, G.cdDur = "Stoneform", G.clock, 180
	wait(0.5)
	is(cures(), "", "it helped")
	ail("bleed")
	is(cures(), "Stoneform~", "again: grey, it is on cooldown")
	ail()
	fight(true)
	wait(0.5)
	ail("poison")
	is(cures(), "Stoneform~", "in a fight its cooldown is hidden: known from your own cast")
	wait(181)
	is(cures(), "Stoneform*", "ready")
	ail("bleed")
	is(cures(), "", "a bleeding in a fight cannot be shown")
	fight(false)
	wait(0.5)
	is(cures(), "Stoneform*", "after it: it can")
	clean("Stoneform")

	-- a dwarf paladin: nothing in a fight that only a bleeding would need
	ns, G = newGame({ class = "PALADIN", race = "Dwarf", known = { 19740, 1152, 20594 }, bags = {} })
	wait(0.5)
	fight(true)
	wait(0.5)
	expect(BuffUpForeverCureButton1:IsShown() and not (BuffUpForeverCureButton2 and BuffUpForeverCureButton2:IsShown()), "Purify's place alone, no unseen button for the bleeding")
	fight(false)
	clean("a dwarf paladin")
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- a mark of its own for each button of your health (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "PALADIN", known = { 19740, 642 }, bags = { { 13446, 5 }, { 19013, 2 } } })
	ns.db.saverKey = true
	ns.Rescue.setMark("potion", 35)
	ns.Rescue.setMark("spell642", 10)
	ns.Rescue.touch()
	fight(true)
	local function at(share)
		hurt("player", share)
		wait(0.5)
		return seen("health")
	end
	is(at(0.5), "", "half your health: nothing")
	is(at(0.3), "item:13446 5", "under 35%: the potion alone")
	is(at(0.08), "item:13446 5", "under all their marks: still the potion alone, it is first")
	local n = #G.casts
	click(BuffUpForeverRescue)
	wait(0.5)
	is(seen("health"), "item:19013 2", "drunk: the Healthstone")
	is(at(0.3), "", "which has the mark for all: not at 30%")
	is(at(0.18), "item:19013 2", "but under 20%")
	click(BuffUpForeverRescue)
	is(at(0.18), "", "used: Divine Shield is next, not at 18%")
	is(at(0.08), "Divine Shield", "but under its own 10%")
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | item:19013 | Divine Shield>player", "the key: the same order")
	fight(false)
	wait(61)
	-- the Healthstone's mark over the potion's: it is the first then
	G.itemCD = {}
	ns.Rescue.setMark("stone", 50)
	ns.Rescue.touch()
	fight(true)
	is(at(0.4), "item:19013", "the Healthstone's mark the highest: that one first")
	is(at(0.3), "item:19013", "and the potion after it, also under its own")
	n = #G.casts
	click(BuffUpForeverRescue)
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:19013 | item:13446", "the key too")
	fight(false)
	wait(1)
	ns.Rescue.setMark("stone", nil)
	G.bags[2].n = 2
	fire("BAG_UPDATE_DELAYED")

	-- one over the game's warning (35%): that button takes a click at any health, the others wait
	G.itemCD = {}
	hurt("player", 0.5)
	ns.Rescue.setMark("potion", 60)
	ns.Rescue.touch()
	fight(true)
	wait(0.5)
	is(seen("health"), "item:13446 3", "a mark of 60%: seen at half your health")
	local held, free
	for _, c in ipairs(ns.Rescue.rows.health) do if c.need.key == "potion" then free = c.b elseif c.need.key == "stone" then held = c.b end end
	n = #G.casts
	expect(not mouse(held), "the Healthstone's place lets the click through")
	expect(mouse(free), "the potion's takes it")
	is(castsFrom(n), "item:13446", "and it is used")
	click(BuffUpForeverRescue)
	is(castsFrom(n), "item:13446 | item:19013", "the key, which uses the potion too, does not wait for the warning")
	fight(false)
	wait(1)

	-- not on the key: that one's mark does not matter to it
	G.itemCD = {}
	ns.Rescue.setMark("potion", nil)
	ns.Rescue.setMark("spell642", 80)
	ns.db.saverKey = false
	ns.Rescue.touch()
	fight(true)
	n = #G.casts
	click(BuffUpForeverRescue)
	is(castsFrom(n), "", "only Divine Shield has a high mark, the key does not cast it: it waits")
	is(seen("health"), "Divine Shield", "its button shows")
	expect(table.concat(ns.Core.reportLines(), "\n"):find("spell642 80%", 1, true), "the report tells the marks")
	fight(false)
	clean("marks of their own")
end

do
	print("-- the list of marks on the Rescue tab")
	local ns, G = newGame({ class = "PALADIN", known = { 19740, 642 }, bags = { { 13446, 5 } } })
	wait(0.5)
	ns.Window.toggle(6)
	local page = ns.Window.frame.pages[6]
	local p = page.markList
	expect(page.marks:IsVisible() and not p:IsShown(), "closed until you open it")
	is(page.marks._text, "Ayri sinirlar", "its button")
	click(page.marks)
	expect(p:IsVisible(), "a click opens it")
	local function lines()
		local out = {}
		for _, b in ipairs(p.rows) do if b:IsShown() then out[#out + 1] = b.name._text .. ": " .. b._text end end
		return table.concat(out, " | ")
	end
	is(lines(), "Major Healing Potion: ortak: %20 | Healthstone: ortak: %20 | Divine Shield: ortak: %20", "a line for each button, in their order, the Healthstone too with none in the bags")
	click(p.rows[1])
	expect(ns.db.rescueMarks.potion == 10 and p.rows[1]._text == "%10 altinda", "a click: the first mark")
	click(p.rows[1])
	expect(ns.db.rescueMarks.potion == 15 and page.marks._text == "Ayri sinirlar (1)", "the next one, and the button counts it")
	click(p.rows[1], "RightButton")
	click(p.rows[1], "RightButton")
	expect(ns.db.rescueMarks.potion == nil and p.rows[1]._text == "ortak: %20", "right clicks: back to the one for all")
	click(p.rows[1], "RightButton")
	is(ns.db.rescueMarks.potion, 90, "and round")
	click(page.rescueAt)
	expect(p.rows[2]._text == "ortak: %25" and ns.db.rescueMarks.potion == 90, "the one for all changes only those without their own")
	ns.Rescue.pickSaver(642, false)
	ns.Window.refresh()
	is(lines(), "Major Healing Potion: %90 altinda | Healthstone: ortak: %25", "an ability taken off: its line goes")
	page.rescue._checked = false
	page.rescue._OnClick(page.rescue)
	expect(page.marks._off and not p:IsShown(), "the buttons turned off: closed, greyed out")
	page.rescue._checked = true
	page.rescue._OnClick(page.rescue)
	click(page.marks)
	ns.Window.frame.select(1)
	ns.Window.frame.select(6)
	expect(not p:IsShown(), "another tab closes it")
	clean("the list of marks")
end

print("-- PWui Forever's theme: our frames and lines follow it; without PWui nothing is different")
do
	local t
	local function theme()
		t = { on = true, art = {}, windows = {}, told = {} }
		PWui = {
			Dark = function(tex, area) t.art[tex] = area tex:SetDesaturated(t.on) return tex end,
			Color = function(area, r, g, b)
				if not t.on then return r, g, b end
				return r / 2, g / 2, b / 2
			end,
			OnChange = function(fn) t.told[#t.told + 1] = fn fn() end,
			Window = function(frame) t.windows[#t.windows + 1] = frame end,
		}
		-- as PWui does it: its art is painted again, then the others are told
		function t.switch(on)
			t.on = on
			for tex in pairs(t.art) do tex:SetDesaturated(on) end
			for _, fn in ipairs(t.told) do fn() end
		end
	end
	local function edge(f) return f._edge and string.format("%.3f %.3f %.3f", f._edge[1], f._edge[2], f._edge[3]) end
	local function start()
		return newGame({ class = "PALADIN", known = { 19740, 642 }, bags = { { 13446, 5 } }, before = function(g) g.equipped[13] = 18820 end })
	end

	theme()
	local ns, G = start()
	local b, r, trinket = BuffUpForeverMine1, BuffUpForeverRescueButton1, BuffUpForeverTrinketButton1
	expect(t.art[b.frame] == "bars" and t.art[b.bg] == "bars" and t.art[r.frame] == "bars", "the frames and slots around the icons follow")
	expect(not t.art[b.icon] and not t.art[b.hl] and not t.art[b.strip], "not the icon, what lights up under the mouse or a list's shade")
	-- a trinket's ornament keeps its own colors with a theme on: grey only while its cooldown runs
	expect(not t.art[trinket.art] and trinket.art:IsShown() and not trinket.art._grey, "a trinket's ornament keeps its own colors")
	click(trinket)
	wait(16)
	expect(trinket.art._grey, "on cooldown: grey")
	t.switch(false)
	t.switch(true)
	expect(trinket.art._grey, "the theme off and on: still grey for the cooldown")
	wait(130)
	expect(not trinket.art._grey, "ready again: in color, the theme on")

	-- the window: the game's own pieces at once, our lines with them
	ns.Window.toggle(4)
	local page = ns.Window.frame.pages[4]
	expect(t.windows[1] == BuffUpForeverWindow and #t.windows == 2 and t.windows[2]:GetParent() ~= nil, "PWui dresses the window and what is in it")
	is(edge(page.skin.game), "1.000 0.820 0.000", "the chosen one stays gold")
	is(edge(page.skin.cooldown), "0.275 0.225 0.150", "the others' edge follows")
	t.switch(false)
	is(edge(page.skin.cooldown), "0.550 0.450 0.300", "turned off while the window is open: as before")
	t.switch(true)
	is(edge(page.skin.cooldown), "0.275 0.225 0.150", "and on again")
	ns.Window.toggle(6)
	local marks = ns.Window.frame.pages[6]
	click(marks.marks)
	is(edge(marks.markList), "0.300 0.300 0.300", "the panel's edge too")
	t.switch(false)
	is(edge(marks.markList), "0.600 0.600 0.600", "and back")
	local header = false
	for tex, area in pairs(t.art) do header = header or (area == "windows" and tex._tex ~= nil) end
	expect(header, "the column headers of who has what")
	local light = false
	for tex in pairs(t.art) do light = light or tex._blend == "ADD" end
	expect(not light, "no light or glow is darkened")
	clean("PWui's theme")

	PWui = nil
	ns, G = start()
	expect(not BuffUpForeverTrinketButton1.art._grey, "without PWui: the trinket's frame as before")
	ns.Window.toggle(4)
	is(edge(ns.Window.frame.pages[4].skin.cooldown), "0.550 0.450 0.300", "and the window's edges")
	ns.Window.toggle(6)
	click(ns.Window.frame.pages[6].marks)
	is(edge(ns.Window.frame.pages[6].markList), "0.600 0.600 0.600", "the panel's too")
	clean("without PWui")
end

print("-- a food only the game knows the need of (unseen) moves nothing that is seen: the big icons stay in the middle")
do
	for _, way in ipairs({ "row", "next" }) do
		local ns, G = newGame({ class = "MAGE", known = { 1459, 168, 7302, 11426, 13031 }, bags = { { 8076, 10 } }, locale = "enUS" })
		G.geometry = true
		local B = ns.Buttons
		ns.db.scale = 0.7875
		B.setLayout("mine", way)
		ns.db.places[way == "row" and "mine" or "mineN"] = { "CENTER", "CENTER", 0, -200 }
		B.place()
		local function box(f) return ns.Snap.box(f) end
		local function mid(f) local b = box(f) return (b.l + b.r) / 2 end
		local function middle(x) return math.abs(x - UIParent:GetWidth() / 2) < 0.5 end
		local function pair() return (mid(B.shown.spots[1]) + mid(B.shown.spots[2])) / 2 end
		local function moves(hp)
			G.units.player.hp = hp
			fire("UNIT_HEALTH", "player")
			wait(1)
		end
		give("player", 1459)
		give("player", 7302)
		give("player", 11426)
		changed("player")
		wait(1)
		moves(0.9)
		is(mine(), "item:8076", way .. ": your health moves, the food's button is there")
		is(BuffUpForeverMine1._alpha, 0, "unseen above half")
		expect(middle(pair()), "the two big icons are in the middle of the screen all the same")
		expect(box(BuffUpForeverMine1).t <= box(B.shown.spots[1]).b and middle(mid(BuffUpForeverMine1)), "the food is under them, in the middle too")
		take("player", "Arcane Intellect")
		changed("player")
		moves(0.8)
		is(mine(), "Arcane Intellect>player | item:8076", "a buff is missing: its button, and the unseen food")
		if way == "row" then expect(middle(mid(BuffUpForeverMine1)), "what is seen is in the middle, not pushed aside by what is not") end
		expect(box(BuffUpForeverMine2).t <= box(B.shown.spots[1]).b, "the food still under the big icons")
		give("player", 1459)
		take("player", "Ice Barrier")
		changed("player")
		moves(0.7)
		is(mine(), "Ice Barrier>player | item:8076", "no big icons on you: the shield's button, and the food")
		if way == "row" then
			expect(box(BuffUpForeverMine2).t > box(BuffUpForeverMine1).b, "the food in the line of the buttons again")
			expect(middle(mid(BuffUpForeverMine1)), "beside what is seen, which stays in the middle")
		end
		clean("unseen food, " .. way)
	end
end

for _, client in ipairs({ "forever", "classic" }) do
	print("-- each trinket's frame, chosen in the addon's window too (" .. client .. ")")
	local ns, G = newGame({ client = client, class = "MAGE", known = MAGE, locale = "enUS",
		before = function(g) g.equipped[13], g.equipped[14] = 18820, 19024 end })
	wait(1)
	local lem, bars, a, b = ns.LibEditMode, ns.Trinkets.bars, BuffUpForeverTrinketButton1, BuffUpForeverTrinketButton2
	local function setting(i, name)
		for _, x in ipairs(lem.frameSettings[bars[i]]) do if x.name == name then return x end end
	end
	ns.Window.toggle(4)
	local page = ns.Window.frame.pages[4]
	local one, two = page.frame.trinket, page.frame.trinket2
	local function values(list, field)
		local out = {}
		for i, e in ipairs(list) do out[i] = e[field] end
		return table.concat(out, " ")
	end
	local function pick(box, key) for _, e in ipairs(box:entries()) do if e.data == key then return e end end end
	local skins = page.skinOf ~= nil -- (Classic Era has one skin only: no menu of whose it is)
	expect(skins == (client == "forever"), "a skin to choose where there is more than one")
	local function skinOff(key) return skins and pick(page.skinOf, key).off and true or false end
	is(#one:entries(), (client == "forever" and 25 or 18) + 2, "Random, None and this client's frames")
	is(values(one:entries(), "data"), values(setting(1, "Frame").values(), "value"), "the same list as in Edit Mode")
	is(values(two:entries(), "text"), values(setting(2, "Frame").values(), "text"), "with the same words")
	is(one.shown .. ", " .. two.shown, "Random, Random", "at first a random one for each")
	expect(skinOff("trinket") == skins and skinOff("trinket2") == skins, "with a frame there is no skin to choose")

	pick(one, "soulcage").pick()
	expect(ns.db.trinketFrame == "soulcage" and ns.db.trinket2Frame == "random" and a.art._tex == 1589183 and b.art._tex ~= 1589183, "one frame, on that trinket alone")
	expect(pick(one, "soulcage").on and not pick(one, "random").on, "chosen in the menu")
	is(setting(1, "Frame").get(), "soulcage", "Edit Mode shows it too")
	pick(two, "gears").pick()
	expect(b.art._tex == 774879 and a.art._tex == 1589183, "the second trinket's own")

	pick(one, "none").pick()
	expect(not a.art:IsShown() and a.bg:IsShown() and b.art:IsShown(), "none: as your buffs' buttons, the other one as it was")
	if skins then
		expect(not skinOff("trinket") and skinOff("trinket2"), "and its skin can be chosen")
		pick(page.skinOf, "trinket").pick()
		click(page.skin.cooldown)
		is(ns.db.trinketSkin .. " " .. ns.db.trinket2Skin, "cooldown game", "that one's skin")
	end
	pick(one, "random").pick()
	expect(a.art:IsShown() and not a.bg:IsShown() and a.art._tex ~= 774879, "random again: a frame, not the other's")
	expect(skinOff("trinket") == skins and (not skins or pick(page.skinOf, "all").on), "its skin closes with it, and the skin menu is back on all")

	-- chosen in Edit Mode: the window follows
	setting(2, "Frame").set(nil, "none")
	expect(two.shown == "None" and pick(two, "none").on and not skinOff("trinket2"), "the window shows what Edit Mode chose")
	setting(2, "Frame").set(nil, "light")
	expect(two.shown == "Holy Light" and b.art._tex == 629198 and skinOff("trinket2") == skins, "also a frame")

	-- in a fight neither is to be chosen
	fight(true)
	wait(0.1)
	expect(one.off and two.off and setting(1, "Frame").disabled(), "greyed out, as in Edit Mode")
	pick(two, "gears").pick()
	expect(ns.db.trinket2Frame == "light" and b.art._tex == 629198, "a click in a menu still open changes nothing")
	fight(false)
	wait(1)
	expect(not one.off and not two.off, "after it again")
	pick(two, "gears").pick()
	expect(b.art._tex == 774879, "and it takes")
	ns.Window.frame:Hide()
	clean("frames in the window, " .. client)
end
