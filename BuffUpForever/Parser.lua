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

-- The one key's presses in a fight, where no button may change, in turn (Parser.presses below tells why not one macro): first
-- (Ice Barrier), then the next of the rest (names). The game's cast sequence goes on only when a cast went off; "null" is no
-- spell: there it stays, each is cast once. nil: nothing else to cast. (A macro has room for 255 letters.) channel: a spell
-- none of them breaks off (Evocation).
local function onceEach(on, list)
	local start, names = "/castsequence " .. on .. "reset=combat ", ""
	for _, name in ipairs(list) do
		if #start + #names + #name + #", null" <= 255 then names = names .. name .. ", " end
	end
	return names ~= "" and start .. names .. "null" or nil
end
function Parser.fightPresses(first, rest, channel)
	local on = "[@player" .. (channel and ",nochanneling:" .. channel or "") .. "] "
	local others = onceEach(on, rest)
	if not others then return channel and { "/cast " .. on .. first } or nil end
	return { "/cast " .. on .. first, others }
end

-- The same for a class with no such buff: a press of its own for each of yours (names), so that one the game refuses holds up
-- none of the others. only: a condition more (a druid's: in no form, a cast would end it). (Not for the group: the game knows
-- a sequence by its spells alone, not by whom it is for. Blessing of Might cast on one would be done for all.)
function Parser.fightTurns(names, only)
	local out = {}
	for i, name in ipairs(names) do out[i] = onceEach("[@player" .. (only and "," .. only or "") .. "] ", { name }) end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- The rescue buttons (Rescue.lua). In a fight no button may change, so each one's macro holds all it may have to do.

Parser.MACRO = 255 -- (the letters a macro has room for)

-- How much health an item gives at once, by its text (lower case): "restores 1050 to 1750 health" (the middle), "restores
-- 1440 life". nil: none (a food gives it over time).
function Parser.healing(t)
	if type(t) ~= "string" or Parser.sits(t) then return nil end
	local function number(s) return tonumber((s:gsub("[,%.]", ""))) end
	local from, to = t:match("restores ([%d,%.]+) to ([%d,%.]+) health")
	if from then return (number(from) + number(to)) / 2 end
	local all, after = t:match("restores ([%d,%.]*%d) (%a+)")
	if (after == "health" or after == "life") and not t:find("restores [%d,%.]+ %a+ over") then return number(all) end
	return nil
end

