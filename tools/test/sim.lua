-- A fake game: newGame{...} builds a client (WoW Forever or Classic Era) with its spells, items, units and secure
-- buttons, loads the addon's files in TOC order and logs in. Each scenario starts a game of its own and ends in
-- expect(...), so a regression fails `npm test`. sim.js fills %DIR%, %FILES% and %ADDON%.
--
-- What it plays like the game: secure buttons cast what their attributes say (ranks that are too high for the target,
-- weaker buffs than the one on them and targets out of reach are refused), the auras are hidden from addons in a fight
-- on WoW Forever, and a protected frame that is moved, shown, hidden or changed in a fight is an error.
local dir, files, ADDON = "%DIR%", %FILES%, "%ADDON%"
local unpack = unpack or table.unpack

local checks = 0
local function expect(ok, what)
	if not ok then error("FAILED: " .. what, 2) end
	checks = checks + 1
	print("  ok  " .. what)
end

-- ---------------------------------------------------------------------------------------------
-- The spells and items of the fake game

local SP = {} -- [spell ID] = { name, rank, level, dur, scope, points, icon }
local function spell(name, ids, o)
	for i, id in ipairs(ids) do
		SP[id] = { name = name, rank = #ids > 1 and i or nil, level = o.levels and o.levels[i] or 1, dur = o.dur, scope = o.scope or "one",
			points = o.points and o.points[i], camp = o.camp, set = o.set, passive = o.passive, classicOnly = o.classicOnly, pet = o.pet,
			harm = o.harm, stance = o.stance, imbue = o.imbue, icon = o.icon, makes = o.makes, takes = o.takes, also = o.also, heal = o.heal, cures = o.cures, calm = o.calm, upTo = o.upTo }
	end
