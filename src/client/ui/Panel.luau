--!nonstrict
-- 배달 신청서: 동네와 매운맛을 고르고 떠난다. 혼자·둘이 함께 쓴다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Maps, Lines = require(Shared.Maps), require(Shared.Lines)
local UI, Diorama = require(script.Parent.UI), require(script.Parent.Diorama)
local new, V2, U2, hex = UI.new, Vector2.new, UDim2.new, Color3.fromHex
local Panel = {}
Panel.__index = Panel
local HEAT = { hex("#37803a"), hex("#f5ae25"), hex("#cf3f16"), hex("#8f0f26") }

function Panel.new(on)
	local s = UI.screen("Panel", 34)
	s.Enabled = false
	local self = setmetatable({ g = s, on = on, map = "hill", diff = 2, cards = {}, heats = {} }, Panel)
	-- 영수증 위에서 열릴 때 뒤를 가라앉힌다
	self.shade = new("TextButton", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.INK, BackgroundTransparency = 1, Visible = false, AutoButtonColor = false, Parent = s })
	UI.press(self.shade, function() self.on("close") end)
	local box = new("Frame", { Name = "Box", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -14), Size = UDim2.fromOffset(860, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.CREAM, Active = true, Parent = s }, { UI.round(24), UI.pad(24, 18, 24, 22), UI.list("Vertical", 12) })
	UI.border(box, 5)
	UI.scaled(box)
	self.box = box
	local head = new("Frame", { Size = U2(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = 1, Parent = box })
	local hl = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = head }, { UI.list("Horizontal", 16, "Left"), UI.pad(2, 0) })
	self.title = UI.disp("배달 신청서", 33, { LayoutOrder = 1, Parent = hl })
	self.sub = UI.text("", 19, { TextColor3 = UI.MUTE, LayoutOrder = 2, Parent = hl })
	local x = new("TextButton", { Name = "Close", AnchorPoint = V2(1, 0.5), Position = U2(1, 6, 0.5, 0), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = UI.INK, BackgroundTransparency = 0.88, Parent = head }, { UI.pill() })
	for _, r in { 45, -45 } do new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 4), Rotation = r, BackgroundColor3 = UI.INK, Parent = x }, { UI.round(2) }) end
	UI.press(x, function() self.on("close") end)
	self.x = x
	local row = new("Frame", { Name = "Maps", Size = U2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = box }, { UI.list("Horizontal", 12) })
	self.rowM = row
	for i, m in Maps.MAPS do
		local c = new("TextButton", { Name = "M_" .. m.id, LayoutOrder = i, Size = UDim2.fromOffset(194, 172), BackgroundColor3 = Color3.new(1, 1, 1), Parent = row }, { UI.round(14) })
		local b = UI.border(c, 3, UI.DEEP)
		local pic = new("Frame", { Name = "Pic", Position = UDim2.fromOffset(8, 8), Size = U2(1, -16, 0, 102), BackgroundColor3 = hex(m.sky), ClipsDescendants = true, Parent = c }, { UI.round(9) })
		local look = Diorama.fill(pic, m.id)
		UI.disp(m.name, 22, { Position = UDim2.fromOffset(11, 113), Parent = c })
		local dots = new("Frame", { Position = UDim2.fromOffset(11, 143), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = c }, { UI.list("Horizontal", 5) })
		local d = {}
		for k = 1, 4 do
			local o = new("Frame", { Size = UDim2.fromOffset(20, 20), BackgroundColor3 = hex("#efe6d2"), LayoutOrder = k, Parent = dots }, { UI.pill() })
			d[k] = { o, UI.text(string.sub("순보매불", k * 3 - 2, k * 3), 12, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = hex("#a8977a"), Parent = o }) }
		end
		-- 고른 동네에 찍히는 빨간 소인
		local mark = new("Frame", { Name = "Mark", AnchorPoint = V2(0.5, 0.5), Position = U2(1, -14, 0, 14), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = UI.RED, Rotation = -9, Visible = false, ZIndex = 4, Parent = c }, { UI.pill() })
		UI.border(mark, 3, UI.CREAM)
		new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U2(0.5, -7, 0.5, 4), Size = UDim2.fromOffset(15, 6), Rotation = 45, BackgroundColor3 = UI.CREAM, Parent = mark }, { UI.round(3) })
		new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U2(0.5, 5, 0.5, -1), Size = UDim2.fromOffset(27, 6), Rotation = -48, BackgroundColor3 = UI.CREAM, Parent = mark }, { UI.round(3) })
		UI.press(c, function() self:pick(m.id, nil) end)
		self.cards[m.id] = { b = c, line = b, pic = pic, dots = d, mark = mark, look = look, t = 0 }
	end
	local hr = new("Frame", { Name = "Heat", Size = U2(1, 0, 0, 54), BackgroundColor3 = hex("#efe2c6"), LayoutOrder = 3, Parent = box }, { UI.round(16), UI.list("Horizontal", 0) })
	for i, d in Maps.DIFFS do
		local b = new("TextButton", { Name = "D_" .. i, LayoutOrder = i, Size = UDim2.fromScale(0.25, 1), BackgroundColor3 = HEAT[i], BackgroundTransparency = 1, Parent = hr }, { UI.round(16) })
		local r = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b }, { UI.list("Horizontal", 6) })
		UI.text(d.chili, 19, { LayoutOrder = 1, Parent = r })
		local t = UI.disp(d.name, 24, { LayoutOrder = 2, TextColor3 = UI.MUTE, Parent = r })
		UI.press(b, function() self:pick(nil, i) end)
		self.heats[i] = { b = b, t = t }
	end
	self.line = UI.text("", 19, { TextColor3 = UI.MUTE, LayoutOrder = 4, Parent = box })
	local foot = new("Frame", { Name = "Foot", Size = U2(1, 0, 0, 72), BackgroundTransparency = 1, LayoutOrder = 5, Parent = box }, { UI.list("Horizontal", 14) })
	self.go = UI.button({ Parent = foot, order = 1, name = "Go", text = "출발!", w = 300, h = 62, size = 32, color = UI.RED, side = hex("#8f1f14"), ink = Color3.new(1, 1, 1), r = 20, click = function() self.on("go") end })
	self.inv = UI.button({ Parent = foot, order = 2, name = "Invite", text = "친구 부르기", w = 210, h = 62, size = 25, color = hex("#ffe08a"), side = hex("#cf9f2c"), r = 20, click = function() self.on("invite") end })
	self.foot = foot
	return self
