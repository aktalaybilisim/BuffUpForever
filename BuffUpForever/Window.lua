local ADDON, ns = ...

-- The window (/bu), the Forever addons' own: the game's portrait frame with the logo and the version in its title, and
-- the game's tabs. Buffs: whose missing buffs show and which ones. Items: the food, elixirs and weapon oils you track.
-- Who has what: your group and its buffs in a table. Look: the buttons' layout, skin, size and place. General: the one
-- key, when they show, the language. Esc closes it.
local Window = {}
ns.Window = Window

local Core, Parser, Buttons, T, L = ns.Core, ns.Parser, ns.Buttons, ns.T, ns.L
local LOGO = "Interface\\AddOns\\BuffUpForever\\Media\\Logo"
local W, H = 610, 500
local PAGE_W = W - 2 * 12 - 2 * 10
local GOLD, WHITE, GREY = { 1, 0.82, 0 }, { 1, 1, 1 }, { 0.62, 0.62, 0.62 }

local win, db
local controls = {} -- every control with a refresh of its own

-- ---------------------------------------------------------------------------------------------
-- Parts

local function text(parent, object, color, justify, width)
	local f = parent:CreateFontString(nil, "OVERLAY")
	f:SetFontObject(object)
	if color then f:SetTextColor(color[1], color[2], color[3]) end
	f:SetJustifyH(justify or "LEFT")
	if width then f:SetWidth(width) end
	return f
end

local function oneLine(f)
	if f.SetWordWrap then f:SetWordWrap(false) end
	return f
end

local function heading(parent, x, y, s)
	local f = text(parent, GameFontNormal, GOLD)
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	f:SetText(T(s))
	return f
end

local function hint(parent, x, y, width, s)
	local f = text(parent, GameFontHighlightSmall, GREY, "LEFT", width)
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	f:SetText(T(s))
	return f
end

local function tooltip(f, title, ...)
	local lines = { ... }
	f:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(T(type(title) == "function" and title() or title), 1, 0.82, 0)
		for _, s in ipairs(lines) do GameTooltip:AddLine(T(s), 1, 1, 1, true) end
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function changed()
	Buttons.queue()
	Window.refresh()
end

