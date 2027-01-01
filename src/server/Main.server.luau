--!nonstrict
-- 서버의 시작점: 세상을 준비하고, 들어온 사람을 광장에 내려놓는다.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Skins = require(Shared.Skins)
local Net = RS:WaitForChild("Net")
Players.CharacterAutoLoads = false

local Data, Contest, Boards = require(script.Parent.Data), require(script.Parent.Contest), require(script.Parent.Boards)
local Land, Plants = require(script.Parent.Land), require(script.Parent.Plants)
local built = false

local function join(p: Player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "왕관", "젤리" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = p
	local d, ok = Data.load(p)
	Contest.stats(p, d)
	p:SetAttribute("Skin", d.skin)
	Net.Ev:FireClient(p, "profile", d, ok)
	while not built do task.wait(0.05) end
	if p.Parent and not Contest.of[p] then p:LoadCharacterAsync() end
	p.CharacterAdded:Connect(function(c)
		local h = c:WaitForChild("Humanoid", 10)
		if h then
			h.Died:Connect(function()
				task.wait(3)
				if p.Parent and not Contest.of[p] and p.Character == c then p:LoadCharacterAsync() end
			end)
		end
	end)
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(p)
	Contest.leave(p, true)
	Data.save(p, true)
end)

-- 아주 잦은 요청은 흘려버린다
local quota = {}
local function spam(p: Player, max: number): boolean
	local q = quota[p]
	local now = os.clock()
	if not q or now - q.t > 1 then
		q = { t = now, n = 0 }
		quota[p] = q
	end
	q.n += 1
	return q.n > max
end
Players.PlayerRemoving:Connect(function(p) quota[p] = nil end)

Net.Ev.OnServerEvent:Connect(function(p, k, ...)
	if type(k) ~= "string" then return end
	if k == "a" then -- 경주 중의 일: 잦아도 되지만 저마다 따로 검사한다
		if not spam(p, 60) then Contest.act(p, ...) end
		return
	end
	if spam(p, 20) then return end
	if k == "join" then Contest.join(p)
	elseif k == "cancel" then Contest.unqueue(p)
	elseif k == "home" then Contest.leave(p)
	elseif k == "again" then
		Contest.leave(p)
		Contest.join(p)
	end
end)
Net.Fast.OnServerEvent:Connect(Contest.input)

Net.Ask.OnServerInvoke = function(p, k, a)
	if spam(p, 20) then return nil end
	if k == "skin" then
		local d, s = Data.get(p), Skins.byId[a]
		if not d or not s then return nil end
		if not d.skins[a] then
			if d.coins < s.price then return { no = true, profile = d } end
			d.coins -= s.price
			d.skins[a] = true
		end
		d.skin = a
		p:SetAttribute("Skin", a)
		Contest.stats(p, d)
		return { profile = d }
	elseif k == "profile" then
		return Data.get(p)
	end
	return nil
end

do
	local f = Instance.new("Folder")
	f.Name = "Backdrop"
	for _, id in { "Lobby", "hill" } do
		local g = Instance.new("Folder")
		g.Name = id
		g.Parent = f
	end
	f.Parent = RS
end
Data.start()
do
	local ok, e = pcall(Land.lobby)
	if not ok then warn("광장 땅 만들기 실패", e) end
end
built = true
Contest.onKing = function(q)
	Boards.king(q)
	workspace:SetAttribute("King", game:GetService("HttpService"):JSONEncode(q))
end
Contest.start()
Boards.start()
workspace:SetAttribute("Ready", true)
-- 광장부터 열어 두고, 경기장 언덕은 뒤에서 마저 가꾼다
do
	local ok, e = pcall(Plants.grow, "Lobby")
	if not ok then warn("광장 나무 심기 실패", e) end
end
Land.build()
do
	local ok, e = pcall(Plants.grow, "hill")
	if not ok then warn("언덕 나무 심기 실패", e) end
end
workspace:SetAttribute("Grown", true)
