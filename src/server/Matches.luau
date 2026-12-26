--!nonstrict
-- 판 관리. 혼자는 본인 기기에서 돌리고 결과만 살펴본다. 둘은 서버가 진짜 판을 돌리고 두 사람에게 나눠 준다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local BadgeService = game:GetService("BadgeService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config, Maps = require(Shared.Config), require(Shared.Maps)
local Game, Level, Sync, Culprit = require(Shared.sim.Game), require(Shared.sim.Level), require(Shared.sim.Sync), require(Shared.sim.Culprit)
local Data = require(script.Parent.Data)
local Net = RS:WaitForChild("Net")
local Ev, Fast = Net.Ev, Net.Fast

local Matches = {}
local list = {} -- 지금 돌아가는 판
local of = {} -- [Player] = 판
Matches.of = of
Matches.onChange = nil -- 광장의 "배달 중" 표시판이 듣는다

local function changed()
	if Matches.onChange then Matches.onChange() end
end
function Matches.each(f)
	for m in list do f(m) end
end

local function stats(p: Player, d)
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		ls["배달"].Value = d.total
		ls["젤리"].Value = d.coins
	end
end
Matches.stats = stats

local function badge(p: Player, d, id: string)
	local n = Config.BADGES[id]
	if not n or n == 0 or d.badges[id] then return end
	d.badges[id] = true
	task.spawn(pcall, function() BadgeService:AwardBadgeAsync(p.UserId, n) end)
end

-- 배달 하나가 끝났을 때 한 사람 몫의 셈
local function settle(p: Player, res, duo: boolean)
	local d = Data.get(p)
	if not d then return end
	local coins, first = 0, false
	if res.ok then
		coins = math.floor(Config.COIN_STAR * res.stars * Config.COIN_DIFF[res.diff] * (if duo then Config.COIN_DUO else 1) + 0.5)
		local key = res.map .. res.diff
		local r = d.rec[key]
		first = not r or r.n == 0
		if first then coins += 10 * res.diff end
		r = r or { n = 0, s = 0, t = 0 }
		local fast = r.t == 0 or res.time < r.t
		d.rec[key] = { n = r.n + 1, s = math.max(r.s, res.stars), t = if fast then res.time else r.t }
		d.total += 1
		d.stars += res.stars
		if duo then d.duo += 1 end
		d.streak += 1
		d.best = math.max(d.best, d.streak)
		badge(p, d, "first")
		if duo then badge(p, d, "duo") end
		if res.diff == 4 then badge(p, d, "fire") end
		if res.stars == 3 then badge(p, d, "perfect") end
		if d.streak >= 5 then badge(p, d, "streak") end
		local all = true
		for _, m in Maps.MAPS do
			local any = false
			for i = 1, 4 do any = any or d.rec[m.id .. i] ~= nil end
			all = all and any
		end
		if all then badge(p, d, "allmaps") end
	else
		d.streak = 0
		if res.time >= 10 then coins = Config.COIN_FAIL end
	end
	d.coins += coins
	stats(p, d)
	Ev:FireClient(p, "reward", { coins = coins, first = first, n = d.total, profile = d })
end

local function send(p: Player)
	-- 광장의 몸은 지우고, 화면은 동네를 비춘다
	local c = p.Character
	p.Character = nil
	if c then c:Destroy() end
end
local function focus(p: Player, map: string)
	local w = workspace:FindFirstChild("World")
	local m = w and w:FindFirstChild(Maps.byId[map].id)
	p.ReplicationFocus = m and m:FindFirstChild("Focus") or nil
end
function Matches.home(p: Player)
	p.ReplicationFocus = nil
	Ev:FireClient(p, "hub")
	pcall(function() p:LoadCharacterAsync() end)
end

local function okPick(map, diff)
	return Maps.byId[map] ~= nil and type(diff) == "number" and diff % 1 == 0 and diff >= 1 and diff <= 4
end
Matches.okPick = okPick

local function info(m, i)
	local names = {}
	for k, q in m.who do names[k] = { name = q.p.DisplayName, id = q.p.UserId, skin = q.skin } end
	return { mode = #m.who, me = i, map = m.map, diff = m.diff, who = names, seed = m.seed, streak = m.streak or 0, best = m.best or 0, n = m.n or 0 }
end

-- ── 혼자 ─────────────────────────────────
function Matches.solo(p: Player, map: string, diff: number)
	if not okPick(map, diff) then return nil end
	local d = Data.get(p)
	if not d then return nil end
	local old = of[p]
	if old and #old.who > 1 then return nil end
	local m = { who = { { p = p, skin = d.skin } }, map = map, diff = diff, seed = math.random(1, 2 ^ 30), streak = d.streak, best = d.best, n = d.total, t0 = os.clock() }
	if old then list[old] = nil end
	of[p] = m
	list[m] = true
	focus(p, map)
	send(p)
	changed()
	return info(m, 1)
end

local function soloDone(p: Player, m, r)
	-- 기기에서 온 결과라 말이 되는지만 본다
	if type(r) ~= "table" or type(r.hp) ~= "number" or type(r.time) ~= "number" or r.time ~= r.time or r.hp ~= r.hp then return end
	local lv = Level.of(m.map)
	local real = os.clock() - m.t0
	local ok = r.ok == true
	if ok and (real < lv.len / 4.6 or r.time < lv.len / 4.6 or r.time > real + 2) then return end
	m.t0 = os.clock()
	local hp = math.clamp(r.hp, 0, 100)
	local stars = if ok then (Culprit.grade(hp)) else 0
	if ok and stars == 0 then return end
	settle(p, { ok = ok, stars = stars, map = m.map, diff = m.diff, time = math.min(r.time, real) }, false)
end

-- ── 둘 ───────────────────────────────────
local DT = Game.DT
local EMPTY = { x = 0, z = 0, jump = false, grab = false, giveup = false }

local function relay(m, e)
	local q = m.g:wire(e)
	if not q then return end
	for _, w in m.who do
		if w.p then Ev:FireClient(w.p, "g", q) end
	end
end

function Matches.duo(a: Player, b: Player, map: string, diff: number)
	local da, db = Data.get(a), Data.get(b)
	if not (da and db) or not okPick(map, diff) then return end
	local sb = db.skin
	if sb == da.skin then sb = if da.skin == "soda" then "strawberry" else "soda" end -- 둘이 같은 색이면 헷갈린다
	local m: any = { who = { { p = a, skin = da.skin }, { p = b, skin = sb } }, map = map, diff = diff, seed = math.random(1, 2 ^ 30), n = da.total }
	m.g = Game.new({ players = 2, map = map, diff = diff, seed = m.seed })
	m.inp, m.box, m.newest, m.acc, m.wait, m.vote = { EMPTY, EMPTY }, { {}, {} }, { 0, 0 }, 0, 1.2, {}
	list[m] = true
	for i, w in m.who do
		local old = of[w.p]
		if old then list[old] = nil end
		of[w.p] = m
		focus(w.p, map)
		send(w.p)
		Ev:FireClient(w.p, "match", info(m, i))
	end
	changed()
	return m
end

local function finish(m)
	list[m] = nil
	for _, w in m.who do
		if w.p and of[w.p] == m then of[w.p] = nil end
	end
	changed()
end

-- 다음에 뭘 할지: 둘 다 고르면 바로, 한 명만 고르면 8초 기다렸다가 한다
local function decide(m)
	local first, n, alive = nil, 0, 0
	for i, w in m.who do
		if w.p then
			alive += 1
			if m.vote[i] then n += 1 end
		end
	end
	if n == 0 then return end
	if n < alive and os.clock() - m.voteT < 8 then return end
	first = m.voteFirst
	m.vote, m.voteT, m.voteFirst = {}, nil, nil
	if first.kind == "map" and alive == 2 then
		local a, b = m.who[1].p, m.who[2].p
		finish(m)
		Matches.duo(a, b, first.map, first.diff)
	else
		m.g:startRound(first.kind == "same")
	end
end

local function tick(m)
	local g = m.g
	for i = 1, 2 do
		local q = m.box[i][g.frame + 1]
		if q then
			m.inp[i] = q
			m.box[i][g.frame + 1] = nil
		end
	end
	g:step(m.inp)
	for _, e in g:drain() do
		relay(m, e)
		if e.t == "receipt" then
			for _, w in m.who do
				if w.p then settle(w.p, { ok = g.result.ok, stars = g.result.stars, map = m.map, diff = m.diff, time = g.result.time }, #g.players > 1) end
			end
		end
	end
	if g.frame % 3 == 0 then
		local b = Sync.pack(g, { m.newest[1] - g.frame, m.newest[2] - g.frame })
		for _, w in m.who do
			if w.p then Fast:FireClient(w.p, b) end
		end
	end
end

function Matches.input(p: Player, b)
	local m = of[p]
	if not (m and m.g) or typeof(b) ~= "buffer" then return end
	local i = if m.who[1].p == p then 1 else 2
	local f, l = Sync.readInput(b)
	local now = m.g.frame
	if f > now + 90 then return end
	for k, q in l do
		local fr = f - #l + k
		if fr > now then m.box[i][fr] = q elseif k == #l and now - f < 90 then m.inp[i] = q end -- 늦게 온 건 지금 쓴다
	end
	m.newest[i] = math.max(m.newest[i], f)
end

function Matches.start()
	RunService.Heartbeat:Connect(function(dt)
		for m in list do
			if not m.g then continue end
			if m.wait > 0 then -- 두 사람 화면이 바뀌는 동안
				m.wait -= dt
				if m.wait <= 0 then
					m.g:startRound()
					for _, e in m.g:drain() do relay(m, e) end
				end
				continue
			end
			m.acc = math.min(m.acc + dt, 0.1)
			while m.acc >= DT do
				m.acc -= DT
				tick(m)
			end
			if m.voteT then decide(m) end
		end
	end)
end

-- ── 나가기 ────────────────────────────────
function Matches.leave(p: Player, gone: boolean?)
	local m = of[p]
	if not m then return end
	of[p] = nil
	if m.g then
		for i, w in m.who do
			if w.p == p then
				w.p = nil
				m.inp[i] = EMPTY
				if #m.g.players > 1 then
					m.g:removePlayer(i)
					for _, e in m.g:drain() do relay(m, e) end
				else
					list[m] = nil
				end
			end
		end
		if m.voteT then m.voteT = -99 end
	else
		list[m] = nil
	end
	changed()
	if not gone then Matches.home(p) end
end

function Matches.event(p: Player, k: string, a)
	local m = of[p]
	if not m then return end
	if k == "leave" then
		Matches.leave(p)
	elseif k == "round" and not m.g then
		m.t0 = os.clock()
	elseif k == "done" and not m.g then
		soloDone(p, m, a)
	elseif k == "vote" and m.g and m.g.phase == "receipt" and type(a) == "table" and (a.kind == "new" or a.kind == "same" or (a.kind == "map" and okPick(a.map, a.diff))) then
		local i = if m.who[1].p == p then 1 else 2
		m.vote[i] = a
		m.voteT, m.voteFirst = m.voteT or os.clock(), a
		for _, w in m.who do
			if w.p then Ev:FireClient(w.p, "vote", { i = i, kind = a.kind, map = a.map }) end
		end
	end
end
return Matches
