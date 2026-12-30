local ADDON, ns = ...

ns.VERSION = "0.2.6"

-- The game's fonts have no ş, ğ, ı, Ş, Ğ, İ: they show as boxes. Every text the addon shows goes through ns.T, which
-- writes them as s, g, i (ç, ö, ü are in the fonts and stay). ns.realLetters = true (/bu harf) keeps them.
local LETTERS = {
	["\196\177"] = "i", ["\196\176"] = "I", -- ı İ
	["\196\159"] = "g", ["\196\158"] = "G", -- ğ Ğ
	["\197\159"] = "s", ["\197\158"] = "S", -- ş Ş
}
function ns.T(s)
	if type(s) ~= "string" or ns.realLetters then return s end
	return (s:gsub("[\196\197][\128-\191]", LETTERS))
end

-- Interface language, "tr" or "en" (/bu lang tr|en). Texts are written in both where they are used:
-- ns.L("Türkçe", "English"). The windows are built once, so a change needs a /reload.
ns.lang = "en"
function ns.L(tr, en)
	if ns.lang == "tr" or en == nil then return tr end
	return en
end

-- A value the game hides from addons ("secret": auras and cooldowns in combat on WoW Forever). It cannot be compared,
-- added or used as a table key; check this before touching such a value.
function ns.secret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

ns.LOGO = "Interface\\AddOns\\BuffUpForever\\Media\\Logo"

