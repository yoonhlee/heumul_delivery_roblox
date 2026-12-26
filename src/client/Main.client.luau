--!nonstrict
-- 내 화면의 시작점: 광장과 배달을 오간다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Net = RS:WaitForChild("Net")
local me = Players.LocalPlayer
local Hub, Play = require(script.Parent.Hub), require(script.Parent.Play)
local UI = require(script.Parent.ui.UI)
local Audio = require(script.Parent.Audio)
local Look, Plaza = require(script.Parent.Look), require(script.Parent.view.Plaza)
local camera = workspace.CurrentCamera
local profile

local function toPlay(info)
	Hub.on = false
	Hub.close()
	Plaza.show(false)
	info.first = profile and not profile.seen and profile.total == 0
	Play.start(info)
end
local function toHub()
	Play.stop()
	Hub.on = true
	Plaza.show(true)
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
end
Play.home = toHub
Play.picking = Hub.picking
Play.unpick = function() if Hub.picking() then Hub.close() end end
Play.pickMap = function(info)
	Hub.again(info, function(map, diff)
		if info.mode > 1 then
			Net.Ev:FireServer("vote", { kind = "map", map = map, diff = diff })
		else
			local i = Net.Ask:InvokeServer("solo", map, diff)
			if i then toPlay(i) end
		end
	end)
end
Hub.start = toPlay
Hub.init()
Look.set("lobby")
Plaza.start()
Audio.start()
UI.sound = function(n) Audio.play(n, if n == "ui" then { g = 0.6 } else nil) end

Net.Ev.OnClientEvent:Connect(function(k, a, b)
	if k == "profile" then
		profile = a
		Hub.profile(a)
		Plaza.setProfile(a)
	elseif k == "match" then
		toPlay(a)
	elseif k == "g" then
		Play.relay(a)
	elseif k == "vote" then
		Play.vote(a)
	elseif k == "reward" then
		profile = a.profile
		Hub.profile(a.profile)
		Plaza.setProfile(a.profile)
		Play.reward(a)
	elseif k == "booth" then
		Hub.booth(a)
	elseif k == "hub" then
		if Play.on then toHub() end
	end
end)
Net.Fast.OnClientEvent:Connect(Play.snapshot)
task.spawn(function()
	local d = Net.Ask:InvokeServer("profile")
	if d and not profile then
		profile = d
		Hub.profile(d)
		Plaza.setProfile(d)
	end
end)
RunService:BindToRenderStep("Heumul", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if Play.on then Play.frame(dt) else Hub.frame() Plaza.frame(dt) Audio.update(dt) end
	Hub.panel:frame(dt)
end)
