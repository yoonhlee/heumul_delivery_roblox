--!nonstrict
-- 저장. 여러 서버를 오가도 꼬이지 않게 "늘어난 만큼"만 더하고, 기록은 더 좋은 쪽을 남긴다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Skins = require(Shared.Config), require(Shared.Skins)

local Data = {}
local store, rankTotal, rankStreak
local online = pcall(function()
	store = DataStoreService:GetDataStore(Config.DATASTORE)
	rankTotal = DataStoreService:GetOrderedDataStore(Config.DATASTORE .. "_total")
	rankStreak = DataStoreService:GetOrderedDataStore(Config.DATASTORE .. "_streak")
end)
Data.rankTotal, Data.rankStreak = rankTotal, rankStreak

local ADD = { "coins", "total", "duo", "stars" } -- 더해지는 숫자
local profiles = {} -- [Player] = { cur, base, ready }

local function fresh()
	return { v = 1, coins = 0, total = 0, duo = 0, stars = 0, best = 0, streak = 0, skin = "strawberry", skins = { strawberry = true, soda = true }, rec = {}, badges = {}, seen = false }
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
-- 기록 하나 = { n 배달 횟수, b 최고 연속, s 별, t 가장 빠른 시간 }. 열쇠는 "hill2" 처럼 동네+매운맛
local function mergeRec(a, b)
	if not a then return b end
	if not b then return a end
	local t = if (a.t or 0) == 0 then b.t elseif (b.t or 0) == 0 then a.t else math.min(a.t, b.t)
	return { n = math.max(a.n or 0, b.n or 0), s = math.max(a.s or 0, b.s or 0), t = t or 0 }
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
			d.best, d.streak, d.skin, d.seen = math.max(d.best, cur.best), cur.streak, cur.skin, cur.seen or d.seen
			for id in cur.skins do d.skins[id] = true end
			for id in cur.badges do d.badges[id] = true end
			for k, v in cur.rec do d.rec[k] = mergeRec(d.rec[k], v) end
			return d
		end)
	end)
	if ok then
		for k, v in add do q.base[k] += v end
		pcall(function()
			if add.total > 0 then rankTotal:SetAsync(tostring(p.UserId), cur.total) end
			if cur.best > (q.rankBest or 0) and cur.best > 1 then
				q.rankBest = cur.best
				rankStreak:SetAsync(tostring(p.UserId), cur.best)
			end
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
