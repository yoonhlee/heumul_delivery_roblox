--!nonstrict
-- 화면 글자와 단추를 만드는 도구. 굵은 흰 글씨에 진한 갈색 테두리, 크림색 종이, 눌리는 단추.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local hex = Color3.fromHex

local UI = {}
UI.INK, UI.CREAM, UI.RED, UI.GOLD = hex("#2b1a14"), hex("#fff7e6"), hex("#e23d2c"), hex("#ffc628")
UI.DEEP, UI.MUTE, UI.P1, UI.P2, UI.WHITE = hex("#c9b48c"), hex("#7a6252"), hex("#ff4b3e"), hex("#1f9bff"), Color3.new(1, 1, 1)
local function font(id: number, name: string, w)
	return if id > 0 then Font.fromId(id, w) else Font.new("rbxasset://fonts/families/" .. name .. ".json", w)
end
UI.DISP = font(Config.FONT_DISPLAY, "BuilderSans", Enum.FontWeight.Heavy)
UI.BODY = font(Config.FONT_BODY, "BuilderSans", Enum.FontWeight.Bold)
UI.MONO = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium)
UI.sound = nil -- 소리 담당이 꽂아 넣는다

local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
function UI.screen(name: string, order: number, inset: boolean?)
	local s = Instance.new("ScreenGui")
	s.Name = name
	s.ResetOnSpawn = false
	s.DisplayOrder = order
	s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	s.ScreenInsets = if inset then Enum.ScreenInsets.CoreUISafeInsets else Enum.ScreenInsets.DeviceSafeInsets
	s.Parent = gui
	return s
end

-- 크기 맞춤: 720픽셀 높이를 기준으로 그리고, 화면에 맞게 통째로 늘이고 줄인다
local scales = {}
UI.k = 1
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	local u = math.min(v.Y, v.X * 1.35) / 720
	if v.X < v.Y * 0.8 then u = math.min(v.Y, v.X * 1.75) / 720 end
	UI.k = math.clamp(u, 0.6, 2.4)
	UI.tall = v.X < v.Y
	UI.view = v
	for s, m in scales do
		if s.Parent then s.Scale = UI.k * m else scales[s] = nil end
	end
end
function UI.scaled(f, m: number?)
	local s = Instance.new("UIScale")
	scales[s] = m or 1
	s.Scale = UI.k * (m or 1)
	s.Parent = f
	return f
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

-- 짧은 만들기: UI.new("Frame", { … }, { 자식들 })
function UI.new(class: string, props, kids)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		if class ~= "Frame" and class ~= "ScrollingFrame" and class ~= "CanvasGroup" and class ~= "ViewportFrame" and class ~= "TextButton" then o.BackgroundTransparency = 1 end
		if class == "TextButton" or class == "ImageButton" then o.AutoButtonColor = false o.Text = "" end
	end
	local parent
	for k, v in props or {} do
		if k == "Parent" then parent = v else o[k] = v end
	end
	for _, c in kids or {} do c.Parent = o end
	if parent then o.Parent = parent end
	return o
