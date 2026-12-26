--!nonstrict
--!native
--!optimize 2
-- 한 판의 흐름과 물리 세계. 화면·소리·로블록스는 전혀 모른다 (Studio 없이도 그대로 돈다).
local V = require("./Vec")
local Phys = require("./Phys")
local Level = require("./Level")
local Cargo = require("./Cargo")
local Runner = require("./Runner")
local Culprit = require("./Culprit")
local Words = require("./Words")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local clamp, max, min, abs, floor, hyp, wrapPi = math.clamp, math.max, math.min, math.abs, math.floor, V.hyp, V.wrapPi
local zero, UP, P = vector.zero, V.up, Runner.P

local DT, SUB, GRAV = 1 / 60, 2, 18
local Game = {}
Game.__index = Game
Game.DT = DT
Game.LEVER = { x = 3.7, y = 13.1, z = 0.75 }
Game.DROP = create(0, 12, 6.2)
-- 등장할 때 카메라(+z) 쪽으로 얼굴이 비스듬히 보이게
local FACE = { giraffe = 0.6, cake = 0, sloth = 0.35, fridge = 0.45, fish = 0.95, glass = 0 }
local SPAWN = { { x = 3.7, y = 12, z = 3.0, yaw = math.pi }, { x = -2.9, y = 12, z = 5.2, yaw = math.pi * 0.8 } }
local KIND = { ["break"] = "박살", fall = "추락", ascend = "승천", giveup = "포기" }

function Game.new(opts)
	opts = opts or {}
	local self: any = setmetatable({}, Game)
	self.lv = Level.of(opts.map or "hill")
	self.diff = Level.DIFFS[opts.diff or 2]
	self.pad, self.nPlayers = self.lv.pad, opts.players or 2
	self.seed = (opts.seed or 1) % 2147483646 + 1
	self.rand = function(): number -- 작은 난수기(Park–Miller). 같은 씨앗이면 어디서나 같은 순서
		self.seed = self.seed * 48271 % 2147483647
		return self.seed / 2147483647
	end
	local world = self.lv:world(self.diff.id)
	self.phys = Phys.new(GRAV)
	self.phys.grid, self.phys.height = world.grid, self.lv:heights()
	self.events, self.time, self.frame, self.clock, self.subT, self.now = {}, 0, 0, 0, 0, 0
	self.players = {}
	self.phase, self.phaseT, self.puller = "ready", 0, 1
	self.hazards = self.lv.def.hazards(self)
	for i = 1, self.nPlayers do self.players[i] = Runner.new(self.phys, i, SPAWN[i]) end
	self.soloRules = self.nPlayers == 1
	self.streak, self.best, self.round, self.hp = opts.streak or 0, opts.best or 0, 0, 100
	self.slips, self.giveUp, self.holders, self.dragging = {}, 0, 0, false
	self.impacts, self.pressBase, self.hitT, self.runTime, self.padT = {}, 0, -9, 0, 0
	self.stat, self.cargoS, self.floatT, self.rescueT, self.rescues, self.rescued = { section = 1, maxS = 0 }, 0, 0, 0, 0, 0
	return self
end

function Game:emit(e)
	e.time = self.time
	table.insert(self.events, e)
end
function Game:drain()
	local e = self.events
	self.events = {}
	return e
end

