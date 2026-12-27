-- The scenes of windows.py: the addon's own window in the fake game (tools/test/sim.lua, in place of scenarios.lua), and
-- everything it shows printed as lines of JSON: where it is, its texture, colour and text.

-- What the fake game does not keep for the tests, kept here
do
	local old = { point = M.SetPoint, clear = M.ClearAllPoints }
	function M:SetPoint(p, rel, rp, x, y)
		old.point(self, p, rel, rp, x, y)
		self._pts = rawget(self, "_pts") or {}
		table.insert(self._pts, { unpack(self._pt, 1, 5) })
	end
	function M:ClearAllPoints() old.clear(self) self._pts = nil end
	function M:SetAllPoints(rel)
		rel = rel or rawget(self, "_parent")
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", rel, "TOPLEFT", 0, 0)
		self:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0)
	end
	function M:CreateTexture(_, layer) local t = newFrame(nil, self, "Texture") t._layer = layer or "ARTWORK" return t end
	function M:CreateFontString(_, layer) local t = newFrame(nil, self, "Texture") t._layer, t._fs = layer or "ARTWORK", true return t end
	function M:SetFontObject(o) self._font = o[1] end
	function M:SetWordWrap(v) self._nowrap = not v end
	function M:SetTexCoord(...) self._coord = { ... } end
	function M:SetColorTexture(r, g, b, a) self._fill = { r, g, b, a or 1 } end
	function M:SetVertexColor(r, g, b) self._tint = { r, g, b } end
	function M:SetStatusBarTexture(t) self._bar = t end
	function M:SetStatusBarColor(r, g, b) self._tint = { r, g, b } end
	function M:SetValue(v) self._value = v end
end
CLASS_ICON_TCOORDS = {
	WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 }, DRUID = { 0.7421875, 0.98828125, 0, 0.25 },
	HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 }, PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 },
	WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 } }
RAID_CLASS_COLORS = {
	WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 }, ROGUE = { r = 1, g = 0.96, b = 0.41 }, DRUID = { r = 1, g = 0.49, b = 0.04 },
	HUNTER = { r = 0.67, g = 0.83, b = 0.45 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 }, PRIEST = { r = 1, g = 1, b = 1 },
	WARLOCK = { r = 0.53, g = 0.53, b = 0.93 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 } }
GameFontNormalSmall = { "GameFontNormalSmall" }

