--!nonstrict
-- 장면이 바뀔 때 화면을 덮는 택배 상자: 위아래 뚜껑이 닫히고 테이프가 붙었다가, 준비가 되면 열린다.
local UI = require(script.Parent.UI)
local Audio = require(script.Parent.Parent.Audio)
local new, hex = UI.new, Color3.fromHex
local Curtain = { on = false, TIME = 0.42 }
local g, up, dn, tape, word
local token = 0
local function half(name, top)
	local y = if top then 1 else 0
	local f = new("Frame", { Name = name, AnchorPoint = Vector2.new(0, y), Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, if top then -0.02 else 1.02), BackgroundColor3 = hex("#d3a468"), Parent = g })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(if top then hex("#ffffff") else hex("#e9dfd2"), if top then hex("#efe4d6") else hex("#ffffff")), Parent = f })
	-- 골판지 단면과 접힌 자국
	new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = hex("#a8794a"), Parent = f })
	new("Frame", { Position = UDim2.fromScale(0, if top then 0.14 else 0.86), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = hex("#bd8d54"), Parent = f })
	local m = new("Frame", { AnchorPoint = Vector2.new(if top then 1 else 0, 0.5), Position = UDim2.fromScale(if top then 0.94 else 0.06, if top then 0.42 else 0.6), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Rotation = if top then 0 else -4, Parent = f }, { UI.pad(18, 10, 18, 12) })
	UI.scaled(m)
	UI.border(m, 5, hex("#9a6b3c")).Transparency = 0.25
	UI.text(if top then "↑ 이쪽을 위로 ↑" else "취급주의 · 흐물흐물함", 34, { TextColor3 = hex("#9a6b3c"), TextTransparency = 0.15, Parent = m })
	return f
end
local function build()
	g = UI.screen("Curtain", 60)
	g.ScreenInsets = Enum.ScreenInsets.None
	g.Enabled = false
	up, dn = half("Up", true), half("Down", false)
	tape = new("Frame", { Name = "Tape", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(0, 0.17), BackgroundColor3 = hex("#f6e7c6"), ClipsDescendants = true, ZIndex = 3, Parent = g })
	for _, y in { 0, 1 } do new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0.09, 0), BackgroundColor3 = hex("#e0382b"), Parent = tape }) end
	word = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 4, Parent = g })
	UI.scaled(word)
	UI.disp("배달 대회", 64, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = hex("#e0382b"), Parent = word })
end
function Curtain.close(quiet)
	if Curtain.on then return end
	if not g then build() end
	Curtain.on = true
	token += 1
	g.Enabled, word.Visible = true, false
	up.Position, dn.Position = UDim2.fromScale(0, -0.02), UDim2.fromScale(0, 1.02)
	tape.Size = UDim2.fromScale(0, 0.17)
	UI.tween(up, 0.24, { Position = UDim2.fromScale(0, 0.5) }, "Quad", "In")
	UI.tween(dn, 0.24, { Position = UDim2.fromScale(0, 0.5) }, "Quad", "In")
	UI.tween(tape, 0.16, { Size = UDim2.fromScale(1, 0.17) }, "Quad", "Out", 0.24)
	local id = token
	task.delay(0.32, function() if token == id then word.Visible = true end end)
	if not quiet then
		Audio.cue("shut")
	end
end
function Curtain.open()
	if not Curtain.on then return end
	Curtain.on = false
	token += 1
	local id = token
	word.Visible = false
	tape.Size = UDim2.fromScale(1, 0.17)
	UI.tween(tape, 0.12, { Size = UDim2.fromScale(1, 0) })
	UI.tween(up, 0.34, { Position = UDim2.fromScale(0, -0.02) }, "Quad", "In", 0.06)
	UI.tween(dn, 0.34, { Position = UDim2.fromScale(0, 1.02) }, "Quad", "In", 0.06)
	task.delay(0.44, function() if token == id then g.Enabled = false end end)
end
return Curtain
