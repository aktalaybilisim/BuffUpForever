local ADDON, ns = ...

-- Pure rules with no game calls, so tools/test/unit_test.lua can check them.
local Parser = {}
ns.Parser = Parser

-- The highest rank (its place in the list) that lands on someone of that level: a rank lands up to 10 levels above the
-- target's level. top: the highest one you know. nil: none of them lands.
function Parser.rankFor(levels, top, level)
	if type(levels) ~= "table" or type(top) ~= "number" then return nil end
	if type(level) ~= "number" or level <= 0 then return top end -- (not known: the highest)
	for i = math.min(top, #levels), 1, -1 do
		if levels[i] <= level + 10 then return i end
	end
	return nil
end

-- Is a buff about to end? left, duration: seconds; minutes: the setting (0: never). A short buff (a paladin's 5 minute
-- blessing on Classic Era, Battle Shout) only in its last fifth.
function Parser.soon(left, duration, minutes)
	if type(left) ~= "number" or left <= 0 then return false end
	local limit = (tonumber(minutes) or 0) * 60
	if type(duration) == "number" and duration > 0 then limit = math.min(limit, duration / 5) end
	return left <= limit
end

-- Who a group version goes for. list: the ones missing the buff, { unit =, sub = (subgroup), class =, ok = (it lands on
-- them: near enough, high enough) }. scope: "all" (the whole raid), "sub" (one subgroup), "class" (one class). Returns
-- the largest such set of 3 or more (a list of the same entries), or nil.
function Parser.groupSet(list, scope, min)
	min = min or 3
	local sets, order = {}, {}
	for _, m in ipairs(list or {}) do
		if m.ok then
			local k = scope == "sub" and (m.sub or 1) or scope == "class" and (m.class or "?") or "all"
			if not sets[k] then
				sets[k] = {}
				order[#order + 1] = k
			end
			local s = sets[k]
			s[#s + 1] = m
		end
	end
	local best
	for _, k in ipairs(order) do
		if #sets[k] >= min and (not best or #sets[k] > #best) then best = sets[k] end
	end
	return best
end

-- Does a camp's buff (points: what it gives) stop a cast that gives `mine`? The game refuses one that is not stronger.
function Parser.campStops(camp, mine)
	return type(camp) == "number" and type(mine) == "number" and mine <= camp
end

-- The one key's macro in a fight, where no button may change: first (Ice Barrier) each time it is ready, else the next of
-- the rest (names). The game's cast sequence goes on only when a cast went off; "null" is no spell: there it stays, each
-- is cast once. nil: nothing else to cast. (A macro has room for 255 letters.)
function Parser.fightMacro(first, rest)
	local text, names = "/cast [@player] " .. first .. "\n/castsequence [@player] reset=combat ", ""
	for _, name in ipairs(rest) do
		if #text + #names + #name + #", null" <= 255 then names = names .. name .. ", " end
	end
	return names ~= "" and text .. names .. "null" or nil
end

-- What the one key casts. own: your needs in order, { left = seconds (nil: missing), combat =, item =, sit =, beside = (a
-- water: after the food before it, also when that one is only about to end) }; group:
-- the others', each with unit (who is next, nil: nobody within reach), and left when that one is only about to end.
-- The buffs first: yours, then the others', then the ones about to end, then yours for a fight (Ice Barrier: it lasts a
-- minute). What you may not want to use comes after them all: what a spell makes for your bags (make: a mana gem), then
-- your items (an elixir, a scroll, an oil), only when items is set. What you sit down for (food, a drink) last of all:
-- any cast after it would have you stand up. Your mana gone, it comes before everything (first): you drink, then the buffs.
-- idle: nothing to cast, it is only missing (an Ankh).
function Parser.nextNeed(own, group, items)
	local function pick(list, test, sit)
		for _, n in ipairs(list or {}) do
			if (items or not n.item) and not n.idle and (n.sit or false) == (sit or false) and test(n) then return n end
		end
	end
	local function buff(n) return not n.item and not n.combat and not n.make end
	return pick(own, function(n) return n.first and true or false end, true)
		or pick(own, function(n) return buff(n) and not n.left end)
		or pick(group, function(n) return n.unit ~= nil and not n.left end)
		or pick(own, buff)
		or pick(group, function(n) return n.unit ~= nil end)
		or pick(own, function(n) return n.combat and true or false end)
		or pick(own, function(n) return n.make and true or false end)
		or pick(own, function(n) return not n.left end)
		or pick(own, function() return true end)
		or pick(own, function(n) return not n.left and not n.beside end, true)
		or pick(own, function() return true end, true)
end

-- Do you sit down for it (food, a drink)? t: an item's text, lower case.
function Parser.sits(t)
	return type(t) == "string" and (t:find("remain seated", 1, true) or t:find("%f[%a]eating%f[%A]") or t:find("%f[%a]drinking%f[%A]")) ~= nil
end

-- The mana an item gives back while you sit: the number in its text (lower case), math.huge for a share of all your mana
-- each second; nil: none.
function Parser.mana(t)
	if type(t) ~= "string" then return nil end
	if t:find("mana per second", 1, true) or t:find("%% mana over") then return math.huge end
	local n = t:match("(%d[%d,%.]*) mana over")
	return n and tonumber((n:gsub("[,%.]", ""))) or nil
end

-- What an item of your bags is for you, by its text (lower case): "weapon" (a poison, a stone, an oil), "food" (it
-- makes you Well Fed, or it "also increases" something), "elixir" (a buff that lasts minutes or hours), or nil. Second,
-- for WoW Forever's scrolls that imbue ("Imbue a staff with magic for 1 hour"): the weapon they go on ("staff").
-- o: { weapon = the game's word for weapon, fed = its name of Well Fed, food = its Use: is eating } (lower case).
local WORN = { cloak = true, piece = true, chest = true, bracers = true, belt = true, shield = true, ring = true }
local LASTS = { "for %d+ min", "for %d+ hour", "lasts %d+ min", "lasts %d+ hour", "for an hour" }
function Parser.itemKind(t, o)
	if type(t) ~= "string" then return nil end
	o = o or {}
	-- a food that makes you Well Fed, whatever its spell is called (WoW Forever: Nutritious Food); not one that only
	-- speaks of the buffs you have ("Your Well Fed buffs...")
	if (t:find("well fed", 1, true) or (o.fed and t:find(o.fed, 1, true))) and not t:find("well fed buff", 1, true) then return "food" end
	if o.food then return t:find("also increases", 1, true) and "food" or nil end
	local on = t:match("use: imbue an? (%a+)")
	if on and not WORN[on] then return "weapon", on end
	if t:find("%f[%a]weapons?%f[%A]") or (o.weapon and t:find(o.weapon, 1, true)) then return "weapon" end
	for _, p in ipairs(LASTS) do
		if t:find(p) then return "elixir" end
	end
	return nil
end

-- How good a buff food is for a class (higher first; 0: nothing the class wants): its best stat, then the sum of them.
-- t: its text, lower case. stats: [stat] = the words for it. weights: [stat] = how much the class wants it.
function Parser.foodRank(t, stats, weights)
	if type(t) ~= "string" or not weights then return 0 end
	local at = t:find("well fed", 1, true) or t:find("also increases", 1, true)
	if at then t = t:sub(at) end -- (not "restores health and mana" before it)
	local best, sum = 0, 0
	for stat, words in pairs(stats) do
		for _, w in ipairs(weights[stat] and words or {}) do
			if t:find(w, 1, true) then
				best, sum = math.max(best, weights[stat]), sum + weights[stat]
				break
			end
		end
	end
	return best * 100 + sum
end

-- The entry at `from` goes to `to`, the ones between move over. true when the list changed.
function Parser.move(list, from, to)
	if type(list) ~= "table" or not list[from] or not list[to] or from == to then return false end
	local e = table.remove(list, from)
	table.insert(list, to, e)
	return true
end

-- Seconds left as a short label: 2h, 38m, 4:12, 42.
function Parser.fmtTime(sec)
	if type(sec) ~= "number" or sec <= 0 then return "" end
	if sec >= 7200 then return math.floor(sec / 3600) .. "h" end
	if sec >= 600 then return math.floor(sec / 60) .. "m" end
	local t = math.ceil(sec)
	if t >= 60 then return string.format("%d:%02d", math.floor(t / 60), t % 60) end
	return tostring(t)
end

-- A key binding as a short label: "SHIFT-1" -> "S-1", "CTRL-NUMPAD3" -> "C-N3".
local KEYS = {
	{ "SHIFT%-", "S-" }, { "CTRL%-", "C-" }, { "ALT%-", "A-" }, { "META%-", "M-" },
	{ "NUMPAD", "N" }, { "MOUSEWHEELUP", "WU" }, { "MOUSEWHEELDOWN", "WD" }, { "BUTTON", "M" },
	{ "SPACE", "Sp" }, { "PAGEUP", "PU" }, { "PAGEDOWN", "PD" }, { "INSERT", "Ins" }, { "DELETE", "Del" },
	{ "HOME", "Hm" }, { "BACKSPACE", "Bs" },
}
function Parser.shortKey(key)
	if type(key) ~= "string" or key == "" then return "" end
	local s = key:upper()
	for _, r in ipairs(KEYS) do s = s:gsub(r[1], r[2]) end
	return s
end