end
local new = UI.new
function UI.round(px: number) return new("UICorner", { CornerRadius = UDim.new(0, px) }) end
function UI.pill() return new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) end
function UI.pad(l, t, r, b) return new("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t) }) end
function UI.list(dir: string, gap: number, h: string?, v: string?)
	return new("UIListLayout", { FillDirection = Enum.FillDirection[dir], Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment[h or "Center"], VerticalAlignment = Enum.VerticalAlignment[v or "Center"] })
end
function UI.stroke(o, px: number, color, z: number?)
	return new("UIStroke", { Thickness = px, Color = color or UI.INK, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, ZIndex = z or 1, Parent = o })
end
-- 테두리 있는 상자
function UI.border(o, px: number, color)
	return new("UIStroke", { Thickness = px, Color = color or UI.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o })
end

-- 글자. out = 바깥 테두리 두께, bold = 글자를 살찌우는 두께(한글 글꼴에는 아주 굵은 것이 없어서)
function UI.text(str: string, size: number, o)
	o = o or {}
	local out, bold = o.out, o.bold
	o.out, o.bold = nil, nil
	local p = { Text = str, TextSize = size, FontFace = UI.BODY, TextColor3 = UI.INK, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new() }
	for k, v in o do p[k] = v end
	local t = new("TextLabel", p)
	if bold then UI.stroke(t, bold, p.TextColor3, 3).Name = "Bold" end
	if out then UI.stroke(t, out + (bold or 0), UI.INK, 1).Name = "Out" end
	return t
end
function UI.disp(str: string, size: number, o)
	o = o or {}
	o.FontFace = o.FontFace or UI.DISP
	o.bold = o.bold or size * 0.028
	return UI.text(str, size, o)
end
-- 글자 색을 바꿀 때 살찌운 테두리도 같이
function UI.color(t, c)
	t.TextColor3 = c
	local b = t:FindFirstChild("Bold")
	if b then b.Color = c end
end

function UI.tween(o, sec: number, goal, style: string?, dir: string?, delay: number?)
	local t = TweenService:Create(o, TweenInfo.new(sec, Enum.EasingStyle[style or "Quad"], Enum.EasingDirection[dir or "Out"], 0, false, delay or 0), goal)
	t:Play()
	return t
end

-- 도톰한 단추: 윗면이 아래 그림자 판 위에 떠 있다가 눌리면 내려앉는다
function UI.button(o)
	local face, side = o.color or UI.CREAM, o.side or UI.DEEP
	local h, depth = o.h or 58, o.depth or 7
	local b = new("TextButton", { Name = o.name or "B", Size = UDim2.fromOffset(o.w or 180, h + depth), BackgroundTransparency = 1, LayoutOrder = o.order or 0, AnchorPoint = o.anchor or Vector2.zero, Position = o.pos or UDim2.new(), Selectable = true })
	local base = new("Frame", { Name = "Side", Size = UDim2.new(1, 0, 1, -depth), Position = UDim2.fromOffset(0, depth), BackgroundColor3 = side, Parent = b }, { UI.round(o.r or 16) })
	local top = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -depth), BackgroundColor3 = face, ZIndex = 2, Parent = b }, { UI.round(o.r or 16) })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(238, 232, 226)), Parent = top })
	local row = new("Frame", { Name = "Row", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = top }, { UI.list("Horizontal", 9) })
	if o.text then
		local t = UI.disp(o.text, o.size or 25, { Name = "T", TextColor3 = o.ink or UI.INK, Parent = row, LayoutOrder = 2 })
		if o.out then UI.stroke(t, o.out, UI.INK, 1) end
	end
	if o.key then
		new("Frame", { Name = "Key", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.84, LayoutOrder = 3, Parent = row }, { UI.round(7), UI.pad(8, 0), UI.text(o.key, 16, { Name = "K", Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = o.ink or UI.INK }) })
	end
	local down, hover = false, false
	local function look()
		UI.tween(top, 0.08, { Position = UDim2.fromOffset(0, if down then depth - 1 elseif hover then -2 else 0) })
	end
	b.MouseEnter:Connect(function() hover = true look() end)
	b.MouseLeave:Connect(function() hover, down = false, false look() end)
	b.SelectionGained:Connect(function() hover = true look() end)
	b.SelectionLost:Connect(function() hover, down = false, false look() end)
	b.MouseButton1Down:Connect(function() down = true look() end)
	b.MouseButton1Up:Connect(function() down = false look() end)
	if o.click then
		b.Activated:Connect(function()
			if UI.sound then UI.sound("ui") end
			o.click(b)
		end)
	end
	if o.Parent then b.Parent = o.Parent end
	return b
end
function UI.press(b, f)
	b.Activated:Connect(function()
		if UI.sound then UI.sound("ui") end
		f(b)
	end)
end
return UI
