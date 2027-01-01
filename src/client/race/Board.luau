--!nonstrict
-- 배달 대회의 글자: 통과 인원, 내 등수, 진행 띠, 이름표, 라운드 소개, 결과판, 배달왕
local UI = require(script.Parent.Parent.ui.UI)
local new, V2, U2, off = UI.new, Vector2.new, UDim2.new, UDim2.fromOffset
local hex = Color3.fromHex
local WHITE, INK, CREAM = Color3.new(1, 1, 1), UI.INK, UI.CREAM
local GREEN = hex("#22a366")
local Board = {}
Board.__index = Board

-- "[스페이스] 점프 · *몸 날리기*" → 자판 모양과 노란 강조가 섞인 한 줄. 자판이 아닌 글은 한 덩어리로 둬야 낱말 사이가 안 벌어진다
local SAFE = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" }
local function rich(parent, str, size, color)
	local n = 0
	local function add(o)
		n += 1
		o.LayoutOrder, o.Parent = n, parent
	end
	local function text(q)
		if q == "" then return end
		q = string.gsub(string.gsub(q, "[&<>]", SAFE), "%*([^%*]*)%*", '<font color="#ffd23f">%1</font>')
		add(UI.text(q, size, { TextColor3 = color, RichText = true }))
	end
	local at = 1
	while true do
		local i, j, key = string.find(str, "%[([^%]]*)%]", at)
		if not i then break end
		text(string.match(string.sub(str, at, i - 1), "^%s*(.-)%s*$"))
		add(new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = WHITE }, { UI.round(size * 0.3), UI.pad(size * 0.42, size * 0.06), UI.text(key, size * 0.84, { TextColor3 = INK }) }))
		at = j + 1
	end
	text(string.match(string.sub(str, at), "^%s*(.-)%s*$"))
end

-- 흐물이 얼굴 그림
function Board.face(w, size: number, o)
	o = o or {}
	local f = new("Frame", { Name = "Face", Size = off(size, size * 1.1), BackgroundTransparency = 1 })
	local b = new("Frame", { Name = "B", Size = UDim2.fromScale(0.84, 0.92), Position = UDim2.fromScale(0.08, 0.04), BackgroundColor3 = hex(w.hex), ClipsDescendants = true, Parent = f }, { new("UICorner", { CornerRadius = UDim.new(0.46, 0) }) })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(222, 212, 214)), Parent = b })
	if w.pat > 0 then new("Frame", { Size = UDim2.fromScale(1, 0.15), Position = UDim2.fromScale(0, 0.68), BackgroundColor3 = hex(w.hex2), Parent = b }) end
	new("Frame", { Size = UDim2.fromScale(0.3, 0.1), Position = UDim2.fromScale(0.16, 0.13), Rotation = -28, BackgroundColor3 = WHITE, BackgroundTransparency = 0.42, ZIndex = 2, Parent = f }, { UI.pill() })
	for _, x in { 0.36, 0.64 } do
		new("Frame", { Name = "Eye", AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromScale(0.105, 0.145), Position = UDim2.fromScale(x, 0.45), BackgroundColor3 = hex("#1a1420"), ZIndex = 3, Parent = f }, { UI.pill() })
		for k = -1, 1, 2 do new("Frame", { Name = "X", Visible = false, AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromScale(0.15, 0.05), Rotation = 34 * k * (if x < 0.5 then 1 else -1), Position = UDim2.fromScale(x, 0.45 + 0.04 * k), BackgroundColor3 = hex("#1a1420"), ZIndex = 3, Parent = f }, { UI.pill() }) end
	end
	return f
end
local function squint(f)
	for _, o in f:GetChildren() do
		if o.Name == "Eye" then o.Visible = false elseif o.Name == "X" then o.Visible = true end
	end