local function json(v)
	local t = type(v)
	if t == "table" then
		local out = {}
		if #v > 0 then for i = 1, #v do out[i] = json(v[i]) end return "[" .. table.concat(out, ",") .. "]" end
		for k, x in pairs(v) do out[#out + 1] = json(tostring(k)) .. ":" .. json(x) end
		return "{" .. table.concat(out, ",") .. "}"
	elseif t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"'
	elseif t == "nil" then
		return "null"
	end
	return tostring(v)
end

-- Every region of a page that is on the screen, parents first
local function dump(scene, page)
	local ids, n = {}, 0
	local function id(f) if type(f) ~= "table" then return nil end if not ids[f] then n = n + 1 ids[f] = n end return ids[f] end
	local function walk(f, parent)
		if f ~= page and not f._shown then return end
		local pts = {}
		for i, p in ipairs(rawget(f, "_pts") or {}) do pts[i] = { p[1], id(p[2]) or 0, p[3] or p[1], p[4] or 0, p[5] or 0 } end
		local get = function(k) return rawget(f, k) end
		print("@" .. json({ scene = scene, id = id(f), parent = parent or 0, pts = pts, w = get("_w"), h = get("_h"), layer = get("_layer"), fs = get("_fs"),
			font = get("_font"), text = get("_text"), color = get("_color"), just = get("_just"), nowrap = get("_nowrap"), tex = get("_tex") and tostring(get("_tex")),
			kind = not get("_layer") and get("_kind") or nil, checked = get("_checked") and true or nil, off = get("_off") and true or nil, close = get("_close"),
			coord = get("_coord"), fill = get("_fill"), tint = get("_tint"), grey = get("_grey") and true or nil, bar = get("_bar"), value = get("_value") }))
		for _, k in ipairs(get("_kids") or {}) do walk(k, id(f)) end
	end
	walk(page)
end

spell("Greater Arcane Elixir", { 17539 }, { dur = HOUR, scope = "self" })
ITEMS[13454] = { name = "Greater Arcane Elixir", spell = 17539, tip = "Use: Increases spell damage by up to 35 for 1 hour." }

local KNOWN = { 1243, 1244, 1245, 2791, 10937, 10938, 588, 7128, 14752, 14818, 14819, 27841, 6346, 976, 10957, 10958 } -- a priest's
local BAGS = { { 13931, 8 }, { 13454, 3 }, { 20749, 1 }, { 8766, 12 } }
local LANG = { lang = "en", chars = {} }
local function open(ns, tab)
	local make = CreateFrame
	function CreateFrame(kind, name, parent, template)
		local f = make(kind, name, parent, template)
		f._close = template == "UIPanelCloseButton" or nil
		return f
	end
	SlashCmdList.BUFFUPFOREVER("who")
	if tab then ns.Window.frame.select(tab) end
	return ns.Window.frame.pages[tab or 3]
end

do -- a priest on their own
	local ns = newGame({ class = "PRIEST", known = KNOWN, bags = BAGS, saved = LANG })
	for _, id in ipairs({ 13931, 13454, 20749 }) do ns.Core.addItem(id) end
	give("player", 10938, { left = 2500 })
	give("player", 7128, { left = 95 })
	give("player", 19709, { left = 640, dur = 900 })
	give("player", 17539, { left = 1900 })
	give("player", 9885, { left = 3100, by = "party1" })
	give("player", 10157, { left = 2050, by = "party1" })
	changed("player")
	dump("alone", open(ns))
	clean("alone")
end

do -- the same priest in a party; everyone is called by their class: no one's real name
	local ns = newGame({ class = "PRIEST", known = KNOWN, bags = BAGS, saved = LANG, party = { { name = "Mage", class = "MAGE" }, { name = "Druid", class = "DRUID" },
		{ name = "Warrior", class = "WARRIOR" }, { name = "Rogue", class = "ROGUE" } } })
	for _, id in ipairs({ 13931, 13454, 20749 }) do ns.Core.addItem(id) end
	local has = {
		player = { { 10938, 2500 }, { 27841, 2480 }, { 7128, 410 }, { 9885, 3100 }, { 10157, 2050 }, { 19709, 640 }, { 17539, 1900 } },
		party1 = { { 10938, 2500 }, { 27841, 2400 }, { 9885, 3100 }, { 10157, 3300 }, { 10220, 1500 }, { 17539, 2600 }, { 19709, 520 } },
		party2 = { { 10938, 240 }, { 9885, 3000 }, { 10157, 2100 } },
		party3 = { { 10938, 2500 }, { 19709, 700 }, { 17538, 1700 } },
		party4 = { { 9885, 3100 }, { 17538, 2900 }, { 12174, 900 } },
	}
	for u, list in pairs(has) do
		for _, b in ipairs(list) do give(u, b[1], { left = b[2], dur = b[1] == 19709 and 900 or nil }) end
		changed(u)
	end
	dump("group", open(ns))
	clean("group")
end

spell("Greater Heal", { 2060, 10963, 10964, 10965, 25314 }, { heal = true })
spell("Heal", { 2054, 2055, 6063, 6064 }, { heal = true })
spell("Power Word: Shield", { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, { heal = true })
spell("Fade", { 586, 9578, 9579, 9592, 10941, 10942 }, { heal = true })
spell("Psychic Scream", { 8122, 8124, 10888, 10890 }, { heal = true })
spell("Renew", { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 }, { heal = true })

do -- the Rescue tab of a healer: two trinkets worn, two abilities added, three of the five heals chosen, each with a key
	local all = { unpack(KNOWN) }
	for _, h in ipairs({ { 2061, 9472, 9473, 9474, 10915, 10916, 10917 }, { 2050, 2052, 2053 }, { 2054, 2055, 6063, 6064 }, { 2060, 10963, 10964, 10965, 25314 },
		{ 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 }, { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 },
		{ 586, 9578, 9579, 9592, 10941, 10942 }, { 8122, 8124, 10888, 10890 }, { 7744 } }) do
		for _, id in ipairs(h) do all[#all + 1] = id end
	end
	local ns, G = newGame({ class = "PRIEST", known = all, bags = BAGS, saved = LANG,
		before = function(g) g.equipped = { [13] = 18820, [14] = 19024, [16] = 100 } end })
	ns.Rescue.pick("greater", true)
	ns.Rescue.pick("renew", true)
	ns.Rescue.pickSaver(8122, true)
	G.bindings = { F1 = ns.RESCUE_COMMAND, F2 = ns.healCommand(1), F3 = ns.healCommand(2), F4 = ns.healCommand(3) }
	dump("rescue", open(ns, 6))
	clean("rescue")
end

do -- a priest's Buffs and General tabs
	local ns, G = newGame({ class = "PRIEST", known = KNOWN, bags = BAGS, saved = LANG })
	G.bindings = { ["CTRL-SPACE"] = ns.NEXT_COMMAND }
	function GetBindingText(key) return (key:gsub("SPACE", "Spacebar")) end -- (as the game writes it)
	dump("buffs", open(ns, 1))
	ns.Window.frame.select(5)
	dump("general", ns.Window.frame.pages[5])
	clean("buffs, general")
end

ITEMS[13928] = { name = "Grilled Squid", spell = 18230,
	tip = "Use: Restores 874.8 health over 27 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 10 Agility for 10 min." }
ITEMS[12404] = { name = "Dense Sharpening Stone", spell = 16138, tip = "Use: Increase sharp weapon damage by 8 for 30 minutes." }
spell("Food", { 18230 }, { dur = 30, scope = "self" })
spell("Sharpen Blade V", { 16138 }, { imbue = true })

do -- a rogue's items: a poison for each hand
	local ns = newGame({ class = "ROGUE", before = function(g) g.equipped[16], g.equipped[17] = 101, 101 end, known = { 1752 }, saved = { lang = "en", chars = {} }, bags = { { 13928, 12 }, { 13452, 4 }, { 8928, 18 }, { 3775, 9 }, { 10309, 3 }, { 12404, 5 } } })
	for _, id in ipairs({ 13928, 13452, 8928, 3775 }) do ns.Core.addItem(id) end
	for _, it in ipairs(ns.db.items) do it.hand = it.id == 8928 and 1 or it.id == 3775 and 2 or nil end
	dump("items", open(ns, 2))
	clean("items")
end
