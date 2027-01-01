--!nonstrict
-- 저장. 여러 서버를 오가도 꼬이지 않게 "늘어난 만큼"만 더하고, 기록은 더 좋은 쪽을 남긴다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Skins = require(Shared.Config), require(Shared.Skins)

local Data = {}
local store, rankWins, rankPass
local online = pcall(function()
	store = DataStoreService:GetDataStore(Config.DATASTORE)
	rankWins = DataStoreService:GetOrderedDataStore(Config.DATASTORE .. "_wins")
	rankPass = DataStoreService:GetOrderedDataStore(Config.DATASTORE .. "_pass")
end)
Data.rankWins, Data.rankPass = rankWins, rankPass

local ADD = { "coins", "wins", "runs", "pass" } -- 더해지는 숫자: 젤리, 배달왕, 나간 대회, 통과한 판
local profiles = {} -- [Player] = { cur, base, ready }

local function fresh()
	return { v = 2, coins = 0, wins = 0, runs = 0, pass = 0, best = 0, skin = "strawberry", skins = { strawberry = true, soda = true }, badges = {} } -- best: 가장 좋은 등수 (0 = 아직 없음)
end
local function clean(d)
	local f = fresh()
	if type(d) ~= "table" then return f end
	for k, v in f do
		if type(d[k]) == type(v) then f[k] = d[k] end
	end
	f.skins.strawberry, f.skins.soda = true, true
	if not Skins.byId[f.skin] or not f.skins[f.skin] then f.skin = "strawberry" end
	return f
end
function Data.get(p: Player)
	local q = profiles[p]
	return if q then q.cur else nil
end

local function try(n: number, f)
	local ok, r
	for i = 1, n do
		ok, r = pcall(f)
		if ok then return true, r end
		task.wait(0.6 * 2 ^ i)
	end
	return false, r
end

function Data.load(p: Player)
	local q = { cur = fresh(), base = fresh(), ok = false }
	if online then
		local ok, r = try(3, function() return store:GetAsync("p" .. p.UserId) end)
		if ok then
			q.cur, q.base, q.ok = clean(r), clean(r), true
		else
			warn("[저장] 불러오지 못해 이번 판은 저장하지 않는다:", r)
		end
	end
	if p.Parent then profiles[p] = q end
	return q.cur, q.ok
end

function Data.save(p: Player, bye: boolean?)
	local q = profiles[p]
	if not q then return end
	if bye then profiles[p] = nil end
	if not (online and q.ok) or q.busy then return end
	q.busy = true
	local cur = q.cur
	local add = {}
	for _, k in ADD do add[k] = cur[k] - q.base[k] end
	local ok, r = try(if bye then 4 else 2, function()
		return store:UpdateAsync("p" .. p.UserId, function(old)
			local d = clean(old)
			for k, v in add do d[k] = math.max(0, d[k] + v) end
			d.best = if d.best == 0 then cur.best elseif cur.best == 0 then d.best else math.min(d.best, cur.best)
			d.skin = cur.skin
			for id in cur.skins do d.skins[id] = true end
			for id in cur.badges do d.badges[id] = true end
			return d
		end)
	end)
	if ok then
		for k, v in add do q.base[k] += v end
		pcall(function()
			if add.wins > 0 then rankWins:SetAsync(tostring(p.UserId), cur.wins) end
			if add.pass > 0 then rankPass:SetAsync(tostring(p.UserId), cur.pass) end
		end)
	else
		warn("[저장] 실패:", r)
	end
	q.busy = false
end

function Data.start()
	task.spawn(function()
		while true do
			task.wait(120)
			for _, p in Players:GetPlayers() do task.spawn(Data.save, p) end
		end
	end)
	game:BindToClose(function()
		local left = 0
		for _, p in Players:GetPlayers() do
			left += 1
			task.spawn(function()
				Data.save(p, true)
				left -= 1
			end)
		end
		local t = 0
		while left > 0 and t < 25 do t += task.wait(0.1) end
	end)
	if RunService:IsStudio() and not online then warn("[저장] 스튜디오에서 저장을 시험하려면 게임 설정 → 보안 → API 서비스 접근을 켜 주세요") end
end
return Data