end
-- 아래를 가리키는 통통한 세모
local function wedge(size, fill, edge)
	local f = new("Frame", { Name = "Arrow", Size = off(size, size * 0.8), BackgroundTransparency = 1 })
	for k = 1, 2 do
		local c, g = if k == 1 then edge else fill, if k == 1 then 0 else size * 0.11
		for i = 0, 6 do
			local w = (size - g * 2) * (1 - i / 7.2)
			new("Frame", { AnchorPoint = V2(0.5, 0), Size = off(w, size * 0.16 - (if k == 2 then 1 else 0)), Position = U2(0.5, 0, 0, g * 0.8 + i * (size * 0.8 - g * 2) / 7), BackgroundColor3 = c, ZIndex = k, Parent = f }, { UI.round(size * 0.07) })
		end
	end
	return f
end

function Board.new(on)
	local g = UI.screen("Race", 10)
	g.IgnoreGuiInset = true
	local top = UI.screen("RaceTop", 20)
	top.IgnoreGuiInset = true
	local self = setmetatable({ g = g, top = top, on = on, T = {}, t = 0, tags = {}, shoutN = 0 }, Board)
	-- 통과 인원
	self.hudF = new("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = g })
	local q = new("Frame", { Name = "Quota", Position = U2(0, 16, 0, 64), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = CREAM, Parent = self.hudF }, { UI.round(15), UI.pad(13, 6, 13, 9), UI.list("Vertical", 5) })
	UI.border(q, 3.5)
	UI.scaled(q)
	self.q = q
	local r1 = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 1, Parent = q }, { UI.list("Horizontal", 9, "Center", "Center") })
	self.ql = UI.text("통과", 20, { TextColor3 = hex("#7a6252"), LayoutOrder = 1, Parent = r1 })
	self.qn = UI.disp("0", 40, { LayoutOrder = 2, Parent = r1 })
	self.qt = UI.disp("/12", 23, { TextColor3 = hex("#9a8371"), LayoutOrder = 3, Parent = r1 })
	self.qd = new("Frame", { Size = off(118, 8), BackgroundTransparency = 1, LayoutOrder = 2, Parent = q }, { UI.list("Horizontal", 3, "Center", "Center") })
	-- 등수
	self.rk = new("Frame", { Name = "Rank", AnchorPoint = V2(1, 0), Position = U2(1, -24, 0, 12), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Visible = false, Parent = self.hudF }, { UI.list("Horizontal", 2, "Right", "Bottom") })
	UI.scaled(self.rk)
	self.rkN = UI.disp("1", 86, { out = 6, LayoutOrder = 1, TextColor3 = hex("#8ff0b4"), Parent = self.rk })
	self.rkT = UI.disp("등", 38, { out = 5, LayoutOrder = 2, TextColor3 = hex("#8ff0b4"), Parent = self.rk })
	-- 진행 띠
	local bar = new("Frame", { Name = "Bar", AnchorPoint = V2(0.5, 0), Position = U2(0.5, 0, 0, 32), Size = U2(0.44, 0, 0, 10), BackgroundColor3 = INK, BackgroundTransparency = 0.38, Parent = self.hudF }, { UI.pill() })
	UI.border(bar, 2.5, CREAM)
	self.bar = bar
	local fl = new("Frame", { Name = "Flag", AnchorPoint = V2(0, 0.5), Position = U2(1, -4, 0.5, 0), Size = off(24, 24), BackgroundColor3 = WHITE, ZIndex = 2, Parent = bar }, { UI.round(4) })
	UI.border(fl, 2.5, CREAM)
	for i = 0, 15 do if (i + i // 4) % 2 == 1 then new("Frame", { Size = UDim2.fromScale(0.25, 0.25), Position = UDim2.fromScale(i % 4 * 0.25, i // 4 * 0.25), BackgroundColor3 = INK, ZIndex = 2, Parent = fl }) end end
	self.dots = new("Frame", { Name = "Dots", Size = U2(1, -8, 1, 0), BackgroundTransparency = 1, ZIndex = 3, Parent = bar })
	self.marks = new("Frame", { Name = "Marks", Size = U2(1, -8, 1, 0), BackgroundTransparency = 1, Parent = bar })
	-- 이름표
	for i = 1, 6 do
		local t = UI.text("", 17, { AnchorPoint = V2(0.5, 1), TextColor3 = WHITE, out = 2.4, Visible = false, Parent = g })
		UI.scaled(t)
		self.tags[i] = { t = t, s = t:FindFirstChild("Out") }
	end
	self.me = wedge(30, hex("#ffd23f"), INK)
	self.me.AnchorPoint, self.me.Visible, self.me.Parent = V2(0.5, 1), false, g
	UI.scaled(self.me)
	-- 새 물건이 있는 곳
	self.src = new("Frame", { Name = "Source", AnchorPoint = V2(0.5, 1), Size = off(120, 62), BackgroundTransparency = 1, Visible = false, Parent = g })
	UI.scaled(self.src)
	local p = new("Frame", { AnchorPoint = V2(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = GREEN, Parent = self.src }, { UI.pill(), UI.pad(13, 4, 13, 5) })
	UI.border(p, 3, CREAM)
	self.srcT = UI.text("새 물건", 20, { TextColor3 = WHITE, Parent = p })
	self.srcA = wedge(30, hex("#2fd487"), CREAM)
	self.srcA.AnchorPoint, self.srcA.Position, self.srcA.Parent = V2(0.5, 0.5), U2(0.5, 0, 1, -12), self.src
	-- 소식
	self.feed = new("Frame", { Name = "Feed", Position = U2(0, 16, 0, 150), Size = off(400, 180), BackgroundTransparency = 1, Parent = g }, { UI.list("Vertical", 6, "Left", "Top") })
	UI.scaled(self.feed)
	-- 도움말
	self.tip = new("Frame", { Name = "Tip", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -36), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = INK, BackgroundTransparency = 0.16, Visible = false, Parent = g }, { UI.round(16), UI.pad(20, 8, 20, 9), UI.list("Horizontal", 7) })
	UI.scaled(self.tip)
	-- 구경 중
	self.spec = new("Frame", { Name = "Watch", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -28), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = INK, BackgroundTransparency = 0.16, Visible = false, Parent = g }, { UI.pill(), UI.pad(20, 8, 20, 9), UI.list("Horizontal", 10) })
	UI.scaled(self.spec)
	-- 큰 글씨
	self.big = new("Frame", { Name = "Big", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = off(10, 10), BackgroundTransparency = 1, Parent = top })
	UI.scaled(self.big)
	return self
