--!nonstrict
-- 내 화면의 시작점: 광장과 배달 대회를 오간다.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Net = RS:WaitForChild("Net")
local Hub, Game = require(script.Parent.Hub), require(script.Parent.race.Game)
local UI, Input = require(script.Parent.ui.UI), require(script.Parent.Input)
local Audio = require(script.Parent.Audio)
local Look, Plaza = require(script.Parent.Look), require(script.Parent.view.Plaza)
local camera = workspace.CurrentCamera
local profile

local function toRace()
	if Game.on then return end
	Hub.show(false)
	Plaza.show(false)
	Game.start()
end
local function toHub()
	Game.stop()
	Look.set("lobby")
	Hub.show(true)
	Plaza.show(true)
	Audio.scene("lobby")
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
end
Game.home = function() Net.Ev:FireServer("home") end
Game.again = function() Net.Ev:FireServer("again") end
Input.pressed = Game.key

Hub.mute, Hub.cue = Audio.toggle, Audio.cue
Hub.init()
Look.set("lobby")
Plaza.start()
Audio.start()
UI.sound = function(n) Audio.play(n, if n == "ui" then { g = 0.6 } else nil) end

local function setProfile(d)
	profile = d
	Plaza.setProfile(d)
end
Net.Ev.OnClientEvent:Connect(function(k, a, ...)
	if k == "re" then Game.batch(a, ...)
	elseif k == "hit" then Game.hit(a, ...)
	elseif k == "put" then Game.put(a, ...)
	elseif k == "round" then
		toRace()
		Game.round(a)
	elseif k == "result" then Game.result(a, ...)
	elseif k == "queue" then Hub.queue(a)
	elseif k == "profile" then setProfile(a)
	elseif k == "reward" then
		setProfile(a.profile)
		Game.reward = a
	elseif k == "hub" then
		if Game.on then toHub() end
	end
end)
Net.Fast.OnClientEvent:Connect(Game.snapshot)
task.spawn(function()
	local d = Net.Ask:InvokeServer("profile")
	if d and not profile then setProfile(d) end
end)
RunService:BindToRenderStep("Heumul", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if Game.on then
		Game.frame(dt)
	else
		Hub.frame(dt)
		Plaza.frame(dt)
		Audio.update(dt)
	end
end)
