--!nonstrict
-- 쉬는 화면: 조작 안내, 소리, 포기, 광장으로. 혼자일 때는 시간이 멈춘다.
local UI = require(script.Parent.UI)
local new, V2, U2, hex = UI.new, Vector2.new, UDim2.new, Color3.fromHex
local Pause = {}
Pause.__index = Pause
local HELP = {
	key = { { "걷기", "W A S D  ·  방향키" }, { "뛰기", "스페이스" }, { "잡기 (꾹)", "F  ·  E  ·  마우스 왼쪽" }, { "포기 (꾹)", "R" }, { "둘러보기", "마우스 오른쪽 끌기" } },
	pad = { { "걷기", "왼쪽 스틱" }, { "뛰기", "A" }, { "잡기 (꾹)", "X  ·  RT" }, { "포기 (꾹)", "Y" }, { "둘러보기", "오른쪽 스틱" } },
	touch = { { "걷기", "왼쪽 아래 동그라미" }, { "뛰기", "뛰기 단추" }, { "잡기", "잡기 단추 (꾹)" }, { "포기", "아래 단추" }, { "둘러보기", "빈 곳 끌기" } },
}
function Pause.new(on)
	local s = UI.screen("PauseMenu", 30)
	s.Enabled, s.IgnoreGuiInset = false, true
	local self = setmetatable({ g = s, on = on, open = false, rows = {} }, Pause)
	self.shade = new("TextButton", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.INK, BackgroundTransparency = 0.45, Selectable = false, Parent = s })
	self.shade.Activated:Connect(function() self:show(false) end)
	local box = new("Frame", { Name = "Box", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(500, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.CREAM, Active = true, Parent = s }, { UI.round(24), UI.pad(28, 20, 28, 26), UI.list("Vertical", 12) })
	UI.border(box, 5)
	UI.scaled(box)
	self.box = box
	UI.disp("잠깐 쉬는 중", 36, { LayoutOrder = 1, Parent = box })
	local t = new("Frame", { Name = "Help", Size = U2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = hex("#f3e8cf"), LayoutOrder = 2, Parent = box }, { UI.round(14), UI.pad(18, 10, 18, 12), UI.list("Vertical", 4) })
	for i = 1, 5 do
		local r = new("Frame", { Size = U2(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = i, Parent = t })
		local a = UI.disp("", 20, { AnchorPoint = V2(0, 0.5), Position = UDim2.fromScale(0, 0.5), Parent = r })
		local b = UI.text("", 19, { AnchorPoint = V2(1, 0.5), Position = UDim2.fromScale(1, 0.5), TextColor3 = UI.MUTE, Parent = r })
		self.rows[i] = { a, b }
	end
	local function act(k) return function() on(k) end end
	self.go = UI.button({ Parent = box, order = 3, name = "Resume", text = "계속하기", w = 440, h = 60, size = 28, color = UI.RED, side = hex("#8f1f14"), ink = Color3.new(1, 1, 1), click = function() self:show(false) end })
	local two = new("Frame", { Size = U2(1, 0, 0, 58), BackgroundTransparency = 1, LayoutOrder = 4, Parent = box }, { UI.list("Horizontal", 14) })
	self.snd = UI.button({ Parent = two, order = 1, name = "Sound", text = "소리 끄기", w = 213, h = 50, size = 22, click = act("sound") })
	self.quit = UI.button({ Parent = two, order = 2, name = "GiveUp", text = "이번 판 포기", w = 213, h = 50, size = 22, click = act("giveup") })
	self.home = UI.button({ Parent = box, order = 5, name = "Home", text = "광장으로 돌아가기", w = 440, h = 50, size = 22, click = act("home") })
	self.note = UI.text("", 16, { TextColor3 = UI.MUTE, LayoutOrder = 6, Parent = box })
	return self
end
function Pause:sound(muted) self.snd.Face.Row.T.Text = if muted then "소리 켜기" else "소리 끄기" end
function Pause:show(v, mode, duo, giveup)
	if v == self.open then return end
	self.open = v
	if v then
		for i, r in HELP[mode or "key"] do self.rows[i][1].Text, self.rows[i][2].Text = r[1], r[2] end
		self.quit.Visible = giveup
		self.note.Text = if duo then "친구는 계속 움직이고 있어요 · 포기는 둘이 함께 꾹 눌러야 해요" else "P 를 누르면 바로 이어서"
		self.g.Enabled = true
		self.box.Position = UDim2.fromScale(0.5, 0.56)
		UI.tween(self.box, 0.22, { Position = UDim2.fromScale(0.5, 0.5) }, "Back")
	else
		self.g.Enabled = false
	end
	self.on(if v then "open" else "close")
end
return Pause