end
function Board:show(on)
	self.g.Enabled, self.top.Enabled = on, on
	if not on then
		table.clear(self.T)
		self:hud(false)
		self:introOff(true)
		self:resultOff()
		self:crownOff()
		self:hint(nil)
		self:watching(nil)
		self.big:ClearAllChildren()
		UI.scaled(self.big)
		self:clearFeed()
	end
end
function Board:destroy()
	self.g:Destroy()
	self.top:Destroy()
end
function Board:after(sec, f) table.insert(self.T, { t = self.t + sec, f = f }) end
function Board:update(dt)
	self.t += dt
	for i = #self.T, 1, -1 do
		local q = self.T[i]
		if q and self.t >= q.t then
			table.remove(self.T, i)
			q.f()
		end
	end
	if self.me.Visible then self.meBob = math.abs(math.sin(self.t * 4.4)) * 6 * UI.k end
end
function Board:hud(on)
	self.hudF.Visible = on
	self.feed.Visible = on
	if not on then
		for i = 1, 6 do self.tags[i].t.Visible = false end
		self.me.Visible, self.src.Visible = false, false
	end
end
function Board:clearFeed()
	for _, c in self.feed:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
end
function Board:setup(race, looks, me)
	self.n, self.quota, self.looks = #race.runners, race.quota, looks
	for _, c in self.qd:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	self.pips = {}
	local w = (118 - (race.quota - 1) * 3) / race.quota
	for i = 1, race.quota do self.pips[i] = new("Frame", { Size = off(w, 8), BackgroundColor3 = hex("#e4d6bd"), LayoutOrder = i, Parent = self.qd }, { UI.pill() }) end
	self.qt.Text = "/" .. race.quota
	self:count(0)
	self.dots:ClearAllChildren()
	self.marks:ClearAllChildren()
	self.di = {}
	local k = math.clamp(UI.k, 0.75, 1.5)
	for i, r in race.runners do
		local mine = i == me
		local s = (if mine then 25 else 15) * k
		local d = new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = off(s, s), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = hex(looks[i].hex), ZIndex = if mine then 6 else 4, Parent = self.dots }, { UI.round(s * 0.48) })
		UI.border(d, if mine then 3.5 else 2, if mine then WHITE else INK)
		self.di[i] = d
	end
	local L = race.course.length
	for _, s in race.course.segs do if s.cp then new("Frame", { AnchorPoint = V2(0.5, 0), Size = U2(0, 3, 1, 0), Position = UDim2.fromScale(s.s0 / L, 0), BackgroundColor3 = CREAM, BackgroundTransparency = 0.25, Parent = self.marks }) end end
	self:clearFeed()
	self:rank(nil)
