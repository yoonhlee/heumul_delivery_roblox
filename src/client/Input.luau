--!nonstrict
-- 조작: 키보드, 게임패드, 손가락. 달리는 동안에만 듣는다.
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local UI = require(script.Parent.ui.UI)
local KC, new = Enum.KeyCode, UI.new
local Input = { on = false, mode = "key", stick = Vector2.zero, padX = 0, padZ = 0 }
local down = {}
local MOVE = { [KC.W] = { 0, -1 }, [KC.Up] = { 0, -1 }, [KC.S] = { 0, 1 }, [KC.Down] = { 0, 1 }, [KC.A] = { -1, 0 }, [KC.Left] = { -1, 0 }, [KC.D] = { 1, 0 }, [KC.Right] = { 1, 0 } }
local GRAB = { KC.F, KC.E, KC.J, KC.ButtonX, KC.ButtonB, KC.ButtonR1, KC.ButtonL1, KC.ButtonR2, KC.ButtonL2 }
Input.touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
if Input.touch then Input.mode = "touch" end

local function any(l)
	for _, k in l do
		if down[k] then return true end
	end
	return false
end
local function setMode(t)
	local m = Input.mode
	if t == Enum.UserInputType.Touch then m = "touch" elseif t.Name:match("^Gamepad") then m = "pad" elseif t == Enum.UserInputType.Keyboard then m = "key" end
	if m ~= Input.mode then
		Input.mode = m
		if Input.changed then Input.changed(m) end
	end
end
UIS.LastInputTypeChanged:Connect(setMode)
UIS.InputBegan:Connect(function(i, used)
	setMode(i.UserInputType)
	if used and i.UserInputType ~= Enum.UserInputType.Gamepad1 then return end
	if i.KeyCode.Value ~= 0 then
		down[i.KeyCode] = true
		if Input.on and Input.pressed then Input.pressed(i.KeyCode) end
	elseif i.UserInputType == Enum.UserInputType.MouseButton1 then
		down.mouse = true
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.KeyCode.Value ~= 0 then down[i.KeyCode] = nil
	elseif i.UserInputType == Enum.UserInputType.MouseButton1 then down.mouse = nil end
end)
UIS.InputChanged:Connect(function(i)
	if i.KeyCode ~= KC.Thumbstick1 then return end
	local v = i.Position
	local on = v.X * v.X + v.Y * v.Y > 0.04
	Input.padX, Input.padZ = if on then v.X else 0, if on then -v.Y else 0
end)
UIS.WindowFocusReleased:Connect(function() table.clear(down) end)

-- ── 손가락 ──
local g, ring, knob, bj, bg
local stickId, stickAt
local function pads()
	g = UI.screen("Touch", 5)
	g.Enabled = false
	ring = new("Frame", { Name = "Stick", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(150, 150), Position = UDim2.new(0, 130, 1, -130), BackgroundColor3 = UI.INK, BackgroundTransparency = 0.72, Parent = g }, { UI.pill() })
	UI.border(ring, 4, UI.CREAM).Transparency = 0.35
	UI.scaled(ring)
	knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.44, 0.44), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = UI.CREAM, BackgroundTransparency = 0.1, Parent = ring }, { UI.pill() })
	local function btn(name, txt, size, pos, key, face, ink, push)
		local b = new("TextButton", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = face, BackgroundTransparency = 0.12, Parent = g, Selectable = false }, { UI.pill() })
		UI.border(b, 5, UI.INK)
		UI.scaled(b)
		UI.disp(txt, size * 0.24, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = ink, Parent = b })
		local id
		b.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Touch or id then return end
			id = i
			Input[key] = true
			b.BackgroundColor3, b.Size = push, UDim2.fromOffset(size * 0.93, size * 0.93)
			local c
			c = i:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if i.UserInputState == Enum.UserInputState.End or i.UserInputState == Enum.UserInputState.Cancel then
					c:Disconnect()
					id = nil
					Input[key] = false
					b.BackgroundColor3, b.Size = face, UDim2.fromOffset(size, size)
				end
			end)
		end)
		return b
	end
	bj = btn("Jump", "점프", 136, UDim2.new(1, -108, 1, -112), "tJump", UI.RED, UI.WHITE, Color3.fromHex("#b3271a"))
	bg = btn("Grab", "던지기", 100, UDim2.new(1, -246, 1, -88), "tGrab", UI.CREAM, UI.INK, UI.GOLD)
end
local function stickMove(p)
	local r = 75 * UI.k
	local d = p - stickAt
	local l = d.Magnitude
	if l > r then d *= r / l end
	knob.Position = UDim2.new(0.5, d.X / UI.k, 0.5, d.Y / UI.k)
	d /= r
	Input.stick = if d.Magnitude < 0.18 then Vector2.zero else d
end
UIS.TouchStarted:Connect(function(i, used)
	if not (Input.on and g and g.Enabled) or used then return end
	local p = Vector2.new(i.Position.X, i.Position.Y)
	if p.X < UI.view.X * 0.45 and p.Y > UI.view.Y * 0.3 and not stickId then
		stickId, stickAt = i, p
		ring.Position = UDim2.fromOffset(p.X, p.Y - g.AbsolutePosition.Y)
		stickMove(p)
	end
end)
UIS.TouchMoved:Connect(function(i)
	if i == stickId then
		stickMove(Vector2.new(i.Position.X, i.Position.Y))
	end
end)
UIS.TouchEnded:Connect(function(i)
	if i == stickId then
		stickId = nil
		Input.stick = Vector2.zero
		knob.Position = UDim2.fromScale(0.5, 0.5)
		ring.Position = UDim2.new(0, 130 * UI.k, 1, -130 * UI.k)
	end
end)

function Input.enable(on: boolean)
	Input.on = on
	Input.tGrab, Input.tJump, Input.stick = false, false, Vector2.zero
	-- 기본 조작(걷기 막대, 점프 단추)은 달리는 동안 감춘다
	pcall(function()
		local m = Players.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")
		if not m then return end
		local pm = require(m)
		if on then pm:GetControls():Disable() else pm:GetControls():Enable() end
	end)
end
function Input.act(t) -- 손가락 단추의 이름: 던지기 / 뺏기
	if bg and Input.actT ~= t then
		Input.actT = t
		bg:FindFirstChildOfClass("TextLabel").Text = t
	end
end
function Input.showTouch(on: boolean)
	if on and not g then pads() end
	if g and g.Enabled ~= on then
		g.Enabled = on
		if on then
			ring.Position = UDim2.new(0, 130 * UI.k, 1, -130 * UI.k)
			bj.Position, bg.Position = UDim2.new(1, -108 * UI.k, 1, -112 * UI.k), UDim2.new(1, -242 * UI.k, 1, -88 * UI.k)
		end
	end
end
-- 화면 기준 방향과 단추
function Input.read()
	if not Input.on or UIS:GetFocusedTextBox() then return { x = 0, z = 0, jump = false, grab = false } end
	local x, z = Input.stick.X + Input.padX, Input.stick.Y + Input.padZ
	for k, m in MOVE do
		if down[k] then
			x += m[1]
			z += m[2]
		end
	end
	local l = math.sqrt(x * x + z * z)
	if l > 1 then x, z = x / l, z / l end
	return { x = x, z = z, jump = down[KC.Space] or down[KC.ButtonA] or Input.tJump or false, grab = any(GRAB) or down.mouse or Input.tGrab or false }
end
return Input