-- Each character's own settings (BuffUpForeverDB.chars["Name-Realm"]). lang, realLetters and the log are the
-- account's (BuffUpForeverDB itself).
ns.DEFAULTS = {
	mine = true,        -- your own missing buffs on the screen
	party = true,       -- your party's, beside their party frames
	raid = true,        -- a raid's (and members without a frame of the game's): one button for each buff
	partyOnBar = false, -- your party's on the group's buttons, not beside their frames
	layout = "row",     -- your buttons: "row", "column", "list" (with names), "next" (the next one big, the rest small)
	groupLayout = "row", -- the group's buttons
	align = "center",   -- your buttons from the "left", in the "center" of their box or from the "right"
	groupAlign = "center",
	names = true,       -- "next": the big one's name at it
	groupNames = true,
	when = "always",    -- when your buttons show: "always", "combat", "peace" (not in a fight), "group", "instance"
	groupWhen = "always",
	shownWhen = "always", -- when the big Ice Barrier and Frigid Power show: "always", "combat", "peace", "never"
	skin = "game",      -- your buttons: "game" (the bag bar's bronze slot), "cooldown" (the game's Cooldown Manager)
	groupSkin = "game", -- each of the others has its own (0.2.3 and before: one for all)
	partySkin = "game", -- your party's icons beside their frames
	partySize = 1,      -- and their size, as a share of what fits the frame
	rescueSkin = "game",
	trinketSkin = "game", -- (seen with no frame around it: trinketFrame)
	trinket2Skin = "game",
	cureSkin = "game",
	soon = 5,           -- minutes before a buff ends when its button comes back (0: only once it is gone)
	hideMounted = false, -- nothing while you ride
	hideResting = false, -- nothing while you rest (a city, an inn)
	itemsWhere = "out", -- when the food, elixirs and oils you track show: "always", "out" (not in a city or an inn),
	                    -- "instance" (only in a dungeon, raid or battleground)
	autoFood = true,    -- no food of your list in the bags: the best one there for your class is offered
	water = true,       -- the best water in the bags, for who has mana: beside a food (you drink it as you eat), and when
	                    -- your mana is low
	meal = true,        -- your health under half, out of a fight: the best plain food of the bags, else a buff food
	keyItems = false,   -- the one key uses your food, elixirs and oils too (asked once, at its first press with only those left: askedItems)
	rescue = true,      -- in a fight, with your health under rescueAt (%): potion, Healthstone, your abilities, your class's own heal
	rescueAt = 20,
	rescueMarks = {},   -- a button's own mark instead: stone, potion, spell<its first rank> = %
	trinketWhen = "always", -- the upper trinket you wear, if it has a Use:, on a bar of its own: one of ns.TRINKET_WHEN
	trinket2When = "always", -- the lower one
	trinketFrame = "random", -- the frame around it: a key of ns.TRINKET_FRAMES, "random" or "none" (as your buffs' buttons)
	trinket2Frame = "random",
	trinketKey = false, -- the key for your health uses them too
	saverKey = false,   -- the key for your health casts the abilities you added to its buttons too (ns.SAVERS)
	-- (no default: savers, those abilities, the first rank's ID of each in your order; not set: the first one of your class that is `on`)
	cure = true,        -- a poison, a bleeding, a disease or a curse on you: your spell or the item of your bags that takes it off (ns.CURES)
	rescueLow = true,   -- its key does nothing while your health is fine, nor do its buttons, unless rescueFaint (Rescue.lua, watches)
	manaRescue = true,  -- a mage's mana under manaAt (%): the best mana gem; gone: Evocation
	manaAt = 10,
	evoKey = "after",   -- Evocation on the mana key: "after" a gem that went off, "never", "turn" (every second press)
	heal = true,        -- a healer's heals for the target, else the focus, under healAt (%)
	healAt = 50,
	heals = {},         -- [key of ns.HEALS] = true / false: the heals that are buttons (empty: the fastest you know)
	rescueFaint = false, -- there all through the fight, taking clicks, glowing while needed; else seen only then (faint until 0.2.4: its name)
	-- (no default: rescueSide, rescueWay, the rescue buttons' own; not set: the side of your buffs' buttons, in a row)
	locked = false,     -- Alt + drag does not move the buttons
	scale = 1,          -- your buttons' size (1: 36 px); each of the others has its own (0.2.3 and before: yours, until changed)
	groupScale = 1,     -- the group's buttons' size
	rescueSize = 1,
	trinketSize = 1,
	trinket2Size = 1,
	cureSize = 1,
	track = {},         -- [buff key] = true / false; not set: on, unless the buff is a situational one (off)
	bless = {},         -- [class] = a key of ns.BLESSINGS, "none" or "auto" (not set: auto)
	share = true,       -- paladins of the group who have the addon agree who gives which blessing
	assigned = {},      -- [class] = the blessing a leader gave you for it with PallyPower; it counts where bless is auto
	pick = {},          -- [buff key] = the spell of a family you keep on (an armor, an aura, a demon): the one offered
	items = {},         -- the food, elixirs and weapon oils you track, in your order: { id =, kind =, hand = }
	itemAura = {},      -- [item ID] = the name of the buff it gave you, when it is not the name of its spell
	itemImbues = {},    -- [item ID] = which of a weapon's two places it took, where its text told it wrong (true: the imbue's)
	fedNames = {},      -- [buff name] = true: a food gave it in place of Well Fed
	lasts = {},         -- [buff name] = its duration in seconds, as last seen on someone
	places = {},        -- [bar] = { point, relativePoint, x, y } in UIParent's units ([bar .. "V"], "L", "N": its place
	                    -- as a column, a list, next first; up: its rows go up from there); layouts = { [Edit Mode layout's name] = { [bar] = ... } }
	tab = 1,            -- the window's tab used last
}

-- The buffs each class casts, in their order on the screen. Spell IDs, levels and points are the game's own (its spell
-- tables: WoW Forever 1.60.1.71427; the IDs and levels are the same on Classic Era 1.15.9).
--   spell: the buff (its first rank). ranks, levels: every rank and the level it is learned at; a rank lands on a
--     target at most 10 levels under it, so a low level one gets a lower rank ("Target is too low level" else).
--   points: what each rank gives on WoW Forever. camp: the buff of a camp there that gives the same stat
--     (ns.CAMP): the game refuses a cast that is not stronger than it.
--   family: one of these counts (an armor, an aura, an aspect); the one offered is the one you used last, else the
--     first you know of prefer (else of family); travel: never kept as the one to offer.
--   party: you and your group, else only you. skip: classes that get no use of it.
--   any: only you, yet another's on you counts too (their shout); else only your own does (another paladin's aura on you
--     does not replace yours). form: a stance of yours too (a paladin's aura): the game says which one is on.
--   group: its group version (ranks, levels, the reagent of each rank): cast when 3 or more miss it and that reagent
--     is in the bags; its aura counts too.
--   needs: a reagent the buff takes (none in the bags: not offered). rage: the rage it takes (less: not offered).
--   combat: it goes in a fight (Ice Barrier): as one starts its button comes among yours and stays until it ends.
--   show: the buffs shown big with the time they have left, { the ranks of each, lasts = seconds }: the first two it gives
--     you itself, the others are shields of other spells, beside them. cooldown: the spell's own, in seconds.
--   race: only that race has it. off: situational, off until you tick it. weapon: an imbue on the main hand.
--   pet: your pet or demon; gone: the buffs you have instead of one (Demonic Sacrifice); revive: brings a dead one back.
--   carry: something to have in the bags, { spell, the items that count } for each rank, lowest first: missing while none
--     of the highest rank you know is there. make: the spell makes it (click it; needs: the reagent that takes); else the
--     spell only uses it up, and it is bought. used: the buffs of yours that mean it is in use (a Soulstone on someone).
--   blessing: a paladin's blessings, each class its own (Core.blessingFor). label: its name in the window.
-- A passive spell (Omen of Clarity on WoW Forever) is never offered.
ns.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
ns.CLASS_BUFFS = {
	MAGE = {
		{ key = "intellect", spell = 1459, party = true, skip = { "WARRIOR", "ROGUE" },
			ranks = { 1459, 1460, 1461, 10156, 10157 }, levels = { 1, 14, 28, 42, 56 }, points = { 2, 7, 15, 22, 31 },
			camp = "intellect",
			group = { ranks = { 23028 }, levels = { 56 }, reagents = { 17020 } } }, -- Arcane Brilliance: Arcane Powder
		{ key = "armor", family = { 168, 7302, 6117 }, prefer = { 7302, 6117, 168 },
			label = { "Zırh (Frost / Ice / Mage Armor)", "Armor (Frost / Ice / Mage Armor)" } },
		{ key = "barrier", spell = 11426, combat = true, cooldown = 30, -- Ice Barrier (a talent)
			-- the shield; Frigid Power (WoW Forever only: it stays its whole time, also when the shield breaks); Fire Ward or
			-- Frost Ward (they share their cooldown, and last as long as that: never both); Mana Shield
			show = { { 11426, 13031, 13032, 13033, lasts = 60 }, { 1326891, lasts = 60 },
				{ 543, 8457, 8458, 10223, 10225, 6143, 8461, 8462, 10177, 28609, lasts = 30 },
				{ 1463, 8494, 8495, 10191, 10192, 10193, lasts = 60 } } },
		-- (Dampen and Amplify Magic take each other's place on a player: "apart", only one of them is tracked)
		{ key = "dampen", spell = 604, party = true, off = true, apart = "magic",
			ranks = { 604, 8450, 8451, 10173, 10174 }, levels = { 12, 24, 36, 48, 60 } },
		{ key = "amplify", spell = 1008, party = true, off = true, apart = "magic",
			ranks = { 1008, 8455, 10169, 10170 }, levels = { 18, 30, 42, 54 } },
		{ key = "gem", make = true, carry = { { 759, 5514 }, { 3552, 5513 }, { 10053, 8007 }, { 10054, 8008 } }, -- Agate, Jade, Citrine, Ruby
			label = { "Çantada mana taşı", "Mana gem in your bags" } },
	},
	PRIEST = {
		{ key = "fortitude", spell = 1243, party = true,
			ranks = { 1243, 1244, 1245, 2791, 10937, 10938 }, levels = { 1, 12, 24, 36, 48, 60 },
			points = { 4, 10, 26, 42, 56, 70 }, camp = "stamina",
			group = { ranks = { 21562, 21564 }, levels = { 48, 60 }, reagents = { 17028, 17029 } } }, -- Holy, Sacred Candle
		{ key = "spirit", spell = 14752, party = true, skip = { "WARRIOR", "ROGUE" },
			ranks = { 14752, 14818, 14819, 27841 }, levels = { 30, 40, 50, 60 }, points = { 17, 23, 33, 40 }, camp = "spirit",
			group = { ranks = { 27681 }, levels = { 60 }, reagents = { 17029 } } },
		{ key = "innerfire", spell = 588 },
		{ key = "weakness", spell = 2652, race = "Scourge" }, -- Touch of Weakness (Undead)
		{ key = "shadowguard", spell = 18137, race = "Troll" },
		{ key = "shadow", spell = 976, party = true, off = true, ranks = { 976, 10957, 10958 }, levels = { 30, 42, 56 },
			group = { ranks = { 27683 }, levels = { 56 }, reagents = { 17029 } } },
		{ key = "fearward", spell = 6346, party = true, off = true, ranks = { 6346 }, levels = { 20 } },
	},
	DRUID = {
		{ key = "wild", spell = 1126, party = true,
			ranks = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, levels = { 1, 10, 20, 30, 40, 50, 60 },
			points = { 34, 88, 142, 203, 263, 324, 385 }, camp = "wild",
			group = { ranks = { 21849, 21850 }, levels = { 50, 60 }, reagents = { 17021, 17026 } } }, -- Wild Berries, Thornroot
		{ key = "omen", spell = 16864 },
		{ key = "thorns", spell = 467, party = true, off = true,
			ranks = { 467, 782, 1075, 8914, 9756, 9910 }, levels = { 6, 14, 24, 34, 44, 54 } },
		{ key = "seed", carry = { { 20484, 17034 }, { 20739, 17035 }, { 20742, 17036 }, { 20747, 17037 }, { 20748, 17038 } },
			label = { "Çantada Rebirth tohumu", "Rebirth seed in your bags" } },
	},
	PALADIN = {
		{ key = "blessing", blessing = true, party = true, label = { "Blessing'ler (sınıfa göre)", "Blessings (by class)" } },
		{ key = "aura", form = true, family = { 465, 7294, 19746, 19876, 19888, 19891, 20218 }, label = { "Aura", "Aura" } },
		{ key = "fury", spell = 25780, off = true },
		{ key = "divinity", off = true, carry = { { 19752, 17033 } }, -- Divine Intervention
			label = { "Çantada Symbol of Divinity", "Symbol of Divinity in bags" } },
	},
	WARLOCK = {
		{ key = "armor", family = { 687, 706, 403619 }, prefer = { 706, 687 },
			label = { "Zırh (Demon Skin / Demon Armor)", "Armor (Demon Skin / Demon Armor)" } },
		{ key = "pet", pet = true, family = { 688, 697, 712, 691 }, prefer = { 688 }, shard = { [697] = true, [712] = true, [691] = true },
			gone = { 18789, 18790, 18791, 18792 }, label = { "Petin yok", "No pet" } },
		{ key = "breath", spell = 5697, party = true, off = true, ranks = { 5697 }, levels = { 16 } },
		{ key = "detect", family = { 132, 2970, 11743 }, prefer = { 11743, 2970, 132 }, party = true, off = true,
			label = { "Detect Invisibility", "Detect Invisibility" } },
		-- (three items for each rank: plain, and with one or two points in Improved Healthstone)
		{ key = "healthstone", make = true, needs = 6265, carry = { { 6201, 5512, 19004, 19005 }, { 6202, 5511, 19006, 19007 },
			{ 5699, 5509, 19008, 19009 }, { 11729, 5510, 19010, 19011 }, { 11730, 9421, 19012, 19013 } },
			label = { "Çantada Healthstone", "Healthstone in your bags" } },
		{ key = "soulstone", make = true, needs = 6265, used = { 20707, 20762, 20763, 20764, 20765 },
			carry = { { 693, 5232 }, { 20752, 16892 }, { 20755, 16893 }, { 20756, 16895 }, { 20757, 16896 } },
			label = { "Çantada Soulstone", "Soulstone in your bags" } },
	},
	HUNTER = {
		{ key = "aspect", family = { 13165, 13163, 20043, 13161, 5118, 13159, 415423, 469145 }, prefer = { 13165, 13163 },
			travel = { 5118, 13159 }, label = { "Aspect", "Aspect" } },
		{ key = "trueshot", spell = 19506, any = true },
		{ key = "pet", pet = true, spell = 883, revive = 982, label = { "Petin yok", "No pet" } },
	},
	SHAMAN = {
		{ key = "shield", family = { 324, 408510 }, prefer = { 324 }, label = { "Kalkan (Lightning Shield)", "Shield (Lightning Shield)" } },
		{ key = "waterwalk", spell = 546, party = true, off = true, needs = 17058 },  -- Fish Oil
		{ key = "waterbreath", spell = 131, party = true, off = true, needs = 17057 }, -- Shiny Fish Scales
		{ key = "imbue", weapon = true, family = { 8017, 8024, 8033, 8232 }, prefer = { 8232, 8024, 8017, 8033 },
			label = { "Silah büyüsü (Windfury, Flametongue...)", "Weapon imbue (Windfury, Flametongue...)" } },
		{ key = "ankh", carry = { { 20608, 17030 } }, label = { "Çantada Ankh", "Ankh in your bags" } }, -- Reincarnation
	},
	WARRIOR = {
		{ key = "shout", spell = 6673, off = true, rage = 10, any = true },
	},
	ROGUE = { -- (poisons: among the items you track)
		{ key = "flash", carry = { { 1856, 5140 } }, label = { "Çantada Flash Powder", "Flash Powder in your bags" } }, -- Vanish
		{ key = "blinding", off = true, carry = { { 2094, 5530 } }, label = { "Çantada Blinding Powder", "Blinding Powder in your bags" } },
	},
}

-- A paladin's blessings: the blessing, its ranks, and its greater one, which goes on every member of the target's class
-- (3 or more of a class miss it and a Symbol of Kings is in the bags). Its aura counts too.
-- (WoW Forever has no Salvation, Light or Sanctuary: the window offers only the ones the game has.)
-- talent: the talent that makes it stronger (its spell for each point; Classic Era only), better: by how much each point.
ns.SYMBOL_OF_KINGS = 21177
ns.BLESSINGS = {
	might = { spell = 19740, short = "Might", camp = "power", talent = { 20042, 20045, 20046, 20047, 20048 }, better = 0.04,
		ranks = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, levels = { 4, 12, 22, 32, 42, 52, 60 },
		points = { 14, 25, 40, 61, 83, 112, 133 }, group = { ranks = { 25782, 25916 }, levels = { 52, 60 } } },
	wisdom = { spell = 19742, short = "Wisdom", camp = "mana", talent = { 20244, 20245 }, better = 0.1,
		ranks = { 19742, 19850, 19852, 19853, 19854, 25290 }, levels = { 14, 24, 34, 44, 54, 60 },
		points = { 12, 18, 24, 30, 36, 40 }, group = { ranks = { 25894, 25918 }, levels = { 54, 60 } } },
	kings = { spell = 20217, short = "Kings", camp = "kings", ranks = { 20217 }, levels = { 20 }, points = { 10 },
		group = { ranks = { 25898 }, levels = { 60 } } },
	salvation = { spell = 1038, short = "Salvation", ranks = { 1038 }, levels = { 26 },
		group = { ranks = { 25895 }, levels = { 60 } } },
	light = { spell = 19977, short = "Light", ranks = { 19977, 19978, 19979 }, levels = { 40, 50, 60 },
		group = { ranks = { 25890 }, levels = { 60 } } },
	sanctuary = { spell = 20911, short = "Sanctuary", ranks = { 20911, 20912, 20913, 20914 }, levels = { 30, 40, 50, 60 },
		group = { ranks = { 25899 }, levels = { 60 } } },
}
-- (their order in the messages between paladins, as ns.CLASSES is: new ones only at the end)
ns.BLESS_KEYS = { "might", "wisdom", "kings", "salvation", "light", "sanctuary" }
-- PallyPower, the addon many paladins use: how its messages number the blessings and the classes. (Its ninth class is the
-- shaman on WoW Forever and the pets on Classic Era.)
ns.PALLY = { prefix = "PLPWR", keys = { "wisdom", "might", "kings", "salvation", "light", "sanctuary" },
	classes = { "WARRIOR", "ROGUE", "PRIEST", "DRUID", "PALADIN", "HUNTER", "MAGE", "WARLOCK", "SHAMAN" } }
-- What each class wants, the first ones first: one paladin gives the first, the next one the second... (Salvation never by
-- itself for those who tank.)
ns.BLESS_ORDER = {
	WARRIOR = { "kings", "might", "light", "sanctuary" },
	ROGUE = { "kings", "might", "salvation", "light", "sanctuary" },
	PALADIN = { "kings", "wisdom", "might", "light", "sanctuary" },
	DRUID = { "kings", "wisdom", "might", "light", "sanctuary" },
	SHAMAN = { "kings", "wisdom", "might", "salvation", "light", "sanctuary" },
	other = { "kings", "wisdom", "salvation", "light", "sanctuary" },
}
ns.BLESS_STEPS = { "auto", "might", "wisdom", "kings", "salvation", "light", "sanctuary", "none" }

-- WoW Forever's camps: the buff each feature of a camp gives those who sit by it (its aura, and how much it gives). It
-- does not stack with the class buff of the same stat: the game refuses a cast that is not stronger.
ns.CAMP = {
	mana = { aura = 1230587, points = 29 }, wild = { aura = 1230653, points = 308 }, stamina = { aura = 1230124, points = 56 },
	kings = { aura = 1230098, points = 8 }, intellect = { aura = 1229513, points = 25 }, power = { aura = 1230164, points = 90 },
	spirit = { aura = 1229718, points = 32 },
}

-- Spells whose names the game gives in its own language: Drink, Food.
ns.DRINK_SPELL, ns.FOOD_SPELL = 430, 433
ns.WATER_AT = 0.2 -- with no more of your mana than this the water shows (db.water)
ns.MEAL_AT = 0.5 -- with less of your health than this a food shows (db.meal)
-- Well Fed: each food gives its own buff (spell). These are known; others are found by the icon and the name.
ns.WELL_FED_SPELL = 19705
ns.WELL_FED = {}
for _, id in ipairs({ 19705, 19706, 19708, 19709, 19710, 19711, 24799, 24870, 25694, 25941, 18125, 18141, 18191,
	18192, 18193, 18194, 18222, 22730, 25661 }) do ns.WELL_FED[id] = true end
-- What a buff food gives, by the words of its text (lower case), and how much each class wants it: the best one in the
-- bags is offered when your list has none (Core.bagFood). A stat a class does not list counts nothing.
ns.FOOD_STATS = {
	spell = { "spell damage", "spell power", "damage done by magical spells", "damage done by spells" },
	heal = { "healing power", "healing done", "healing spells", "healing by" },
	int = { "intellect" }, spi = { "spirit" }, sta = { "stamina" }, str = { "strength" }, agi = { "agility" },
	ap = { "attack power" }, mp5 = { "mana every 5", "mana per 5" }, crit = { "critical strike" }, hit = { "chance to hit", "hit rating" },
}
ns.FOOD_WEIGHTS = {
	MAGE = { spell = 6, int = 5, mp5 = 4, spi = 3, crit = 2, hit = 2, sta = 1 },
	WARLOCK = { spell = 6, sta = 4, int = 4, spi = 3, mp5 = 2, crit = 2, hit = 2 },
	PRIEST = { heal = 6, mp5 = 5, int = 5, spi = 4, spell = 3, sta = 1 },
	DRUID = { heal = 5, int = 4, mp5 = 4, agi = 4, str = 3, ap = 3, spi = 3, spell = 3, sta = 2 },
	PALADIN = { str = 5, heal = 4, int = 4, ap = 4, mp5 = 3, sta = 3, crit = 3, agi = 2, spell = 2 },
	SHAMAN = { heal = 5, spell = 5, int = 4, mp5 = 4, agi = 3, str = 3, ap = 3, sta = 2, spi = 1 },
	WARRIOR = { str = 6, ap = 5, agi = 4, crit = 4, hit = 4, sta = 3 },
	ROGUE = { agi = 6, ap = 5, str = 4, crit = 4, hit = 4, sta = 2 },
	HUNTER = { agi = 6, ap = 5, crit = 4, hit = 4, int = 3, mp5 = 2, sta = 2 },
}
ns.SOUL_SHARD = 6265

-- The rescue buttons (Rescue.lua): what brings your health back in a fight, a mage's mana, and a healer's heals on the
-- target or the focus. Ranks: lowest first.
-- Healing potions, by the name of their spell (any of them: the game gives it in its own language).
ns.POTION_SPELLS = { 439, 440, 441, 2024, 4042, 17534 }
-- Healthstones, the best ones last: { item, how much health it gives } (plain, then with 1 and 2 points in Improved
-- Healthstone). Anyone may use one a warlock gave them.
ns.HEALTHSTONES = {
	{ 5512, 100 }, { 19004, 110 }, { 19005, 120 }, { 5511, 250 }, { 19006, 275 }, { 19007, 300 }, { 5509, 500 }, { 19008, 550 },
	{ 19009, 600 }, { 5510, 800 }, { 19010, 880 }, { 19011, 960 }, { 9421, 1200 }, { 19012, 1320 }, { 19013, 1440 },
}
-- What takes a poison, a bleeding, a disease or a curse off you, for each the best one first: a spell of your class (it uses
-- nothing up), what First Aid makes, one of your race (minutes of cooldown), then the potions and the rest, which cost more or
-- share the potions' cooldown. A number: an item. (WoW Forever has the tourniquets and the poultices.)
ns.CURE_KINDS = { "poison", "bleed", "disease", "curse" }
do
	local cleanse, purify = { spell = 4987, class = "PALADIN" }, { spell = 1152, class = "PALADIN" }
	local stoneform, shatter = { spell = 20594, cooldown = 180 }, { spell = 1299026, cooldown = 180 } -- (a dwarf's; an orc's, WoW Forever)
	ns.CURES = {
		poison = { cleanse, purify, { spell = 2893, class = "DRUID" }, { spell = 8946, class = "DRUID" }, { spell = 526, class = "SHAMAN" }, -- Abolish Poison, Cure Poison
			19440, 255715, 6453, 6452, stoneform, 3386, 2633, 13462, 223912, 9030 }, -- Anti-Venoms; Potion of Poison Cleansing, Jungle Remedy, Purification, Restorative Potion
		bleed = { 255722, 255721, 255720, stoneform }, -- Surgical, Leather, Woolen Tourniquet
		disease = { cleanse, purify, { spell = 552, class = "PRIEST" }, { spell = 528, class = "PRIEST" }, { spell = 2870, class = "SHAMAN" }, -- Abolish Disease, Cure Disease
			255719, 255718, 255717, 255716, stoneform, 274918, 2633, 13462, 223912, 9030 }, -- the Poultices; Warding Candle
		curse = { { spell = 475, class = "MAGE" }, { spell = 2782, class = "DRUID" }, shatter, 274918, 13462, 223912, 9030 }, -- Remove Lesser Curse, Remove Curse
	}
end
ns.CALM_CURES = { [255722] = true, [255721] = true, [255720] = true, [255719] = true, [255718] = true, [255717] = true, [255716] = true } -- (not in a fight)
ns.CURE_POTIONS = { [2633] = true, [13462] = true, [223912] = true, [9030] = true } -- (on the potions' cooldown)
-- The bleedings, by their spells: the game has no word for those as it has for a poison. From its own tables (mechanic 15).
ns.BLEEDS = {}
for id in ("703 772 1079 1822 1823 1824 1943 3147 4102 4244 5597 5598 6546 6547 6548 8631 8632 8633 8639 8640 8818 9007 9492 9493"
	.. " 9752 9824 9826 9894 9896 9904 10266 11273 11274 11275 11289 11290 11572 11573 11574 11977 12054 12721 13318 13443"
	.. " 13445 13738 14087 14118 14331 14874 14903 15583 15976 16095 16393 16403 16406 16509 17153 17504 18075 18078 18106"
	.. " 18200 18202 19771 21949 24118 24119 24120 24192 24331 24332 27555 27556 27638 28911 28913 29915 30285 407794 412096"
	.. " 412609 414644 417441 417448 424573 424785 430723 436332 458436 458481 458482 462724 462726 462727 462728 462729 462730"
	.. " 468076 1213176 1213442 1231094 1231317 1231387 1231775 1232390 1233361 1235826 1235827 1236125 1245164 1250421 1252000"
	.. " 1263129 1265038 1265039 1265040 1265041 1265042 1265065 1265066 1265067 1265068 1265069 1265883 1271514 1272982"
	.. " 1285903 1287976 1288524 1289140 1289141 1289250 1292029 1293682 1294426 1299332 1299739 1300787 1309069 1310243"
	.. " 1310536 1320824 1323184 1328616 1328617 1334689"):gmatch("%d+") do ns.BLEEDS[tonumber(id)] = true end
ns.TRINKET_SLOTS = { 13, 14 }
ns.TRINKET_BARS = { "trinket", "trinket2" } -- (each one's bar; its settings begin with that)
ns.TRINKET_WHEN = { "always", "combat", "never" }
-- The frames of the game's extra action button (256 x 128, the icon in the middle), by their file IDs, for the trinkets.
-- new: not on Classic Era. camp: never a random one for the other faction.
ns.TRINKET_FRAMES = {
	{ key = "light", file = 629198, name = { "Kutsal Işık", "Holy Light" } },
	{ key = "fire", file = 4880073, new = true, name = { "Ateş", "Fire" } },
	{ key = "water", file = 4880074, new = true, name = { "Su", "Water" } },
	{ key = "air", file = 4880072, new = true, name = { "Hava", "Air" } },
	{ key = "storm", file = 4861473, new = true, name = { "Mavi Fırtına", "Blue Storm" } },
	{ key = "stormviolet", file = 4861474, new = true, name = { "Mor Fırtına", "Violet Storm" } },
	{ key = "stormgold", file = 4861476, new = true, name = { "Altın Fırtına", "Golden Storm" } },
	{ key = "fel", file = 1466424, name = { "Fel", "Fel" } },
	{ key = "emerald", file = 629203, name = { "Zümrüt Rüya", "Emerald Dream" } },
	{ key = "twilight", file = 629202, name = { "Alacakaranlık", "Twilight" } },
	{ key = "soul", file = 796702, name = { "Ruhlar", "Spirits" } },
	{ key = "soulcage", file = 1589183, name = { "Ruh Kafesi", "Soul Cage" } },
	{ key = "crystal", file = 1016656, name = { "Büyücü Kristali", "Mage Crystal" } },
	{ key = "target", file = 667434, name = { "Hedef", "Target Lock" } },
	{ key = "stars", file = 629480, name = { "Yıldızlar", "Stars" } },
	{ key = "gears", file = 774879, name = { "Dişliler", "Gears" } },
	{ key = "alliance", file = 1016652, camp = "Alliance", name = { "Alliance", "Alliance" } },
	{ key = "horde", file = 1016653, camp = "Horde", name = { "Horde", "Horde" } },
	{ key = "blades", file = 1016659, name = { "Bıçaklar", "Blades" } },
	{ key = "treasure", file = 1016658, name = { "Hazine", "Treasure" } },
	{ key = "keg", file = 629738, name = { "Bira Fıçısı", "Brew Keg" } },
	{ key = "web", file = 5907243, new = true, name = { "Örümcek Ağı", "Spider Web" } },
	{ key = "hearth", file = 1016654, name = { "Hearthstone", "Hearthstone" } },
	{ key = "armory", file = 1016651, name = { "Altın Patlama", "Golden Burst" } },
	{ key = "wolves", file = 1016655, name = { "Kurt Başları", "Wolf Heads" } },
}
-- A mage's mana gems, the best ones last, and Evocation.
ns.MANA_GEMS = { 5514, 5513, 8007, 8008 }
ns.EVOCATION = 12051
-- What a class casts on itself with its health low, the first one it knows. at: "player", or "harm" (it takes an enemy
-- target). form: only in that stance (a druid's bear; the heal after it is for the others). mana: it takes mana, so a lower
-- rank shows when there is too little for the highest; it is always there, the others have a cooldown and wait in the line.
-- also: the next one is a button too. last: the end of that line; alone: which the key leaves out (it takes all your mana and
-- an hour to come back).
ns.SELF_HEALS = {
	PRIEST = { { ranks = { 13908, 19236, 19238, 19240, 19241, 19242, 19243 }, also = true }, -- Desperate Prayer: free, its own cooldown
		{ ranks = { 2061, 9472, 9473, 9474, 10915, 10916, 10917 }, mana = true }, { ranks = { 2050, 2052, 2053 }, mana = true } },
	PALADIN = { { ranks = { 633, 2800, 10310 }, also = true, last = true, alone = true }, -- Lay on Hands
		{ ranks = { 19750, 19939, 19940, 19941, 19942, 19943 }, mana = true },
		{ ranks = { 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 }, mana = true } },
	DRUID = { { ranks = { 22842, 22895, 22896 }, form = 1, also = true }, -- Frenzied Regeneration
		{ ranks = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }, mana = true },
		{ ranks = { 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 }, mana = true } },
	SHAMAN = { { ranks = { 8004, 8008, 8010, 10466, 10467, 10468 }, mana = true },
		{ ranks = { 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 }, mana = true } },
	WARLOCK = { { ranks = { 6789, 17925, 17926 }, at = "harm" } }, -- Death Coil
	WARRIOR = { { ranks = { 12975 } } }, -- Last Stand
	MAGE = { { ranks = { 11958 }, also = true, last = true } }, -- Ice Block (a talent): when no potion or Healthstone is ready
}
-- What else you may add to those buttons (the Rescue tab): of your class, what saves you best first. The ranks are the game's own
-- tables', of both clients; one you do not know (a talent, another client's) is not offered. Any other spell of yours can be
-- dropped there. on: a button until you choose. harm: it goes at your target. stance: a warrior's, by its place on the bar.
-- pet: your pet's. when: the macro's condition. unless: not once you know that spell. new: not on Classic Era, where a fight does
-- not let you cast it. shield: a paladin's, after one of which Forbearance (ns.FORBEARANCE seconds) lets you cast none; Lay on
-- Hands waits for them. given: you may have cast it on someone else.
ns.SAVERS = {
	WARRIOR = {
		{ ranks = { 871 }, stance = 2, on = true }, { ranks = { 2565 }, stance = 2 }, -- Shield Wall, Shield Block
		{ ranks = { 5246 }, harm = true }, { ranks = { 12809 }, harm = true }, -- Intimidating Shout, Concussion Blow
		{ ranks = { 676 }, stance = 2, harm = true }, { ranks = { 20230 }, stance = 1 }, -- Disarm, Retaliation
	},
	PALADIN = {
		{ ranks = { 642, 1020 }, on = true, shield = true }, { ranks = { 1311015 }, on = true, shield = true }, -- Divine Shield, Templar's Bulwark (a talent of WoW Forever)
		{ ranks = { 498, 5573 }, on = true, shield = true }, { ranks = { 1022, 5599, 10278 }, shield = true, given = true }, -- Divine Protection, Blessing of Protection
		{ ranks = { 853, 5588, 5589, 10308 }, harm = true }, -- Hammer of Justice
		{ ranks = { 20066 }, harm = true }, -- Repentance
	},
	HUNTER = {
		{ ranks = { 5384 }, on = true }, { ranks = { 19263 }, on = true }, -- Feign Death, Deterrence
		{ ranks = { 781, 14272, 14273 }, harm = true }, { ranks = { 19503 }, harm = true }, { ranks = { 1499, 14310, 14311 }, new = true }, -- Disengage, Scatter Shot, Freezing Trap
	},
	ROGUE = {
		{ ranks = { 5277 }, on = true }, { ranks = { 1856, 1857 } }, { ranks = { 2983, 8696, 11305 } }, -- Evasion, Vanish, Sprint
		{ ranks = { 2094 }, harm = true }, { ranks = { 1776, 1777, 8629, 11285, 11286 }, harm = true }, { ranks = { 14185 } }, -- Blind, Gouge, Preparation
	},
	PRIEST = {
		{ ranks = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, on = true }, -- Power Word: Shield
		{ ranks = { 586, 9578, 9579, 9592, 10941, 10942 } }, { ranks = { 8122, 8124, 10888, 10890 } }, { ranks = { 425294 } }, -- Fade, Psychic Scream, Dispersion
		{ ranks = { 2651, 19289, 19291, 19292, 19293 } }, { ranks = { 1277455 } }, -- Elune's Grace, Confounding Flash (WoW Forever)
	},
	SHAMAN = {
		{ ranks = { 16188 } }, { ranks = { 5730, 6390, 6391, 6392, 10427, 10428 } }, -- Nature's Swiftness, Stoneclaw Totem
		{ ranks = { 2484 } }, { ranks = { 8177 } }, -- Earthbind Totem, Grounding Totem
	},
	MAGE = {
		{ ranks = { 122, 865, 6131, 10230 } }, { ranks = { 1953 } }, -- Frost Nova, Blink
		{ ranks = { 1463, 8494, 8495, 10191, 10192, 10193 } }, { ranks = { 12472 } }, -- Mana Shield, Cold Snap
	},
	WARLOCK = {
		{ ranks = { 7812, 19438, 19440, 19441, 19442, 19443 }, pet = true }, { ranks = { 5484, 17928 } }, -- Sacrifice (the Voidwalker's), Howl of Terror
		{ ranks = { 5782, 6213, 6215 }, harm = true }, { ranks = { 6229, 11739, 11740, 28610 } }, -- Fear, Shadow Ward
	},
	DRUID = {
		{ ranks = { 22812 }, on = true }, { ranks = { 17116 } }, -- Barkskin, Nature's Swiftness
		{ ranks = { 9634 }, when = "noform:1" }, { ranks = { 5487 }, when = "noform:1", unless = 9634 }, -- Dire Bear Form, Bear Form (a second press would leave it)
		{ ranks = { 16689, 16810, 16811, 16812, 16813, 17329 } }, { ranks = { 5211, 6798, 8983 }, harm = true }, -- Nature's Grasp, Bash
	},
}
-- Of any class, by your race: Stoneform, War Stomp, Will of the Forsaken, Escape Artist, Shadowmeld; WoW Forever's Shatter Curse
-- (an orc's) and Will to Survive (a human's)
ns.RACE_SAVERS = { { ranks = { 20594 } }, { ranks = { 20549 } }, { ranks = { 7744 } }, { ranks = { 20589 } }, { ranks = { 20580 }, new = true },
	{ ranks = { 1299026 } }, { ranks = { 1259718 } } }
ns.STANCES = { 2457, 71, 2458 } -- a warrior's: Battle, Defensive, Berserker
ns.MAX_SAVERS = 4
ns.FORBEARANCE = 60

-- The heals a healer may choose for the target or the focus, the fastest first (that one is ticked until you choose).
-- key: in db.heals.
ns.HEALS = {
	PRIEST = {
		{ key = "flash", ranks = { 2061, 9472, 9473, 9474, 10915, 10916, 10917 } }, { key = "lesser", ranks = { 2050, 2052, 2053 } },
		{ key = "heal", ranks = { 2054, 2055, 6063, 6064 } }, { key = "greater", ranks = { 2060, 10963, 10964, 10965, 25314 } },
		{ key = "renew", ranks = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 } },
	},
	PALADIN = {
		{ key = "flash", ranks = { 19750, 19939, 19940, 19941, 19942, 19943 } },
		{ key = "holy", ranks = { 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 } }, { key = "shock", ranks = { 20473, 20929, 20930 } },
	},
	DRUID = {
		{ key = "regrowth", ranks = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 } },
		{ key = "touch", ranks = { 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 } },
		{ key = "rejuvenation", ranks = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 } },
		{ key = "swiftmend", ranks = { 18562 } },
	},
	SHAMAN = {
		{ key = "lesser", ranks = { 8004, 8008, 8010, 10466, 10467, 10468 } },
		{ key = "wave", ranks = { 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 } }, { key = "chain", ranks = { 1064, 10622, 10623 } },
	},
}

-- Who has what (the window's third tab): a column for each buff of every class, shown while someone in the group can
-- cast it or has it.
ns.COLUMNS = {
	{ key = "fortitude", class = "PRIEST", icon = 1243, ids = { 1243, 21562 } },
	{ key = "spirit", class = "PRIEST", icon = 14752, ids = { 14752, 27681 } },
	{ key = "intellect", class = "MAGE", icon = 1459, ids = { 1459, 23028 } },
	{ key = "wild", class = "DRUID", icon = 1126, ids = { 1126, 21849 } },
	{ key = "might", class = "PALADIN", icon = 19740, ids = { 19740, 25782 } },
	{ key = "wisdom", class = "PALADIN", icon = 19742, ids = { 19742, 25894 } },
	{ key = "kings", class = "PALADIN", icon = 20217, ids = { 20217, 25898 } },
	{ key = "salvation", class = "PALADIN", icon = 1038, ids = { 1038, 25895 } },
	{ key = "shadow", class = "PRIEST", icon = 976, ids = { 976, 27683 }, quiet = true }, -- (only once someone has it)
	{ key = "food", food = true, icon = 19705 },
}

ns.MAX_MINE, ns.MAX_GROUP, ns.MAX_PARTY, ns.MAX_ITEMS = 12, 8, 6, 12

-- Key bindings (Esc > Key Bindings > Buff Up Forever, and the window's General tab)
BINDING_HEADER_BUFFUPFOREVER = "Buff Up Forever"
ns.NEXT_COMMAND = "CLICK BuffUpForeverNext:LeftButton"
ns.RESCUE_COMMAND, ns.MANA_COMMAND = "CLICK BuffUpForeverRescue:LeftButton", "CLICK BuffUpForeverMana:LeftButton"
function ns.healCommand(i) return "CLICK BuffUpForeverHeal" .. i .. ":LeftButton" end
function ns.setBindingNames()
	_G["BINDING_NAME_" .. ns.NEXT_COMMAND] = ns.T(ns.L("Sıradaki eksik buff'ı at", "Cast the next missing buff"))
	_G["BINDING_NAME_" .. ns.RESCUE_COMMAND] = ns.T(ns.L("Savaşta acil can: Healthstone, potion, heal", "Rescue in a fight: Healthstone, potion, heal"))
	_G["BINDING_NAME_" .. ns.MANA_COMMAND] = ns.T(ns.L("Savaşta acil mana: mana taşı, Evocation (mage)", "Rescue mana in a fight: mana gem, Evocation (mage)"))
	for i = 1, 4 do
		_G["BINDING_NAME_" .. ns.healCommand(i)] = ns.T(ns.L("Hedefe ya da focus'a heal " .. i, "Heal the target or the focus " .. i))
	end
end
ns.setBindingNames()