end
function Board:count(n)
	self.qn.Text = tostring(n)
	local left = self.quota - n
	local hot = left > 0 and left <= 3 and n > 0
	for i, p in self.pips do p.BackgroundColor3 = if i <= n then hex("#22b573") elseif hot then hex("#e0ad1c") else hex("#e4d6bd") end
	self.q.BackgroundColor3 = if hot then hex("#ffd23f") else CREAM
	UI.color(self.qn, if hot then UI.RED else INK)
	local sc = self.q:FindFirstChildOfClass("UIScale")
	if n > 0 then
		sc.Scale = UI.k * 1.13
		UI.tween(sc, 0.25, { Scale = UI.k }, "Back")
	end
end
function Board:rank(r, ok)
	if r == self._r and ok == self._ok then return end
	self._r, self._ok = r, ok
	self.rk.Visible = r ~= nil
	if not r then return end
	self.rkN.Text = tostring(r)
	local c = if ok then hex("#8ff0b4") else hex("#ff9d8f")
	UI.color(self.rkN, c)
	UI.color(self.rkT, c)
end
function Board:progress(race)
	local g = race.course.goal
	local L = g.s0 + (g.goal or (g.goalR and g.goalR[3]) or g.L)
	for i, r in race.runners do
		local d = self.di[i]
		local k = math.clamp(r.L.s / L, 0, 1)
		d.Position = UDim2.fromScale(math.floor(k * 1000 + 0.5) / 1000, 0.5)
		d.Visible = r.place == 0 and not r.out
	end
end
function Board:tag(i, name, x, y, k, c)
	local q = self.tags[i]
	if not name then
		if q.t.Visible then q.t.Visible = false end
		return
	end
	if q.t.Text ~= name then
		q.t.Text = name
		if c then q.t.TextColor3 = hex(c):Lerp(WHITE, 0.62) end -- 누구 이름인지 몸 색으로 안다
	end
	q.t.Visible = true
	q.t.Position = off(math.floor(x + 0.5), math.floor(y + 0.5))
	local a = 1 - math.floor(k * 10 + 0.5) / 10
	if q.a ~= a then
		q.a = a
		q.t.TextTransparency, q.s.Transparency = a, 0.1 + 0.9 * a
	end
end
function Board:arrow(x, y)
	self.me.Visible = x ~= nil
	if x then self.me.Position = off(x, y - (self.meBob or 0)) end
end
function Board:source(x, y, a, t)
	self.src.Visible = x ~= nil
	if not x then return end
	self.srcT.Text = t
	self.src.Position = off(x, y)
	self.srcA.Rotation = math.deg(a or 0)
end
function Board:say(t, color, kind)
	self.feedN = (self.feedN or 0) + 1
	local L = {}
	for _, c in self.feed:GetChildren() do if c:IsA("Frame") then table.insert(L, c) end end
	if #L >= 4 then
		table.sort(L, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		L[1]:Destroy()
	end
	local bg, ink = INK, CREAM
	if kind == "me" then bg, ink = hex("#ffd23f"), INK elseif kind == "warn" then bg, ink = UI.RED, WHITE end
	local hold = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = self.feedN, Parent = self.feed })
	local f = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = bg, BackgroundTransparency = if kind then 0 else 0.2, Position = off(-260, 0), Parent = hold }, { UI.pill(), UI.pad(if color then 8 else 15, 6, 15, 6), UI.list("Horizontal", 8) })
	if color then
		local d = new("Frame", { Size = off(18, 19), BackgroundColor3 = hex(color), LayoutOrder = 1, Parent = f }, { UI.round(8) })
		UI.border(d, 1.8, WHITE)
	end
	UI.text(t, 17, { TextColor3 = ink, LayoutOrder = 2, Parent = f })
	UI.tween(f, 0.25, { Position = off(0, 0) }, "Back")
	self:after(3.4, function() if f.Parent then UI.tween(f, 0.35, { Position = off(-420, 0) }, "Quad", "In") end end)
	self:after(3.8, function() hold:Destroy() end)