-- The ranks of a heal that are buttons: the highest, then lower ones for when there is too little mana for it, `max` of them
-- at most (spread over all of them, down to the lowest).
function Parser.tiers(top, max)
	local out = {}
	if top <= max then
		for i = top, 1, -1 do out[#out + 1] = i end
		return out
	end
	for i = 0, max - 1 do out[#out + 1] = math.floor(top - i * (top - 1) / (max - 1) + 0.5) end
	return out
end

-- A key's presses in turn: the macro of each. steps: what it uses, { macro =, item = true for one }, each with a press of its
-- own: two items would both be used at once, since none is on the global cooldown, and after a spell the game tries no other,
-- also when it failed. heal: the macro line of a spell that goes with each item, else it has the last press. Not a
-- /castsequence: that one waits at an item on cooldown for good.
function Parser.presses(steps, heal)
	local out, with = {}, false
	for i, s in ipairs(steps) do
		out[i] = s.macro .. (s.item and heal and "\n" .. heal or "")
		with = with or s.item
	end
	if heal and not with then out[#out + 1] = heal end
	return out
end

-- What the one key casts. own: your needs in order, { left = seconds (nil: missing), combat =, item =, sit =, beside = (a
-- water: after the food before it, also when that one is only about to end) }; group:
-- the others', each with unit (who is next, nil: nobody within reach), and left when that one is only about to end.
-- Yours for a fight first (Ice Barrier: gone, it comes back before any other buff), then the buffs: yours, then the
-- others', then the ones about to end. What you may not want to use comes after them all: what a spell makes for your bags
-- (make: a mana gem), then your items (an elixir, a scroll, an oil), only when items is set. What you sit down for (food, a
-- drink) last of all: any cast after it would have you stand up. Your mana gone, it comes before everything, Ice Barrier too
-- (first): you drink, then the rest.
-- idle: nothing to cast, it is only missing (an Ankh).
function Parser.nextNeed(own, group, items)
	local function pick(list, test, sit)
		for _, n in ipairs(list or {}) do
			if (items or not n.item) and not n.idle and (n.sit or false) == (sit or false) and test(n) then return n end
		end
	end
	local function buff(n) return not n.item and not n.combat and not n.make end
	return pick(own, function(n) return n.first and true or false end, true)
		or pick(own, function(n) return n.combat and true or false end)
		or pick(own, function(n) return buff(n) and not n.left end)
		or pick(group, function(n) return n.unit ~= nil and not n.left end)
		or pick(own, buff)
		or pick(group, function(n) return n.unit ~= nil end)
		or pick(own, function(n) return n.make and true or false end)
		or pick(own, function(n) return not n.left end)
		or pick(own, function() return true end)
		or pick(own, function(n) return not n.left and not n.beside end, true)
		or pick(own, function() return true end, true)
end

-- A text of the game as one reads it on the screen. An addon gets "1 |4hour:hrs;" for "1 hour" (the word that fits the
-- number), and may get colors and a space that does not break.
function Parser.plain(t)
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\194\160", " ")
	t = t:gsub("([%d%.,]*)(%s*)|4([^:;|]*):([^;|]*);", function(n, space, one, more)
		return n .. space .. (tonumber(n) == 1 and one or more:match("[^:]*$"))
	end)
	return t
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

-- The health a food gives back while you sit, the same way
function Parser.meal(t)
	if type(t) ~= "string" then return nil end
	if t:find("health per second", 1, true) or t:find("%% health") then return math.huge end
	local n = t:match("restores (%d[%d,%.]*) health")
	return n and tonumber((n:gsub("[,%.]", ""))) or nil
end

-- How many seconds what an item's Use: does lasts, by its text (lower case); nil: it does not say.
local SPANS = { "for ([%d%.]+) (%a+)", "lasts ([%d%.]+) (%a+)", "over ([%d%.]+) (%a+)", "next ([%d%.]+) (%a+)" }
function Parser.useLasts(t)
	if type(t) ~= "string" then return nil end
	t = t:sub(t:find("use:", 1, true) or 1):gsub("%b()", "") -- (not "(2 min cooldown)")
	local most
	for _, p in ipairs(SPANS) do
		for n, unit in t:gmatch(p) do
			local s = tonumber((n:gsub("%.$", "")))
			s = s and (unit:find("^sec") and s or unit:find("^min") and s * 60)
			if s and s > (most or 0) then most = s end
		end
	end
	return most
end

-- What an item of your bags is for you, by its text (lower case): "weapon" (a poison, a stone, an oil), "food" (it
-- makes you Well Fed, or it "also increases" something), "elixir" (a buff that lasts minutes or hours), or nil. Second,
-- for WoW Forever's scrolls that imbue ("Imbue a staff with magic for 1 hour"): the weapon they go on ("staff"); for a
-- sharpening stone "sharp", a weightstone "blunt".
-- o: { weapon = the game's word for weapon, fed = its name of Well Fed, food = its Use: is eating } (lower case).
local WORN = { cloak = true, piece = true, chest = true, bracers = true, belt = true, shield = true, ring = true }
local LASTS = { "for [%d%.]+ min", "for [%d%.]+ hour", "for [%d%.]+ hrs?%f[%A]", "lasts [%d%.]+ min", "lasts [%d%.]+ hour", "lasts [%d%.]+ hrs?%f[%A]", "for an hour" }
function Parser.itemKind(t, o)
	if type(t) ~= "string" then return nil end
	o = o or {}
	-- a food that makes you Well Fed, whatever its spell is called (WoW Forever: Nutritious Food); not one that only
	-- speaks of the buffs you have ("Your Well Fed buffs...")
	if (t:find("well fed", 1, true) or (o.fed and t:find(o.fed, 1, true))) and not t:find("well fed buff", 1, true) then return "food" end
	if o.food then return t:find("also increases", 1, true) and "food" or nil end
	local on = t:match("use: imbue an? (%a+)")
	if on and not WORN[on] then return "weapon", on end
	if t:find("%f[%a]weapons?%f[%A]") or (o.weapon and t:find(o.weapon, 1, true)) then return "weapon", t:match("(sharp) weapon") or t:match("(blunt) weapon") end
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

-- Is msg this text of the game (a global string: "You must reach level %d to use that item.")?
function Parser.says(text, msg)
	if type(text) ~= "string" or type(msg) ~= "string" then return false end
	local p = text:gsub("%%%d?%$?[ds]", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", ".+")
	return msg:find("^" .. p .. "$") ~= nil
end

-- What a paladin tells the other paladins of the group: "1" (the format), their GUID (names come in many forms: with a
-- surname, a realm), whether they give blessings to the group, for each blessing (keys) its highest rank and the points
-- in its talent, for each class the one they chose (its place in keys, "0": none, "-": auto), and "?" when they want to
-- hear from the others. About 60 letters. (The format is also the rules': a change of shareBlessings, or of ns.BLESS_ORDER
-- and the points it goes by, needs a new number, or two versions would make two plans.)
-- s: { id = , on = true, rank = { [blessing] = }, extra = { [blessing] = }, choice = { [class] = a blessing or "none" } }
function Parser.packShare(s, keys, classes, asks)
	local at, know, want = { none = "0" }, {}, {}
	for i, k in ipairs(keys) do
		at[k] = tostring(i)
		know[i] = math.min(s.rank[k] or 0, 9) .. math.min(s.extra[k] or 0, 9)
	end
	for i, c in ipairs(classes) do want[i] = at[s.choice[c]] or "-" end
	return "1:" .. s.id .. ":" .. (s.on and "1" or "0") .. ":" .. table.concat(know) .. ":" .. table.concat(want) .. ":" .. (asks and "?" or "")
end

-- What such a message says, and whether it asks for an answer; nil: not one this version can read. (A newer version may
-- add to its end.)
function Parser.readShare(text, keys, classes)
	if type(text) ~= "string" then return nil end
	local id, on, know, want, rest = text:match("^1:([%w%-]+):([01]):(%d+):([%-%d]+):(.*)$")
	if not id or #know < #keys * 2 or #want < #classes then return nil end
	local s = { id = id, on = on == "1", rank = {}, extra = {}, choice = {} }
	for i, k in ipairs(keys) do
		s.rank[k], s.extra[k] = tonumber(know:sub(i * 2 - 1, i * 2 - 1)), tonumber(know:sub(i * 2, i * 2))
	end
	for i, c in ipairs(classes) do
		local v = want:sub(i, i)
		s.choice[c] = v == "0" and "none" or keys[tonumber(v) or 0]
	end
	return s, rest:sub(1, 1) == "?"
end

-- PallyPower's messages. Yours to it: s as above, and what you give each class; e.g.
-- SELF 607010nnnnnn@221332112: the rank and the talent points of each blessing, then a blessing for each class (n: none).
function Parser.packPally(s, row, keys, classes)
	local at, know, give = {}, {}, {}
	for i, k in ipairs(keys) do
		at[k] = tostring(i)
		know[i] = (s.rank[k] or 0) > 0 and math.min(s.rank[k], 9) .. math.min(s.extra[k] or 0, 9) or "nn"
	end
	for i = 1, 9 do give[i] = at[row[classes[i] or ""]] or "n" end
	return "SELF " .. table.concat(know) .. "@" .. table.concat(give)
end

-- What they have of you after someone changed it: yours, with a choice of "set" below in it
function Parser.changePally(text, choice, keys, classes)
	local at, know, give = {}, text:match("^(.*@)(.*)$")
	for i, k in ipairs(keys) do at[k] = tostring(i) end
	for i, c in ipairs(classes) do
		if choice[c] ~= nil then give = give:sub(1, i - 1) .. (at[choice[c]] or "n") .. give:sub(i + 1) end
	end
	return know .. give
end

-- What one says: { kind = "ask" }; "self": the sender's rank, extra and choice (of each class); "free": whether others may
-- change the sender's (yes); "set": a change (choice, false: none) to the paladin called name; "clear". nil: nothing of use.
function Parser.readPally(text, keys, classes)
	if type(text) ~= "string" then return nil end
	if text == "REQ" then return { kind = "ask" } end
	if text:find("^CLEAR") then return { kind = "clear" } end
	local function row(digits)
		local out = {}
		for i, c in ipairs(classes) do out[c] = keys[tonumber(digits:sub(i, i)) or 0] or false end
		return out
	end
	local know, give = text:match("^SELF ([%xn]+)@([%dn]+)")
	if know and #know >= #keys * 2 then
		local out = { kind = "self", rank = {}, extra = {}, choice = row(give) }
		for i, k in ipairs(keys) do
			out.rank[k], out.extra[k] = tonumber(know:sub(i * 2 - 1, i * 2 - 1), 16) or 0, tonumber(know:sub(i * 2, i * 2)) or 0
		end
		return out
	end
	local free = text:match("^FREEASSIGN (%u+)")
	if free then return { kind = "free", yes = free == "YES" } end
	local name
	name, give = text:match("^PASSIGN (.+)@([%dn]+)$")
	if name then return { kind = "set", name = name, choice = row(give) } end
	local class, b
	name, b = text:match("^MASSIGN (.+) (%d+)$")
	if not name then name, class, b = text:match("^ASSIGN (.+) (%d+) (%d+)$") end
	local v = keys[tonumber(b) or 0]
	if not name or not v and b ~= "0" then return nil end
	local out = {}
	for i, c in ipairs(classes) do if not class or tonumber(class) == i then out[c] = v or false end end
	return { kind = "set", name = name, choice = out }
end

-- Which paladin gives a class which blessing: { [key] = blessing }, the same on each one's own computer as long as they
-- know the same of each other. pals: { key, can = { [blessing] = how much theirs gives }, pick = the one they chose },
-- in the same order for all. order: the blessings the class wants, the first ones first.
-- What someone chose stays theirs (two chose the same: whose gives more). The others give as many of the wanted ones as
-- they can, and each the one that is better from them than from another. One that gives far less than another's (a low
-- level paladin's Might) counts only for what nobody else gives. fixed: one who keeps to what they chose whatever the
-- others do.
function Parser.shareBlessings(pals, order)
	local plan, best, picked, free = {}, {}, {}, {}
	for _, p in ipairs(pals) do if p.fixed then plan[p.key], picked[p.pick] = p.pick, p end end
	for _, p in ipairs(pals) do
		for kind, v in pairs(p.fixed and {} or p.can) do best[kind] = math.max(best[kind] or 0, v) end
		local q = p.pick and picked[p.pick]
		if p.pick and p.can[p.pick] and (not q or not q.fixed and p.can[p.pick] > q.can[p.pick]) then picked[p.pick] = p end
	end
	for kind, p in pairs(picked) do plan[p.key] = kind end
	for _, p in ipairs(pals) do if not plan[p.key] then free[#free + 1] = p end end
	-- someone for this one: who has none yet, else who can hand theirs on to another
	local function find(kind, asked)
		for pass = 1, 2 do
			for _, p in ipairs(free) do
				local has = plan[p.key]
				if p.can[kind] and p.can[kind] >= best[kind] * 0.6 and not asked[p] and (pass == 2 or not has) then
					asked[p] = true
					if not has or find(has, asked) then
						plan[p.key] = kind
						return true
					end
				end
			end
		end
		return false
	end
	for _, kind in ipairs(order) do
		if not picked[kind] and not find(kind, {}) then
			for _, p in ipairs(free) do
				if p.can[kind] and not plan[p.key] then
					plan[p.key] = kind
					break
				end
			end
		end
	end
	-- two of them trade while that gives more
	local function worth(p, kind) return kind and p.can[kind] / best[kind] or 0 end
	local function trade(p, q)
		local a, b = plan[p.key], plan[q.key]
		if a == b or (a and not q.can[a]) or (b and not p.can[b]) then return false end
		if worth(p, b) + worth(q, a) <= worth(p, a) + worth(q, b) + 0.001 then return false end
		plan[p.key], plan[q.key] = b, a
		return true
	end
	local again = true
	while again do
		again = false
		for i, p in ipairs(free) do
			for j = i + 1, #free do again = trade(p, free[j]) or again end
		end
	end
	return plan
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
