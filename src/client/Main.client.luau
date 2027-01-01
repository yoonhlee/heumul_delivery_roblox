--!nonstrict
-- 내 화면의 시작점: 광장과 배달 대회를 오간다.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Net = RS:WaitForChild("Net")
local Hub, Game = require(script.Parent.Hub), require(script.Parent.race.Game)
local UI, Input, Curtain = require(script.Parent.ui.UI), require(script.Parent.Input), require(script.Parent.ui.Curtain)
local Audio = require(script.Parent.Audio)
local Look, Plaza = require(script.Parent.Look), require(script.Parent.view.Plaza)
local camera = workspace.CurrentCamera
local profile

-- 상자 뚜껑이 다 닫힌 뒤에 뒤에서 무대를 바꾼다. 그사이 마음을 바꾸면(going 이 달라지면) 그만둔다
local going = 0
local function toRace(info)
	if Game.on then return Game.round(info) end
	going += 1
	local id = going
	Curtain.close()
	task.delay(Curtain.TIME, function()
		if going ~= id then return end
		Hub.show(false)
		Plaza.show(false)
		Game.start()
		Game.round(info)
	end)
end
local function hub()
	Game.stop()
	Look.set("lobby")
	Hub.show(true)
	Plaza.show(true)
	Audio.scene("lobby")
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	task.delay(0.12, function() if not Game.on then Curtain.open() end end)
end
local function toHub()
	going += 1
	local id = going
	if not Game.on then return Curtain.open() end
	Curtain.close()
	task.delay(Curtain.TIME, function() if going == id then hub() end end)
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
		toRace(a)
	elseif k == "result" then Game.result(a, ...)
	elseif k == "queue" then Hub.queue(a)
	elseif k == "profile" then setProfile(a)
	elseif k == "reward" then
		setProfile(a.profile)
		Game.reward = a
	elseif k == "hub" then
		toHub()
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