end
local HOUR = 3600
spell("Arcane Intellect", { 1459, 1460, 1461, 10156, 10157 }, { dur = HOUR, levels = { 1, 14, 28, 42, 56 }, points = { 2, 7, 15, 22, 31 }, camp = 1229513 })
spell("Arcane Brilliance", { 23028 }, { dur = HOUR, levels = { 56 }, scope = "group" })
spell("Frost Armor", { 168, 7300, 7301 }, { dur = 1800, scope = "self", set = "armor" })
spell("Ice Armor", { 7302, 7320, 10219, 10220 }, { dur = 1800, scope = "self", set = "armor" })
spell("Mage Armor", { 6117, 22782, 22783 }, { dur = 1800, scope = "self", set = "armor" })
spell("Ice Barrier", { 11426, 13031 }, { dur = 60, scope = "self", also = 1326891 })
spell("Frigid Power", { 1326891 }, { dur = 60, scope = "self" })
spell("Fire Ward", { 543, 8457 }, { dur = 30, scope = "self" })
spell("Frost Ward", { 6143, 8461 }, { dur = 30, scope = "self" })
spell("Mana Shield", { 1463, 8494 }, { dur = 60, scope = "self" })
spell("Dampen Magic", { 604, 8450 }, { dur = 600, levels = { 12, 24 } })
spell("Amplify Magic", { 1008 }, { dur = 600, levels = { 18 } })
spell("Power Word: Fortitude", { 1243, 1244, 1245, 2791, 10937, 10938 }, { dur = HOUR, levels = { 1, 12, 24, 36, 48, 60 }, points = { 4, 10, 26, 42, 56, 70 }, camp = 1230124 })
spell("Prayer of Fortitude", { 21562, 21564 }, { dur = HOUR, levels = { 48, 60 }, scope = "group" })
spell("Divine Spirit", { 14752, 14818, 14819, 27841 }, { dur = HOUR, levels = { 30, 40, 50, 60 } })
spell("Prayer of Spirit", { 27681 }, { dur = HOUR, levels = { 60 }, scope = "group" })
spell("Shadow Protection", { 976, 10957, 10958 }, { dur = 600, levels = { 30, 42, 56 } })
spell("Prayer of Shadow Protection", { 27683 }, { dur = 1200, levels = { 56 }, scope = "group" })
spell("Inner Fire", { 588, 7128 }, { dur = 600, scope = "self" })
spell("Touch of Weakness", { 2652 }, { dur = 600, scope = "self" })
spell("Shadowguard", { 18137 }, { dur = 600, scope = "self" })
spell("Fear Ward", { 6346 }, { dur = 600, levels = { 20 } })
spell("Mark of the Wild", { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, { dur = HOUR, levels = { 1, 10, 20, 30, 40, 50, 60 } })
spell("Gift of the Wild", { 21849, 21850 }, { dur = HOUR, levels = { 50, 60 }, scope = "group" })
spell("Omen of Clarity", { 16864 }, { dur = 600, scope = "self", passive = true })
spell("Thorns", { 467, 782 }, { dur = 600, levels = { 6, 14 } })
spell("Blessing of Might", { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, { dur = HOUR, levels = { 4, 12, 22, 32, 42, 52, 60 }, set = "bless" })
spell("Blessing of Wisdom", { 19742, 19850, 19852, 19853, 19854, 25290 }, { dur = HOUR, levels = { 14, 24, 34, 44, 54, 60 }, set = "bless" })
spell("Blessing of Kings", { 20217 }, { dur = HOUR, levels = { 20 }, set = "bless" })
spell("Blessing of Salvation", { 1038 }, { dur = HOUR, levels = { 26 }, set = "bless", classicOnly = true })
spell("Greater Blessing of Might", { 25782, 25916 }, { dur = HOUR, levels = { 52, 60 }, scope = "class", set = "bless" })
spell("Greater Blessing of Wisdom", { 25894, 25918 }, { dur = HOUR, levels = { 54, 60 }, scope = "class", set = "bless" })
spell("Greater Blessing of Kings", { 25898 }, { dur = HOUR, levels = { 60 }, scope = "class", set = "bless" })
spell("Greater Blessing of Salvation", { 25895 }, { dur = HOUR, levels = { 60 }, scope = "class", set = "bless", classicOnly = true })
spell("Devotion Aura", { 465 }, { dur = 0, scope = "self", set = "aura" })
spell("Retribution Aura", { 7294 }, { dur = 0, scope = "self", set = "aura" })
spell("Righteous Fury", { 25780 }, { dur = 1800, scope = "self" })
spell("Demon Skin", { 687 }, { dur = 1800, scope = "self", set = "armor" })
spell("Demon Armor", { 706, 1086 }, { dur = 1800, scope = "self", set = "armor" })
spell("Summon Imp", { 688 }, { pet = true })
spell("Summon Voidwalker", { 697 }, { pet = true })
spell("Unending Breath", { 5697 }, { dur = 600, levels = { 16 } })
spell("Burning Wish", { 18789 }, { dur = 1800, scope = "self" })
spell("Aspect of the Hawk", { 13165 }, { dur = 0, scope = "self", set = "aspect" })
spell("Aspect of the Monkey", { 13163 }, { dur = 0, scope = "self", set = "aspect" })
spell("Aspect of the Cheetah", { 5118 }, { dur = 0, scope = "self", set = "aspect" })
spell("Trueshot Aura", { 19506 }, { dur = 1800, scope = "self" })
spell("Call Pet", { 883 }, { pet = true })
spell("Revive Pet", { 982 }, { pet = true })
spell("Lightning Shield", { 324, 325 }, { dur = 600, scope = "self" })
spell("Rockbiter Weapon", { 8017 }, { imbue = true })
spell("Windfury Weapon", { 8232 }, { imbue = true })
spell("Water Breathing", { 131 }, { dur = 600 })
spell("Battle Shout", { 6673 }, { dur = 120, scope = "self" })
spell("Well Fed", { 19705, 19709 }, { dur = 900, scope = "self", icon = 136000 })
spell("Food", { 433, 1131, 18233 }, { dur = 30, scope = "self" })
spell("Nutritious Food", { 1248377, 1248380, 1248390 }, { dur = 30, scope = "self" })
spell("Imbue Balefrost", { 1302305 }, { imbue = true })
spell("Drink", { 430, 1135, 1137, 22734 }, { dur = 30, scope = "self" })
spell("Enriched Manna Biscuit", { 18071 }, { dur = 30, scope = "self" })
spell("Elixir of the Mongoose", { 17538 }, { dur = HOUR, scope = "self" })
spell("Winterfall Firewater", { 17038 }, { dur = 1200, scope = "self" })
spell("Agility", { 12174 }, { dur = 1800 })
spell("Imbue Accuracy", { 1302306 }, { imbue = true })
spell("Firestone", { 17949 }, { imbue = true })
spell("Brilliant Wizard Oil", { 25122 }, { imbue = false })
spell("Lesser Mana Oil", { 25120 }, { imbue = false })
spell("Sharpen Blade", { 2828 }, { imbue = false })
spell("Enhance Blunt Weapon", { 3112 }, { imbue = false })
spell("Instant Poison VI", { 11340 }, { imbue = true })
spell("Crippling Poison", { 3408 }, { imbue = true })
spell("Healing Potion", { 2024, 17534 }, { heal = true })
spell("Fireball", { 133 }, {})
-- What helps in a fight (heal: it leaves no buff)
spell("Flash Heal", { 2061, 9472, 9473, 9474, 10915, 10916, 10917 }, { heal = true })
spell("Lesser Heal", { 2050, 2052, 2053 }, { heal = true })
spell("Greater Heal", { 2060, 10963 }, { heal = true })
spell("Desperate Prayer", { 13908 }, { heal = true })
spell("Flash of Light", { 19750, 19939 }, { heal = true })
spell("Lay on Hands", { 633, 2800 }, { heal = true })
spell("Regrowth", { 8936, 8938 }, { heal = true })
spell("Frenzied Regeneration", { 22842 }, { heal = true })
spell("Death Coil", { 6789 }, { heal = true })
spell("Last Stand", { 12975 }, { heal = true })
spell("Ice Block", { 11958 }, { heal = true })
spell("Divine Shield", { 642, 1020 }, { heal = true })
spell("Divine Protection", { 498, 5573 }, { heal = true })
spell("Blessing of Protection", { 1022, 5599, 10278 }, { heal = true })
spell("Hammer of Justice", { 853, 5588 }, { heal = true, harm = true })
spell("Templar's Bulwark", { 1311015 }, { heal = true })
spell("Freezing Trap", { 1499, 14310 }, { heal = true })
spell("Shadowmeld", { 20580 }, { heal = true })
spell("Seduction", { 6358 }, { heal = true, harm = true })
spell("Will of the Forsaken", { 7744 }, { heal = true })
spell("Cannibalize", { 20577 }, { heal = true })
spell("Smite", { 585, 591 }, { heal = true, harm = true })
spell("Shield Wall", { 871 }, { heal = true, stance = 2 })
spell("Defensive Stance", { 71 }, { heal = true })
spell("Evasion", { 5277 }, { heal = true })
spell("Vanish", { 1856, 1857 }, { heal = true })
spell("Sacrifice", { 7812, 19438 }, { heal = true })
spell("Bear Form", { 5487 }, { heal = true })
spell("Dire Bear Form", { 9634 }, { heal = true })
spell("Evocation", { 12051 }, { heal = true })
-- What takes a poison, a bleeding, a disease off you (upTo: one of a higher level stays)
spell("Anti-Venom", { 7932 }, { cures = { Poison = true }, upTo = 25 })
spell("Strong Anti-Venom", { 7933 }, { cures = { Poison = true }, upTo = 35 })
spell("Woolen Tourniquet", { 1259335 }, { cures = { bleed = true }, upTo = 30, calm = true })
spell("Simple Poultice", { 1259330 }, { cures = { Disease = true }, upTo = 25, calm = true })
spell("Purify", { 1152 }, { cures = { Poison = true, Disease = true }, scope = "self" })
spell("Cleanse", { 4987 }, { cures = { Poison = true, Disease = true }, scope = "self" })
spell("Remove Lesser Curse", { 475 }, { cures = { Curse = true }, scope = "self" })
spell("Stoneform", { 20594 }, { cures = { Poison = true, Disease = true, bleed = true }, scope = "self" })
spell("Purification", { 17550 }, { cures = { Poison = true, Disease = true, Curse = true } })
spell("Major Healthstone", { 23475 }, { heal = true })
spell("Replenish Mana", { 10058 }, { heal = true })
-- What a class carries
spell("Conjure Mana Jade", { 3552 }, { makes = 5513 })
spell("Conjure Mana Citrine", { 10053 }, { makes = 8007 })
spell("Create Healthstone", { 6201, 6202, 5699, 11729, 11730 }, { makes = 19010, takes = 6265 })
spell("Create Soulstone", { 693, 20752, 20755, 20756, 20757 }, { makes = 16895, takes = 6265 })
spell("Soulstone Resurrection", { 20707, 20762, 20763, 20764, 20765 }, { dur = 1800 })
spell("Reincarnation", { 20608 }, { passive = true })
spell("Vanish", { 1856, 1857 }, {})
spell("Rebirth", { 20484, 20739 }, {})
-- WoW Forever's camp buffs
spell("Campfire Tales", { 1229513 }, { dur = HOUR, points = { 25 } })
spell("Hearty Campfire", { 1230124 }, { dur = HOUR, points = { 56 } })
spell("Camp Power", { 1230164 }, { dur = HOUR, points = { 90 } }) -- (these two: not their names in the game)
spell("Camp Kings", { 1230098 }, { dur = HOUR, points = { 8 } })

-- (two trinkets)
spell("Ephemeral Power", { 23271 }, {})
spell("Aura of Protection", { 23506 }, {})
spell("Colossal Smash", { 26167 }, {})
local ITEMS = {
	[6452] = { name = "Anti-Venom", spell = 7932, tip = "Use: Target is cured of poisons up to level 25." },
	[6453] = { name = "Strong Anti-Venom", spell = 7933, level = 20, tip = "Use: Target is cured of poisons up to level 35." },
	[255720] = { name = "Woolen Tourniquet", spell = 1259335, tip = "Use: Target is cured of bleeds up to level 30. Not usable in combat." },
	[255716] = { name = "Simple Poultice", spell = 1259330, tip = "Use: Target is cured of diseases up to level 25. Not usable in combat." },
	[13462] = { name = "Purification Potion", spell = 17550, level = 47, tip = "Use: Attempts to remove one Curse or Bane, one Disease and one Poison from the Imbiber." },
	[17020] = { name = "Arcane Powder" }, [17028] = { name = "Holy Candle" }, [17029] = { name = "Sacred Candle" },
	[21177] = { name = "Symbol of Kings" }, [6265] = { name = "Soul Shard" }, [17057] = { name = "Shiny Fish Scales" },
	[13931] = { name = "Nightfin Soup", spell = 18233,
		tip = "Use: Restores 874 health over 27 sec. If you spend at least 10 seconds eating you will become well fed and gain 8 Mana every 5 seconds for 10 min." },
	[901] = { name = "Spicy Skewer", spell = 1248377, level = 45,
		tip = "Use: Restores 1392 health over 30 sec. If you spend at least 10 sec eating, you will become well fed and gain 9 Spell Damage for 15 min." },
	[902] = { name = "Hearty Roast", spell = 1248380, level = 45,
		tip = "Use: Restores 1392 health over 30 sec. If you spend at least 10 sec eating, you will become well fed and gain 10 Strength for 15 min." },
	[903] = { name = "Grand Feast", spell = 1248390, level = 60,
		tip = "Use: Restores 2148 health over 30 sec. If you spend at least 10 sec eating, you will become well fed and gain 20 Spell Damage for 15 min." },
	[904] = { name = "Scroll of Imbue Balefrost", spell = 1302305,
		tip = "Use: Imbue a staff with magic for 1 hour, reducing your spell targets' Frost resistance by 10." },
	[277494] = { name = "Scroll of Imbue Accuracy", spell = 1302306,
		tip = "Use: Imbue a staff with magic for 1 hour, increasing your chance to hit with spells by 1%." },
	[277900] = { name = "Major Firestone", spell = 17949, tip = "Use: Imbues your weapon with Fire, increasing your spell critical strike chance by 1%. Lasts 1 hour." },
	[20747] = { name = "Lesser Mana Oil", spell = 25120, tip = "Use: While applied to target weapon it restores 10 mana to the caster every 5 seconds. Lasts for 30 minutes." },
	[2862] = { name = "Rough Sharpening Stone", spell = 2828, fits = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true },
		tip = "Use: Increase sharp weapon damage by 2 for 30 minutes." },
	[3239] = { name = "Rough Weightstone", spell = 3112, fits = { [4] = true, [5] = true, [10] = true, [13] = true },
		tip = "Use: Increase the damage of a blunt weapon by 2 for 30 minutes." },
	[8766] = { name = "Morning Glory Dew", spell = 1137, tip = "Use: Restores 2934 mana over 30 sec. Must remain seated while drinking." },
	[1645] = { name = "Moonberry Juice", spell = 1135, level = 35, tip = "Use: Restores 1992 mana over 30 sec. Must remain seated while drinking." },
	[3772] = { name = "Conjured Spring Water", spell = 1135, level = 35,
		tip = "Conjured Item\nUse: Restores 1992 mana over 30 sec. Must remain seated while drinking." },
	[8079] = { name = "Conjured Crystal Water", spell = 22734, level = 55,
		tip = "Conjured Item\nUse: Restores 4,200 mana over 30 sec. Must remain seated while drinking." },
	[13724] = { name = "Enriched Manna Biscuit", spell = 18071, level = 45,
		tip = "Use: Restores 2148 health and 4410 mana over 30 sec. Must remain seated while eating." },
	[905] = { name = "Spirited Tea", spell = 1137, gives = 1137,
		tip = "Use: Restores 2934 mana over 30 sec. Must remain seated while drinking. Also increases your Spirit by 10 for 30 min." },
	[8932] = { name = "Alterac Swiss", spell = 1131, tip = "Use: Restores 2148 health over 30 sec. Must remain seated while eating." },
	[4602] = { name = "Moon Harvest Pumpkin", spell = 1131, level = 35, tip = "Use: Restores 1392 health over 30 sec. Must remain seated while eating." },
	[8076] = { name = "Conjured Sweet Roll", spell = 1131, level = 45,
		tip = "Conjured Item\nUse: Restores 2148 health over 30 sec. Must remain seated while eating." },
	[22895] = { name = "Conjured Cinnamon Roll", spell = 1131, level = 55,
		tip = "Conjured Item\nUse: Restores 3,180 health over 30 sec. Must remain seated while eating." },
	[13452] = { name = "Elixir of the Mongoose", spell = 17538, tip = "Use: Increases Agility by 25 and chance to get a critical hit by 2% for 1 hour." },
	[10309] = { name = "Scroll of Agility IV", spell = 12174, tip = "Use: Increases the target's Agility by 17 for 30 min." },
	[20749] = { name = "Brilliant Wizard Oil", spell = 25122, tip = "Use: While applied to target weapon it increases spell damage by up to 36. Lasts for 30 minutes." },
	[8928] = { name = "Instant Poison VI", spell = 11340, tip = "Use: Coats a weapon with poison that lasts for 30 minutes." },
	[3775] = { name = "Crippling Poison", spell = 3408, tip = "Use: Coats a weapon with poison that lasts for 30 minutes." },
	[13446] = { name = "Major Healing Potion", spell = 17534, tip = "Use: Restores 1050 to 1750 health." },
	[1710] = { name = "Greater Healing Potion", spell = 2024, level = 21, tip = "Use: Restores 455 to 585 health." },
	[19013] = { name = "Major Healthstone", spell = 23475, tip = "Use: Instantly restores 1440 life." },
	[18820] = { name = "Talisman of Ephemeral Power", spell = 23271, loc = "INVTYPE_TRINKET", tip = "Use: Increases damage and healing done by magical spells and effects by up to 175 for 15 sec." },
	[19024] = { name = "Arena Grand Master", spell = 23506, loc = "INVTYPE_TRINKET", tip = "Use: Absorbs 750 to 1250 damage. Lasts 20 sec." },
	[21685] = { name = "Theka's Last Breath", spell = 26167, loc = "INVTYPE_TRINKET", tip = "Equip: Restores 6 Mana per 5 sec.\nUse: Transform all enemies within 10 yds into scarabs, slowing movement speed by 45% for 10 sec. Qiraji and Silithid targets are stunned for 5 sec. (7 Min Cooldown)\nRequires Level 42" },
	[11122] = { name = "Carrot on a Stick", loc = "INVTYPE_TRINKET", tip = "Equip: Increases mount speed by 3%." },
	[8008] = { name = "Mana Ruby", spell = 10058, tip = "Use: Restores 1000 to 1200 mana." },
	[5513] = { name = "Mana Jade" }, [8007] = { name = "Mana Citrine" }, [5510] = { name = "Greater Healthstone" },
	[19010] = { name = "Greater Healthstone" }, [9421] = { name = "Major Healthstone" }, [16895] = { name = "Greater Soulstone" },
	[17030] = { name = "Ankh" }, [5140] = { name = "Flash Powder" }, [17034] = { name = "Maple Seed" }, [17035] = { name = "Stranglethorn Seed" },
	[104] = { name = "Greatsword", loc = "INVTYPE_2HWEAPON", sub = 8 }, [105] = { name = "Maul", loc = "INVTYPE_2HWEAPON", sub = 5 },
	[100] = { name = "Staff", loc = "INVTYPE_2HWEAPON", sub = 10 }, [101] = { name = "Dagger", loc = "INVTYPE_WEAPON", sub = 15 },
	[102] = { name = "Shield", loc = "INVTYPE_SHIELD" },
}

-- ---------------------------------------------------------------------------------------------
-- Frames

local G -- the running game: see newGame
-- An item's text as an addon gets it: "1 hour" is "1 |4hour:hrs;" there, only the screen shows the word that fits the number
-- (INT_SPELL_DURATION_HOURS; minutes are plain)
local function rawTip(id) return ((ITEMS[id].tip or ""):gsub("(%d+) hours?", "%1 |4hour:hrs;")) end
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
local HIDDEN = {} -- a hidden number that has a value: only SetAlpha takes it
local function hide(v) return setmetatable({ _v = v }, HIDDEN) end

-- A frame is protected when it is a secure one, holds one, or a secure one is anchored to it.
local function protected(f, seen)
	if rawget(f, "_secure") then return true end
	seen = seen or {}
	if seen[f] then return false end
	seen[f] = true
	for _, k in ipairs(rawget(f, "_kids") or {}) do if protected(k, seen) then return true end end
	for k in pairs(rawget(f, "_hung") or {}) do if protected(k, seen) then return true end end
	return false
end
local function guard(f, what)
	if G and G.combat and not G.restricted and protected(f) then
		G.blocked[#G.blocked + 1] = tostring(f._name) .. ":" .. what
		error("ADDON_ACTION_BLOCKED " .. tostring(f._name) .. ":" .. what .. "()", 3)
	end
end

-- The game's restricted code: what a frame lets it do (RestrictedFrames.lua), and the globals it has. Another one is an error.
local HANDLES = {}
for k in ([[GetName GetID IsShown IsVisible GetWidth GetHeight GetScale GetEffectiveScale GetRect GetFrameLevel GetFrameStrata IsMouseEnabled
	IsMouseClickEnabled IsMouseMotionEnabled IsProtected GetAttribute GetFrameRef GetEffectiveAttribute GetChildren GetChildList GetParent
	GetMousePosition IsUnderMouse GetNumPoints GetPoint Show Hide SetID SetWidth SetHeight SetScale SetAlpha ClearAllPoints SetPoint SetAllPoints
	SetAttribute ClearBindings ClearBinding SetBindingClick SetBinding Raise Lower SetFrameLevel SetFrameStrata SetParent EnableMouse
	RegisterAutoHide UnregisterAutoHide AddToAutoHide Disable Enable Run RunFor RunAttribute ChildUpdate CallMethod]]):gmatch("%a+") do HANDLES[k] = true end
local function handle(f)
	return setmetatable({}, { __index = function(_, k)
		if not HANDLES[k] then error("a frame in the game's restricted code has no " .. tostring(k)) end
		return function(_, ...)
			if G.combat and not protected(f) then error("Invalid frame handle") end
			local was = G.restricted
			G.restricted = true
			local r = { pcall(f[k], f, ...) }
			G.restricted = was
			if not r[1] then error(r[2], 0) end
			if k == "GetFrameRef" then return r[2] and handle(r[2]) end
			return unpack(r, 2)
		end
	end })
end
local function restricted(f, body, names, ...)
	if body:find("function") then error("The function keyword is not permitted") end
	local only = setmetatable({ IsAltKeyDown = IsAltKeyDown }, { __index = function(_, k) error("the game's restricted code has no " .. k) end })
	return assert(load("local self, " .. names .. " = ... " .. body, "restricted", "t", only))(handle(f), ...)
end

local M = {} -- the methods that do something; any other capitalized one does nothing
local FIELDS = { Text = true, TabSystem = true, NineSlice = true, Bg = true, TitleText = true, CloseButton = true, NotPresentIcon = true }
local function newFrame(name, parent, kind)
	local f = setmetatable({ _name = name, _shown = true, _parent = parent, _kind = kind }, { __index = function(f, k)
		if type(k) == "string" and k:match("^%u") and G and G.auraFrames[f] and (G.combat or G.battleground) then
			error("access to an aura frame is denied while the auras are secret: " .. k, 2)
		end
		if M[k] then return M[k] end
		if FIELDS[k] or type(k) ~= "string" or not k:match("^%u") then return nil end
		return function() end
	end })
	if parent then
		parent._kids = rawget(parent, "_kids") or {}
		table.insert(parent._kids, f)
	end
	if G then G.frames[#G.frames + 1] = f end
	return f
end
function M:SetScript(ev, fn) self["_" .. ev] = fn end
function M:GetScript(ev) return self["_" .. ev] end
function M:HookScript(ev, fn)
	local old = rawget(self, "_" .. ev)
	self["_" .. ev] = function(...) if old then old(...) end fn(...) end
end
function M:RegisterEvent(ev)
	if G.unknownEvents[ev] then error("Attempt to register unknown event \"" .. ev .. "\"") end
	self._events = rawget(self, "_events") or {}
	self._events[ev] = true
end
function M:RegisterUnitEvent(ev, ...) self:RegisterEvent(ev) self._events[ev] = { ... } end
function M:UnregisterEvent(ev) if rawget(self, "_events") then self._events[ev] = nil end end
function M:RegisterForClicks(...) self._clicks = { ... } end
function M:CreateTexture(_, layer) return newFrame(nil, self, "Texture") end
M.CreateMaskTexture, M.CreateFontString, M.CreateAnimationGroup = M.CreateTexture, M.CreateTexture, M.CreateTexture
function M:SetText(s) self._text = s end
function M:GetText() return rawget(self, "_text") end
function M:SetTextColor(r, g, b) self._color = { r, g, b } end
function M:GetStringWidth() return #(rawget(self, "_text") or "") * 5 end
function M:SetTexture(t) self._tex = t end
function M:EnableMouse(v) guard(self, "EnableMouse") self._mouse, self._motion = v and true or false, v and true or false end
function M:IsMouseClickEnabled() return rawget(self, "_mouse") ~= false end
function M:SetMouseMotionEnabled(v) guard(self, "SetMouseMotionEnabled") self._motion = v and true or false end
function M:SetPropagateMouseClicks(v) guard(self, "SetPropagateMouseClicks") self._clicksPass = v and true or false end
function M:SetPropagateMouseMotion(v) guard(self, "SetPropagateMouseMotion") self._passes = v and true or false end
function M:RegisterAutoHide(ttl) -- (SecureHoverDriver.lua: it waits for the pointer to come, counts once that has left)
	if not G.restricted then error("not a frame's own function") end
	G.hovers[self] = { state = "new", ttl = ttl }
end
function M:SetAtlas(a) self._atlas = a end
function M:SetGradient(way, a, b) self._grad = { way, a, b } end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
function M:AddMaskTexture(m) self._mask = m end
function M:RemoveMaskTexture(m)
	if rawget(self, "_mask") ~= m then error("RemoveMaskTexture: not its mask") end
	self._mask = nil
end
function M:GetAtlas() return rawget(self, "_atlas") end
function M:SetDesaturated(v) self._grey = v end
function M:SetBackdropBorderColor(r, g, b) self._edge = { r, g, b } end
function M:SetBlendMode(m) self._blend = m end
function M:GetNormalTexture() return rawget(self, "_normal") end
function M:SetScale(v) guard(self, "SetScale") self._scale = v end
function M:GetScale() return rawget(self, "_scale") or 1 end
function M:GetEffectiveScale() return (rawget(self, "_scale") or 1) * (rawget(self, "_parent") and self._parent:GetEffectiveScale() or 1) end
function M:SetAttribute(a, v)
	guard(self, "SetAttribute")
	self["@" .. a] = v
	local state = rawget(self, "_states") and a:match("^state%-(.+)")
	local body = state and rawget(self, "@_onstate-" .. state)
	if body then restricted(self, body, "stateid, newstate", state, v) end
end
function M:GetAttribute(a) return rawget(self, "@" .. a) end
function M:SetPoint(p, rel, rp, x, y)
	guard(self, "SetPoint")
	if type(rel) == "number" then rel, rp, x, y = rawget(self, "_parent"), p, rel, rp end
	self._pt = { p, rel, rp, x, y }
	if type(rel) == "table" then
		rel._hung = rawget(rel, "_hung") or {}
		rel._hung[self] = true
	end
end
function M:SetAllPoints(rel) self:SetPoint("TOPLEFT", rel or rawget(self, "_parent"), "TOPLEFT", 0, 0) end
function M:ClearAllPoints()
	guard(self, "ClearAllPoints")
	local pt = rawget(self, "_pt")
	if pt and type(pt[2]) == "table" and rawget(pt[2], "_hung") then pt[2]._hung[self] = nil end
	self._pt = nil
end
function M:GetPoint() local p = rawget(self, "_pt") if p then return unpack(p, 1, 5) end end
function M:SetSize(w, h) guard(self, "SetSize") self._w, self._h = w, h end
function M:SetWidth(w) guard(self, "SetWidth") self._w = w end
function M:SetHeight(h) guard(self, "SetHeight") self._h = h end
function M:GetSize() return rawget(self, "_w") or 0, rawget(self, "_h") or 0 end
function M:GetWidth() return rawget(self, "_w") or 0 end
function M:GetHeight() return rawget(self, "_h") or 0 end
function M:SetJustifyH(v) self._just = v end
-- Where a frame is, from its anchor (one point, to its parent or UIParent): only where a scenario asks for it
-- (G.geometry), in its own units
function M:GetRect()
	if not (G and G.geometry) then return nil end
	local w, h = self:GetSize()
	if self == UIParent then return 0, 0, w, h end
	local pt = rawget(self, "_pt")
	if not pt then return nil end
	local rel = type(pt[2]) == "table" and pt[2] or UIParent
	local l, b, rw, rh = rel:GetRect()
	if not l then return nil end
	local k = rel:GetEffectiveScale() / self:GetEffectiveScale()
	l, b, rw, rh = l * k, b * k, rw * k, rh * k
	local function at(p, lo, size, low, high) return p:find(low) and lo or p:find(high) and lo + size or lo + size / 2 end
	local rp = type(pt[3]) == "string" and pt[3] or pt[1]
	local x, y = at(rp, l, rw, "LEFT", "RIGHT") + (pt[4] or 0), at(rp, b, rh, "BOTTOM", "TOP") + (pt[5] or 0)
	return x - at(pt[1], 0, w, "LEFT", "RIGHT"), y - at(pt[1], 0, h, "BOTTOM", "TOP"), w, h
end
function M:GetLeft() if rawget(self, "_left") then return self._left end return (self:GetRect()) end
function M:GetTop()
	if rawget(self, "_top") then return self._top end
	local _, b, _, h = self:GetRect()
	return b and b + h
end
function M:GetRight() local l, _, w = self:GetRect() return l and l + w end
function M:GetBottom() local _, b = self:GetRect() return b end
function M:GetCenter() return 0, 0 end
function M:GetFrameLevel() return rawget(self, "_level") or 1 end
function M:SetFrameLevel(v) guard(self, "SetFrameLevel") self._level = v end
function M:GetFrameStrata() return rawget(self, "_strata") or "MEDIUM" end
function M:SetFrameStrata(v) guard(self, "SetFrameStrata") self._strata = v end
function M:IsShown() return self._shown == true end
function M:IsVisible()
	if not self._shown then return false end
	local p = rawget(self, "_parent")
	return p == nil or p:IsVisible()
end
local function tell(f, ev) -- OnShow / OnHide reach the children that are shown too
	local fn = rawget(f, "_" .. ev)
	if fn then fn(f) end
	for _, k in ipairs(rawget(f, "_kids") or {}) do if k._shown then tell(k, ev) end end
end
function M:Show()
	if self._shown then return end
	guard(self, "Show")
	self._shown = true
	if self:IsVisible() then tell(self, "OnShow") end
end
function M:Hide()
	if not self._shown then return end
	guard(self, "Hide")
	local was = self:IsVisible()
	self._shown = false
	if was then tell(self, "OnHide") end
end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:SetAlpha(a) self._alpha = getmetatable(a) == HIDDEN and a._v or a end
function M:IsEventRegistered(ev) return (rawget(self, "_events") or {})[ev] ~= nil end
function M:GetFrameRef(label) return rawget(self, "frameref-" .. label) end
function M:SetChecked(v) self._checked = v end
function M:GetChecked() return rawget(self, "_checked") end
function M:Enable() self._off = nil end
function M:Disable() self._off = true end
function M:IsMouseOver() return rawget(self, "_over") == true end
function M:SetMovable(v) self._movable = v end
function M:StartMoving()
	guard(self, "StartMoving")
	if not rawget(self, "_movable") then error("StartMoving: not movable") end
	self._moving = true
end
function M:StopMovingOrSizing() self._moving = nil end
function M:SetCooldown(st, d)
	if st == SECRET or d == SECRET then error("SetCooldown: secret values are not allowed when tainted") end
	self._cd = { st, d }
end
function M:SetCooldownFromDurationObject(d) self._durObj = d end
function M:Clear() self._cd = nil end
function M:GetName() return self._name end
function M:GetParent() return rawget(self, "_parent") end
function M:SetParent(p)
	guard(self, "SetParent")
	local was, old = self:IsVisible(), rawget(self, "_parent")
	for i, k in ipairs(old and rawget(old, "_kids") or {}) do if k == self then table.remove(old._kids, i) break end end
	self._parent = p
	if p then
		p._kids = rawget(p, "_kids") or {}
		table.insert(p._kids, self)
	end
	local is = self:IsVisible()
	if was ~= is then tell(self, is and "OnShow" or "OnHide") end
end
function M:GetChildren()
	local out = {}
	for _, k in ipairs(rawget(self, "_kids") or {}) do if k._kind ~= "Texture" then out[#out + 1] = k end end
	return unpack(out)
end
-- the tooltip
function M:SetOwner(o) self._owner, self._lines = o, {} end
function M:GetOwner() return rawget(self, "_owner") end
function M:IsOwned(o) return self._shown and rawget(self, "_owner") == o end
function M:AddLine(s) self._lines = rawget(self, "_lines") or {} table.insert(self._lines, tostring(s)) end
function M:AddMessage(s) G.said[#G.said + 1] = s end

-- ---------------------------------------------------------------------------------------------
-- The game

-- A buff on a unit, as the game keeps it. o: { left = seconds, mine =, by = unit, points = }
local function give(u, id, o)
	o = o or {}
	local s = SP[id]
	local list = G.units[u].auras
	for i = #list, 1, -1 do
		local other = SP[list[i].id]
		if other and (other.name == s.name or (s.set and other.set == s.set and (s.set ~= "bless" or list[i].by == (o.by or "player")))) then table.remove(list, i) end
	end
	local dur = o.dur or s.dur or 0
	list[#list + 1] = { id = id, name = o.name or s.name, icon = s.icon or ("i" .. id), dur = dur, exp = dur == 0 and 0 or G.clock + (o.left or dur),
		by = o.by or "player", points = { o.points or s.points or 0 } }
	return list[#list]
end
local function take(u, name)
	local list = G.units[u].auras
	for i = #list, 1, -1 do if not name or list[i].name == name then table.remove(list, i) end end
end
local function onUnit(u, name)
	for _, a in ipairs(G.units[u].auras) do if a.name == name and (a.exp == 0 or a.exp > G.clock) then return a end end
end

-- The state drivers (SecureStateDriver.lua): "[conditions] value; value", set anew only when it is another one
local conditions
local function drive()
	local was = G.restricted
	for f, drivers in pairs(G.drivers) do
		for attribute, values in pairs(drivers) do
			for clause in (values .. "; "):gmatch("(.-); ") do
				local cond, value = clause:match("^(%[.*%]) (.+)$")
				if not cond or conditions(cond) then
					value = value or clause
					G.restricted = true
					if f:GetAttribute(attribute) ~= value then f:SetAttribute(attribute, value) end
					G.restricted = was
					break
				end
			end
		end
	end
end
local function hover(elapsed)
	for f, h in pairs(G.hovers) do
		local at = rawget(f, "_pt")
		if not f:IsVisible() then G.hovers[f] = nil
		elseif G.pointer and (G.pointer == f or at and at[2] == G.pointer) then h.state = true
		elseif h.state == true then h.state = h.ttl
		elseif h.state == "new" then h.state = false
		elseif h.state then
			h.state = h.state - elapsed
			if h.state <= 0 then
				G.hovers[f], G.restricted = nil, true
				f:Hide()
				G.restricted = false
			end
		end
	end
end
local DRIVES = { PLAYER_TARGET_CHANGED = true, PLAYER_FOCUS_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true, MODIFIER_STATE_CHANGED = true }

local function fire(event, ...)
	for _, f in ipairs(G.frames) do
		local ev = rawget(f, "_events")
		local units, mine = ev and ev[event], true
		if type(units) == "table" then
			mine = false
			for _, u in ipairs(units) do mine = mine or u == (...) end
		end
		if units and mine and rawget(f, "_OnEvent") then f._OnEvent(f, event, ...) end
	end
	if DRIVES[event] then drive() end
end

-- Time passes: timers run as they are due, OnUpdate four times a second on the frames shown.
local function wait(seconds)
	local till = G.clock + seconds
	while G.clock < till - 0.001 do
		G.clock = G.clock + 0.25
		for _, u in pairs(G.units) do
			for i = #u.auras, 1, -1 do if u.auras[i].exp ~= 0 and u.auras[i].exp <= G.clock then table.remove(u.auras, i) u.expired = true end end
		end
		for name, u in pairs(G.units) do if u.expired then u.expired = nil fire("UNIT_AURA", name, {}) end end
		local due = {}
		for i = #G.timers, 1, -1 do if G.timers[i].at <= G.clock then table.insert(due, 1, table.remove(G.timers, i)) end end
		for _, t in ipairs(due) do t.fn() end
		drive()
		hover(0.25)
		for _, f in ipairs(G.frames) do
			if rawget(f, "_OnUpdate") and f:IsVisible() then f._OnUpdate(f, 0.25) end
		end
	end
end

-- The highest rank you know of a spell by its name
local function top(name)
	local best
	for id in pairs(G.known) do
		if SP[id] and SP[id].name == name and (not best or (SP[id].rank or 0) > (SP[best].rank or 0)) then best = id end
	end
	return best
end

local function refuse(msg) fire("UI_ERROR_MESSAGE", 50, msg) return false end

-- Takes off you what a spell or an item is for. False: there is nothing of it (G.tellsLevel: or none it is strong enough for).
local function cured(s)
	local any, left = false, {}
	for _, a in ipairs(G.debuffs) do
		local mine = s.cures[a.kind or "bleed"] and a.id ~= 6788 -- (Weakened Soul: none of them)
		any = any or mine
		if not mine or G.fails or (s.upTo and a.level > s.upTo) then left[#left + 1] = a end
	end
	if not any or (G.tellsLevel and #left == #G.debuffs) then return false end
	G.debuffs = left
	G.timers[#G.timers + 1] = { at = G.clock + 0.1, fn = function() fire("UNIT_AURA", "player", {}) end }
	return true
end

-- You cast a spell (a name, "Name(Rank 3)", on a unit) and the server answers.
local function cast(what, unit)
	local byID = type(what) == "number" and what
	if byID then what = SP[byID].name end
	local name, rank = what:match("^(.-)%(%a+ (%d+)%)$")
	if not byID and what:find("%(%a+%)$") then return refuse("Spell not learned") end -- (read as a rank)
	name = name or what
	local id = byID or top(name)
	if rank then
		for i in pairs(G.known) do if SP[i].name == name and SP[i].rank == tonumber(rank) then id = i end end
		if not id or SP[id].rank ~= tonumber(rank) then return refuse("Spell not learned") end
	end
	if not id then return refuse("Spell not learned") end
	if G.target and unit == "target" then unit = G.target elseif G.focus and unit == "focus" then unit = G.focus end
	local s, u = SP[id], G.units[unit or "player"]
	if s.harm then -- (it goes at your target)
		unit = G.target
		if not (unit and G.units[unit].foe) then return refuse("You have no target.") end
		u = G.units[unit]
	end
	G.casts[#G.casts + 1] = what .. ">" .. (unit or "-")
	if s.stance and G.stance ~= s.stance then return refuse("Must be in Defensive Stance") end
	if s.cures and not cured(s) then return refuse(SPELL_FAILED_NOTHING_TO_DISPEL) end
	if name == "Defensive Stance" then G.stance = 2 fire("UPDATE_SHAPESHIFT_FORM") end
	if name == "Call Pet" and G.petGone then return refuse(G.petGone) end -- (none to call, or a dead one)
	if s.makes then
		if G.bagsFull then return refuse(ERR_INV_FULL) end
		local shard, has
		for _, e in ipairs(G.bags) do
			if e.n > 0 and e.id == s.makes then has = true elseif e.n > 0 and e.id == s.takes then shard = e end
		end
		if has then return refuse("You can't carry any more of those items.") end
		if s.takes and not shard then return refuse("Reagent missing") end
		if shard then shard.n = shard.n - 1 end
		G.timers[#G.timers + 1] = { at = G.clock + 1, fn = function() -- (it gets to the bags a moment later)
			G.bags[#G.bags + 1] = { id = s.makes, n = 1 }
			fire("BAG_UPDATE_DELAYED")
		end }
	elseif s.pet then
		G.units.pet, G.petGone = { name = "Pet", auras = {} }, nil
	elseif s.imbue ~= nil then
		G.enchants[1] = { { left = G.client == "forever" and 3600 or 300, type = 3 } }
	else
		if not u then return refuse("No target") end
		if u.far or u.unseen then return refuse("Out of range") end
		if u.wall then return refuse(SPELL_FAILED_LINE_OF_SIGHT) end
		if s.scope ~= "self" and s.level > (u.level or 60) + 10 then return refuse(SPELL_FAILED_LOWLEVEL) end
		if s.camp then
			for _, a in ipairs(u.auras) do if a.id == s.camp and (s.points or 0) <= a.points[1] then return refuse(SPELL_FAILED_AURA_BOUNCED) end end
		end
		local on = {}
		if s.scope == "one" then
			on = { unit }
		elseif s.scope == "self" then
			on = { "player" }
		else
			for n, m in pairs(G.units) do
				if n ~= "pet" and not m.unseen and not m.dead and (s.scope ~= "class" or m.class == u.class)
					and (s.scope ~= "group" or G.client == "forever" or (m.sub or 1) == (u.sub or 1)) then on[#on + 1] = n end
			end
		end
		if not s.heal and not s.cures then for _, n in ipairs(on) do give(n, id) end end
		if s.also and G.client == "forever" then give("player", s.also) end
		G.auraUnits = on
	end
	G.casting = (G.casting or 0) + 1
	local guid = "cast" .. G.casting
	fire("UNIT_SPELLCAST_SENT", "player", G.hideTarget and SECRET or u and u.name or "", guid, id)
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", guid, id)
	for _, n in ipairs(G.auraUnits or {}) do fire("UNIT_AURA", n, {}) end
	G.auraUnits = nil
	if s.pet then fire("UNIT_PET", "player") end
	if s.imbue ~= nil then fire("WEAPON_ENCHANT_CHANGED") end
	return true
end

local useItem
-- With G.slow an item takes 3 seconds to put on a weapon, as in the game: a press in the cast's last 0.4 seconds is
-- queued, an earlier one is refused (its own cast fails, not the one under way).
local function slowly(id, slot)
	local c, spell = G.coating, ITEMS[id].spell
	if c and c.ends - G.clock > 0.4 then
		fire("UNIT_SPELLCAST_FAILED", "player", "other", spell)
		return refuse("Another action is in progress")
	elseif c then
		c.next = { id, slot }
		return true
	end
	G.coated = (G.coated or 0) + 1
	c = { guid = "coat" .. G.coated, ends = G.clock + 3 }
	G.coating = c
	fire("UNIT_SPELLCAST_START", "player", c.guid, spell)
	G.timers[#G.timers + 1] = { at = c.ends, fn = function()
		if G.coating ~= c then return end -- (broken off)
		G.coating = nil
		useItem(id, slot, c.guid)
		if c.next then slowly(c.next[1], c.next[2]) end
	end }
	return true
end

function useItem(id, slot, guid, worn)
	local it = worn and { n = 1 } or nil
	for _, e in ipairs(G.bags) do if e.id == id and e.n > 0 then it = e end end
	if not it then return refuse("Item not found") end
	if math.max(ITEMS[id].level or 1, ITEMS[id].scales or 1) > (G.units.player.level or 60) then return refuse(ERR_SCALING_STAT_ITEM_LEVEL_TOO_LOW) end -- (scales: GetItemInfo does not tell that one)
	if ITEMS[id].fits and not ITEMS[id].fits[ITEMS[G.equipped[slot or 16]].sub] then return refuse(ERR_INVALID_ITEM_TARGET) end -- (fits: the weapons it goes on)
	local s = SP[ITEMS[id].spell]
	if (G.itemCD[id] or 0) > G.clock then return refuse("Item is not ready yet") end
	local text, pool = (ITEMS[id].tip or ""):lower(), G.mana or G.pool -- (the game does not waste one on a full bar)
	if not text:find(" over ") and not text:find("every") then
		if (text:find("restores .- health") or text:find("restores .- life")) and (G.units.player.hp or 1) >= 1 then return refuse("You are already at full health.") end
		if text:find("restores .- mana") and pool and pool[1] >= pool[2] then return refuse("You are already at full mana.") end
	end
	if s.cures then
		if s.calm and G.combat then return refuse("You are in combat") end
		if not cured(s) then return refuse(SPELL_FAILED_NOTHING_TO_DISPEL) end
		for other, i in pairs(ITEMS) do if i.spell and SP[i.spell].cures and (SP[i.spell].upTo ~= nil) == (s.upTo ~= nil) then G.itemCD[other] = G.clock + 60 end end
	end
	if worn then G.itemCD[id] = G.clock + 120 end
	if s.heal then for other, i in pairs(ITEMS) do if i.spell and SP[i.spell].name == s.name then G.itemCD[other] = G.clock + 120 end end end
	if G.slow and s.imbue ~= nil and not guid then return slowly(id, slot) end
	G.casts[#G.casts + 1] = "item:" .. id .. (slot and (">" .. slot) or "")
	it.n = it.n - 1
	for seq, at in pairs(G.sequence or {}) do -- (a cast sequence that was begun goes on, wherever the item was used from)
		local steps = {}
		for name in (seq .. ", "):gmatch("(.-), ") do steps[#steps + 1] = name end
		if steps[at] == "item:" .. id then G.sequence[seq] = at % #steps + 1 end
	end
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", guid or "item", ITEMS[id].spell)
	if s.imbue ~= nil then
		local function on() -- (it wipes what is in its place)
			local hand, type = slot == 17 and 2 or 1, (s.imbue and not G.noImbues) and 3 or 2
			local now = { { left = s.imbue and 3600 or 1800, type = type } }
			for _, e in ipairs(G.client == "forever" and G.enchants[hand] or {}) do if e.type ~= type then now[#now + 1] = e end end
			G.enchants[hand] = now
			fire("WEAPON_ENCHANT_CHANGED")
		end
		if G.slow then G.timers[#G.timers + 1] = { at = G.clock + 0.3, fn = on } else on() end -- (the server's word comes a moment later)
	elseif s.dur then
		give("player", ITEMS[id].gives or ITEMS[id].spell)
		fire("UNIT_AURA", "player", {})
	end
	fire("BAG_UPDATE_DELAYED")
	return true
end

-- What a macro line's conditions say: the unit to cast on; false: none of them holds. ("[@target,help,nodead][@player]")
function conditions(text)
	if not text then return "player" end
	for set in text:gmatch("%[(.-)%]") do
		local unit, ok = nil, true
		for c in (set .. ","):gmatch("(.-),") do
			local u = unit or "target"
			local m = G.units[u == "target" and G.target or u == "focus" and G.focus or u]
			if c:find("^@") then unit = c:sub(2)
			elseif c == "help" then ok = ok and m ~= nil and not m.foe
			elseif c == "harm" then ok = ok and m ~= nil and m.foe == true
			elseif c == "nodead" then ok = ok and not (m and m.dead)
			elseif c:find("^nochanneling:") then ok = ok and G.channel ~= c:match(":(.+)$")
			elseif c == "mod:alt" then ok = ok and G.alt == true
			elseif c:find("^stance:") then ok = ok and (G.stance or 0) == tonumber(c:match("%d+"))
			elseif c:find("^noform:") then ok = ok and (G.stance or 0) ~= tonumber(c:match("%d+"))
			elseif c:find("^form:") then ok = ok and (G.stance or 0) == tonumber(c:match("%d+"))
			else error("a macro condition the game does not know: " .. c) end
		end
		if ok then return unit or G.target and "target" or "player" end
	end
	return false
end

local click
-- A macro's lines, as the game runs them. /cast: not on cooldown, nor after another one of the same press (the global
-- cooldown). /castsequence (Blizzard's CastSequenceManager.lua): it goes on only when its cast went off.
local function runMacro(text)
	if #text > 255 then error("a macro of " .. #text .. " letters") end
	local function try(name, unit)
		if name == "null" then return false end
		if G.gone then return refuse("Another action is in progress") end -- (one press, also through the buttons it presses)
		local full = name:match("^(.-)%(") or name
		local rank, id = tonumber(name:match("%(%a+ (%d+)%)")), top(full)
		for i in pairs(rank and G.known or {}) do if SP[i] and SP[i].name == full and SP[i].rank == rank then id = i end end
		local pool = G.mana or G.pool
		if pool and id and ((G.costs or {})[id] or 0) > pool[1] then G.gone = true return refuse("Not enough mana") end
		if (G.cdStart or 0) > 0 and G.cdStart + G.cdDur > G.clock and (not G.cdOf or G.cdOf == name) then G.gone = true return refuse("Not ready") end
		G.gone = true -- (one try with each press: after a spell that failed the game tries no other)
		return cast(name, unit) and true or false
	end
	for l in text:gmatch("[^\n]+") do
		local verb, rest = l:match("^/(%a+) ?(.*)$")
		local cond, what, on
		for clause in ((rest or "") .. "; "):gmatch("(.-); ") do -- ("[form:1] A; [@player] B": the first whose conditions hold)
			cond, what = clause:match("^(%[.*%]) (.+)$")
			if not cond then what = clause end
			if not cond and clause:find("^%[") then cond, what = clause, "" end
			on = conditions(cond)
			if on then break end
		end
		what = what or rest
		local item, worn = verb == "use" and what:match("^item:(%d+)$"), verb == "use" and tonumber(what) -- (/use 13: what you wear there)
		local seq = verb == "castsequence" and what:match("^reset=combat (.+)$")
		local spell = verb == "cast" and what
		if on == false and (item or seq or spell or verb == "stopmacro") then
			-- (not now)
		elseif verb == "stopmacro" then
			return
		elseif verb == "click" then
			local b = _G[what] or error("no button " .. what)
			if b:GetAttribute("*type1") == "macro" then error("a macro may not press a button with another macro") end
			click(b)
		elseif item then
			useItem(tonumber(item))
		elseif worn then
			if ITEMS[G.equipped[worn]] and ITEMS[G.equipped[worn]].spell then useItem(G.equipped[worn], nil, nil, true) end
		elseif seq then
			local steps = {}
			for name in (seq .. ", "):gmatch("(.-), ") do steps[#steps + 1] = name end
			G.sequence = G.sequence or {}
			local at = G.sequence[seq] or 1
			local thing = steps[at]:match("^item:(%d+)$")
			G.sequence[seq] = at
			if thing then useItem(tonumber(thing)) elseif try(steps[at], on) then G.sequence[seq] = at % #steps + 1 end
		elseif spell then
			try(spell, on)
		else
			error("a macro line the game does not know: " .. l)
		end
	end
end

-- A click on a secure button as the game does it: PreClick, the action of its attributes, OnClick, PostClick, on each
-- edge it is registered for.
function click(b, button, modifier)
	button = button or "LeftButton"
	local alt = G.alt
	G.shift, G.alt = modifier == "shift", alt or modifier == "alt"
	local n = button == "RightButton" and "2" or "1"
	local function get(a) -- (the game's own order: "type1" alone is a plain click only)
		local prefix = modifier and (modifier .. "-") or ""
		for _, k in ipairs({ prefix .. a .. n, "*" .. a .. n, prefix .. a .. "*", "*" .. a .. "*", a }) do
			local v = b:GetAttribute(k)
			if v ~= nil then return v end
		end
	end
	local both = false -- (registered for the press and the release)
	for _, c in ipairs(b._clicks or {}) do both = both or (#b._clicks > 1 and c:find("Down") ~= nil) end
	local outer = G.inClick
	G.inClick = true
	if not outer then G.gone = false end
	for _, down in ipairs(both and { true, false } or { false }) do
		local go = true -- (false from the wrap: the game leaves the click itself out, not what is after it)
		if rawget(b, "_PreClick") then b._PreClick(b, button, down) end
		if rawget(b, "_wrap") then -- (the game's own code, which may change a button in a fight)
			go = b._wrap(b, button, down) ~= false
		end
		if go and not down and b._secure then
			local kind = get("type")
			if kind == "spell" then cast(get("spell"), get("unit"))
			elseif kind == "item" then useItem(tonumber(get("item"):match("%d+")), get("target-slot"))
			elseif kind == "macro" then runMacro(get("macrotext")) end
		end
		if go and rawget(b, "_OnClick") then b._OnClick(b, button, down) end
		if rawget(b, "_PostClick") then b._PostClick(b, button, down) end
	end
	G.inClick = outer
	G.shift, G.alt = false, alt
end

-- A click of the mouse on a button's place (`click` is a key's, or a macro's). False: the button does not take it, it goes to the
-- world, or to a frame over the button. The pointer stays there until G.pointer is nil.
local function mouse(b, button, modifier)
	local alt = G.alt
	G.pointer, G.alt = b, alt or modifier == "alt"
	fire("MODIFIER_STATE_CHANGED")
	local takes = b:IsVisible() and rawget(b, "_mouse") ~= false
	for f in pairs(rawget(b, "_hung") or {}) do -- (a frame that lies over it and takes the mouse)
		if rawget(f, "_mouse") == true and f:IsVisible() then takes = false end
	end
	if takes then click(b, button, modifier) end
	hover(0) -- (the same frame: the pointer is still there)
	G.alt = alt
	fire("MODIFIER_STATE_CHANGED")
	return takes
end

-- A fight starts or ends
local function fight(on)
	if on then
		fire("PLAYER_REGEN_DISABLED")
		G.combat = true
	else
		G.combat, G.sequence = false, nil
		fire("PLAYER_REGEN_ENABLED")
	end
	if G.client == "forever" then fire("ADDON_RESTRICTION_STATE_CHANGED", 0, on and 1 or 0) end
end

-- o: client ("forever" or "classic"), class, race, level, known (spell IDs), bags ({ { id, n } }), party / raid (a list
-- of { name, class, level, sub, far, unseen }), db (saved settings), compact (raid-style party frames), noFrames,
-- before(G): last changes before the addon loads, lang
local function newGame(o)
	local forever = (o.client or "forever") == "forever"
	for k in pairs(_G) do if type(k) == "string" and (k:find("^BuffUpForever") or k:find("^CompactPartyFrame") or k:find("^CompactRaid")
		or k:find("^PWuiForeverParty") or k:find("^BINDING_") or k:find("^SLASH_") or k:find("^C_%u")) then _G[k] = nil end end
	G = { client = forever and "forever" or "classic", clock = 100000, frames = {}, timers = {}, units = {}, known = {}, bags = {}, casts = {},
		said = {}, chat = {}, blocked = {}, errors = {}, enchants = { {}, {} }, equipped = { [16] = 100 }, bindings = {}, unknownEvents = {}, power = 0,
		auraFrames = {}, itemCD = {}, red = {}, drivers = {}, hovers = {}, debuffs = {} }
	G.units.player = { name = "Me", class = o.class, race = o.race or "Human", level = o.level or 60, auras = {}, sub = 1 }
	for _, id in ipairs(o.known or {}) do G.known[id] = true end
	for _, e in ipairs(o.bags or {}) do G.bags[#G.bags + 1] = { id = e[1], n = e[2] or 1 } end
	for i, m in ipairs(o.party or {}) do
		m.auras, m.level = {}, m.level or 60
		G.units["party" .. i] = m
	end
	G.raid = o.raid ~= nil
	for i, m in ipairs(o.raid or {}) do
		m.auras, m.level = {}, m.level or 60
		G.units["raid" .. (i + 1)] = m -- raid1 is you
	end

	UIParent = newFrame("UIParent")
	UIParent._w, UIParent._h = 1920, 1080
	GameTooltip, UIErrorsFrame = newFrame("GameTooltip"), newFrame("UIErrorsFrame")
	GameTooltip:Hide()
	UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE") -- (the game's red words, and what your character says with them)
	UIErrorsFrame:SetScript("OnEvent", function(_, _, _, msg) G.red[#G.red + 1] = msg end)
	WorldFrame = newFrame("WorldFrame")
	Minimap = newFrame("Minimap")
	Minimap._w, Minimap._h = 140, 140
	DEFAULT_CHAT_FRAME = { AddMessage = function(_, s)
		G.chat[#G.chat + 1] = s
		if s:find("Error %(") or s:find("Hata %(") then G.errors[#G.errors + 1] = s end
	end }
	UISpecialFrames, StaticPopupDialogs, SlashCmdList = {}, {}, {}
	tinsert = table.insert
	for _, n in ipairs({ "GameFontNormal", "GameFontNormalLarge", "GameFontHighlight", "GameFontHighlightSmall", "NumberFontNormal", "NumberFontNormalSmall" }) do _G[n] = { n } end
	CreateFrame = function(kind, name, parent, template)
		if kind == "AuraContainer" and (not forever or o.noContainer) then error("CreateFrame: Unknown frame type 'AuraContainer'") end
		local f = newFrame(name, parent, kind)
		if kind == "AuraContainer" then -- WoW Forever's: it draws the auras an addon names, in a fight too, and tells nothing
			f.slots = {}
			function f:SetUnit(u) self.unit = u end
			function f:AddAuraSlot(key, filter, opt)
				if type(key) ~= "string" or (filter ~= "HELPFUL" and filter ~= "HARMFUL") then error("AddAuraSlot") end
				local kinds = opt.candidateFilters.includeDispelTypes
				if filter == "HARMFUL" and (opt.candidateFilters.includeSpellIDs or not kinds) then error("no spell of an enemy can be chosen") end
				local slot = newFrame(nil, self, "Button")
				function slot:SetIcon(tex) self.icon = tex end
				function slot:SetDurationCooldown(cd) self.cd = cd end
				self.slots[#self.slots + 1] = { frame = slot, only = opt.candidateFilters.includeSpellIDs, kinds = kinds }
				opt.initializeFrame(slot)
				G.auraFrames[slot] = true
				return slot
			end
		end
		if kind == "DropdownButton" then -- the game's menu button: what is in it, and a click on one of them
			function f:SetupMenu(fill) self._fill = fill end
			function f:entries()
				local out = {}
				self._fill(self, { CreateRadio = function(_, text, on, pick, data)
					local r = { text = text, on = on(data), data = data, pick = function() pick(data) end }
					function r:SetEnabled(yes) self.off = not yes end
					out[#out + 1] = r
					return r
				end })
				return out
			end
			function f:GenerateMenu() -- (the menu writes what is chosen on the button)
				self.shown = nil
				for _, e in ipairs(self:entries()) do if e.on then self.shown = e.text end end
			end
			function f:SetEnabled(yes) self.off = not yes end
		end
		if template and template:find("Secure") then f._secure = true end
		if template and template:find("SecureHandlerStateTemplate") then f._states = true end
		if template and template:find("SecureHandlerShowHideTemplate") then
			for _, ev in ipairs({ "OnShow", "OnHide" }) do
				f["_" .. ev] = function(self)
					local body = self:GetAttribute("_" .. ev:lower())
					if body then restricted(self, body, "_") end
				end
			end
		end
		if template == "ActionButtonSpellAlertTemplate" then -- the game's glow around a button: a burst, then a loop
			if G.combat then error("a glow made in a fight") end
			local function anim(ends)
				local a = {}
				function a:Play() self.plays = true if ends then G.timers[#G.timers + 1] = { at = G.clock + 0.7, fn = function() if self.plays then self.plays = false ends() end end } end end
				function a:Stop() self.plays = false end
				function a:IsPlaying() return self.plays == true end
				return a
			end
			f._shown = false
			f.ProcLoop = anim()
			f.ProcStartAnim = anim(function() f.ProcLoop:Play() end)
		end
		if name then _G[name] = f end
		if type(template) == "string" and template:find("^EditModeSystemSelection") then -- Edit Mode's box over a frame
			f.parent = parent
			f.ShowHighlighted = function(self) self.isSelected = false self:Show() end
			f.ShowSelected = function(self) self.isSelected = true self:Show() end
			f._shown = false
		end
		return f
	end
	GetTime = function() return G.clock end
	debugstack = function() return "Blizzard_ChatFrameBase/X.lua:1: in function Y\nCore.lua:2: in function Z\n" end
	date = function() return "01-01 00:00:00" end
	C_Timer = { After = function(d, fn) G.timers[#G.timers + 1] = { at = G.clock + d, fn = fn } end }
	InCombatLockdown = function() return G.combat == true end
	IsShiftKeyDown = function() return G.shift == true end
	SetPortraitTexture = function(t, unit) t._portrait = unit end
	IsAltKeyDown = function() return G.alt == true end
	IsControlKeyDown = function() return false end
	GetLocale = function() return o.locale or "trTR" end
	ITEM_SPELL_TRIGGER_ONUSE = o.locale == "deDE" and "Benutzen:" or nil
	GetRealmName = function() return "Realm" end
	GetCVar = function() return "1" end
	WEAPON, RANK, YES, NO = "Weapon", "Rank", "Yes", "No"
	SPELL_FAILED_AURA_BOUNCED, SPELL_FAILED_LOWLEVEL = "A more powerful spell is already active", "Target is too low level"
	ERR_CANT_EQUIP_LEVEL_I, ERR_SCALING_STAT_ITEM_LEVEL_TOO_LOW = "You must reach level %d to use that item.", "Your level is too low to use that item"
	ERR_INVALID_ITEM_TARGET, ITEM_WRONG_CLASS = "That item is not a valid target.", "That item can't be used by players of your class!"
	PETTAME_NOPETAVAILABLE, ERR_PET_SPELL_DEAD = "You do not have a pet to summon", "Your pet is dead."
	SPELL_FAILED_NOTHING_TO_DISPEL = "Nothing to dispel"
	ERR_INV_FULL, SPELL_FAILED_LINE_OF_SIGHT = "Inventory is full.", "Target not in line of sight"
	NUM_BAG_SLOTS = 4
	issecretvalue = forever and function(v) return v == SECRET or getmetatable(v) == HIDDEN end or nil
	WOW_PROJECT_CAMELOT = forever and 18 or nil
	WOW_PROJECT_ID = forever and 18 or 2
	GetBuildInfo = function() if forever then return "1.60.1", "71427", "", 16001 end return "1.15.9", "70000", "", 11509 end
	ReloadUI = function() G.reloaded = true end

	-- units
	local function unit(u)
		if G.raid and u == "raid1" then return G.units.player end
		if u == "target" or u == "focus" then return G.units[G[u] or "none"] end
		return G.units[u]
	end
	UnitExists = function(u) return unit(u) ~= nil end
	UnitName = function(u) local m = unit(u) return m and m.name end
	GetUnitName = function(u) local m = unit(u) return m and (m.full or m.name) end -- (full: with the surname or the realm)
	UnitIsGroupLeader = function(u) return unit(u) ~= nil and G.leader == u end
	UnitIsGroupAssistant = function() return false end
	UnitGUID = function(u) local m = unit(u) return m and ("guid-" .. m.name) end
	UnitClass = function(u) local m = unit(u) if m and m.class then return m.class, m.class end end
	UnitRace = function(u) local m = unit(u) if m then return m.race, m.race end end
	UnitLevel = function(u) local m = unit(u) return m and m.level end
	UnitIsUnit = function(a, b) return unit(a) ~= nil and unit(a) == unit(b) end
	UnitIsConnected = function(u) local m = unit(u) return m ~= nil and not m.off end
	UnitIsDeadOrGhost = function(u) local m = unit(u) return m ~= nil and m.dead == true end
	UnitIsDead = UnitIsDeadOrGhost
	UnitIsVisible = function(u) local m = unit(u) return m ~= nil and not m.unseen end
	UnitInRange = function(u) if forever then return SECRET, SECRET end local m = unit(u) return m ~= nil and not m.far, true end
	UnitPower = function(_, kind) -- (G.mana: { how much, the most }; not set: hidden on WoW Forever, full on Classic Era)
		if kind == 0 and G.mana then return G.mana[1] end
		if forever then return SECRET end
		return G.power
	end
	UnitPowerMax = function(_, kind)
		if kind == 0 and G.mana then return G.mana[2] end
		if kind == 0 and G.pool and not G.hideMost then return G.pool[2] end
		if forever then return SECRET end
		return G.power
	end
	-- health: a unit's m.hp (a share of all of it); WoW Forever tells it only through a curve, as a hidden number
	UnitHealth = function(u) local m = unit(u) if not m then return forever and SECRET or 0 end if forever then return SECRET end return m.dead and 0 or math.floor((m.hp or 1) * 4000) end
	UnitHealthMax = function(u) if forever then return SECRET end return unit(u) and 4000 or 0 end
	UnitCanAssist = function(_, u) local m = unit(u) return m ~= nil and not m.foe end
	GetShapeshiftForm = function() return G.stance or 0 end
	C_CurveUtil, UnitHealthPercent, UnitPowerPercent = nil, nil, nil
	if forever then
		C_CurveUtil = { CreateCurve = function()
			local c = { points = {} }
			function c:SetType(t) self.type = t end
			function c:AddPoint(x, y) self.points[#self.points + 1] = { x, y } end
			function c:at(x)
				if self.type ~= 1 then error("not a step") end
				local y = self.points[1][2]
				for _, p in ipairs(self.points) do if p[1] <= x then y = p[2] end end
				return y
			end
			return c
		end }
		UnitHealthPercent = function(u, _, curve) local m = unit(u) return hide(curve:at(m and (m.dead and 0 or m.hp or 1) or 0)) end
		UnitPowerPercent = function(_, kind, _, curve)
			local pool = kind == 0 and (G.pool or G.mana)
			return hide(curve:at(pool and pool[1] / pool[2] or 1))
		end
	end
	GetNumShapeshiftForms = function() return G.forms and #G.forms or 0 end
	GetShapeshiftFormInfo = function(i) local id = G.forms[i] return 135893, G.form == id, true, id end
	UnitOnTaxi = function() return G.taxi == true end
	IsMounted = function() return G.mounted == true end
	IsResting = function() return G.resting == true end
	IsInInstance = function() return G.instance == true, "party" end
	IsInRaid = function() return G.raid end
	IsInGroup = function(kind) if kind == 2 then return G.instanceGroup == true end return G.raid or G.units.party1 ~= nil end
	G.sent = {} -- the addon messages: { prefix, text, channel }; G.mute: the game takes none
	C_AddOns = { IsAddOnLoaded = function(name) return name == "PallyPower" and G.pallyPower == true end }
	C_ChatInfo = { InChatMessagingLockdown = function() return G.mute == true end, RegisterAddonMessagePrefix = function(p) G.prefix = p return forever and 0 or true end,
		SendAddonMessage = function(p, text, channel)
			if #p > 16 or #text > 255 then error("SendAddonMessage: too long") end
			if G.mute then return forever and 11 or false end
			G.sent[#G.sent + 1] = { p, text, channel }
			return forever and 0 or true
		end }
	GetRaidRosterInfo = function(i) local m = unit("raid" .. i) if m then return m.name, 0, m.sub or 1, nil, nil, nil, nil, nil, nil, m.role end end

	-- spells
	local function exists(id) return SP[id] and not (forever and SP[id].classicOnly) end
	local function isTop(id) return G.known[id] == true and (not forever or top(SP[id].name) == id) end
	IsSpellKnown = isTop
	local function info(v)
		local id = type(v) == "string" and top((v:gsub("%(.*", ""))) or v
		if not exists(id) then return nil end
		return id
	end
	local function inRange(_, u)
		local m = unit(u)
		return m and not m.far and not m.unseen
	end
	local function cooldown(id) -- (G.cdOf: only that spell's)
		local mine = (G.cdStart or 0) > 0 and G.cdStart + G.cdDur > G.clock and (not G.cdOf or (info(id) and SP[info(id)].name == G.cdOf))
		if forever and G.combat then return SECRET, SECRET, mine end
		return mine and G.cdStart or 0, mine and G.cdDur or 0, mine
	end
	local function spellUsable(id) -- (G.broke: no mana for anything; G.pool: { how much, hidden; the most }, G.costs: [spell] = mana)
		if G.lacks and G.lacks[id] then return false, false end -- (a portal with no rune in the bags: nothing about its mana)
		if G.broke or (G.pool and not G.mum and ((G.costs or {})[id] or 0) > G.pool[1]) then return false, true end
		return id ~= 6673 or G.power >= 10, false
	end
	IsUsableSpell = nil
	GetSpellInfo, GetSpellTexture, GetSpellSubtext, IsSpellInRange, GetSpellCooldown, IsPassiveSpell, GetItemInfo, GetItemCount, GetItemSpell,
		GetItemCooldown, GetWeaponEnchantInfo, UnitBuff = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
	local function subtext(id) return SP[id] and SP[id].rank and ("Rank " .. SP[id].rank) or "" end
	local function buff(u, i) return unit(u) and unit(u).auras[i] end
	local function itemInfo(id)
		local it = ITEMS[id]
		if it then return it.name, "|Hitem:" .. id .. "|h", 1, 1, it.level or 1, "", "", 20, it.loc or "", "item" .. id end
	end
	local function count(id) local n = 0 for _, e in ipairs(G.bags) do if e.id == id then n = n + e.n end end return n end
	local function itemSpell(id) local it = ITEMS[id] if it and it.spell then return SP[it.spell].name, it.spell end end
	C_Container = { GetContainerNumSlots = function(b) return b == 0 and #G.bags or 0 end,
		GetContainerItemID = function(b, s) local e = G.bags[s] return e and e.n > 0 and e.id or nil end,
		GetItemCooldown = function(id)
			local till = G.itemCD[id] or 0
			if till > G.clock then return till - 120, 120, 1 end
			return 0, 0, 1
		end }
	if forever then
		C_Spell = {
			GetSpellName = function(id) return info(id) and SP[info(id)].name end,
			GetSpellTexture = function(id) return info(id) and (SP[info(id)].icon or ("i" .. info(id))) end,
			GetSpellInfo = function(v) local id = info(v) if id then return { name = SP[id].name, spellID = id, iconID = SP[id].icon } end end,
			GetSpellSubtext = subtext,
			IsSpellInRange = inRange,
			IsSpellPassive = function(id) return SP[id] ~= nil and SP[id].passive == true end,
			IsSpellHarmful = function(id) return SP[id] ~= nil and SP[id].harm == true end,
			GetSpellCooldown = function(id)
				local s, d, on = cooldown(id)
				return { startTime = s, duration = d, isActive = on }
			end,
			IsSpellUsable = spellUsable,
			GetSpellCooldownDuration = function(id) return { of = id } end,
			GetSpellPowerCost = function(id) if G.costs and G.costs[id] then return { { type = 0, cost = G.costs[id], minCost = G.costs[id] } } end end,
		}
		C_SpellBook = {
			GetNumSpellBookSkillLines = function() return G.costs and 1 or 0 end,
			GetSpellBookSkillLineInfo = function() local n = 0 for _ in pairs(G.costs) do n = n + 1 end return { itemIndexOffset = 0, numSpellBookItems = n } end,
			GetSpellBookItemInfo = function(slot)
				local ids = {}
				for id in pairs(G.costs) do ids[#ids + 1] = id end
				table.sort(ids)
				return ids[slot] and { spellID = ids[slot], isPassive = false, isOffSpec = false }
			end,
		}
		C_UnitAuras = { GetAuraDataByIndex = function(u, i, filter)
			if filter ~= "HARMFUL" then G.reads = (G.reads or 0) + 1 end
			if C_Secrets.ShouldAurasBeSecret() then error("GetAuraDataByIndex(): Auras cannot be accessed when secret while tainted by 'BuffUpForever'") end
			if filter == "HARMFUL" then
				local d = u == "player" and G.debuffs[i]
				if d and d.secret then return { name = SECRET, spellId = SECRET, dispelName = SECRET, auraInstanceID = i } end
				return d and { name = d.name, spellId = d.id, dispelName = d.kind, auraInstanceID = d.which } or nil
			end
			local a = buff(u, i)
			if a and a.secret then return { name = SECRET, spellId = SECRET, icon = SECRET, expirationTime = SECRET, duration = SECRET, sourceUnit = SECRET } end
			if a then return { name = a.name, spellId = a.id, icon = a.icon, expirationTime = a.exp, duration = a.dur, sourceUnit = a.by,
				isFromPlayerOrPlayerPet = true, points = a.points } end
		end }
		C_Secrets = { ShouldAurasBeSecret = function() return G.combat == true or G.battleground == true end }
		C_Item = { GetItemInfo = itemInfo, GetItemCount = count, GetItemSpell = itemSpell, RequestLoadItemDataByID = function() end,
			GetWeaponEnchantInfo = function(slot)
				local out = {}
				for _, e in ipairs(G.enchants[slot + 1] or {}) do out[#out + 1] = { hasEnchant = true, enchantType = e.type, timeLeft = e.left * 1000, charges = 0 } end
				return out
			end }
		C_TooltipInfo = { GetItemByID = function(id)
			local lines = { { leftText = ITEMS[id].name } }
			for l in (rawTip(id) .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = { leftText = l } end
			return { lines = lines }
		end }
		C_Texture = { GetAtlasInfo = function(n) if n:find("^UI%-HUD%-ActionBar") or n:find("^UI%-HUD%-CoolDownManager") then return { width = 46 } end end }
	else
		GetSpellInfo = function(v) local id = info(v) if id then return SP[id].name, nil, SP[id].icon or ("i" .. id), 0, 0, 0, id end end
		GetSpellTexture = function(id) return info(id) and (SP[info(id)].icon or ("i" .. info(id))) end
		GetSpellSubtext = subtext
		IsSpellInRange = function(s, u) return inRange(s, u) and 1 or 0 end
		GetSpellCooldown = cooldown
		IsUsableSpell = function(v) return spellUsable(info(v)) end
		IsHarmfulSpell = function(name) local id = info(name) return id ~= nil and SP[id].harm == true end
		UnitDebuff = function(u, i) local d = u == "player" and G.debuffs[i] if d then return d.name, "i", 1, d.kind, 30, d.which, "target", false, false, d.id end end
		UnitBuff = function(u, i) local a = buff(u, i) if a then return a.name, a.icon, 1, "", a.dur, a.exp, a.by, false, false, a.id end end
		GetItemInfo, GetItemCount, GetItemSpell = itemInfo, count, itemSpell
		GetWeaponEnchantInfo = function()
			local a, b = G.enchants[1][1], G.enchants[2][1]
			return a ~= nil, a and a.left * 1000, 0, 1, b ~= nil, b and b.left * 1000, 0, 1
		end
		C_TooltipInfo = nil
		for i = 1, 6 do _G["BuffUpForeverScanTipTextLeft" .. i] = newFrame() end
		local said = 2
		M.SetItemByID = function(self, id)
			if self._name ~= "BuffUpForeverScanTip" then return end
			_G.BuffUpForeverScanTipTextLeft1:SetText(ITEMS[id].name)
			said = 1
			for l in (rawTip(id) .. "\n"):gmatch("(.-)\n") do
				said = said + 1
				_G["BuffUpForeverScanTipTextLeft" .. said]:SetText(l)
			end
		end
		M.NumLines = function() return said end
		G.unknownEvents.WEAPON_ENCHANT_CHANGED, G.unknownEvents.ADDON_RESTRICTION_STATE_CHANGED = true, true
	end
	GetItemInfoInstant = function(id)
		local it = ITEMS[id]
		if it then return id, "", "", it.loc or "", 0, it.sub and 2 or 0, it.sub or 0 end
	end
	GetInventoryItemID = function(_, slot) return G.equipped[slot] end
	GetInventoryItemCooldown = function(_, slot) return C_Container.GetItemCooldown(G.equipped[slot]) end
	GetCursorInfo = function() if G.heldPet then return "petaction", G.heldPet, 4 elseif G.held then return "spell", 1, "spell", G.held elseif G.cursor then return "item", G.cursor end end
	ClearCursor = function() G.cursor, G.held, G.heldPet = nil, nil, nil end

	-- keys
	GetBindingKey = function(cmd) for k, c in pairs(G.bindings) do if c == cmd then return k end end end
	GetBindingAction = function(key) return G.bindings[key] or "" end
	SetBinding = function(key, cmd) G.bindings[key] = cmd return true end
	GetBindingText = function(key) return key end
	SaveBindings, GetCurrentBindingSet = function() G.savedKeys = true end, function() return 1 end
	StaticPopup_Show = function(which, _, _, data) G.popup = { which = which, data = data } end

	-- Edit Mode, as LibEditMode reads it
	EventRegistry = { _cb = {} }
	function EventRegistry:RegisterCallback(event, fn, owner)
		self._cb[event] = self._cb[event] or {}
		table.insert(self._cb[event], function(...) fn(owner, ...) end)
	end
	function EventRegistry:TriggerEvent(event, ...) for _, fn in ipairs(self._cb[event] or {}) do fn(...) end end
	EventRegistry.RegisterFrameEventAndCallback = EventRegistry.RegisterCallback
	Mixin = function(t, ...) for _, m in ipairs({ ... }) do for k, v in pairs(m) do t[k] = v end end return t end
	CopyTable = function(t) local c = {} for k, v in pairs(t) do c[k] = type(v) == "table" and CopyTable(v) or v end return c end
	securecallfunction = function(fn, ...) return fn(...) end
	GenerateClosure = function(fn, ...) local bound = { ... } return function(...) return fn(unpack(bound), ...) end end
	hooksecurefunc = function(t, k, fn)
		if type(t) == "string" then t, k, fn = _G, t, k end
		local old = t[k]
		t[k] = function(...) local r = { old(...) } fn(...) return unpack(r) end
	end
	SecureHandlerWrapScript = function(f, script, header, body)
		if script ~= "OnClick" or not header._secure then error("not a wrap the game takes") end
		if rawget(f, "_wrap") then error("wrapped twice") end
		f._wrap = function(b, button, down) return restricted(b, body, "button, down", button, down) end
	end
	SecureHandlerExecute = function(f, body)
		guard(f, "Execute")
		if not f._secure then error("Header frame must be explicitly protected") end
		restricted(f, body, "_")
	end
	RegisterStateDriver = function(f, state, values)
		guard(f, "SetAttribute")
		G.drivers[f] = G.drivers[f] or {}
		G.drivers[f]["state-" .. state] = values
		drive()
	end
	UnregisterStateDriver = function(f, state)
		guard(f, "SetAttribute")
		if G.drivers[f] then G.drivers[f]["state-" .. state] = nil end
	end
	SecureHandlerSetFrameRef = function(f, label, ref)
		guard(f, "SetAttribute")
		if not ref._secure then error("a frame the restricted code may not ask in a fight") end
		f["frameref-" .. label] = ref
	end
	-- the game's own low health warning: its code may show it in a fight too (o.noFlash: turned off in the game's settings)
	LowHealthFrame = newFrame("LowHealthFrame")
	LowHealthFrame._shown = false
	LowHealthFrame:SetScript("OnEvent", function(self)
		G.restricted = true -- (the game's own code)
		self:SetShown(not G.units.player.dead and (G.units.player.hp or 1) <= 0.35)
		G.restricted = false
	end)
	LowHealthFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
	if o.noFlash then LowHealthFrame._OnEvent = nil else LowHealthFrame:RegisterUnitEvent("UNIT_HEALTH", "player") end
	Enum = { EditModeSettingDisplayType = { Dropdown = 0, Checkbox = 1, Slider = 2 }, LuaCurveType = { Linear = 0, Step = 1, Cosine = 2, Cubic = 3 } }
	EDIT_MODE_MODERN_SYSTEM_MAP = {}
	HEADER_COLON, RESET_TO_DEFAULT, HUD_EDIT_MODE_RESET_POSITION = ":", "Reset To Default", "Reset Position"
	G.layouts = { layouts = {} }
	C_EditMode = { GetLayouts = function()
		local l = {}
		for i, x in ipairs(G.layouts.layouts) do l[i] = { layoutName = x.layoutName, layoutType = x.layoutType } end
		return { activeLayout = G.layouts.activeLayout, layouts = l }
	end }
	local Pool = {}
	function Pool:Acquire()
		local x = table.remove(self.free)
		local new = x == nil
		if new then x = self.create(self) end
		self.active[#self.active + 1] = x
		return x, new
	end
	function Pool:ReleaseAll()
		for _, x in ipairs(self.active) do if self.reset then self.reset(self, x) end self.free[#self.free + 1] = x end
		self.active = {}
	end
	CreateUnsecuredObjectPool = function(create, reset) return setmetatable({ create = create, reset = reset, free = {}, active = {} }, { __index = Pool }) end
	EditModeManagerFrame = newFrame("EditModeManagerFrame")
	EditModeManagerFrame._shown = false
	EditModeManagerFrame:SetScript("OnShow", function() EventRegistry:TriggerEvent("EditMode.Enter") end)
	EditModeManagerFrame:SetScript("OnHide", function() EventRegistry:TriggerEvent("EditMode.Exit") end)
	function EditModeManagerFrame:IsSnapEnabled() return G.snap ~= false end
	EditModeManagerFrame.Grid = newFrame("EditModeGrid", EditModeManagerFrame)
	EditModeManagerFrame.Grid.gridSpacing = 100
	EditModeMagnetismManager = { magneticFrames = {} }
	EditModeSystemSettingsDialog = newFrame("EditModeSystemSettingsDialog")

	-- the party's frames: WoW Forever's PartyFrame, or the raid-style ones
	PartyFrame = nil
	if not o.noFrames then
		if forever and not o.compact then
			PartyFrame = newFrame("PartyFrame", UIParent)
			for i = 1, 4 do
				local f = newFrame("PartyMember" .. i, PartyFrame)
				f._secure, f.unitToken, f.unit, f._left, f._top = true, "party" .. i, "party" .. i, 20, 900 - i * 60
				f._shown = G.units["party" .. i] ~= nil
				PartyFrame["MemberFrame" .. i] = f
			end
		else
			for i = 1, 5 do
				local f = newFrame("CompactPartyFrameMember" .. i, UIParent)
				_G["CompactPartyFrameMember" .. i] = f
				f._secure, f.unit = true, i == 1 and "player" or "party" .. (i - 1)
				f._left, f._top = o.sideBySide and 20 + i * 80 or 20, o.sideBySide and 900 or 900 - i * 40
				f._shown = i == 1 or G.units[f.unit] ~= nil
			end
		end
	end
	ActionButton1 = newFrame("ActionButton1", UIParent)
	ActionButton1._w, ActionButton1._h = 45, 45

	BuffUpForeverDB = o.saved
	if BuffUpForeverDB == nil and o.db then BuffUpForeverDB = { chars = { ["Me-Realm"] = o.db } } end
	DocksForeverDB = nil
	if o.before then o.before(G) end
	local ns = {}
	G.ns = ns
	for _, f in ipairs(files) do
		local chunk, err = loadfile(dir .. "/" .. f)
		if not chunk then error("load " .. f .. ": " .. tostring(err)) end
		chunk(ADDON, ns)
	end
	fire("ADDON_LOADED", ADDON)
	fire("PLAYER_LOGIN")
	fire("PLAYER_ENTERING_WORLD", true, false)
	wait(1)
	return ns, G
end

-- The scenario ended without a Lua error, and nothing protected was touched in a fight.
local function clean(what)
	if #G.errors > 0 then error("FAILED: " .. what .. ": " .. G.errors[1], 2) end
	if #G.blocked > 0 then error("FAILED: " .. what .. ": blocked " .. G.blocked[1], 2) end
end

-- What is on the screen, short: "Arcane Intellect>player | Ice Armor>player"
local function does(b)
	if not b:IsVisible() then return nil end
	if b:GetAttribute("*type1") == "macro" then return (b:GetAttribute("*macrotext1"):gsub("\n/use item:", "+"):gsub("^/use ", "")) end
	if b:GetAttribute("*type1") == "item" then return b:GetAttribute("*item1") .. (b:GetAttribute("*target-slot1") and ">" .. b:GetAttribute("*target-slot1") or "") end
	return tostring(b:GetAttribute("*spell1")) .. ">" .. tostring(b:GetAttribute("*unit1"))
end
local function row(prefix, max)
	local out = {}
	for i = 1, max do out[#out + 1] = does(_G[prefix .. i]) end
	return table.concat(out, " | ")
end
local function mine() return row("BuffUpForeverMine", 12) end
local function group() return row("BuffUpForeverGroup", 8) end
local function party(k) return row("BuffUpForeverParty" .. k .. "_", 6) end
local function is(got, want, what)
	if got ~= want then error("FAILED: " .. what .. "\n    got:      " .. tostring(got) .. "\n    expected: " .. tostring(want), 2) end
	checks = checks + 1
	print("  ok  " .. what)
end
-- The buffs shown big, "Ice Barrier 30 | Frigid Power 30" ("": none, or faded)
local function big()
	local s, out = G.ns.Buttons.shown, {}
	if not s or s.host._alpha ~= 1 or not s.host:IsVisible() then return "" end
	local box
	for _, k in ipairs(s.host._kids) do if rawget(k, "slots") and k._shown then box = k end end
	for i = 1, #s.spots do
		local a = s.arts[i]
		if not a then -- (never read)
		elseif box then -- (what the game draws in each slot)
			for _, e in ipairs(G.units.player.auras) do
				if box.slots[i].only[e.id] and box.slots[i].frame.icon == a.icon and box.slots[i].frame.cd == a.cd then
					out[#out + 1] = e.name .. " " .. math.floor(e.exp - G.clock + 0.5)
				end
			end
		elseif a:IsVisible() then
			out[#out + 1] = tostring(a.icon._tex) .. " " .. math.floor(a.cd._cd[1] + a.cd._cd[2] - G.clock + 0.5)
		end
	end
	return table.concat(out, " | ")
end
-- A spell goes on cooldown
local function cools(name, seconds)
	G.cdOf, G.cdStart, G.cdDur = name, G.clock, seconds
	fire("SPELL_UPDATE_COOLDOWN")
end
local function changed(u) fire("UNIT_AURA", u, {}) wait(0.5) end
local function tip(b)
	GameTooltip:Show()
	b._OnEnter(b)
	return table.concat(GameTooltip._lines or {}, "\n")
end
local function saidLast() return G.said[#G.said] or "" end
local function chatHas(s) for _, m in ipairs(G.chat) do if m:find(s, 1, true) then return true end end return false end

%SCENARIOS%

print("ALL " .. checks .. " CHECKS PASS")
