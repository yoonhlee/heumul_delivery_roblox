--!nonstrict
-- 배달 중 화면: 물건 이름표, 체력 막대, 동료 이름, 이름 도장, 안내, 포기 막대, 멈춤 단추
local UI = require(script.Parent.UI)
local new, V2, U2 = UI.new, Vector2.new, UDim2.new
local HUD = {}
HUD.__index = HUD
function HUD.new()
	local s = UI.screen("Play", 10)
	s.IgnoreGuiInset = true
	local self = setmetatable({ g = s, tags = {}, later = {}, t = 0 }, HUD)
	-- 이름표
	local n = new("Frame", { Name = "Name", AnchorPoint = V2(0.5, 0), Position = U2(0.5, 0, 0, -80), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = UI.CREAM, Parent = s }, { UI.round(13), UI.pad(24, 7, 24, 9) })
	UI.border(n, 4)
	UI.scaled(n)
	self.name = n
	self.nameT = UI.disp("", 35, { Parent = n })
	self.nameScale = n:FindFirstChildOfClass("UIScale")
	-- 체력
	local hp = new("Frame", { Name = "Hp", AnchorPoint = V2(0.5, 1), Size = UDim2.fromOffset(118, 19), BackgroundColor3 = UI.INK, Visible = false, Parent = s }, { UI.pill() })
	UI.scaled(hp)
	local inn = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = U2(1, -8, 1, -8), BackgroundTransparency = 1, Parent = hp })
	self.hpGhost = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, Parent = inn }, { UI.pill() })
	self.hpBar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#5fd068"), ZIndex = 2, Parent = inn }, { UI.pill() })
	new("Frame", { Size = U2(1, -8, 0, 3), Position = UDim2.fromOffset(4, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, ZIndex = 3, Parent = self.hpBar }, { UI.pill() })
	self.hp, self.hpV, self.ghostV = hp, 1, 1
	for i = 1, 2 do
		local t = UI.disp("", 24, { AnchorPoint = V2(0.5, 1), TextColor3 = if i == 1 then Color3.fromHex("#ffb1a8") else Color3.fromHex("#aadcff"), out = 3, Visible = false, Parent = s })
		UI.scaled(t)
		self.tags[i] = t
	end
	-- 이름 도장
	self.stamp = new("Frame", { Name = "Stamp", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -56), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = s }, { UI.list("Horizontal", 34, "Center", "Bottom") })
	UI.scaled(self.stamp)
	self.words = {}
	-- 안내
	self.hint = new("Frame", { Name = "Hint", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -38), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = UI.INK, BackgroundTransparency = 0.16, Visible = false, Parent = s }, { UI.round(16), UI.pad(22, 9, 22, 10) })
	UI.scaled(self.hint)
	self.hintT = UI.text("", 23, { TextColor3 = UI.CREAM, Parent = self.hint })
	-- 포기
	self.give = new("Frame", { Name = "Give", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(280, 70), BackgroundTransparency = 1, Visible = false, Parent = s })
	UI.scaled(self.give)
	self.giveT = UI.disp("포기할까…", 30, { AnchorPoint = V2(0.5, 0), Position = UDim2.fromScale(0.5, 0), TextColor3 = Color3.new(1, 1, 1), out = 4, Parent = self.give })
	local gb = new("Frame", { Size = UDim2.fromOffset(280, 20), Position = UDim2.fromOffset(0, 46), BackgroundColor3 = UI.INK, Parent = self.give }, { UI.pill() })
	self.giveBar = new("Frame", { Size = U2(0, 0, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = UI.RED, Parent = gb }, { UI.pill() })
	-- 멈춤
	local pz = new("TextButton", { Name = "Pause", AnchorPoint = V2(1, 0), Position = U2(1, -16, 0, 14), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = UI.INK, BackgroundTransparency = 0.35, Parent = s }, { UI.pill() })
	UI.scaled(pz)
	for i = 0, 1 do new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U2(0.5, i * 11 - 5.5, 0.5, 0), Size = UDim2.fromOffset(6, 19), BackgroundColor3 = UI.CREAM, Parent = pz }, { UI.round(3) }) end
	UI.press(pz, function() if self.onPause then self.onPause() end end)
	self.pauseB = pz
	self.flash = new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = s })
	return self