-- get, set: its value; sub: greyed out while sub() is false
local function check(parent, x, y, label, get, set, tip, sub)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(24, 24)
	cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local lab = oneLine(text(parent, GameFontHighlight, nil, "LEFT", 240))
	lab:SetPoint("LEFT", cb, "RIGHT", 2, 1)
	lab:SetText(T(label))
	cb.label = lab
	cb:SetScript("OnClick", function(self)
		set(self:GetChecked() and true or false)
		changed()
	end)
	if tip then tooltip(cb, label, tip) end
	function cb.refresh()
		cb:SetChecked(get() and true or false)
		local on = sub == nil or sub()
		if on then cb:Enable() else cb:Disable() end
		local c = on and WHITE or GREY
		lab:SetTextColor(c[1], c[2], c[3])
	end
	controls[#controls + 1] = cb
	return cb
end

local function settingCheck(parent, x, y, key, label, tip, sub)
	return check(parent, x, y, label, function() return db[key] end, function(on) db[key] = on end, tip, sub)
end

-- Everything the window shows is the game's own art: what lights up under the mouse (a row's, an icon's)...
local ROW_LIGHT, ICON_LIGHT = "Interface\\QuestFrame\\UI-QuestTitleHighlight", "Interface\\Buttons\\ButtonHilight-Square"
local function light(b, file)
	local t = b:CreateTexture(nil, "HIGHLIGHT")
	t:SetTexture(file)
	t:SetBlendMode("ADD")
	t:SetAllPoints(b)
	return t
end

-- ...and a choice as a picture with its word under it, in the edge of the game's tooltips: gold around the chosen one.
local TILE_W, TILE_H = 112, 58
local TOOLTIP = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
local function tile(parent, x, y, word, get, set)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(TILE_W, TILE_H)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	b:SetBackdrop(TOOLTIP)
	light(b, ICON_LIGHT):SetAlpha(0.5)
	local t = oneLine(text(b, GameFontHighlightSmall, nil, "CENTER", TILE_W - 6))
	t:SetPoint("BOTTOM", b, "BOTTOM", 0, 5)
	t:SetText(T(word))
	b:SetScript("OnClick", function()
		set()
		changed()
	end)
	function b.refresh()
		b.on = get() and true or false
		if b.on then
			b:SetBackdropBorderColor(1, 0.82, 0, 1)
			b:SetBackdropColor(0.43, 0.34, 0.18, 1)
			t:SetTextColor(1, 0.91, 0.66)
		else
			b:SetBackdropBorderColor(0.55, 0.45, 0.3, 1)
			b:SetBackdropColor(0.18, 0.145, 0.1, 1)
			t:SetTextColor(0.8, 0.75, 0.65)
		end
	end
	controls[#controls + 1] = b
	return b
end

-- A layout small on its tile: your portrait and buttons by it, a list's with the game's bars. { x from the middle, y from
-- the top, w, h }
local STRIP = true
local SKETCH = {
	row = { me = { 0, 5 }, { -16, 27, 7, 7 }, { -8, 27, 7, 7 }, { 0, 27, 7, 7 }, { 8, 27, 7, 7 } },
	column = { me = { 12, 9 }, { -14, 4, 7, 7 }, { -14, 12, 7, 7 }, { -14, 20, 7, 7 }, { -14, 28, 7, 7 } },
	list = { me = { 26, 10 }, { -30, 5, 6, 6 }, { -30, 13, 6, 6 }, { -30, 21, 6, 6 }, { -30, 29, 6, 6 },
		{ -22, 6, 30, 4, STRIP }, { -22, 14, 30, 4, STRIP }, { -22, 22, 30, 4, STRIP }, { -22, 30, 30, 4, STRIP } },
	next = { me = { 0, 3 }, { -7, 23, 14, 14 }, { 9, 32, 5, 5 }, { 16, 32, 5, 5 }, { 23, 32, 5, 5 } },
}
local function sketch(b, way, icon)
	local function box(x, y, w, h, file)
		local t = b:CreateTexture(nil, "ARTWORK")
		if file then t:SetTexture(file) end
		t:SetPoint("TOPLEFT", b, "TOP", x, -y)
		t:SetSize(w, h)
		return t
	end
	local s = SKETCH[way]
	b.me = box(s.me[1] - 10, s.me[2], 20, 20)
	local function me() if SetPortraitTexture then SetPortraitTexture(b.me, "player") end end
	b:HookScript("OnShow", me)
	me()
	for _, p in ipairs(s) do
		if p[5] == STRIP then
			box(p[1], p[2], p[3], p[4], "Interface\\TargetingFrame\\UI-StatusBar"):SetVertexColor(0.6, 0.5, 0.36)
		else
			box(p[1], p[2], p[3], p[4], icon):SetTexCoord(0.07, 0.93, 0.07, 0.93)
		end
	end
end

local function button(parent, x, y, w, label, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w, 22)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	b:SetText(T(label or ""))
	b:SetScript("OnClick", onClick)
	return b
end

-- A button that steps through values: name(value) is its text.
local function cycle(parent, x, y, w, steps, get, set, name, title, ...)
	local b = button(parent, x, y, w, "", function()
		local now, to = get(), steps[1]
		for i, v in ipairs(steps) do if v == now then to = steps[i % #steps + 1] end end
		set(to)
		changed()
	end)
	function b.refresh() b:SetText(T(name(get()))) end
	tooltip(b, title, ...)
	controls[#controls + 1] = b
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Buffs

local function className(class)
	local t = LOCALIZED_CLASS_NAMES_MALE
	return (type(t) == "table" and t[class]) or (class:sub(1, 1) .. class:sub(2):lower())
end

local FAMILY_TIP = { "Hangisi: en son kullandığın. Başkasını bir kez atman yeter.", "Which one: the one you used last. To change it, cast another one once." }

local function buildBuffs(page)
	heading(page, 4, -2, L("Kimin eksikleri çıksın", "Whose missing buffs show"))
	settingCheck(page, 0, -18, "mine", L("Benim", "Mine"),
		L("Sende eksik olanlar ekranda düğme olur. Tıkla: kendine atılır.", "Yours show as buttons on the screen. Click one: it is cast on you."))
	settingCheck(page, 140, -18, "party", L("Partimin", "My party's"),
		L("Her birinin parti çerçevesinin yanında küçük simgeler. Tıkla: ona atılır.",
			"Small icons beside each one's party frame. Click one: it is cast on that player."))
	settingCheck(page, 290, -18, "raid", L("Raid'imin", "My raid's"),
		L("Her buff için tek düğme, üstünde kaç kişide eksik olduğu. Tıkla: menzildeki sıradakine atılır; reagent'ın varsa grup buff'ı.",
			"One button for each buff, with how many miss it. Click: cast on the next one within reach; with its reagent in your bags, the group version."))

	heading(page, 4, -56, L("Takip edilen buff'ların", "The buffs it tracks"))
	local list = Core.classBuffs(true)
	page.checks = {}
	for i, b in ipairs(list) do
		local x, y = ((i - 1) % 2) * 280, -72 - math.floor((i - 1) / 2) * 24
		local cb = check(page, x, y, Core.buffLabel(b), function() return Core.wanted(b) end, function(on) db.track[b.key] = on end,
			b.combat and L("Sende yokken düğmesi çıkar. Savaş başlayınca hep gelir, savaş bitene kadar durur. Verdiği buff'lar kalan süreleriyle büyük görünür: savaşta bekleme süresi bitince, savaş dışında hemen.",
				"Its button shows while it is not on you. As a fight starts it always comes, and stays until it ends. The buffs it gives you show big, with the time left: in a fight once its cooldown is over, out of one at once.")
			or b.make and L("Çantanda yokken düğmesi çıkar; tıkla, yapılsın. Tek tuş da yapar, buff'lardan sonra.",
				"Its button shows while there is none in your bags; click it to make one. The one key does too, after the buffs.")
			or b.carry and L("Çantanda hiç kalmayınca düğmesi çıkar: satıcıdan almayı unutma.",
				"Its button shows while there is none in your bags: a reminder to buy some.")
			or b.family and L(FAMILY_TIP[1], FAMILY_TIP[2])
			or b.off and L("Duruma göre atılan bir buff: baştan kapalı gelir.", "A buff for some situations: it starts off.") or nil)
		local set = cb.refresh
		function cb.refresh()
			set()
			if not b.blessing and not Core.buffSpell(b) then -- not learned yet
				cb.label:SetTextColor(GREY[1], GREY[2], GREY[3])
			end
		end
		page.checks[b.key] = cb
	end
	local y = -72 - math.ceil(#list / 2) * 24 - 8
	if #list == 0 then
		hint(page, 4, -74, PAGE_W - 8, L("Sınıfının takip edilecek buff'ı yok. Yemek, iksir ve zehirlerin: Eşyalar sekmesi.",
			"Your class has no buffs to track. Your food, elixirs and poisons: the Items tab."))
		y = -110
	end
	page.bless = {}
	if Core.playerClass() == "PALADIN" then
		heading(page, 4, y, L("Hangi sınıfa hangi blessing", "Which blessing for each class"))
		local steps = {} -- (only the ones the game has: WoW Forever has no Salvation, Light or Sanctuary)
		for _, v in ipairs(ns.BLESS_STEPS) do
			if not ns.BLESSINGS[v] or Core.spellName(ns.BLESSINGS[v].spell) then steps[#steps + 1] = v end
		end
		for i, class in ipairs(ns.CLASSES) do
			page.bless[class] = cycle(page, ((i - 1) % 3) * 186, y - 18 - math.floor((i - 1) / 3) * 25, 182, steps,
				function() return db.bless[class] or "auto" end, function(v) db.bless[class] = v end,
				function(v)
					local bl = ns.BLESSINGS[v]
					return className(class) .. ": " .. (bl and bl.short or (v == "none" and L("yok", "none") or L("otomatik", "auto")))
				end, className(class),
				L("Otomatik: biliyorsan Kings; yoksa warrior ve rogue'a Might, diğerlerine Wisdom. Başka bir paladin aynısını attıysa sıradaki.",
					"Auto: Kings when you know it; else Might for warriors and rogues, Wisdom for the others. When another paladin gave the same one: the next."),
				L("Tıkla: değiştir", "Click: change"))
		end
		y = y - 18 - 3 * 25 - 8
	end
	page.status = hint(page, 4, y - 4, PAGE_W - 8, "")
	function page.refresh()
		page.status:SetText(T(Buttons.reason() or L("Bir düğmeyi Shift + sağ tıklarsan o buff'ı takip etmez; buradan geri açarsın.",
			"Shift + right click a button and that buff is not tracked any more; turn it on again here.")))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Items

local ROW = 22

local function dropHere()
	local ok, kind, id = pcall(GetCursorInfo)
	if not ok or kind ~= "item" or type(id) ~= "number" then return false end
	ClearCursor()
	local added, why = Core.addItem(id)
	if not added then Core.Print(why) end
	Window.refresh()
	return true
end

local KINDS = { food = { "Yemek", "Food" }, elixir = { "İksir", "Elixir" }, weapon = { "Silah", "Weapon" } }

local function buildItems(page)
	hint(page, 4, -2, PAGE_W - 8, L("Çantandan yemek, iksir, scroll, zehir ya da silah yağını buraya sürükle. Buff'ı yokken ya da bitmek "
		.. "üzereyken düğmesi ekrana gelir. Yemekte ve aynı ele sürülenlerde çantanda olan en üstteki kullanılır; sırayı sürükleyerek değiştir.",
		"Drag food, elixirs, scrolls, poisons or weapon oils here from your bags. While the buff is missing or about to end, its button "
		.. "comes on the screen. Of your foods, and of those for the same hand, the topmost one in your bags is used: drag to change the order."))
	page:EnableMouse(true)
	page:SetScript("OnReceiveDrag", dropHere)
	page:SetScript("OnMouseUp", dropHere)
	local top = -44
	local box = page:CreateTexture(nil, "BACKGROUND")
	box:SetPoint("TOPLEFT", page, "TOPLEFT", 0, top + 2)
	box:SetSize(PAGE_W, ns.MAX_ITEMS * ROW / 2 + 4)
	box:SetColorTexture(0, 0, 0, 0.25)

	page.rows = {}
	local dragged -- the row being dragged
	for i = 1, ns.MAX_ITEMS do
		local col, at = i > ns.MAX_ITEMS / 2 and 1 or 0, (i - 1) % (ns.MAX_ITEMS / 2)
		local r = CreateFrame("Button", nil, page)
		r:SetSize(PAGE_W / 2 - 4, ROW)
		r:SetPoint("TOPLEFT", page, "TOPLEFT", 2 + col * PAGE_W / 2, top - at * ROW)
		r.index = i
		light(r, ROW_LIGHT):SetAlpha(0.6)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(18, 18)
		r.icon:SetPoint("LEFT", r, "LEFT", 2, 0)
		r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		r.name = oneLine(text(r, GameFontHighlight, nil, "LEFT", 130))
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
		r.hand = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
		r.hand:SetSize(66, 18)
		r.hand:SetPoint("RIGHT", r, "RIGHT", -22, 0)
		r.kind = text(r, GameFontHighlightSmall, GREY, "RIGHT", 62)
		r.kind:SetPoint("RIGHT", r, "RIGHT", -26, 0)
		r.remove = CreateFrame("Button", nil, r, "UIPanelCloseButton")
		r.remove:SetSize(18, 18)
		r.remove:ClearAllPoints()
		r.remove:SetPoint("RIGHT", r, "RIGHT", 0, 0)
		r.remove:SetScript("OnClick", function()
			local it = db.items[r.index]
			if it then Core.removeItem(it.id) end
			Window.refresh()
		end)
		tooltip(r.remove, L("Takip etme", "Stop tracking"))
		r.hand:SetScript("OnClick", function()
			local it = db.items[r.index]
			if not it then return end
			if it.hand == nil then it.hand = 1 elseif it.hand == 1 then it.hand = 2 else it.hand = nil end
			changed()
		end)
		tooltip(r.hand, L("Hangi eline", "Which hand"), L("Hançer hançer üstüne: iki zehri ayrı ellere ver.", "Two poisons: give each a hand of its own."),
			L("Tıkla: değiştir", "Click: change"))
		r:RegisterForDrag("LeftButton")
		r:SetScript("OnReceiveDrag", dropHere)
		r:SetScript("OnMouseUp", dropHere)
		r:SetScript("OnDragStart", function()
			if not db.items[r.index] then return end
			dragged = r
			r:SetAlpha(0.4)
		end)
		r:SetScript("OnDragStop", function()
			if dragged ~= r then return end
			dragged = nil
			r:SetAlpha(1)
			for _, o in ipairs(page.rows) do
				if o:IsVisible() and o:IsMouseOver() then
					Parser.move(db.items, r.index, math.min(o.index, #db.items))
					break
				end
			end
			changed()
		end)
		r:SetScript("OnEnter", function(self)
			local it = db.items[self.index]
			if not it or dragged then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not pcall(GameTooltip.SetItemByID, GameTooltip, it.id) then GameTooltip:AddLine(Core.itemInfo(it.id) or "?") end
			GameTooltip:AddLine(T(L("Sürükle: sırasını değiştir", "Drag: change its place")), 0.7, 0.7, 0.7)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		page.rows[i] = r
	end

	local y = top - ns.MAX_ITEMS / 2 * ROW - 12
	page.addTitle = heading(page, 4, y, L("Çantandakiler: tıkla, listeye eklensin", "In your bags: click one to add it"))
	page.adds = {}
	for i = 1, 18 do
		local b = CreateFrame("Button", nil, page)
		b:SetSize(28, 28)
		b:SetPoint("TOPLEFT", page, "TOPLEFT", 4 + (i - 1) * 31, y - 18)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints(b)
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		light(b, ICON_LIGHT)
		b:SetScript("OnClick", function(self)
			local ok, why = Core.addItem(self.id)
			if not ok then Core.Print(why) end
			GameTooltip:Hide()
			Window.refresh()
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not pcall(GameTooltip.SetItemByID, GameTooltip, self.id) then GameTooltip:AddLine(Core.itemInfo(self.id) or "?") end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		b:Hide()
		page.adds[i] = b
	end
	page.none = hint(page, 4, y - 20, PAGE_W - 8, L("Çantanda eklenecek başka bir şey yok.", "Nothing else in your bags to add."))

	y = y - 60
	page.where = cycle(page, 0, y, 270, { "out", "instance", "always" }, function() return db.itemsWhere end, function(v) db.itemsWhere = v end,
		function(v)
			return L("Ne zaman: ", "When: ") .. (v == "always" and L("her yerde", "everywhere")
				or v == "instance" and L("yalnız zindan ve raid'de", "only in dungeons and raids") or L("şehir ve han dışında", "not in cities and inns"))
		end, L("Eşyaların düğmeleri ne zaman çıksın", "When the items' buttons show"), L("Tıkla: değiştir", "Click: change"))
	settingCheck(page, 284, y + 1, "keyItems", L("Tek tuş bunları da kullansın", "The one key uses them too"),
		L("Kapalıysa sıradaki eksik buff tuşu yemeğini ve iksirini harcamaz; onları düğmesinden kullanırsın.",
			"Off: the key for the next missing buff never spends your food and elixirs; you use those from their buttons."))
	settingCheck(page, 0, y - 26, "autoFood", L("Yemek buff'ın yokken çantandaki en uygun yemek çıksın", "No Well Fed: offer the best food in your bags"),
		L("Listendeki yemeklerden biri çantandaysa o çıkar. Yoksa en son yediğin, o da yoksa sınıfına en uygun olan.",
			"A food on your list comes first. With none of those in your bags: the one you ate last, else the best one for your class."))
		.label:SetWidth(PAGE_W - 40) -- (the row is its own)
	settingCheck(page, 0, y - 50, "water", L("Su da çıksın: yemeğin yanında ve manan azalınca", "Water too: beside the food, and when your mana is low"),
		L("Çantandaki en iyi su. Yemeği kullanınca ikisi birlikte başlar; yerken de düğmesinden ya da tek tuşla içebilirsin. Manan beşte bire inince ya da eksik bir buff'a yetmeyince yemek olmadan da çıkar (savaş dışında).",
			"The best water in your bags. Using the food starts both; while you eat, its button or the one key has you drink too. Also without food when a fifth of your mana is left or it is too little for a missing buff (not in a fight)."))
		.label:SetWidth(PAGE_W - 40)

	function page.refresh()
		for i, r in ipairs(page.rows) do
			local it = db.items[i]
			r.icon:SetShown(it ~= nil)
			r.name:SetShown(it ~= nil)
			r.remove:SetShown(it ~= nil)
			r.hand:SetShown(it ~= nil and it.kind == "weapon")
			r.kind:SetShown(it ~= nil and it.kind ~= "weapon")
			if it then
				local name, _, _, icon = Core.itemInfo(it.id)
				local n = Core.count(it.id)
				r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				r.icon:SetDesaturated(n == 0)
				r.name:SetText((name or "...") .. " |cff9d9d9d" .. n .. "|r")
				local c = n > 0 and WHITE or GREY
				r.name:SetTextColor(c[1], c[2], c[3])
				r.kind:SetText(T(KINDS[it.kind] and L(KINDS[it.kind][1], KINDS[it.kind][2]) or ""))
				r.hand:SetText(T(it.hand == 1 and L("Ana el", "Main") or it.hand == 2 and L("Yan el", "Off hand") or L("İki el", "Both")))
			end
		end
		local adds = Core.itemsToAdd(#page.adds)
		for i, b in ipairs(page.adds) do
			b.id = adds[i]
			b:SetShown(adds[i] ~= nil)
			if adds[i] then b.icon:SetTexture((select(4, Core.itemInfo(adds[i]))) or "Interface\\Icons\\INV_Misc_QuestionMark") end
		end
		page.none:SetShown(#adds == 0)
	end
end

-- ---------------------------------------------------------------------------------------------
-- Who has what

local NAME_W, COL_W, LINE, LINES, EXTRAS = 130, 36, 18, 19, 5

-- The columns shown now: a buff someone in the group can cast, or one that someone has
function Window.columns()
	local has, out = {}, {}
	for _, m in ipairs(Core.group()) do if m.class then has[m.class] = true end end
	for _, c in ipairs(ns.COLUMNS) do
		local show = c.food or (has[c.class] and not c.quiet and Core.spellName(c.icon) ~= nil)
		if not show then
			local set = Core.namesOf("col." .. c.key, c.ids)
			for _, m in ipairs(Core.group()) do if Core.find(m, set) then show = true end end
		end
		if show then out[#out + 1] = c end
	end
	return out
end

-- A cell: "have" (and the aura), "missing", "no" (that class has no use of it) or "unknown"
function Window.cell(m, c)
	local e, known
	if c.food then
		e = Core.fed(m)
		known = Core.auras(m) ~= nil
	else
		e, known = Core.find(m, Core.namesOf("col." .. c.key, c.ids))
	end
	if e then return "have", e end
	if not known or not Core.visible(m) then return "unknown" end
	if (c.key == "intellect" or c.key == "spirit") and (m.class == "WARRIOR" or m.class == "ROGUE") then return "no" end
	if c.class == "PALADIN" or c.food then return "no" end -- (one blessing of each paladin; food is their own business)
	return "missing"
end

local function buildWho(page)
	page.heads, page.lines = {}, {}
	for i = 1, #ns.COLUMNS do
		local h = CreateFrame("Frame", nil, page)
		h:SetSize(20, 20)
		h:SetPoint("TOPLEFT", page, "TOPLEFT", NAME_W + (i - 1) * COL_W + (COL_W - 20) / 2, 0)
		h:EnableMouse(true)
		h.icon = h:CreateTexture(nil, "ARTWORK")
		h.icon:SetAllPoints(h)
		h.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		tooltip(h, function() return h.col and (h.col.food and Core.wellFedName() or Core.spellName(h.col.icon)) or "" end)
		page.heads[i] = h
	end
	for i = 1, LINES do
		local r = { cells = {}, extras = {} }
		local y = -24 - (i - 1) * LINE
		r.bg = page:CreateTexture(nil, "BACKGROUND")
		r.bg:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y)
		r.bg:SetSize(PAGE_W, LINE)
		r.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.04 or 0)
		r.name = oneLine(text(page, GameFontHighlightSmall, nil, "LEFT", NAME_W - 6))
		r.name:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y - 3)
		for c = 1, #ns.COLUMNS do
			local f = text(page, GameFontHighlightSmall, nil, "CENTER", COL_W)
			f:SetPoint("TOPLEFT", page, "TOPLEFT", NAME_W + (c - 1) * COL_W, y - 3)
			r.cells[c] = f
		end
		for x = 1, EXTRAS do -- other lasting buffs (elixirs, scrolls, a camp's): right of the table
			local b = CreateFrame("Frame", nil, page)
			b:SetSize(15, 15)
			b:EnableMouse(true)
			b.icon = b:CreateTexture(nil, "ARTWORK")
			b.icon:SetAllPoints(b)
			b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			tooltip(b, function()
				return b.aura and (b.aura.name .. " · " .. Parser.fmtTime(b.aura.exp - GetTime())) or ""
			end)
			b.y = y - 1
			r.extras[x] = b
		end
		page.lines[i] = r
	end
	page.status = hint(page, 4, -24 - LINES * LINE - 4, PAGE_W - 8, "")
	page.first = 0
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d)
		page.first = math.max(0, math.min(page.first - d * 3, #Core.group() - LINES))
		page.refresh()
	end)
	local waited = 0
	page:SetScript("OnUpdate", function(_, elapsed)
		waited = waited + (elapsed or 0)
		if waited < 1 then return end
		waited = 0
		page.refresh()
	end)
	function page.refresh()
		local members, cols, now = Core.group(), Window.columns(), GetTime()
		page.first = math.max(0, math.min(page.first, #members - LINES))
		local inCols = {}
		for i, h in ipairs(page.heads) do
			local c = cols[i]
			h.col = c
			h:SetShown(c ~= nil)
			if c then
				h.icon:SetTexture(Core.spellIcon(c.icon))
				for n in pairs(c.ids and Core.namesOf("col." .. c.key, c.ids) or {}) do inCols[n] = true end
			end
		end
		local raid = Core.inRaid()
		for i, r in ipairs(page.lines) do
			local m = members[i + page.first]
			r.bg:SetShown(m ~= nil)
			r.name:SetText(m and T((raid and ("|cff9d9d9d" .. m.sub .. "|r ") or "") .. Buttons.colored(m)) or "")
			for c, f in ipairs(r.cells) do
				local state, e = nil, nil
				if m and cols[c] then state, e = Window.cell(m, cols[c]) end
				if state == "have" then
					local left = e.exp ~= 0 and e.exp - now or nil
					local s = left and Parser.fmtTime(left):gsub(":%d+$", "m") or "+"
					f:SetText(s)
					if left and Parser.soon(left, e.dur, math.max(db.soon, 1)) then f:SetTextColor(1, 0.82, 0) else f:SetTextColor(0.35, 1, 0.35) end
				else
					f:SetText(state == "missing" and T(L("yok", "none")) or state == "unknown" and "?" or state == "no" and "-" or "")
					if state == "missing" then f:SetTextColor(1, 0.3, 0.3) else f:SetTextColor(0.45, 0.45, 0.45) end
				end
			end
			local n, room = 0, math.min(EXTRAS, math.floor((560 - NAME_W - #cols * COL_W - 6) / 17)) -- (the page's width)
			local s = m and Core.auras(m)
			for _, e in ipairs(s and s.list or {}) do
				if n < room and (e.dur or 0) >= 600 and e.exp > now and not inCols[e.name] and not Core.isWellFed(e) and e.icon then
					n = n + 1
					local b = r.extras[n]
					b.aura = e
					b.icon:SetTexture(e.icon)
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", page, "TOPLEFT", NAME_W + #cols * COL_W + 6 + (n - 1) * 17, b.y)
					b:Show()
				end
			end
			for x = n + 1, EXTRAS do r.extras[x]:Hide() end
		end
		local more = #members - LINES
		page.status:SetText(T(Core.hidden() and L("Oyun şu an buff'ları gizliyor: son görülenler.", "The game hides the buffs now: these are the last ones seen.")
			or more > 0 and L("Fare tekerleği: diğerleri", "Mouse wheel: the others") or ""))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Look

local LAYOUT_TIPS = {
	row = { "Yan yana, aksiyon barının üstünde.", "Side by side, over the action bar." },
	column = { "Alt alta, karakterinin yanında.", "One under another, beside your character." },
	list = { "Simgesi, adı ve durumu: eksik ya da kalan süresi.", "The icon, the name and what is wrong: missing, or the time left." },
	next = { "Tek tuşun atacağı buff büyük ve adıyla, kalanlar yanında küçük.", "The buff the one key casts next big and with its name, the rest small beside it." },
}
local SKIN_TIPS = {
	game = { "Oyunun çanta düğmelerinin bronz çerçevesi.", "The bronze frame of the game's bag buttons." },
	cooldown = { "Oyunun Cooldown Manager simgeleri gibi.", "Like the icons of the game's Cooldown Manager." },
}

local function buildLook(page)
	heading(page, 4, -2, L("Diziliş", "Layout"))
	local first = Core.classBuffs()[1]
	local icon = first and Core.spellIcon(first.spell or first.family and first.family[1] or first.carry and first.carry[1][1] or ns.WELL_FED_SPELL) or Core.spellIcon(ns.WELL_FED_SPELL)
	page.way = {}
	for r, w in ipairs({ { "mine", L("Benimkiler:", "Mine:") }, { "group", L("Grubunkiler:", "The group's:") } }) do
		local y = -20 - (r - 1) * (TILE_H + 6)
		local lab = oneLine(text(page, GameFontHighlight, nil, "LEFT", 88))
		lab:SetPoint("LEFT", page, "TOPLEFT", 4, y - TILE_H / 2)
		lab:SetText(T(w[2]))
		page.way[w[1]] = {}
		for i, way in ipairs(Buttons.LAYOUTS) do
			local b = tile(page, 94 + (i - 1) * (TILE_W + 6), y, Buttons.layoutName(way), function() return Buttons.layoutOf(w[1]) == way end,
				function() Buttons.setLayout(w[1], way) end)
			sketch(b, way, icon)
			tooltip(b, Buttons.layoutName(way), L(LAYOUT_TIPS[way][1], LAYOUT_TIPS[way][2]))
			page.way[w[1]][way] = b
		end
	end

	heading(page, 4, -156, "Skin")
	page.skin = {}
	for i, s in ipairs(Buttons.skins()) do
		local b = tile(page, (i - 1) * (TILE_W + 6), -174, s[2], function() return Buttons.skinNow() == s[1] end, function() Buttons.setSkin(s[1]) end)
		Buttons.sample(b, 28, s[1], icon):SetPoint("TOP", b, "TOP", 0, -7)
		tooltip(b, s[2], L(SKIN_TIPS[s[1]][1], SKIN_TIPS[s[1]][2]))
		page.skin[s[1]] = b
	end

	heading(page, 284, -156, L("Boyut", "Size"))
	local function size(y, key, label)
		local t = text(page, GameFontHighlight)
		t:SetPoint("TOPLEFT", page, "TOPLEFT", 284, y - 5)
		t.refresh = function() t:SetText(T(label .. ": " .. L("%", "") .. math.floor(Buttons.share(key) * 100 + 0.5) .. L("", "%"))) end
		controls[#controls + 1] = t
		for i, s in ipairs({ { "-", -0.05 }, { "+", 0.05 } }) do
			local b = button(page, 444 + i * 30, y, 28, s[1], function()
				Buttons.setShare(key, Buttons.share(key) + s[2])
				Window.refresh()
			end)
			tooltip(b, label, L("Oyunun aksiyon barı düğmelerine göre, %50 ile %150 arası.", "As a share of the game's action bar buttons, 50% to 150%."))
		end
	end
	size(-176, "mine", L("Benimkiler", "Mine"))
	size(-204, "group", L("Grubunkiler", "The group's"))

	settingCheck(page, 0, -244, "partyOnBar", L("Partiyi de grup düğmelerinde göster", "My party on the group's buttons too"),
		L("Parti çerçevelerinin yanındaki simgeler yerine raid'deki gibi her buff için tek düğme.",
			"One button for each buff, as in a raid, not icons beside the party frames."))
	settingCheck(page, 280, -244, "locked", L("Yerlerini kilitle", "Lock their place"),
		L("Alt + sürükle ile taşınmaz. Oyunun Düzen Modu'nda yine taşınır.", "Alt + drag does not move them. The game's Edit Mode still does."))
	button(page, 0, -276, 270, L("Yerlerini sıfırla", "Reset their place"), function()
		if InCombatLockdown() then return end
		Buttons.resetPlaces()
		Buttons.queue()
	end)
	hint(page, 284, -278, PAGE_W - 290, L("Taşımak: Alt + sürükle ya da oyunun Düzen Modu. Hizalama ve ne zaman görünsün de orada.",
		"To move them: Alt + drag, or the game's Edit Mode. Alignment and when to show are there too."))
	local fight = hint(page, 4, -316, PAGE_W - 8, L("Savaştasın: diziliş savaş bitince değişir.", "You are in a fight: the layout changes when it ends."))
	function page.refresh() fight:SetShown(InCombatLockdown() and true or false) end
end

-- ---------------------------------------------------------------------------------------------
-- General

local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function chord(key)
	return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
end

local function keyText(key)
	if not key or key == "" then return "-" end
	local s = GetBindingText and GetBindingText(key)
	return (type(s) == "string" and s ~= "") and s or key
end

-- One key for the next missing buff, in the game's own key bindings (nil: none). Not in a fight.
function Window.bind(key)
	if InCombatLockdown() then
		Core.Print(L("Savaşta tuş atanamaz; savaştan sonra tekrar dene.", "Keys cannot change in combat; try again after it."))
		return false
	end
	for _, k in ipairs({ GetBindingKey(ns.NEXT_COMMAND) }) do SetBinding(k) end
	if key then SetBinding(key, ns.NEXT_COMMAND) end
	if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
	Window.refresh()
	return true
end

-- The button that waits for a key: click it, then press one (with Shift, Ctrl or Alt), a mouse button or the wheel.
local function keyButton(page, x, y, w)
	local b = button(page, x, y, w, "")
	local waiting = false
	b:RegisterForClicks("AnyUp")
	b:EnableKeyboard(false)
	function b.refresh() b:SetText(T(waiting and L("Bir tuşa bas...", "Press a key...") or keyText((GetBindingKey(ns.NEXT_COMMAND))))) end
	local function stop()
		waiting = false
		b:EnableKeyboard(false)
		if b.EnableMouseWheel then b:EnableMouseWheel(false) end
		b.refresh()
	end
	local function take(key)
		stop()
		key = chord(key)
		local was = GetBindingAction and GetBindingAction(key) or ""
		if type(was) == "string" and was ~= "" and was ~= ns.NEXT_COMMAND then -- the game uses it for something else: asked first
			StaticPopup_Show("BUFFUPFOREVER_BIND", T(keyText(key) .. L(" şu an şunun için: ", " is now for: ") .. (_G["BINDING_NAME_" .. was] or was)
				.. L("\nBunun yerine sıradaki eksik buff'ı atsın mı?", "\nUse it for the next missing buff instead?")), nil, { key = key })
		else
			Window.bind(key)
		end
	end
	b:SetScript("OnClick", function(_, mouse)
		if waiting then
			if MOUSE[mouse] then take(MOUSE[mouse]) else stop() end
		elseif mouse == "RightButton" then
			Window.bind(nil)
		elseif mouse == "LeftButton" and not InCombatLockdown() then
			waiting = true
			b:EnableKeyboard(true)
			if b.EnableMouseWheel then b:EnableMouseWheel(true) end
			b.refresh()
		end
	end)
	b:SetScript("OnKeyDown", function(_, key)
		if not waiting or MODIFIERS[key] then return end
		if key == "ESCAPE" then stop() else take(key) end
	end)
	b:SetScript("OnMouseWheel", function(_, d)
		if waiting then take(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end
	end)
	b:HookScript("OnHide", stop)
	StaticPopupDialogs.BUFFUPFOREVER_BIND = {
		text = "%s", button1 = YES or "Yes", button2 = NO or "No",
		OnAccept = function(_, data) if data then Window.bind(data.key) end end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	local barrier = false -- a class with a buff for a fight (a mage): only its players read about it
	for _, c in ipairs(Core.classBuffs(true)) do barrier = barrier or c.combat end
	tooltip(b, L("Sıradaki eksik buff'ı at", "Cast the next missing buff"),
		L("Her basışta sıradaki: önce sende eksikler, sonra grubunda menzilde olanlar, sonra bitmek üzere olanlar" .. (barrier and ", sonra Ice Barrier" or "") .. ". İksir, scroll ve silah yağı bunlardan sonra, yemek ve su en son gelir. Manan yetmeyen büyü atlanır. Yerken basarsan kalkmazsın." .. (barrier and " Savaşta Ice Barrier'ı, o beklemedeyken savaş başında eksik olan buff'larını birer kez atar." or ""),
			"Each press casts the next one: first yours, then those of your group within reach, then the ones about to end" .. (barrier and ", then Ice Barrier" or "") .. ". Elixirs, scrolls and oils come after these, food and water last. A spell you have too little mana for is passed over. Pressed while you eat it does not have you stand up." .. (barrier and " In a fight it casts Ice Barrier, and while that is on cooldown each buff of yours that was missing as the fight began, once." or "")),
		L("Tıkla, sonra bir tuşa bas (Shift, Ctrl, Alt ya da fare tekerleği ile de olur).", "Click it, then press a key (Shift, Ctrl, Alt and the mouse wheel work too)."),
		L("Sağ tık: tuşu sil · Esc: vazgeç", "Right click: clear the key · Esc: cancel"))
	controls[#controls + 1] = b
	return b
end

local function buildGeneral(page)
	heading(page, 4, -2, L("Tek tuş", "The one key"))
	local lab = text(page, GameFontHighlight)
	lab:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -24)
	lab:SetText(T(L("Sıradaki eksik buff'ı at:", "Cast the next missing buff:")))
	page.key = keyButton(page, 190, -19, 170)

	heading(page, 4, -56, L("Ne zaman", "When"))
	page.soon = cycle(page, 0, -74, 270, { 0, 1, 2, 5, 10, 15 }, function() return db.soon end, function(v) db.soon = v end, function(v)
		return v > 0 and (L("Bitmeden " .. v .. " dk önce çıksın", "Show " .. v .. " min before it ends")) or L("Yalnız bitince çıksın", "Show only once it is gone")
	end, L("Bitmek üzere olan buff'lar", "Buffs about to end"),
		L("Düğmesi kalan süresiyle geri gelir; tıkla, yenilensin. Kısa buff'larda (5 dakikalık blessing) son beşte birinde.",
			"Its button comes back with the time left: click it to renew. A short one (a 5 minute blessing) only in its last fifth."),
		L("Tıkla: değiştir", "Click: change"))
	settingCheck(page, 0, -100, "hideMounted", L("Binekteyken gizle", "Hide while riding"))
	settingCheck(page, 280, -100, "hideResting", L("Şehirde ve handa gizle", "Hide in cities and inns"))

	heading(page, 4, -138, "Dil / Language")
	cycle(page, 0, -156, 270, { "tr", "en" }, function() return ns.root.lang or ns.lang end, function(v)
		ns.root.lang = v
		if v ~= ns.lang then StaticPopup_Show("BUFFUPFOREVER_RELOAD") end
	end, function(v) return v == "tr" and "Türkçe" or "English" end, "Dil / Language",
		L("Arayüz yeniden yüklenince uygulanır.", "Applies after the interface reloads."), L("Tıkla: değiştir", "Click: change"))
	StaticPopupDialogs.BUFFUPFOREVER_RELOAD = {
		text = T("Dil, arayüz yeniden yüklenince değişir. Şimdi yüklensin mi?\n\nThe language changes after the interface reloads. Reload now?"),
		button1 = YES or "Yes", button2 = NO or "No",
		OnAccept = function() ReloadUI() end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
end

-- ---------------------------------------------------------------------------------------------
-- The window

local TITLES = { { "Buff'lar", "Buffs" }, { "Eşyalar", "Items" }, { "Kimde ne var", "Who has what" }, { "Görünüm", "Look" },
	{ "Genel", "General" } }
local BUILD = { buildBuffs, buildItems, buildWho, buildLook, buildGeneral }

local function build()
	db = ns.db
	win = CreateFrame("Frame", "BuffUpForeverWindow", UIParent)
	Window.frame = win
	win:SetSize(W, H)
	win:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:SetClampedToScreen(true)
	win:Hide()

	-- the game's portrait frame (else a plain dark panel with the title on top)
	local title = "Buff Up Forever v" .. ns.VERSION
	local ok, content = pcall(CreateFrame, "Frame", nil, win, "PortraitFrameTemplateNoCloseButton")
	local portrait = ok and content and true or false
	if portrait then
		content:SetAllPoints(win)
		if content.SetTitle then content:SetTitle(title) end
		if content.SetPortraitToAsset then pcall(content.SetPortraitToAsset, content, LOGO) end
	else
		content = CreateFrame("Frame", nil, win)
		content:SetAllPoints(win)
		local bg = content:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(content)
		bg:SetColorTexture(0.08, 0.07, 0.06, 0.97)
		local name = text(content, GameFontNormalLarge, GOLD, "CENTER")
		name:SetPoint("TOP", content, "TOP", 0, -10)
		name:SetText(title)
	end
	-- dragged by its title bar
	local drag = CreateFrame("Frame", nil, win)
	drag:SetPoint("TOPLEFT", win, "TOPLEFT", 60, 0)
	drag:SetPoint("TOPRIGHT", win, "TOPRIGHT", -30, 0)
	drag:SetHeight(28)
	drag:SetFrameLevel(content:GetFrameLevel() + 5)
	drag:EnableMouse(true)
	drag:RegisterForDrag("LeftButton")
	drag:SetScript("OnDragStart", function() win:StartMoving() end)
	drag:SetScript("OnDragStop", function() win:StopMovingOrSizing() end)
	-- the close button, over the frame's border pieces (the portrait frame draws its title bar on high levels)
	local top = CreateFrame("Frame", nil, win)
	top:SetAllPoints(win)
	local close = CreateFrame("Button", nil, top, "UIPanelCloseButton")
	close:ClearAllPoints()
	if portrait then
		close:SetSize(19, 19)
		close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -1)
	else
		close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -5, -5)
	end
	close:SetScript("OnClick", function() win:Hide() end)
	local function highest(f, best)
		best = math.max(best or 0, f:GetFrameLevel())
		if f.GetChildren then
			for _, child in ipairs({ f:GetChildren() }) do best = highest(child, best) end
		end
		return best
	end

	local okInset, inset = pcall(CreateFrame, "Frame", nil, content, "InsetFrameTemplate")
	if not (okInset and inset) then
		inset = CreateFrame("Frame", nil, content)
		local bg = inset:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(inset)
		bg:SetColorTexture(0, 0, 0, 0.5)
	end
	inset:SetPoint("TOPLEFT", content, "TOPLEFT", 12, -86)
	inset:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -12, 14)

	local pages = {}
	win.pages = pages
	for i, def in ipairs(TITLES) do
		local page = CreateFrame("Frame", nil, inset)
		page:SetPoint("TOPLEFT", inset, "TOPLEFT", 10, -10)
		page:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -10, 10)
		page.title = L(def[1], def[2])
		BUILD[i](page)
		page:Hide()
		page:SetScript("OnShow", function()
			db.tab = i
			Window.refresh()
		end)
		pages[i] = page
	end

	-- the tabs: the game's, else plain buttons over the inset
	local tabsOk = TabSystemMixin and TabSystemOwnerMixin and Mixin and pcall(function()
		local tabs = CreateFrame("Frame", nil, inset, "TabSystemTemplate")
		tabs.tabTemplate = "TabSystemTopButtonTemplate"
		TabSystemMixin.OnLoad(tabs)
		tabs:SetPoint("BOTTOMLEFT", inset, "TOPLEFT", 18, 0)
		inset.TabSystem = tabs
		Mixin(inset, TabSystemOwnerMixin)
		TabSystemOwnerMixin.OnLoad(inset)
		inset:SetTabSystem(tabs)
		local ids = {}
		for i, page in ipairs(pages) do ids[i] = inset:AddNamedTab(T(page.title), page) end
		inset:SetTab(ids[1])
		win.select = function(i) inset:SetTab(ids[i]) end
	end)
	if not tabsOk then
		if inset.TabSystem then inset.TabSystem:Hide() end
		local tabs = {}
		win.select = function(i)
			for j, page in ipairs(pages) do
				page:SetShown(j == i)
				tabs[j]:SetAlpha(j == i and 1 or 0.65)
			end
		end
		for i, page in ipairs(pages) do
			local b = button(top, 0, 0, 110, page.title, function() win.select(i) end)
			b:ClearAllPoints()
			b:SetPoint("BOTTOMLEFT", inset, "TOPLEFT", 8 + (i - 1) * 113, 3)
			tabs[i] = b
		end
	end

	win:SetScript("OnShow", function()
		local level = highest(content) + 5
		top:SetFrameLevel(level)
		close:SetFrameLevel(level + 2)
		Window.refresh()
	end)
	tinsert(UISpecialFrames, "BuffUpForeverWindow")
end

-- The window's controls as the settings are now
function Window.refresh()
	if not win or not win:IsShown() then return end
	for _, c in ipairs(controls) do c.refresh() end
	for _, page in ipairs(win.pages) do
		if page:IsShown() and page.refresh then page.refresh() end
	end
end

-- A new look was taken: the reason nothing shows may have changed.
function Window.looked()
	if win and win:IsShown() and win.pages[1]:IsShown() then win.pages[1].refresh() end
end

local soonBags = false
function Window.bagsChanged()
	if soonBags or not (win and win:IsShown() and win.pages[2]:IsShown()) then return end
	soonBags = true
	C_Timer.After(0.3, function()
		soonBags = false
		if win:IsShown() and win.pages[2]:IsShown() then win.pages[2].refresh() end
	end)
end

-- Opens it (on that tab, else the last one); again: closes it.
function Window.toggle(tab)
	if not ns.db then return end
	if not win then build() end
	local at = tab or db.tab or 1
	if not BUILD[at] then at = 1 end
	if win:IsShown() and (not tab or win.pages[tab]:IsShown()) then
		win:Hide()
		return
	end
	win:Show()
	win.select(at)
	Window.refresh()
end