end
local function fill(f, str, size, color)
	for _, c in f:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	rich(f, str, size, color)
end
function Board:hint(t)
	if t == self._h then return end
	self._h = t
	self.tip.Visible = t ~= nil
	if t then fill(self.tip, t, 21, CREAM) end
end
function Board:watching(name, keys)
	local k = name and name .. (keys or "")
	if k == self._w then return end
	self._w = k
	self.spec.Visible = name ~= nil
	if name then fill(self.spec, `*{name}*  {keys or ""}`, 19, CREAM) end
end

-- 라운드 소개: 왼쪽에서 미끄러져 들어오는 이름표와 내 물건 도장
function Board:intro(o)
	self:introOff(true)
	local c = new("Frame", { Name = "Card", Position = U2(-0.7, 0, 0, 66 * UI.k), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = self.g }, { UI.list("Vertical", 13, "Left", "Top") })
	UI.scaled(c)
	self.card = c
	local topR = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 1, Parent = c })
	local sh = new("Frame", { Size = U2(1, 0, 1, 0), Position = off(0, 6), BackgroundColor3 = INK, BackgroundTransparency = 0.1, Parent = topR }, { UI.round(15) })
	sh.ZIndex = 0
	local row = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = UI.RED, ZIndex = 2, Parent = topR }, { UI.round(15), UI.list("Horizontal", 0, "Left", "Center") })
	new("Frame", { AutomaticSize = Enum.AutomaticSize.X, Size = off(0, 78), BackgroundTransparency = 1, LayoutOrder = 1, Parent = row }, { UI.pad(18, 0), UI.list("Horizontal", 0), UI.disp(if o.final then "결승" else `{o.round}라운드`, 30, { TextColor3 = WHITE }) })
	new("Frame", { AutomaticSize = Enum.AutomaticSize.X, Size = off(0, 78), BackgroundColor3 = CREAM, LayoutOrder = 2, Parent = row }, { UI.round(15), UI.pad(24, 0), UI.list("Horizontal", 0), UI.disp(o.name, 56) })
	UI.text(o.rule, 29, { TextColor3 = WHITE, out = 3.4, LayoutOrder = 2, Parent = c })
	local q = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = INK, BackgroundTransparency = 0.16, LayoutOrder = 3, Parent = c }, { UI.pill(), UI.pad(18, 9, 18, 9), UI.list("Horizontal", 6) })
	rich(q, if o.final then "*딱 한 명*만 배달왕" else `{o.n}명 가운데 먼저 온 *{o.quota}명*만 통과`, 22, CREAM)
	UI.tween(c, 0.5, { Position = U2(0.044, 0, 0, 66 * UI.k) }, "Back", "Out", 0.28)
	local it = new("Frame", { Name = "Item", AnchorPoint = V2(1, 1), Position = U2(0.956, 0, 1, -42 * UI.k), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = self.g }, { UI.list("Vertical", 8, "Right", "Bottom") })
	UI.scaled(it)
	self.item = it
	self.cap = UI.text(o.cap or "이번에 배달할 물건", 22, { TextColor3 = WHITE, out = 3, LayoutOrder = 1, Visible = false, Parent = it })
	self.wordsF = new("Frame", { Size = off(0, 70), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 2, Parent = it }, { UI.list("Horizontal", 17, "Right", "Center") })
end
function Board:word(i, t)
	if not self.item then return end
	self.cap.Visible = true
	local h = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = i, Parent = self.wordsF })
	local l = UI.disp(t, 62, { TextColor3 = hex("#ffe071"), out = 6, Parent = h })
	local sc = new("UIScale", { Scale = 1.7, Parent = l })
	UI.tween(sc, 0.2, { Scale = 1 }, "Back")
