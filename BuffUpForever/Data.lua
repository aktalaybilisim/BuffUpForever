local ADDON, ns = ...

ns.VERSION = "0.1.9"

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
	partyOnBar = false, -- your party's on the group's buttons too, not beside their frames
	layout = "row",     -- your buttons: "row", "column", "list" (with names), "next" (the next one big, the rest small)
	groupLayout = "row", -- the group's buttons
	align = "center",   -- your buttons from the "left", in the "center" of their box or from the "right"
	groupAlign = "center",
	when = "always",    -- when your buttons show: "always", "combat", "peace" (not in a fight), "group", "instance"
	groupWhen = "always",
	shownWhen = "always", -- when the big Ice Barrier and Frigid Power show: "always", "combat", "peace", "never"
	skin = "game",      -- "game" (the bag bar's bronze slot), "cooldown" (the game's Cooldown Manager)
	soon = 5,           -- minutes before a buff ends when its button comes back (0: only once it is gone)
	hideMounted = false, -- nothing while you ride
	hideResting = false, -- nothing while you rest (a city, an inn)
	itemsWhere = "out", -- when the food, elixirs and oils you track show: "always", "out" (not in a city or an inn),
	                    -- "instance" (only in a dungeon, raid or battleground)
	autoFood = true,    -- no food of your list in the bags: the best one there for your class is offered
	water = true,       -- the best water in the bags, for who has mana: beside a food (you drink it as you eat), and when
	                    -- your mana is low
	keyItems = false,   -- the one key uses your food, elixirs and oils too
	locked = false,     -- Alt + drag does not move the buttons
	scale = 1,          -- your buttons' size (1: 36 px)
	groupScale = 1,     -- the group's buttons' size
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
	                    -- as a column, a list, next first); layouts = { [Edit Mode layout's name] = { [bar] = ... } }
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
--   show: the buffs it gives you, { the ranks of each }: shown big, with the time left, once its cooldown (its length
--     in seconds) is over, out of a fight at once.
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
			show = { { 11426, 13031, 13032, 13033 }, { 1326891 } } }, -- the shield, Frigid Power (WoW Forever only)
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
function ns.setBindingNames()
	_G["BINDING_NAME_" .. ns.NEXT_COMMAND] = ns.T(ns.L("Sıradaki eksik buff'ı at", "Cast the next missing buff"))
end
ns.setBindingNames()