end
function Panel:pick(map, diff, quiet)
	if map then self.map = map end
	if diff then self.diff = diff end
	for id, c in self.cards do
		local s = id == self.map
		c.line.Color = if s then UI.RED else UI.DEEP
		c.line.Thickness = if s then 5 else 3
		if s and not c.mark.Visible then
			c.mark.Visible = true
			c.mark.Size = UDim2.fromOffset(84, 84)
			UI.tween(c.mark, 0.16, { Size = UDim2.fromOffset(46, 46) }, "Back")
		elseif not s then
			c.mark.Visible = false
		end
	end
	for i, h in self.heats do
		local s = i == self.diff
		h.b.BackgroundTransparency = if s then 0 else 1
		UI.color(h.t, if s then (if i == 2 then UI.INK else Color3.new(1, 1, 1)) else UI.MUTE)
	end
	local r = self.rec and self.rec[self.map .. self.diff]
	self.line.Text = Maps.DIFFS[self.diff].line .. (if r and r.n > 0 then `   ·   내 기록 {string.rep("★", r.s)} {Lines.mmss(r.t)}, {r.n}번 배달` else "")
	if not quiet then self.on("pick", self.map, self.diff) end
end
-- 고른 동네의 모형만 천천히 둘러본다
function Panel:frame(dt)
	if not self.g.Enabled then return end
	local c = self.cards[self.map]
	c.t += dt * 0.7
	c.look(c.t)
end
function Panel:records(rec)
	self.rec = rec
	for id, c in self.cards do
		for k, d in c.dots do
			local r = rec[id .. k]
			d[1].BackgroundColor3 = if r and r.n > 0 then HEAT[k] else hex("#efe6d2")
			d[2].TextColor3 = if r and r.n > 0 then (if k == 2 then UI.INK else Color3.new(1, 1, 1)) else hex("#a8977a")
		end
	end
end
-- o: { title, sub, go(글), lock(고르기 막기), invite }
function Panel:show(o)
	local was = self.g.Enabled
	self.title.Text = o.title
	self.sub.Text = o.sub or ""
	self.go.Visible = o.go ~= nil
	if o.go then self.go.Face.Row.T.Text = o.go end
	self.inv.Visible = o.invite == true
	self.foot.Visible = self.go.Visible or self.inv.Visible
	self.lock = o.lock
	for _, c in self.cards do c.b.Active, c.b.Interactable = not o.lock, not o.lock end
	for _, h in self.heats do h.b.Interactable = not o.lock end
	self:pick(o.map, o.diff, true)
	self.g.Enabled = true
	self.shade.Visible = o.shade == true
	if o.shade then
		self.shade.BackgroundTransparency = 1
		UI.tween(self.shade, 0.25, { BackgroundTransparency = 0.45 }, "Quad")
	end
	if not was then
		self.box.Position = U2(0.5, 0, 1, 620 * UI.k)
		UI.tween(self.box, 0.38, { Position = U2(0.5, 0, 1, -14) }, "Back")
	end
end
function Panel:hide()
	if not self.g.Enabled or self.closing then return end
	self.closing = true
	UI.tween(self.shade, 0.18, { BackgroundTransparency = 1 }, "Quad")
	UI.tween(self.box, 0.2, { Position = U2(0.5, 0, 1, 620 * UI.k) }, "Quad", "In").Completed:Once(function()
		self.closing = false
		self.g.Enabled = false
	end)
end
return Panel