end
function Board:line(t)
	if not self.item then return end
	local f = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = CREAM, LayoutOrder = 3, Parent = self.item }, { UI.pill(), UI.pad(20, 9, 20, 9), UI.text(t, 24) })
	UI.border(f, 3)
	local sc = new("UIScale", { Scale = 0.6, Parent = f })
	UI.tween(sc, 0.25, { Scale = 1 }, "Back")
end
function Board:introOff(now)
	local c, it = self.card, self.item
	self.card, self.item = nil, nil
	if c then
		if now then c:Destroy() else
			UI.tween(c, 0.35, { Position = U2(-0.8, 0, c.Position.Y.Scale, c.Position.Y.Offset) }, "Quad", "In")
			task.delay(0.4, function() c:Destroy() end)
		end
	end
	if it then it:Destroy() end
end
local SHOUT = { go = "#ffe071", ok = "#7ff0a8", bad = "#ff8a7a" }
function Board:shout(t, kind, sec, small)
	self.shoutN += 1
	local id = self.shoutN
	for _, c in self.big:GetChildren() do if c:IsA("TextLabel") then c:Destroy() end end
	local l = UI.disp(t, if small == "top" then 112 elseif small then 94 elseif kind == "go" then 168 else 152, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = if kind then hex(SHOUT[kind]) else WHITE, out = if small then 8 else 12, Parent = self.big })
	self.big.Position = UDim2.fromScale(0.5, if small == "top" then 0.14 elseif small then 0.3 else 0.4)
	local sc = new("UIScale", { Scale = 1.9, Parent = l })
	UI.tween(sc, 0.3, { Scale = 1 }, "Back")
	self:after(sec or 0.9, function()
		if self.shoutN ~= id then return end
		UI.tween(sc, 0.16, { Scale = 0 }, "Back", "In")
		self:after(0.17, function() l:Destroy() end)
	end)
end