end
function HUD:after(sec, f) table.insert(self.later, { t = self.t + sec, f = f }) end
function HUD:update(dt)
	self.t += dt
	for i = #self.later, 1, -1 do
		local q = self.later[i]
		if self.t >= q.t then
			table.remove(self.later, i)
			q.f()
		end
	end
	self.ghostV += (self.hpV - self.ghostV) * (1 - math.exp(-dt * 3.2))
	self.hpGhost.Size = UDim2.fromScale(math.max(self.ghostV, 0.02), 1)
	if self.hp.Visible and self.hpV < 0.35 then self.hp.Rotation = math.sin(self.t * 40) * 1.6 else self.hp.Rotation = 0 end
end
function HUD:setHp(v: number, on: boolean)
	self.hp.Visible = on
	v = math.clamp(v / 100, 0, 1)
	if v ~= self.hpV then
		self.hpV = v
		self.hpBar.Size = UDim2.fromScale(math.max(v, 0.03), 1)
		self.hpBar.BackgroundColor3 = if v > 0.7 then Color3.fromHex("#5fd068") elseif v > 0.35 then Color3.fromHex("#ffc02e") else Color3.fromHex("#ff4a36")
	end
end
function HUD:setName(c)
	if not c then
		UI.tween(self.name, 0.2, { Position = U2(0.5, 0, 0, -90) })
		return
	end
	self.nameT.Text = c.name
	self.name.BackgroundColor3 = if c.rare then Color3.fromHex("#ffd24a") else UI.CREAM
	self.name.Position = U2(0.5, 0, 0, -90)
	UI.tween(self.name, 0.4, { Position = U2(0.5, 0, 0, 18) }, "Back")
end
function HUD:clearStamp()
	for _, w in self.words do w:Destroy() end
	table.clear(self.words)
	table.clear(self.later)
end
function HUD:stampWord(i, txt, rare)
	local size = if UI.tall then 62 else 84
	local t = UI.disp(txt, size, { TextColor3 = if rare then Color3.fromHex("#ffd94a") else Color3.new(1, 1, 1), out = size * 0.085, LayoutOrder = i, Parent = self.stamp })
	local s = new("UIScale", { Scale = 2.5, Parent = t })
	t.Rotation = -5
	t.TextTransparency = 0.6
	UI.tween(s, 0.15, { Scale = 0.94 }, "Quad", "In").Completed:Once(function() UI.tween(s, 0.12, { Scale = 1 }, "Back") end)
	UI.tween(t, 0.15, { Rotation = 0, TextTransparency = 0 })
	table.insert(self.words, t)
	return t
end
function HUD:stampOut()
	for _, t in self.words do
		local s = t:FindFirstChildOfClass("UIScale")
		UI.tween(s, 0.28, { Scale = 0.3 }, "Quad", "In")
		UI.tween(t, 0.28, { TextTransparency = 1 }, "Quad", "In")
		for _, st in t:GetChildren() do
			if st:IsA("UIStroke") then UI.tween(st, 0.24, { Transparency = 1 }) end
		end
	end
	local old = table.clone(self.words)
	table.clear(self.words)
	self:after(0.35, function() for _, t in old do t:Destroy() end end)
end
function HUD:say(s: string)
	if s == self.said then return end
	self.said = s
	self.hint.Visible = s ~= ""
	if s ~= "" then
		self.hintT.Text = s
		self.hint.Position = U2(0.5, 0, 1, -28)
		UI.tween(self.hint, 0.25, { Position = U2(0.5, 0, 1, -38) }, "Back")
	end
end
function HUD:giving(k: number, all: boolean)
	self.give.Visible = k > 0.02
	self.giveT.Text = if all then "포기할까…" else "친구도 눌러야 포기해요"
	self.giveBar.Size = U2(math.clamp(k, 0, 1), -8, 1, -8)
end
function HUD:place(el, x, y, on)
	el.Visible = on
	if on then el.Position = UDim2.fromOffset(x, y) end
end
return HUD
