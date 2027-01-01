--!nonstrict
-- 광장에서의 화면: 커다란 [매칭 시작] 단추와, 몇 명이 모였는지 보여 주는 대기표
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Net = RS:WaitForChild("Net")
local Config = require(RS:WaitForChild("Shared").Config)
local UI, Board = require(script.Parent.ui.UI), require(script.Parent.race.Board)
local new, V2, U2, off, hex = UI.new, Vector2.new, UDim2.new, UDim2.fromOffset, Color3.fromHex
local me = Players.LocalPlayer
local Hub = { on = true }
local g, goB, wait, n, sub, pips, bar
local Q -- 대기 소식
local left = 0
local inside = false

local function join()
	if Q then return end
	Hub.queue({ n = 1, size = Config.Match.SIZE, left = Config.Match.WAIT, bots = Config.Match.BOTS, mine = true })
	Net.Ev:FireServer("join")
end
local function cancel()
	Hub.queue(nil)
	Net.Ev:FireServer("cancel")
end
-- 소리 끄고 켜기 (M)
local slash
local function mute()
	slash.Visible = Hub.mute()
end
local function note()
	local b = new("TextButton", { Name = "Sound", Text = "", AutoButtonColor = false, Size = off(46, 46), AnchorPoint = V2(0, 1), Position = U2(0, 18, 1, -22), BackgroundColor3 = UI.CREAM, Parent = g }, { UI.round(14) })
	UI.border(b, 3.5)
	UI.scaled(b)
	local function bit(w, h, x, y, rot, r) return new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = off(w, h), Position = off(x, y), Rotation = rot, BackgroundColor3 = UI.INK, Parent = b }, { new("UICorner", { CornerRadius = UDim.new(r or 0, 0) }) }) end
	bit(12, 9, 16, 32, -20, 0.5)
	bit(12, 9, 31, 29, -20, 0.5)
	bit(3, 20, 20.5, 22, 0)
	bit(3, 20, 35.5, 19, 0)
	bit(18, 6, 28, 12.5, -11)
	slash = bit(44, 5, 23, 23, -45, 0.5)
	slash.BackgroundColor3, slash.Visible, slash.ZIndex = UI.RED, false, 3
	UI.press(b, mute)
	game:GetService("UserInputService").InputBegan:Connect(function(i, used) if not used and i.KeyCode == Enum.KeyCode.M then mute() end end)
end
Hub.mute = function() return false end
function Hub.init()
	g = UI.screen("Hub", 8)
	local hold = new("Frame", { Name = "Bottom", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -22), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = g })
	UI.scaled(hold)
	goB = UI.button({ Parent = hold, name = "Match", text = "매칭 시작", w = 308, h = 82, size = 46, r = 24, depth = 9, color = UI.RED, side = hex("#8f1f14"), ink = Color3.new(1, 1, 1), out = 4, click = join })
	-- 대기표
	wait = new("Frame", { Name = "Wait", Visible = false, AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = UI.CREAM, Parent = hold }, { UI.round(22), UI.pad(24, 14, 24, 16), UI.list("Vertical", 9) })
	UI.border(wait, 4)
	local r = new("Frame", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 1, Parent = wait }, { UI.list("Horizontal", 12) })
	sub = UI.disp("선수를 모으는 중", 25, { LayoutOrder = 1, Parent = r })
	n = UI.disp("1/20", 33, { LayoutOrder = 2, TextColor3 = UI.RED, Parent = r })
	pips = new("Frame", { Size = off(440, 34), BackgroundTransparency = 1, LayoutOrder = 2, Parent = wait }, { UI.list("Horizontal", 4) })
	local r2 = new("Frame", { Size = off(440, 46), BackgroundTransparency = 1, LayoutOrder = 3, Parent = wait })
	local track = new("Frame", { Name = "Track", AnchorPoint = V2(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = off(320, 14), BackgroundColor3 = hex("#e4d6bd"), Parent = r2 }, { UI.pill() })
	bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = hex("#22b573"), Parent = track }, { UI.pill() })
	note()
	UI.button({ Parent = r2, name = "Cancel", text = "취소", w = 104, h = 40, size = 20, r = 13, depth = 5, anchor = V2(1, 0.5), pos = UDim2.fromScale(1, 0.5), click = cancel })
end
local shown = {}
function Hub.queue(q)
	local was = Q
	Q = q
	goB.Visible, wait.Visible = q == nil, q ~= nil
	if not q then
		table.clear(shown)
		pips:ClearAllChildren()
		UI.list("Horizontal", 4).Parent = pips
		return
	end
	left = q.left
	n.Text = `{q.n}/{q.size}`
	sub.Text = if q.full then "앞 대회가 끝나면 시작해요" else "선수를 모으는 중"
	for i = 1, q.size do
		local on = i <= q.n
		if shown[i] == on then continue end
		shown[i] = on
		local old = pips:FindFirstChild("P" .. i)
		if old then old:Destroy() end
		local w = (440 - (q.size - 1) * 4) / q.size
		local f = new("Frame", { Name = "P" .. i, Size = off(w, math.min(34, w * 1.5)), BackgroundColor3 = if on then UI.RED else hex("#e4d6bd"), LayoutOrder = i, Parent = pips }, { new("UICorner", { CornerRadius = UDim.new(0.45, 0) }) })
		if on then
			for _, x in { 0.32, 0.68 } do new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromScale(0.14, 0.18), Position = UDim2.fromScale(x, 0.42), BackgroundColor3 = UI.INK, Parent = f }, { UI.pill() }) end
			if was then
				local s = new("UIScale", { Scale = 0.2, Parent = f })
				UI.tween(s, 0.3, { Scale = 1 }, "Back")
			end
		end
	end
end
function Hub.show(on)
	Hub.on = on
	g.Enabled = on
	if not on then Hub.queue(nil) end
end
function Hub.frame(dt)
	if Q then
		left = math.max(0, left - dt)
		bar.Size = UDim2.fromScale(math.clamp(1 - left / Config.Match.WAIT, 0, 1), 1)
	end
	local c = me.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r then return end
	-- 대회장 문으로 걸어 들어가도 줄을 선다
	local was = inside
	inside = false
	for _, z in CollectionService:GetTagged("GateZone") do
		local q = z.CFrame:PointToObjectSpace(r.Position)
		if math.abs(q.X) < z.Size.X / 2 and math.abs(q.Y) < z.Size.Y / 2 + 2 and math.abs(q.Z) < z.Size.Z / 2 + 1 then inside = true end
	end
	if inside and not was then join() end
end
return Hub