-- 결과판
function Board:result(o)
	self:resultOff()
	self.shoutN += 1
	for _, c in self.big:GetChildren() do if c:IsA("TextLabel") then c:Destroy() end end
	local s = new("Frame", { Name = "Result", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("#1c2842"), BackgroundTransparency = 1, Parent = self.top })
	UI.tween(s, 0.25, { BackgroundTransparency = 0.52 })
	self.res = s
	local m = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = s }, { UI.list("Vertical", 15) })
	UI.scaled(m)
	UI.disp(o.title, 58, { TextColor3 = WHITE, out = 7, LayoutOrder = 1, Parent = m })
	local cw, per = 124, if UI.tall then 4 elseif #o.list > 12 then 7 else 6
	local G = new("Frame", { AutomaticSize = Enum.AutomaticSize.Y, Size = off(per * (cw + 9), 0), BackgroundTransparency = 1, LayoutOrder = 2, Parent = m })
	new("UIGridLayout", { CellSize = off(cw, 131), CellPadding = off(9, 9), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = per, Parent = G })
	local cards = {}
	for i, e in o.list do
		local h = new("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Parent = G })
		local c = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = if e.me then hex("#ffe071") else CREAM, Parent = h }, { UI.round(13) })
		if e.me then UI.border(c, 4, WHITE) end
		local f = Board.face(e.look, 66)
		f.AnchorPoint, f.Position, f.ZIndex, f.Parent = V2(0.5, 0), U2(0.5, 4, 0, 8), 2, c
		UI.disp(tostring(e.rank), 22, { Position = off(9, 6), TextColor3 = if e.ok then GREEN else hex("#a08c7c"), ZIndex = 3, Parent = c })
		UI.text(e.name, 16, { AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -24), Size = U2(1, -10, 0, 20), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = c })
		UI.text(e.item or "", 13, { AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -7), Size = U2(1, -10, 0, 16), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = hex("#8a6f58"), ZIndex = 3, Parent = c })
		local sc = new("UIScale", { Scale = 0, Parent = c })
		UI.tween(sc, 0.3, { Scale = 1 }, "Back", "Out", i * 0.03)
		cards[i] = { c = c, f = f, ok = e.ok }
	end
	local l = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = INK, BackgroundTransparency = 0.2, LayoutOrder = 3, Parent = m }, { UI.pill(), UI.pad(20, 8, 20, 9), UI.list("Horizontal", 6) })
	rich(l, o.line or "", 25, WHITE)
	self.resB = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 4, Parent = m }, { UI.list("Horizontal", 13) })
	for i, b in o.buttons or {} do UI.button({ Parent = self.resB, order = i, text = b.text, key = b.key, w = b.w or 200, h = 54, size = 24, name = b.name, color = if b.main then UI.RED else nil, side = if b.main then hex("#8f1f14") else nil, ink = if b.main then WHITE else nil, click = function() self.on(b.name) end }) end
	self:after(1.15, function()
		for i, q in cards do
			if q.ok or not q.c.Parent then continue end
			squint(q.f)
			q.c.BackgroundColor3 = if q.c.BackgroundColor3 == CREAM then hex("#b3aca1") else hex("#c9b670")
			for _, d in q.f:GetDescendants() do if d:IsA("Frame") and d.Name ~= "X" then d.BackgroundColor3 = d.BackgroundColor3:Lerp(hex("#77727a"), 0.72) end end
			UI.tween(q.c, 0.5, { Position = U2(0.5, 0, 0.5, 9), Rotation = (i - #cards * 0.5) * 0.7 }, "Quad", "In", i * 0.02)
		end
	end)
end
function Board:resultOff()
	if self.res then self.res:Destroy() end
	self.res = nil
end
-- 배달왕
function Board:crown(o)
	self:crownOff()
	self.big:ClearAllChildren()
	UI.scaled(self.big)
	self:clearFeed()
	local s = new("Frame", { Name = "King", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = self.top })
	self.king = s
	local t = UI.disp("배달왕", 112, { AnchorPoint = V2(0.5, 0), Position = U2(0.5, 0, 0, 30 * UI.k), TextColor3 = hex("#ffd23f"), out = 9, Parent = s })
	local sc = new("UIScale", { Scale = UI.k * 1.8, Parent = t })
	UI.tween(sc, 0.35, { Scale = UI.k }, "Back")
	local b = new("Frame", { AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -28 * UI.k), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = s }, { UI.list("Vertical", 12) })
	UI.scaled(b)
	local n = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = CREAM, LayoutOrder = 1, Parent = b }, { UI.pill(), UI.pad(28, 9, 28, 11), UI.disp(o.name, 38) })
	UI.border(n, 4)
	UI.text(o.sub, 22, { TextColor3 = WHITE, out = 3, LayoutOrder = 2, Parent = b })
	if o.mine then
		local q = new("Frame", { AnchorPoint = V2(0, 1), Position = U2(0.04, 0, 1, -30 * UI.k), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = hex("#ffd23f"), Parent = s }, { UI.pill(), UI.pad(21, 9, 21, 10), UI.text(o.mine, 26) })
		UI.border(q, 3.5)
		UI.scaled(q)
	end
	self:after(2.4, function()
		if self.king ~= s then return end
		local r = new("Frame", { AnchorPoint = V2(1, 1), Position = U2(0.97, 0, 1, -26 * UI.k), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = s }, { UI.list(if UI.tall then "Horizontal" else "Vertical", 11, "Right", "Bottom") })
		UI.scaled(r)
		for i, e in o.buttons do UI.button({ Parent = r, order = i, text = e.text, key = e.key, w = 218, h = 52, size = 23, name = e.name, color = if e.main then UI.RED else nil, side = if e.main then hex("#8f1f14") else nil, ink = if e.main then WHITE else nil, click = function() self.on(e.name) end }) end
	end)
end
function Board:crownOff()
	if self.king then self.king:Destroy() end
	self.king = nil
end
-- 나가기 단추
function Board:exit(on)
	if on and not self.out then
		local b = UI.button({ name = "Leave", text = "로비로", w = 104, h = 40, size = 19, r = 13, depth = 5, anchor = V2(1, 1), pos = U2(1, -18, 1, -22), click = function() self.on("home") end })
		UI.scaled(b)
		b.Parent = self.g
		self.out = b
	elseif not on and self.out then
		self.out:Destroy()
		self.out = nil
	end
end
return Board
