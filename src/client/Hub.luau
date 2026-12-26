--!nonstrict
-- 광장에서의 화면: 포탈에 들어가면 신청서가 열리고, 2인 부스에 서면 짝을 기다린다.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Net = RS:WaitForChild("Net")
local UI, Panel = require(script.Parent.ui.UI), require(script.Parent.ui.Panel)
local me = Players.LocalPlayer
local Hub = { on = true, start = nil }
local panel
local pick = { map = "hill", diff = 2 }
local profile
local mode -- nil | "solo" | "duo" | "again"
local inside = false
local busy = false

local function go()
	if busy then return end
	busy = true
	if mode == "again" and Hub.swap then
		Hub.swap(pick.map, pick.diff)
		panel:hide()
		mode = nil
	else
		local info = Net.Ask:InvokeServer("solo", pick.map, pick.diff)
		if info then
			panel:hide()
			mode = nil
			Hub.start(info)
		end
	end
	busy = false
end
local function on(k, a, b)
	if k == "pick" then
		pick.map, pick.diff = a, b
		if mode == "duo" then Net.Ev:FireServer("pick", a, b) end
	elseif k == "go" then
		go()
	elseif k == "close" then
		panel:hide()
		mode = nil
	elseif k == "invite" then
		pcall(function() game:GetService("SocialService"):PromptGameInvite(me) end)
	end
end
function Hub.init()
	panel = Panel.new(on)
	Hub.panel = panel
end
function Hub.profile(d)
	profile = d
	panel:records(d.rec)
end
function Hub.booth(q)
	if not q.on then
		if mode == "duo" then
			mode = nil
			panel:hide()
		end
		return
	end
	mode = "duo"
	pick.map, pick.diff = q.map, q.diff
	panel:show({ title = "2인 배달 신청서", sub = if q.count then `{q.mate}님과 {q.count}초 뒤 출발!` elseif q.host then "짝꿍이 옆 발판에 서면 출발해요" else `{q.mate}님이 고르는 중`, lock = not q.host, invite = not q.mate, map = q.map, diff = q.diff })
end
function Hub.again(info, swap)
	mode = "again"
	Hub.swap = swap
	pick.map, pick.diff = info.map, info.diff
	panel:show({ title = "동네 바꾸기", go = "출발!", shade = true, map = pick.map, diff = pick.diff })
end
function Hub.picking() return mode == "again" end
function Hub.frame()
	if not Hub.on then return end
	local c = me.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local was = inside
	inside = false
	for _, z in CollectionService:GetTagged("SoloPortal") do
		local q = z.CFrame:PointToObjectSpace(r.Position)
		if math.abs(q.X) < z.Size.X / 2 and math.abs(q.Y) < z.Size.Y / 2 + 2 and math.abs(q.Z) < z.Size.Z / 2 + 1 then inside = true end
	end
	if inside and not was and mode ~= "duo" then
		mode = "solo"
		panel:show({ title = "1인 배달 신청서", sub = "혼자서도 흐물흐물", go = "출발!", map = pick.map, diff = pick.diff })
	elseif not inside and was and mode == "solo" then
		mode = nil
		panel:hide()
	end
end
function Hub.close()
	mode = nil
	if panel then panel:hide() end
end
return Hub