-- ── 판 시작 ───────────────────────────────
function Game:startRound(retry: boolean?)
	self:_clearCargo()
	self.phase, self.phaseT, self.hp, self.slips, self.result, self.giveUp, self.runTime, self.padT = "ready", 0, 100, {}, nil, 0, 0, 0
	table.clear(self.impacts)
	self.pend, self.hitT = nil, -9
	self.floatT, self.rescueT, self.stat, self.clock, self.now, self.subT = 0, 0, { section = 1, maxS = 0 }, 0, 0, 0
	self.rescues, self.rescued = self.diff.rescue, 0
	for _, h in self.hazards do h:reset() end
	if not retry and self.round > 0 then self.puller = self.puller % #self.players + 1 end
	self.round += 1
	if #self.players == 1 then self.puller = 1 end
	for i, p in self.players do
		p.grips, p.slips, p.holdTime, p.checkpoint, p.lastKnock, p.leverHold = nil, 0, 0, 1, nil, false
		local s = if i == 1 then 1 else -1
		p:teleport(if retry then { x = 2.4 * s, y = 12, z = 7, yaw = math.pi + 0.6 * s } else SPAWN[if #self.players == 1 or i == self.puller then 1 else 2])
	end
	self.again = retry and self.combo ~= nil
	if self.again then
		self:_reveal()
	else
		self.combo = nil
		self:emit({ t = "ready", puller = self.puller })
	end
end

function Game:pullLever(combo)
	if self.phase ~= "ready" then return end
	self.combo = combo or Words.draw(self.rand, self.lastCombo)
	self.lastCombo = self.combo
	self.phase, self.phaseT, self.reel = "spin", 0, 0
	self:emit({ t = "lever", p = self.puller, combo = self.combo })
end

function Game:_reveal()
	self.phase, self.phaseT = "reveal", 0
	self:emit({ t = "reveal", combo = self.combo })
	self:_spawnCargo()
end

function Game:_spawnCargo()
	self:_clearCargo()
	self.cargo = Cargo.new(self.phys, self.combo, self.DROP + UP * 5.2, FACE[self.combo.noun.id] or 0, if #self.players == 1 then 0.5 else 1)
	self.cargo.active = false
end

-- 시범·시험용: 뽑기를 건너뛰고 길 한가운데(s 미터 지점)에서 바로 시작한다
function Game:stage(combo, s: number?)
	local d = self.lv.def.demo
	local x, y, z, tx, tz = self.lv:at(s or (self.lv:project(d.x, d.z)))
	self:startRound()
	self.combo = combo
	self:_reveal()
	local cg = self.cargo
	local off = create(x, y + 1.2, z) - cg.root.pos
	for _, p in cg.parts do
		p.pos += off
		Phys.refresh(p)
	end
	for i, p in self.players do
		local k, yaw = if i == 1 then 1.7 else -1.7, math.atan2(tx, tz)
		p:teleport({ x = x + tx * k, y = y + 0.1, z = z + tz * k, yaw = if i == 1 then yaw + math.pi else yaw })
	end
	self.phase, self.phaseT, self.runTime = "carry", 0, 0
	cg.active, cg.standY = true, 0
	self:emit({ t = "go" })
end

function Game:_clearCargo()
	if self.cargo then
		self.cargo:remove()
		self.cargo = nil
	end
	for _, p in self.players do p.grips = nil end
	self.holders, self.curFr = 0, nil
end

-- 중간에 나가면 남은 사람 기준으로
function Game:removePlayer(idx: number)
	if #self.players < 2 then return end
	for i, p in self.players do
		if p.idx == idx then
			self:release(p, "leave")
			self.phys:removeBody(p.body)
			table.remove(self.players, i)
			self.soloRules, self.nPlayers = true, 1
			if self.cargo then self.cargo:setMassScale(0.5) end
			self.puller = 1
			self:emit({ t = "leave", p = idx })
			return
		end
	end
end

-- ── 손 ───────────────────────────────────
function Game:_countHolders()
	local n = 0
	for _, q in self.players do
		if q.grips then n += 1 end
	end
	self.holders = n
end

function Game:release(p, why: string): boolean
	if not p.grips then return false end
	p.grips, p.stretchT, p.wet, p.lastSlip = nil, 0, 0, self.time
	p.grabCd = if why == "slip" then 0.55 else 0.16
	self:_countHolders()
	if why ~= "leave" and why ~= "end" and self.phase == "carry" then
		table.insert(self.slips, { t = self.time, p = p.idx, why = why })
		p.slips += 1
	end
	self:emit({ t = "release", p = p.idx, why = why, stretch = p.stretch, pos = p.gripCenter })
	return true
end

-- 가장 가까운 겉면까지의 거리와 방향
function Game:nearCargo(p): (number, number)
	local bd, bp = 1e9, zero
	local a = p.pos - UP * 0.15
	for _, o in self.cargo.cols do
		local q = Phys.closest(o.part, o.shape, a, true)
		local d = hyp(q.x - a.x, q.z - a.z) + abs(q.y - a.y) * 0.5
		if d < bd then bd, bp = d, q end
	end
	return bd, math.atan2(bp.x - p.pos.x, bp.z - p.pos.z)
end

-- ── 한 틱 (1/60초) ────────────────────────
function Game:step(inputs)
	self.time += DT
	self.phaseT += DT
	self.frame += 1
	self.clock += DT
	for i, p in self.players do
		local s = inputs and inputs[p.idx]
		if s then
			local d = p.input
			d.x, d.z, d.jump, d.grab, d.giveup = s.x, s.z, s.jump, s.grab, s.giveup
		end
	end
	self:_flow()
	self:_cheer()
	local cg = self.cargo
	local frozen = self.phase == "receipt"
	self:_countHolders()
	-- 드는 사람 수와 무게에 따른 걸음
	if cg then
		local over = cg.mass * cg.gScale * GRAV / (P.cap * max(1, self.holders))
		self.dragging = over > 1.02
		for _, p in self.players do
			local k = 1
			if p.grips then k = if over > 1 then clamp(0.52 - (over - 1) * 0.14, 0.37, 0.52) else 0.9 - 0.34 * clamp(over, 0, 1) end
			p.speedK += (k - p.speedK) * 0.2
		end
		local f = cg.friction * (if self.holders > 0 then (if self.dragging then 0.22 else 0.7) else 1)
		if f ~= self.curFr then
			self.curFr = f
			cg:setFriction(f)
		end
	else
		for _, p in self.players do p.speedK += (1 - p.speedK) * 0.2 end
	end

	for s = 0, SUB - 1 do
		local dt = DT / SUB
		local vb = if cg and self.cargo then self:_momentum(cg) else nil
		for _, p in self.players do p:update(dt, self) end
		if cg then
			for _, p in self.players do
				if p.input.grab and not p.grips and not frozen and (self.phase == "carry" or (self.phase == "reveal" and self.phaseT > 0.9)) then
					if p:tryGrab(self) then
						self.holders += 1
						cg.tied, cg.touched = false, true
					end
				elseif not p.input.grab and p.grips then
					self:release(p, "release")
				end
			end
			for _, p in self.players do
				if p.grips then p:applyGrips(dt, self) end
			end
			for _, d in cg.doors do
				d.gripped = false
				for _, p in self.players do
					if p.grips and (p.grips[1].owner.door == d or p.grips[2].owner.door == d) then d.gripped = true end
				end
			end
			cg:substep(dt, self.holders, function(e) self:emit(e) end)
			if cg.flopKick then
				cg.flopKick = nil
				for _, p in self.players do
					if p.grips then p.loose += 0.2 * cg.s * min(1, hyp(p.vel.x - p.groundVel.x, p.vel.z - p.groundVel.z) / 2) end
				end
			end
		end
		self.subT = s * dt
		self.now = self.clock + self.subT -- 장애물 시계: 판마다 0에서 시작한다
		for _, h in self.hazards do h:step(dt, self) end
		local v0 = if cg then self:_momentum(cg) else nil
		self.phys:step(dt)
		self:_contacts(dt, v0, vb)
	end
	self:_after()
end

function Game:_momentum(cg): vector
	local s = zero
	for _, q in cg.parts do s += q.v * q.m end
	return s
end

-- ── 장애물이 쓰는 도구 ─────────────────────
-- 사람을 툭 쳐서 넘어뜨린다
function Game:bop(p, vx, vy, vz): boolean
	if p.state ~= "walk" or self.time - (p.lastKnock or -9) < 1.4 then return false end
	p.lastKnock = self.time
	if not p:knock(vx, vy, vz, self) then return false end
	self:emit({ t = "bonk", p = p.idx, v = mag(create(vx, vy, vz)) })
	return true
end
-- 사람을 납작하게 만든다
function Game:flatten(p, dur: number)
	if p.state == "gone" or p.state == "flat" then return end
	self:release(p, "fall")
	p:flatten(dur)
	self:emit({ t = "flat", p = p.idx, pos = p.pos })
end
-- 공 모양 자리(at, r)에 물건이 닿아 있으면 dir 쪽으로 kc만큼 밀치고 dv만큼의 충격을 준다
function Game:smack(at: vector, r: number, dir: vector, kc: number, dv: number, up: number, slab): boolean
	local cg = self.cargo
	if not cg or self.phase ~= "carry" or not cg.touched or mag(cg.root.com - at) > r + 5 then return false end
	local near, nd = nil, r
	for _, o in cg.cols do
		local p, inside = Phys.closest(o.part, o.shape, at, true)
		if slab and abs((slab.F.uv(p.x, p.z)) - slab.u) > slab.hu + 0.12 then continue end
		local d = if inside then 0 else mag(p - at)
		if d < nd then nd, near = d, p end
	end
	if not near then return false end
	local k = clamp(62 / cg.mass, 0.55, 1.15) * (if self.holders > 0 then 0.75 else 1)
	if kc ~= 0 then
		for _, p in cg.parts do
			local j = max(0, kc * k - p.v.x * dir.x - p.v.z * dir.z)
			p.v += create(dir.x * j, up * k, dir.z * j)
		end
	end
	self.hitT, self.pend = self.time, nil
	table.clear(self.impacts)
	self:_impact(dv * clamp(62 / cg.mass, 0.7, 1), dir, near) -- 아주 무거운 것은 부딪혀도 덜 튄다
	return true
end

function Game:_contacts(dt: number, v0, vb)
	local cg = self.cargo
	local C, nc = self.phys.contacts, self.phys.nc
	local best, bp, hzDv, touch, soft = 0, nil, 0, false, false
	-- 같은 짝의 힘을 모은다
	local hits = nil
	for i = 1, nc do
		local c = C[i]
		local j = c.jn
		if j <= 0 then continue end
		local A, box = c.A, c.box
		if A.player then
			if type(box) == "table" then
				if box.haz and box.haz.hitPlayer then box.haz:hitPlayer(self, A.player) end
			elseif c.B and c.B.cargo then
				hits = hits or {}
				local h = hits[A.player]
				if not h then
					h = { j = 0, part = c.B }
					hits[A.player] = h
				end
				h.j += j
			end
		elseif A.cargo and cg then
			if c.shape.owner.door then c.shape.owner.door.blocked = 0.12 end
			if box == "land" then
				if A == cg.root then self.offroad = true end -- 목이나 꼬리가 길 밖에 걸친 건 괜찮다: 몸통이 떨어져야 추락
			else
				if box.haz and box.haz.hitCargo then hzDv = max(hzDv, box.haz:hitCargo(self)) end
				if box.soft then soft = true end
			end
			touch = true
			if j > best then best, bp = j, c.p end
		end
	end
	if hits then -- 물건에 세게 맞은 사람
		for p, h in hits do
			local r = h.part.v - p.vel
			local sp = mag(r)
			if h.j / P.mass > 1.5 and sp > (if p.grips then 6.2 else 4.2) and self.time - (p.lastKnock or -9) > 1.6 then
				p.lastKnock = self.time
				if p:knock(r.x * 0.45, 2.4, r.z * 0.45, self) then self:emit({ t = "bonk", p = p.idx, v = sp }) end
			end
		end
	end
	if not cg or not v0 then return end
	-- 충격량 = 온몸 운동량이 한 스텝에 바뀐 양 - 중력. 관절끼리 주고받는 힘은 합치면 0이라 바깥 충돌만 남는다.
	local now = self:_momentum(cg)
	local J = if touch then now - v0 + UP * (cg.mass * GRAV * cg.gScale * dt) else zero
	-- 손으로 눌러 대는 힘은 부딪힘이 아니다: 손까지 합쳐서 실제로 속도가 바뀐 만큼만 센다
	local D = if vb then now - vb else zero
	local buf = self.impacts
	table.insert(buf, { J, D })
	if #buf > 4 then table.remove(buf, 1) end
	local sj, sd = zero, zero
	for _, q in buf do
		sj += q[1]
		sd += q[2]
	end
	local sum = mag(sj)
	local dir = if sum > 0 then sj / sum else nil
	self.pressBase += (min(mag(J), cg.mass * GRAV * dt * 3) - self.pressBase) * 0.05
	local dv = if dir then min(sum - 4 * self.pressBase, dot(sd, dir)) / cg.mass else 0
	if soft then dv *= 0.4 end
	if hzDv > 0 then dv = max(dv, hzDv) end
	if dv > 0.9 and self.time - self.hitT > 0.12 then
		local h = self.pend
		if h then
			h.dv, h.dir, h.n = max(dv, h.dv), h.dir or dir, h.n + 1
		else
			self.pend = { dv = dv, at = bp, dir = dir, n = 1 }
		end
	end
	local h = self.pend
	if h and (dv < h.dv * 0.98 or h.n >= 4 or dv <= 0.9) then
		self.pend, self.hitT = nil, self.time
		table.clear(buf)
		self:_impact(h.dv, h.dir, h.at)
	end
end

function Game:_impact(dv: number, dir: vector?, at: vector?)
	local cg = self.cargo
	local pos = at or cg:center()
	if mag(pos - cg:center()) > 5 then pos = cg:center() end
	-- 출렁: 부딪히면 튕겨 나간다
	if cg.adj == "bouncy" and dv > 1.6 and dir and self.phase == "carry" and cg.touched then
		local out = dot(cg.root.v, dir)
		local want = min(cg.bounceV, dv * (0.75 + cg.s * 0.42)) * cg.bounceLeft * (if self.holders > 0 then 0.55 else 1)
		if want > out then
			for _, p in cg.parts do p.v += dir * (want - out) end
		end
		cg.bounceLeft = max(0.12, cg.bounceLeft * (0.52 + cg.s * 0.1))
		self:emit({ t = "bounce", v = want, pos = pos, dir = dir })
	end
	local safe = self.phase ~= "carry" or not cg.active or not cg.touched -- 아무도 손대기 전에는 금이 안 간다
	local tough = cg.tough
	if cg.calm > 0 then tough += cg.flopV + 1.1 end
	if cg.adj == "bouncy" then tough += 0.5 end
	-- 손에 들려 있으면 말랑한 팔이 충격을 받아 준다. 놓쳐서 떨어뜨리면 그대로 다 맞는다.
	local held = self.holders > 0
	if held then tough += 0.75 end
	local over, dmg = dv - tough, 0
	if over > 0 and not safe and not self.follow then
		dmg = min(17 * cg.frag * (if held then 0.62 else 1) * over ^ 1.12 * self.diff.dmg, 52 + (if cg.adj == "fragile" then 9 * cg.s else 0))
	end
	self:emit({ t = "hit", v = dv, pos = pos, dir = dir, dmg = dmg })
	if dmg > 0.8 then
		local was = self.hp
		self.hp = max(0, was - dmg)
		self:emit({ t = "crack", dmg = dmg, hp = self.hp, was = was, pos = pos, dir = dir or UP })
		if self.hp <= 0 then self:_fail("break", pos) end
	end
end

function Game:_fail(kind: string, pos: vector?)
	if self.phase ~= "carry" or self.follow then return end
	local holding = {}
	for _, p in self.players do
		if p.grips then table.insert(holding, p.idx) end
	end
	local c = Culprit.find(kind, self.time, self.slips, holding)
	self.phase, self.phaseT = "ending", 0
	self.streakWas, self.streak = self.streak, 0
	self:_finish({ ok = false, kind = kind, culprit = c, state = KIND[kind], stars = 0 })
	self:emit({ t = "fail", kind = kind, pos = pos or (self.cargo and self.cargo:center()) })
	if kind == "break" then self.clearSoon = true end
end

-- 서버가 판정한 일을 뒤따라 적용한다 (둘이 할 때 클라이언트 쪽). f = 서버에서 일어난 틱
local SIDE = { ready = true, lever = true, reveal = true, go = true, crack = true, fail = true, success = true, receipt = true, rescue = true, leave = true }
local function ids(c) return if c then { c.adv.id, c.adj.id, c.noun.id } else nil end
-- 서버 쪽: 줄로 보낼 수 있는 꼴로 바꾼다 (보낼 일이 아니면 nil)
function Game:wire(e)
	if not SIDE[e.t] then return nil end
	local q = table.clone(e)
	q.f, q.time = self.frame, nil
	if e.combo then q.combo = ids(e.combo) end
	if e.t == "reveal" then q.puller, q.again = self.puller, self.again end
	if (e.t == "fail" or e.t == "success" or e.t == "receipt") and self.result then
		q.result = table.clone(self.result)
		q.result.combo = ids(self.result.combo)
	end
	if e.t == "ready" or e.t == "reveal" then q.streak, q.best = self.streak, self.best end
	return q
end
function Game:unwire(e)
	local r = e.result
	if r and r.combo and r.combo[1] then r.combo = Words.make(r.combo[1], r.combo[2], r.combo[3]) end
	return e
end
function Game:apply(e)
	self:unwire(e)
	local late = max(0, (self.frame - (e.f or self.frame)) * DT)
	local t = e.t
	if t == "ready" or (t == "reveal" and e.again) then
		self.puller, self.round, self.streak, self.best = e.puller, 0, e.streak or 0, e.best or 0
		if e.again then self.combo = Words.make(e.combo[1], e.combo[2], e.combo[3]) end
		self:startRound(e.again)
		self.clock = late
	elseif t == "lever" then
		local p = self:byIdx(self.puller)
		if p then p.leverHold = true end
		self.phase = "ready"
		self:pullLever(Words.make(e.combo[1], e.combo[2], e.combo[3]))
	elseif t == "reveal" then
		self.combo = Words.make(e.combo[1], e.combo[2], e.combo[3])
		if self.phase ~= "reveal" then self:_reveal() end
	elseif t == "go" then
		if self.phase ~= "carry" and self.cargo then
			self.phase, self.runTime = "carry", late
			self.cargo.active = true
			self.cargo.standY = self.cargo.root.pos.y - self.DROP.y
			self:emit({ t = "go" })
		end
	elseif t == "crack" then
		self.hp = e.hp
		self:emit(e)
		return
	elseif t == "fail" then
		self.phase, self.streak, self.result = "ending", 0, e.result
		self:emit({ t = "fail", kind = e.kind, pos = e.pos or (self.cargo and self.cargo:center()) or self.DROP })
		if e.kind == "break" then self.clearSoon = true end
	elseif t == "success" then
		self.phase, self.result, self.streak, self.best, self.hp = "ending", e.result, e.result.streak, e.result.best, e.result.hp
		for _, p in self.players do p.spot, p.there, p.hopT = nil, false, 0 end
		self:emit({ t = "success", stars = e.stars })
	elseif t == "receipt" then
		self.phase, self.result = "receipt", e.result
		for _, p in self.players do self:release(p, "end") end
		self:emit({ t = "receipt", result = e.result })
	elseif t == "rescue" then
		self.rescueT = 2.6
		self:emit(e)
	elseif t == "leave" then
		self:removePlayer(e.p)
		return
	end
	self.phaseT = late
end
function Game:byIdx(i: number)
	for _, p in self.players do
		if p.idx == i then return p end
	end
	return nil
end

function Game:_succeed()
	if self.follow then return end
	self.phase, self.phaseT = "ending", 0
	local mx = 0
	for _, p in self.players do
		p.spot, p.there, p.hopT = nil, false, 0
		mx = max(mx, p.holdTime)
	end
	local stars, label = Culprit.grade(self.hp)
	self.streak += 1
	self.newBest = self.streak > self.best
	self.best = max(self.best, self.streak)
	local lead = {}
	for _, p in self.players do
		if p.holdTime > mx - 0.25 then table.insert(lead, p.idx) end
	end
	self:_finish({ ok = true, kind = "ok", state = label, stars = stars, longest = lead, holdTime = mx })
	self:emit({ t = "success", stars = stars })
	-- 길에서 떨어졌거나 한참 뒤처진 친구도 축하 자리에는 하늘에서 떨어져 끼어든다
	if #self.players > 1 then
		local D, f = self.pad, self.lv.face
		local fx, fz = f[1], f[2]
		local function far(p) return p.state == "gone" or hyp(p.pos.x - D.x, p.pos.z - D.z) > 5 or abs(p.pos.y - 0.9 - D.y) > 2.5 end
		local a, b = self.players[1], self.players[2]
		if far(a) or far(b) then
			local q = if far(a) then b else a
			q.spot = if (if fx ~= 0 then (q.pos.z - D.z) * fx else (q.pos.x - D.x) * -fz) < 0 then -1 else 1
			local o = if q == a then b else a
			o.spot = -q.spot
			for _, p in self.players do
				if far(p) then
					self:release(p, "fall")
					p:teleport({ x = D.x - fx * 0.75 - fz * p.spot * 1.95, y = D.y + 4.2, z = D.z - fz * 0.75 + fx * p.spot * 1.95, yaw = math.atan2(-fx, -fz) })
					self:emit({ t = "late", p = p.idx, pos = p.pos })
				end
			end
		end
	end
end

-- 배달 성공: 물건 양옆으로 비켜서서 화면을 보고 폴짝폴짝 뛴다
local TURN = { cake = 0, glass = 0, fridge = 0.35 }
function Game:_cheer()
	if not (self.result and self.result.ok and (self.phase == "ending" or self.phase == "receipt")) then
		for _, p in self.players do p.cheer = 0 end
		return
	end
	local f, pad = self.lv.face, self.pad
	local fx, fz = f[1], f[2]
	local yawF = math.atan2(-fx, -fz)
	local cg = self.cargo
	if cg then -- 물건도 발판 위에 똑바로 서서 얼굴을 내민다
		cg.active, cg.tied = false, true
		local b, k = cg.root, min(1, self.phaseT * 3) * 0.5
		local function sp(x, m) return clamp(x * 9, -m, m) end
		local ty = pad.y + (cg.standY or 0) + 0.05 + 0.5 * math.sin(min(1, self.phaseT / 0.55) * math.pi)
		local tv, tw = V.qAxis(UP, yawF + (TURN[self.combo.noun.id] or 0.55))
		local ev, ew = V.qMul(tv, tw, -b.qv, b.qw)
		local e = V.capLen(V.qLog(ev, ew), 0.9)
		b.v += (create(sp(pad.x + 0.1 * fx - b.pos.x, 4), sp(ty - b.pos.y, 5), sp(pad.z + 0.1 * fz - b.pos.z, 4)) - b.v) * k
		b.w += (e * 9 - b.w) * k
	end
	local solo = #self.players == 1
	local left = if solo then nil elseif self.players[1].pos.z <= self.players[2].pos.z then self.players[1] else self.players[2]
	for _, p in self.players do
		local inp = p.input
		inp.grab, inp.jump, inp.x, inp.z = false, false, 0, 0
		if p.state ~= "walk" then
			p.cheer = 0
			continue
		end
		p.spot = p.spot or (if solo then (if p.pos.z < pad.z then -1 else 1) elseif p == left then -1 else 1)
		local dx, dz = pad.x - fx * 0.75 - fz * p.spot * 1.95 - p.pos.x, pad.z - fz * 0.75 + fx * p.spot * 1.95 - p.pos.z
		local d = hyp(dx, dz)
		if d > 0.22 and not p.there then
			local k = min(1, d * 1.6 + 0.25)
			inp.x, inp.z = dx / d * k, dz / d * k
			if self.phaseT > 1.6 and self.phase == "ending" then p.there = true end
			continue
		end
		p.there, p.cheer = true, 1
		p.yaw += clamp(wrapPi(yawF - p.spot * 0.42 - p.yaw), -9 * DT, 9 * DT)
		if p.grounded and self.time > (p.hopT or 0) then
			p.hopT = self.time + (if self.phase == "ending" then 0.5 else 1.15) + p.idx * 0.07
			p.body.v += UP * 3.3
			p.jumpCd = 0.16
		end
	end
end

function Game:_finish(r)
	local n, who = 0, {}
	for _, p in self.players do n = max(n, p.slips) end
	for _, p in self.players do
		if p.slips == n then table.insert(who, p.idx) end
	end
	local c = self.cargo and self.cargo:center()
	r.combo, r.time, r.sectionIdx, r.section = self.combo, self.runTime, self.stat.section, self.lv.sections[self.stat.section]
	r.map, r.diff, r.rescued, r.puller, r.hp = self.lv.id, self.diff.id, self.rescued, self.puller, self.hp
	r.wet = c ~= nil and self.lv.water(c.x, c.z) ~= nil
	r.most = if n > 0 then { who = who, n = n } else nil
	r.streak, r.best, r.solo = self.streak, self.best, #self.players == 1
	r.progress = clamp(self.stat.maxS / self.lv.len, 0, 1)
	self.result = r
end

function Game:_flow()
	local t = self.phaseT
	if self.phase == "ready" then
		local p = self.players[self.puller]
		if not p then return end
		p.nearLever = hyp(p.pos.x - self.LEVER.x, p.pos.z - self.LEVER.z) < 2.5
		if p.nearLever and p.input.grab and t > 0.25 then
			p.leverHold = true
			if not self.follow then self:pullLever(self.forced) end
		end
	elseif self.phase == "spin" then
		for i = 0, 2 do
			if self.reel == i and t >= 1.15 + i * 0.75 then
				self.reel += 1
				self:emit({ t = "reel", i = i + 1, combo = self.combo })
			end
		end
		if t > 0.6 then
			for _, p in self.players do p.leverHold = false end
		end
		if t >= 2.95 and not self.follow then self:_reveal() end
	elseif self.phase == "reveal" then
		if t >= 2 and not self.follow then
			self.phase, self.phaseT, self.runTime = "carry", 0, 0
			self.cargo.active = true
			self.cargo.standY = self.cargo.root.pos.y - self.DROP.y
			self:emit({ t = "go" })
		end
	elseif self.phase == "carry" then
		self.runTime += DT
		local all = true
		for _, p in self.players do
			if p.grips then p.holdTime += DT end
			if not p.input.giveup then all = false end
		end
		-- 다 같이 포기 2초
		if all then
			self.giveUp += DT
			if self.giveUp >= 2 then self:_fail("giveup") end
		else
			self.giveUp = max(0, self.giveUp - DT * 3)
		end
	elseif self.phase == "ending" then
		local r = self.result
		if not self.follow and t >= (if r.ok then 3.0 elseif r.kind == "break" then 1.9 elseif r.kind == "giveup" then 0.5 else 1.7) then
			self.phase, self.phaseT = "receipt", 0
			for _, p in self.players do self:release(p, "end") end
			self:emit({ t = "receipt", result = r })
		end
	end
end

function Game:_after()
	local lv, cg = self.lv, self.cargo
	for _, p in self.players do
		local b = p.body
		p.pos, p.vel = b.pos, b.v
		local t = p.pos
		local s, d, y = lv:project(t.x, t.z)
		p.s = s
		if p.state == "gone" then
			p.goneT += DT
			if not p.dipped and t.y < 0.35 and p.goneWater then
				p.dipped = true
				self:emit({ t = "dip", p = p.idx, pos = t })
			end
			if p.goneT > 2 then
				local sp = lv.respawn[p.checkpoint]
				for _, q in self.players do
					if q ~= p and mag(q.pos - create(sp.x, sp.y + 0.9, sp.z)) < 0.9 then sp = { x = sp.x + 0.5, y = sp.y, z = sp.z + 0.8, yaw = sp.yaw } end
				end
				p:teleport(sp)
				self:emit({ t = "respawn", p = p.idx })
			elseif t.y < -3 then -- 사라지는 동안엔 계속 떨어지게 두고 물에 닿으면 멈춘다
				b.v, b.pos = zero, create(t.x, -3, t.z)
				Phys.refresh(b)
				p.pos = b.pos
			end
			continue
		end
		if p.grounded and d < 3.4 and abs(t.y - 0.9 - y) < 1.6 then p.checkpoint = max(p.checkpoint, lv:section(s)) end
		if t.y < y - 2.6 or t.y < lv.killY then
			local wet = lv.water(t.x, t.z) ~= nil
			self:release(p, "fall")
			p.state, p.stateT, p.goneT, p.goneY, p.dipped, p.goneWater = "gone", 0, 0, t.y, false, wet
			self:emit({ t = "playerFall", p = p.idx, water = wet })
		end
	end
	if self.clearSoon then
		self.clearSoon = false
		self:emit({ t = "shatter", pose = self:pose() })
		self:_clearCargo()
		return
	end
	if not cg or not self.cargo then return end
	local c = cg:center()
	local s, d, y = lv:project(c.x, c.z)
	self.cargoS = s
	if self.phase == "carry" then
		if d < 4 then
			self.stat.section = lv:section(s)
			self.stat.maxS = max(self.stat.maxS, s)
		end
		if not cg.touched and cg.adj == "bouncy" then
			for _, p in cg.parts do
				if p.v.y > 0 then p.v *= create(0.97, 0.94, 0.97) end
			end
		end
		if self.holders > 0 then
			self.floatT = 0
			cg.bounceLeft = min(1, cg.bounceLeft + DT * 0.6)
		end
		-- 승천
		if cg.lift > 0 and self.holders == 0 and not cg.tied then
			self.floatT += DT
			if c.y > y + 6.2 or (self.floatT > 5 and c.y > y + 4) then return self:_fail("ascend") end
		end
		-- 추락
		if c.y < y - 1.7 or self.offroad then
			self.offroad = false
			if self.rescues > 0 then return self:_rescue() end
			return self:_fail("fall")
		end
		if self.rescueT > 0 then self:_float(cg) end
		-- 배달 발판
		local pad = self.pad
		if hyp(c.x - pad.x, c.z - pad.z) < pad.r + 0.25 and c.y < pad.y + 3.4 then
			if self.padT == 0 then self:emit({ t = "pad" }) end
			local was = floor(self.padT)
			self.padT += DT
			local k = floor(self.padT)
			if k > was and k < 3 then self:emit({ t = "padTick", k = k }) end
		else
			self.padT = max(0, self.padT - DT * 1.5)
		end
		if self.padT >= 3 then self:_succeed() end
	elseif self.phase == "ending" and not self.result.ok and self.result.kind == "fall" then
		local wet = lv.water(c.x, c.z) ~= nil
		if self.offroad and not self.offHit then
			self.offHit = true
			if not (wet and c.y < 1.5) then
				self:emit({ t = "shatter", pose = self:pose() })
				self:_clearCargo()
			end
		end
		if self.cargo and wet and c.y < 0.3 and not self.splashed then
			self.splashed = true
			self:emit({ t = "splash", pos = c })
		end
	end
	self.offroad = false
	if self.phase ~= "ending" then self.offHit, self.splashed = false, false end
	-- 문짝에 맞음
	if self.cargo then
		for _, d in cg.doors do
			if d.w <= 2.4 or d.hitCd > 0 then continue end
			for _, p in self.players do
				if p.state ~= "walk" or (p.grips and d.w < 4.6) then continue end -- 물건을 쥔 사람은 세게 열릴 때만 맞는다
				local q = Phys.toLocal(cg.root, p.pos)
				if q.y < -0.2 or q.y > 2.4 then continue end
				local x, z = (q.x - d.hinge.x) * -d.side, q.z - d.hinge.z
				local r = hyp(x, z)
				if r < 1.15 and r > 0.2 and abs(math.atan2(z, x) - d.a) < 0.42 then
					d.hitCd = 1
					d.w *= 0.4
					local f = cg.root.Z
					self:emit({ t = "doorHit", p = p.idx })
					p:knock(f.x * 4.4, 2.6, f.z * 4.4, self)
				end
			end
		end
	end
end

-- 순한맛: 떨어진 물건을 풍선이 한 번 건져 준다
function Game:_rescue()
	if self.follow then return end
	self.rescues -= 1
	self.rescued += 1
	self.rescueT = 2.6
	local cg, sp = self.cargo, self.lv.respawn[self.stat.section]
	local off = create(sp.x, sp.y + 4.2, sp.z) - cg.root.pos
	for _, p in self.players do self:release(p, "fall") end
	for _, p in cg.parts do
		p.pos += off
		p.v, p.w = zero, zero
		Phys.refresh(p)
	end
	table.clear(self.impacts)
	self.pend = nil
	self:emit({ t = "rescue", pos = create(sp.x, sp.y + 4, sp.z), section = self.stat.section })
end
function Game:_float(cg)
	self.rescueT = if self.holders > 0 then 0 else self.rescueT - DT
	self.hitT, self.pend = self.time, nil
	for _, p in cg.parts do
		p.v = create(p.v.x * 0.9, max(p.v.y, -1.9), p.v.z * 0.9)
		p.w *= 0.9
	end
end

function Game:pose()
	local out = {}
	for i, p in self.cargo.parts do out[i] = { name = p.name, p = p.pos, qv = p.qv, qw = p.qw, v = p.v, w = p.w } end
	return out
end

return Game
