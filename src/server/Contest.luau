--!nonstrict
-- 배달 대회 진행: 줄 세우기(매칭) → 세 라운드 → 배달왕.
-- 내 몸은 내 기기가 움직이고(조작이 바로 먹는다), 물건의 주인·도착 순서·컴퓨터 선수는 서버가 정한다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local BadgeService = game:GetService("BadgeService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Show, Race, Wire, Ghost, Words = require(Shared.race.Show), require(Shared.race.Race), require(Shared.race.Wire), require(Shared.race.Ghost), require(Shared.race.Words)
local Data = require(script.Parent.Data)
local Net = RS:WaitForChild("Net")
local Ev, Fast = Net.Ev, Net.Fast
local M, DT = Config.Match, Race.DT
local create, mag = vector.create, vector.magnitude
local SIZE = math.clamp(M.SIZE, 2, 20)
-- 서버의 경주는 이만큼 앞서 돈다: 컴퓨터 선수의 소식이 화면에 닿을 때쯤이면 딱 지금 일이 된다
local LEAD, RATE = 0.15, 1 / 20
local T_GRID = Config.INTRO
local T_COUNT = T_GRID + Config.GRID
local T_GO = T_COUNT + Config.COUNT

local Contest = { onChange = nil, onKing = nil }
local of = {} -- [Player] = 대회
local queue = {} -- 차례대로 선 사람들 { p, t }
local list = {}
Contest.of, Contest.queue = of, queue

local function now() return workspace:GetServerTimeNow() end
local function changed() if Contest.onChange then Contest.onChange() end end
function Contest.each(f) for m in list do f(m) end end
function Contest.stats(p, d)
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		ls["왕관"].Value = d.wins
		ls["젤리"].Value = d.coins
	end
end
local function badge(p, d, id)
	local n = Config.BADGES[id]
	if not n or n == 0 or d.badges[id] then return end
	d.badges[id] = true
	task.spawn(pcall, function() BadgeService:AwardBadgeAsync(p.UserId, n) end)
end

-- ── 줄 ─────────────────────────────────
local function running() local n = 0 for _ in list do n += 1 end return n end
local found -- 다 모인 때. 대기표의 빈자리가 마저 차는 동안 잠깐 기다린다
local FOUND = 1.9
local function tell()
	local n = #queue
	local t = if n > 0 then math.max(0, M.WAIT - (os.clock() - queue[1].t)) else 0
	workspace:SetAttribute("Queue", n)
	for i, q in queue do Ev:FireClient(q.p, "queue", { n = n, size = SIZE, left = t, bots = M.BOTS, full = running() >= M.MAX, found = found ~= nil }) end
end
function Contest.join(p)
	if of[p] or not Data.get(p) then return end
	for _, q in queue do if q.p == p then return end end
	table.insert(queue, { p = p, t = os.clock() })
	tell()
end
function Contest.unqueue(p, quiet)
	for i, q in queue do
		if q.p == p then
			table.remove(queue, i)
			if not quiet then Ev:FireClient(p, "queue", nil) end
			tell()
			return
		end
	end
end

-- ── 대회 ───────────────────────────────
local Match = {}
Match.__index = Match
local seq = 0

local function hide(p) -- 광장의 몸은 지우고, 화면은 바다 위 경기장을 비춘다
	local c = p.Character
	p.Character = nil
	if c then c:Destroy() end
	local w = workspace:FindFirstChild("World")
	local m = w and w:FindFirstChild("hill")
	p.ReplicationFocus = m and m:FindFirstChild("Focus") or nil
end
function Contest.home(p)
	of[p] = nil
	p.ReplicationFocus = nil
	Ev:FireClient(p, "hub")
	pcall(function() p:LoadCharacterAsync() end)
end

local function start(who)
	seq += 1
	local humans = {}
	for i, p in who do
		local d = Data.get(p)
		humans[i] = { name = p.DisplayName, uid = p.UserId, skin = d and d.skin or "strawberry" }
	end
	local m = setmetatable({ id = seq, who = {}, show = Show.new({ seed = math.random(1, 2 ^ 30), humans = humans, size = if M.BOTS then SIZE else #who }), tag = 0, acc = 0, state = "idle", out = {}, in_ = {} }, Match)
	for i, p in who do
		m.who[p] = { p = p, id = i, e = m.show.roster[i] } -- 명단의 앞 번호가 사람
		of[p] = m
		hide(p)
		local d = Data.get(p)
		if d then
			d.runs += 1
			badge(p, d, "first")
		end
	end
	list[m] = true
	m:round(1.6)
	changed()
end
function Match:cast(...) for p in self.who do Ev:FireClient(p, ...) end end
function Match:count() local n = 0 for _ in self.who do n += 1 end return n end

-- 다음 라운드: wait 초 뒤에 소개 장면이 시작된다 (그동안 저마다 코스를 짓는다)
function Match:round(wait)
	self.tag = (self.tag + 1) % 250
	local q = self.show:next()
	self.info = q
	local who = {}
	for i, e in q.runners do
		e.sim = not e.human
		who[i] = { id = e.id, name = e.name, human = e.human, look = e.look, no = e.no, uid = e.uid, skin = e.skin, combo = Words.code(e.combo) }
	end
	self.t0 = now() + wait
	local race = Race.new({ course = Show.build(q), runners = q.runners, quota = q.quota, seed = q.seed, final = q.final, auth = true, grace = 0.35 + LEAD })
	race.clock, race.puppet, race.frameN = true, Ghost.guess, 0
	self.race = race
	self.byUid = {}
	for _, r in race.runners do
		if r.human then
			self.byUid[r.info.uid] = r
			r.allow, r.seenT = 12, 0
		end
	end
	self:wire(race)
	self.state, self.next = "race", 0
	self.out = {}
	self:cast("round", { tag = self.tag, id = q.id, round = q.round, quota = q.quota, final = q.final, seed = q.seed, course = q.course, order = race.order, t0 = self.t0, runners = who, size = self.show.n })
end

-- 경주에서 일어난 일 가운데 화면들이 스스로 알 수 없는 것만 골라 보낸다
function Match:wire(race)
	local out = self.out
	local me = self
	local function post(...) table.insert(me.out, { ... }) end
	local function code(id) return Words.code(race.parcels[id].combo) end
	local K = {
		phase = function(e) if e.phase == "over" then post("over", e.time) end end,
		steal = function(e) post("hold", e.time, e.id, code(e.id), e.p, "steal", e.from) end,
		pick = function(e) post("hold", e.time, e.id, code(e.id), e.p, "pick") end,
		dispense = function(e) post("hold", e.time, e.id, code(e.id), e.p, "dispense", e.seg, e.k) end,
		regive = function(e) post("hold", e.time, e.id, code(e.id), e.p, "regive") end,
		goalin = function(e) post("goalin", e.time, e.id, e.p, e.pos) end,
		gone = function(e) post("gone", e.time, e.id, e.why, e.pos) end,
		crack = function(e) post("crack", e.time, e.id, e.hp, e.pos) end,
		crash = function(e) post("crash", e.time, e.b, e.p, e.pos, e.n, e.v) end,
		bonk = function(e) post("bonk", e.time, e.b, e.p, e.v, e.pos) end,
		tileOn = function(e) post("tile", e.time, e.b) end,
		bump = function(e) post("bump", e.time, e.b, e.j, e.p, e.pos, e.n) end,
		whack = function(e) post("whack", e.time, e.p, e.kind, e.pos) end,
		tackle = function(e) post("tackle", e.time, e.p, e.to, e.pos) end,
		beaned = function(e) post("beaned", e.time, e.p, e.by, e.pos) end,
		shoved = function(e) post("shoved", e.time, e.p, e.by) end,
		reach = function(e) post("reach", e.time, e.p) end,
		cp = function(e) post("cp", e.time, e.p) end,
		finish = function(e) post("finish", e.time, e.p, e.place, math.round(e.time and race.done[e.place].time * 100 or 0) / 100, e.how, e.pos) end,
		timeup = function(e) post("timeup", e.time) end,
		left = function(e) post("left", e.time, e.p) end,
	}
	race.emit = function(q, e)
		e.time = q.t
		local f = K[e.t]
		if f then f(e) end
	end
	race.send = function(q, kind, r, a, b, c, d, e, f, g)
		if kind == "loose" then post("loose", q.t, a.id, r.idx, b, c, d, e, f)
		elseif kind == "affect" then
			local p = me:player(r.info.uid)
			if p then Ev:FireClient(p, "hit", me.tag, a, b, c, d, e, if f then f.idx else 0) end
		end
	end
end
function Match:player(uid) for p in self.who do if p.UserId == uid then return p end end return nil end

-- 내 기기가 보낸 내 자리
local function fine(v) return type(v) == "vector" and v.x == v.x and v.y == v.y and v.z == v.z and mag(v) < 600 end
function Match:input(p, b)
	local q, tag = Wire.readMe(b)
	local race = self.race
	local r = self.byUid and self.byUid[p.UserId]
	if not q or tag ~= self.tag or not r or r.out or race.phase == "wait" then return end
	if q.t > race.t + 0.1 or q.t < race.t - 1.5 then return end
	local w = Ghost.world(race, q)
	-- 말이 안 되게 빨리 나아가는 몸은 받아 주지 않고 마지막 자리로 돌려보낸다
	local last = r.okP
	if last then
		r.allow = math.min(r.allow + (q.t - r.okT) * 16, 14)
		local C = race.course
		local L = race.loc
		C:locate(w, r.L.i, L)
		local adv = L.s - r.okS
		if adv > r.allow then
			if (r.putT or 0) < os.clock() then
				r.putT = os.clock() + 0.5
				Ev:FireClient(p, "put", self.tag, last)
			end
			return
		end
		r.allow -= math.max(0, adv)
		r.okS = L.s
	else
		r.okS = r.L.s
	end
	r.okP, r.okT = w, q.t
	Ghost.push(r, q)
end
-- 한 번뿐인 일들
function Match:act(p, tag, kind, a, b, c, d, e, f)
	local race = self.race
	local r = self.byUid and self.byUid[p.UserId]
	if tag ~= self.tag or not race or not r or r.out then return end
	local near = function(x, k) return fine(x) and mag(x - r.pos) < (k or 6) end
	if kind == "loose" then
		local parcel, pos, vel, spin, hot, why = r.parcel, a, b, c, d, e
		if not parcel or not near(pos) or not fine(vel) or not fine(spin) or mag(vel) > 26 then return end
		vel = if mag(vel) > 20 then vel * (20 / mag(vel)) else vel
		parcel:loose(pos, vel, spin * math.min(1, 12 / math.max(mag(spin), 0.01)), if why == "throw" then 0.9 else 0)
		r.pickCd = if why == "throw" then 0.55 elseif why == "slip" then 0.5 else 0.25
		-- 던진 뒤로 지난 시간만큼 앞당겨 굴려 둔다
		race:send("loose", r, parcel, pos, vel, spin, parcel.hot, why)
		local n = math.floor(math.clamp(race.t - (tonumber(f) or race.t), 0, 0.4) / DT)
		for _ = 1, n do if parcel.state == "loose" then parcel:step(DT) end end
	elseif kind == "steal" then
		local o = race.runners[a]
		if not o or r.parcel or not o.parcel or o.guard > 0 or o.safe > 0 or o.state == "done" or o.out or race.phase ~= "go" then return end
		if (r.stealT or 0) > os.clock() or mag(o.pos - r.pos) > 3.2 then return end
		r.stealT = os.clock() + 0.4
		race:steal(r, o)
	elseif kind == "crash" then
		local w = race.course.bodies[a]
		if w and w.kind == "stack" and w.st.fake and not w.dead and mag(w.pos - r.pos) < 8 and fine(b) and fine(c) and race.phase == "go" then race:crash(w, b, c, math.clamp(tonumber(d) or 3, 0, 12), r.idx) end
	elseif kind == "bonk" then
		local w = race.course.bodies[a]
		if w and w.kind == "stack" and near(c, 8) then race:emit({ t = "bonk", b = a, p = r.idx, v = math.clamp(tonumber(b) or 3, 0, 12), pos = c }) end
	elseif kind == "tile" then
		local w = race.course.bodies[a]
		if w and w.kind == "tile" and not w.st.at and mag(w.pos - r.pos) < 6 and race.phase == "go" then
			w.st.at = math.clamp(tonumber(b) or race.t, race.t - 0.5, race.t)
			table.insert(self.out, { "tile", w.st.at, a })
		end
	elseif kind == "affect" then
		local o = race.runners[a]
		if not o or o.out or race.phase ~= "go" or mag(o.pos - r.pos) > 4 or (r.hitT or 0) > os.clock() or not fine(c) then return end
		r.hitT = os.clock() + 0.25
		local v = if mag(c) > 9 then c * (9 / mag(c)) else c
		if b == "knock" or b == "shove" then
			race:affect(o, b, v.x, v.y, v.z, if b == "knock" then "tackle" else "push", r)
			race:emit(if b == "knock" then { t = "tackle", p = r.idx, to = o.idx, pos = o.pos } else { t = "shoved", p = o.idx, by = r.idx })
		end
	elseif kind == "goal" then
		local t, pos = tonumber(a), b
		if not r.parcel or race.phase ~= "go" or not fine(pos) or not t or not r.okP or mag(pos - r.okP) > 7 then return end
		t = math.clamp(t, race.t - 1, race.t)
		local L = race.loc
		race.course:locate(pos, #race.course.segs, L)
		if race:_inGoal(race.course.segs[L.i], L, pos) then race:arrive(r, "run", t) end
	elseif kind == "back" then
		if r.parcel or (r.backT or 0) > os.clock() or race.phase ~= "go" then return end
		r.backT = os.clock() + 1
		race:regive(r)
	end
end

function Match:flush()
	if #self.out == 0 then return end
	local L = self.out
	self.out = {}
	self:cast("re", self.tag, L)
end
function Match:step()
	local T = now() - self.t0
	if self.state == "race" then
		local race = self.race
		if race.phase == "wait" and T >= T_COUNT - LEAD then race:setPhase("count") end
		if race.phase == "count" and T >= T_GO - LEAD then race:setPhase("go") end
		local goal = math.floor((T + LEAD) / DT)
		if goal - race.frameN > 45 then race.frameN = goal - 6 end
		local n = 0
		while race.frameN < goal and n < 8 do
			race.frameN += 1
			n += 1
			race.t = race.frameN * DT
			race:step()
		end
		self:flush()
		if race.t >= self.next and race.t > 0 then
			self.next = race.t + RATE - DT * 0.5
			local b = Wire.snap(race, self.tag)
			for p in self.who do Fast:FireClient(p, b) end
		end
		if race.phase == "over" and race.phaseT > (if race.final then 1.2 else 1.6) then self:result() end
	elseif self.state == "result" and now() > self.nextAt then
		-- 남은 사람이 있거나 구경하는 사람이 있으면 다음 판
		self:round(3)
	end
end
function Match:result()
	local race, show = self.race, self.show
	local res = show:finish(race)
	self:flush()
	local final = race.final
	local byId = {}
	for _, q in res do byId[q.id] = q end
	for p, w in self.who do
		local q = byId[w.id]
		if not q then continue end
		local lost = q.place == 0
		local d = Data.get(p)
		if d and (lost or final) then
			local king = final and not lost
			local coins = if king then Config.COIN_KING else Config.COIN_ROUND[show.round]
			d.coins += coins
			d.best = if d.best == 0 then q.rank else math.min(d.best, q.rank)
			if king then d.wins += 1 end
			if king then d.pass += 1 end
			if show.round >= 2 or not lost then badge(p, d, "pass") end
			if show.round >= 3 then badge(p, d, "final") end
			if king then badge(p, d, "king") end
			if d.wins >= 10 then badge(p, d, "king10") end
			Contest.stats(p, d)
			Ev:FireClient(p, "reward", { coins = coins, rank = q.rank, king = king, profile = d })
		elseif d and not lost then
			d.pass += 1
			badge(p, d, "pass")
		end
	end
	local slim = {}
	for i, q in res do slim[i] = { q.id, q.idx, q.place, q.rank } end
	self:cast("result", self.tag, slim)
	if final then
		local w = race.done[1]
		if w and Contest.onKing then
			local p = w.human and self:player(w.info.uid)
			local top = {}
			for _, q in res do
				local r = q.rank and q.rank <= 3 and race.runners[q.idx]
				if r then top[q.rank] = { name = r.name, no = r.info.no, look = r.info.look, human = r.human, skin = if r.human then r.info.skin else nil, combo = Words.code(r.combo) } end
			end
			Contest.onKing({ top = top, name = w.name, skin = if w.human then w.info.skin else nil, look = w.info.look, human = w.human, combo = Words.code(w.combo), what = w.combo.name, uid = if p then p.UserId else nil })
		end
		self.state = "done"
		self.race = nil
		list[self] = nil
		for p in self.who do of[p] = nil self.who[p].done = true end -- 시상식은 저마다의 화면에서 본다
		changed()
	else
		local alive = false
		for p, w in self.who do alive = alive or not w.e.out end
		self.state, self.nextAt = "result", now() + (if alive then 4 else 5)
	end
end
function Match:leave(p)
	self.who[p] = nil
	of[p] = nil
	local r = self.race and self.byUid[p.UserId]
	if r and self.state == "race" then self.race:leave(r) end
	local e = nil
	for _, q in self.show.roster do if q.uid == p.UserId then e = q end end
	if e then e.out = true end
	if next(self.who) == nil then
		self.state, self.race = "done", nil
		list[self] = nil
	end
	changed()
end

function Contest.leave(p, gone)
	Contest.unqueue(p, true)
	local m = of[p]
	if m then m:leave(p) end
	if not gone then Contest.home(p) end
end
function Contest.input(p, b)
	local m = of[p]
	if m then m:input(p, b) end
end
function Contest.act(p, ...)
	local m = of[p]
	if m then m:act(p, ...) end
end
function Contest.start()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		for m in list do
			local ok, e = pcall(m.step, m)
			if not ok then
				warn("[대회] 멈춤:", e)
				list[m] = nil
				for p in m.who do task.spawn(Contest.home, p) end
				m.who = {}
			end
		end
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		for i = #queue, 1, -1 do if not queue[i].p.Parent then table.remove(queue, i) end end
		local n = #queue
		if n == 0 then found = nil return end
		local waited = os.clock() - queue[1].t
		local ready = n >= SIZE or waited >= M.WAIT and (M.BOTS or n >= math.max(2, M.MIN))
		if not ready or running() >= M.MAX then
			found = nil
		elseif not found then
			found = os.clock()
		elseif os.clock() - found >= FOUND then
			found = nil
			local who = {}
			for _ = 1, math.min(n, SIZE) do table.insert(who, table.remove(queue, 1).p) end
			start(who)
		end
		tell()
	end)
end
return Contest
