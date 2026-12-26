--!nonstrict
--!native
--!optimize 2
-- 흐물이. 다리는 믿을 수 있고 팔은 고무줄이다.
local V = require("./Vec")
local Phys = require("./Phys")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local clamp, max, min, abs, hyp, wrapPi = math.clamp, math.max, math.min, math.abs, V.hyp, V.wrapPi
local zero, UP, GRAV = vector.zero, V.up, 18

local P = {
	mass = 50, r = 0.34, half = 0.26, ride = 0.3,
	walk = 3.35, jumpV = 4.75, jumpCarryV = 3.75,
	cap = 62 * GRAV, -- 한 명이 들 수 있는 힘
	reach = 0.62, -- 잡은 손이 놓이는 앞쪽 거리
	armMax = 1.42, armSnap = 2.35, slipTime = 0.5,
}
local REST = P.half + P.r + P.ride
local INERTIA = create(5.4, 2.6, 5.4)

local Runner = {}
Runner.__index = Runner
Runner.P = P

function Runner.new(phys, idx: number, sp)
	local self: any = setmetatable({ phys = phys, idx = idx }, Runner)
	self.pos = create(sp.x, sp.y + 0.9, sp.z)
	self.vel = zero
	self.body = { player = self, uid = idx, r = P.r, half = P.half, pos = self.pos, v = zero, fr = 0, locked = true, ad = 1.2, shapes = {} }
	Phys.setMass(self.body, P.mass, zero, INERTIA)
	phys:addBody(self.body)
	self.yaw = sp.yaw
	self.input = { x = 0, z = 0, jump = false, grab = false, giveup = false }
	self.grounded, self.groundY, self.groundN = true, sp.y, UP
	self.air, self.jumpBuf, self.jumpCd = 0, 0, 0
	self.state, self.stateT = "walk", 0
	self.tiltV, self.tiltW = zero, 1
	self.grips, self.grabCd = nil, 0
	self.stretch, self.stretchT, self.wet, self.jamT, self.heaveT, self.heaveSide, self.heave, self.hangT, self.loose = 0, 0, 0, 0, 0, 1, 0, 0, 0
	self.checkpoint, self.slips, self.holdTime, self.speedK = 1, 0, 0, 1
	self.groundVel, self.leverHold, self.stepPhase, self.lastJump = zero, false, 0, false
	self.load, self.hoverK, self.wish, self.wishX, self.wishZ = 0, 0, 0, 0, 0
	self.goneT, self.s, self.cheer = 0, 0, 0
	self.gripCenter = self.pos
	return self
end

local function stand(b)
	b.locked, b.w, b.qv, b.qw = true, zero, zero, 1
	Phys.refresh(b)
end

function Runner:teleport(sp)
	local b = self.body
	self.pos = create(sp.x, sp.y + 0.9, sp.z)
	b.pos, b.v = self.pos, zero
	stand(b)
	b.flat, b.fr = false, 0
	self.yaw, self.vel, self.state, self.stateT = sp.yaw, zero, "walk", 0
	self.tiltV, self.tiltW = zero, 1
	self.grounded, self.stretch, self.stretchT, self.jumpBuf, self.teleported = true, 0, 0, 0, true
end

function Runner:knock(vx: number, vy: number, vz: number, game): boolean
	if self.state ~= "walk" then return false end
	game:release(self, "fall")
	self.state, self.stateT = "down", 0
	local b = self.body
	b.locked = false
	b.v = create(b.v.x * 0.5 + vx, max(b.v.y, 0) + vy, b.v.z * 0.5 + vz)
	local h = hyp(vx, vz)
	local dx, dz = math.sin(self.yaw), math.cos(self.yaw)
	if h > 0.3 then dx, dz = vx / h, vz / h end
	b.w = create(dz * 7.5, 0, -dx * 7.5)
	b.fr = 0.8
	return true
end

function Runner:flatten(dur: number)
	local b = self.body
	stand(b)
	self.tiltV, self.tiltW = zero, 1
	self.state, self.stateT, self.flatT, self.stretch, self.jumpBuf = "flat", 0, dur, 0, 0
	b.fr, b.flat = 0, true
end

function Runner:_probe(game)
	local maxLen, m = REST + 0.34, if self.grips then 0.17 else 0.2
	local cargo = if not self.grips and game.cargo then game.cargo.parts else nil
	local best, bn, bb, bo = 1e9, UP, nil, nil
	self.phys:aim(self.pos, maxLen)
	for i = 1, 5 do
		local o = self.pos + create(if i == 2 then m elseif i == 3 then -m else 0, 0, if i == 4 then m elseif i == 5 then -m else 0)
		local d, n, b, body = self.phys:castDown(o, maxLen, cargo)
		if d and d < best and d > 0.05 then best, bn, bb, bo = d, n, b, body end
	end
	if best > 1e8 then return nil end
	return best, bn, bb, bo
end

function Runner:update(dt: number, game)
	local b, inp = self.body, self.input
	local v = b.v
	self.pos, self.vel = b.pos, v
	self.stateT += dt
	self.grabCd, self.jumpCd = max(0, self.grabCd - dt), max(0, self.jumpCd - dt)
	if self.state == "gone" then return end
	if self.state == "flat" then -- 납작: 눌린 채로 있다가 볼록 되살아난다
		b.v = create(v.x * 0.8, min(v.y, 0), v.z * 0.8)
		if self.stateT > self.flatT then
			self.state, self.stateT = "walk", 0
			b.flat, b.v = false, create(0, 2.6, 0)
			game:emit({ t = "unflat", p = self.idx })
		end
		return
	end
	if self.state == "down" then
		self.tiltV, self.tiltW = b.qv, b.qw
		if self.stateT > 1.05 and (abs(v.y) < 1.5 or self.stateT > 2.2) then
			stand(b)
			b.fr = 0
			self.state, self.stateT = "walk", 0
			game:emit({ t = "getup", p = self.idx })
		else
			return
		end
	end
	-- 일어나는 동안 몸을 세운다
	if self.tiltW < 0.99999 then
		self.tiltV, self.tiltW = V.qSlerp(self.tiltV, self.tiltW, zero, 1, 1 - math.exp(-dt * 11))
	end

	-- 발밑 살피기
	local under, carry = nil, self.grips ~= nil
	local d, n, gb, body
	if self.jumpCd <= 0 then d, n, gb, body = self:_probe(game) end
	local wasAir, vy0 = not self.grounded, v.y
	-- 자기가 든 물건을 밟고 서 있으면 들어 올릴 수 없다 (제 발판을 제가 드는 꼴)
	self.groundCargo = false
	if carry then
		self.phys:aim(self.pos, P.half + P.r + 0.1)
		local _, _, _, on = self.phys:castDown(self.pos, P.half + P.r + 0.1, game.cargo.parts)
		self.groundCargo = on ~= nil
	end
	if d and d < REST + (if self.grounded then 0.3 else 0.02) and n.y > 0.5 then
		self.grounded, self.groundY, self.groundN = true, self.pos.y - d, n
		local isBox = type(gb) == "table"
		if body then
			self.groundVel, self.groundCargo, under = body.v, true, body
		elseif isBox and gb.mover then
			self.groundVel = gb.mover.v
			if gb.haz and gb.haz.stepOn then gb.haz:stepOn(self, gb, if wasAir then max(0, -vy0) else 0) end
		else
			self.groundVel = zero
		end
		self.ice = isBox and gb.ice or false
		self.ground = if isBox then gb.tag else gb
		if wasAir then
			game:emit({ t = "land", p = self.idx, v = -vy0 })
			if vy0 < -9.5 then
				self:knock(v.x * 0.3, 1.2, v.z * 0.3, game)
				return
			end
		end
		self.air = 0
		-- 다리 스프링
		local err, w, z = d - REST, 21, 0.72
		local ay = clamp(GRAV - w * w * err - 2 * z * w * (v.y - self.groundVel.y), -14, 95)
		b.v += create(0, ay * dt, 0)
		if body and not carry then Phys.impulseAt(body, create(0, -min(ay * P.mass * dt, 7), 0), self.pos) end
	else
		self.grounded = false
		self.air += dt
		self.groundVel *= math.exp(-dt * 0.5)
	end

	-- 걷기
	local il = hyp(inp.x, inp.z)
	local k = if il > 1 then 1 / il else 1
	local sp = P.walk * self.speedK
	if not self.grounded then sp = max(sp, if carry then 2.75 else P.walk) end
	local tx, tz = inp.x * k * sp + self.groundVel.x, inp.z * k * sp + self.groundVel.z
	local acc = if self.grounded then (if self.ice then (if carry then 9.5 else 11) elseif carry then 30 else 42) else 15
	local dx, dz = (tx - v.x) / 0.07, (tz - v.z) / 0.07
	local dl = hyp(dx, dz)
	if dl > acc then
		dx *= acc / dl
		dz *= acc / dl
	end
	b.v += create(dx * dt, 0, dz * dt)
	-- 물건을 밟고 선 채로 그 물건을 밀면 제자리여야 한다 (발이 디디는 힘을 물건에 되돌려 준다)
	if under and not carry then under.v -= create(dx, 0, dz) * (P.mass * dt * under.im) end
	-- 얼음 비탈은 가만히 서 있어도 주르륵 미끄러진다
	if self.grounded and self.ice and self.groundN.y < 0.999 then
		local k2 = GRAV * 0.62 * dt * self.groundN.y
		b.v += create(self.groundN.x * k2, 0, self.groundN.z * k2)
	end
	self.wish, self.wishX, self.wishZ = il * k, inp.x * k, inp.z * k

	-- 방향
	local hv = hyp(v.x - self.groundVel.x, v.z - self.groundVel.z)
	if carry then
		local c = self.gripCenter
		local toG = math.atan2(c.x - self.pos.x, c.z - self.pos.z)
		local target = toG
		-- 혼자 들고 걸으면 가는 쪽으로 물건을 돌려 앞세운다
		if game.holders == 1 and not game.dragging and self.wish > 0.2 then
			target = toG + clamp(wrapPi(math.atan2(self.wishX, self.wishZ) - toG), -0.75, 0.75)
		end
		self.yaw += clamp(wrapPi(target - self.yaw), -5 * dt, 5 * dt)
	elseif self.wish > 0.1 then
		local m = math.atan2(self.wishX, self.wishZ)
		if inp.grab and game.cargo then
			local nd, na = game:nearCargo(self)
			if nd < 1.5 and abs(wrapPi(na - m)) < 1.2 then m = na end
		end
		self.yaw += clamp(wrapPi(m - self.yaw), -13 * dt, 13 * dt)
	elseif inp.grab and game.cargo then
		local nd, na = game:nearCargo(self)
		if nd < 1.6 then self.yaw += clamp(wrapPi(na - self.yaw), -8 * dt, 8 * dt) end
	end
	self.yaw = wrapPi(self.yaw)
	if self.grounded and hv > 0.4 then
		local before = math.floor(self.stepPhase)
		self.stepPhase += hv * dt * 1.02 / 0.92 + dt * 0.35
		if math.floor(self.stepPhase) ~= before then game:emit({ t = "step", p = self.idx, foot = before % 2, v = hv }) end
	end

	-- 영차: 물건이 걸린 채로 계속 밀면 좌우로 들썩이며 빼낸다
	if carry and self.wish > 0.5 and self.grounded then
		local cv, ux, uz = game.cargo.root.v, self.wishX / self.wish, self.wishZ / self.wish
		local go = max(cv.x * ux + cv.z * uz, (v.x - self.groundVel.x) * ux + (v.z - self.groundVel.z) * uz)
		self.jamT = if go < 0.3 then min(1.3, self.jamT + dt) else max(0, self.jamT - dt * (if go > 0.8 then 6 else 1.2))
	else
		self.jamT = 0
	end
	if self.heaveT > 0 then
		self.heaveT -= dt
	elseif self.jamT > 0.9 then
		self.heaveT, self.heaveSide = 0.8, -self.heaveSide
		game:emit({ t = "heave", p = self.idx, side = self.heaveSide })
	end
	self.heave = if self.heaveT > 0.45 then math.sin((0.8 - self.heaveT) / 0.35 * math.pi) else 0

	-- 구멍에 끼어 매달렸을 때: 뛸 수 있고, 걸으려 하면 1초 뒤 스스로 버둥거려 나온다
	self.hangT = if not self.grounded and abs(v.y) < 0.6 then self.hangT + dt else 0
	if self.hangT > 0.9 and self.wish > 0.3 then self.jumpBuf, self.hangT = 0.1, 0.5 end

	-- 점프
	if inp.jump and not self.lastJump then self.jumpBuf = 0.13 end
	self.lastJump = inp.jump
	self.jumpBuf = max(0, self.jumpBuf - dt)
	if self.jumpBuf > 0 and (self.grounded or self.air < 0.09 or self.hangT > 0.35) and self.jumpCd <= 0 then
		-- 다리는 믿을 만하다: 뭘 들고 있든 뛰면 가려던 쪽으로 제대로 뛴다
		local vx, vz = v.x, v.z
		if carry and self.wish > 0.15 then
			local ux, uz = self.wishX / self.wish, self.wishZ / self.wish
			local need = max(0, 2.9 * min(1, self.wish * 1.3) - (vx * ux + vz * uz))
			vx += ux * need
			vz += uz * need
		end
		b.v = create(vx, max(0, self.groundVel.y) + (if carry then P.jumpCarryV else P.jumpV), vz)
		self.jumpBuf, self.jumpCd, self.grounded, self.air = 0, 0.18, false, 0.2
		game:emit({ t = "jump", p = self.idx, carry = carry })
	end
end

-- 손 찾기: 가슴 앞을 더듬어 제일 가까운 겉면을 잡는다
function Runner:tryGrab(game): boolean
	local cg = game.cargo
	if not cg or self.grabCd > 0 or self.state ~= "walk" then return false end
	local f = create(math.sin(self.yaw), 0, math.cos(self.yaw))
	local s = create(f.z, 0, -f.x)
	if mag(cg.root.com - self.pos) > 6 then return false end
	local bo, bp, bd = nil, nil, 0.56
	for _, h in { -0.1, -0.5, 0.35 } do
		local a = self.pos + f * 0.42 + UP * h
		for _, o in cg.cols do
			local p, inside = Phys.closest(o.part, o.shape, a, true)
			-- 뜨는 물건은 팔 끝보다 몸통부터 잡는다
			local d = (if inside then 0 else mag(p - a)) + (if h == -0.1 then 0 else 0.08) - (o.grip - 1) * 0.1 - (if cg.lift > 0 and #cg.limbs > 0 and o.part == cg.root then 0.35 else 0)
			if d < bd then bd, bo, bp = d, o, p end
		end
	end
	if not bo then return false end
	local feet = self.pos.y - REST
	self.grips = {}
	for i, side in { 1, -1 } do
		local p = Phys.closest(bo.part, bo.shape, bp + s * (side * 0.27), false)
		if mag(p - bp) > 0.5 then p = bp end
		self.grips[i] = { side = side, owner = bo, l = cg:toLocal(bo, p), world = p, f = 0 }
	end
	self.gripCenter, self.gripQ = bp, bo.grip
	-- 바닥에서 한 뼘 뜰 만큼 든다. 높은 데를 잡았으면 팔도 높이 올라간다.
	local low, base = bp.y, create(bp.x, feet - 4, bp.z)
	for _, o in cg.cols do low = min(low, (Phys.closest(o.part, o.shape, base, true)).y) end
	self.liftH = clamp(bp.y - max(low, feet - 0.5) + (if cg.lift > 0 then 0.03 else 0.42), 1.0, 1.72)
	self.liftK = 0 -- 들어 올리는 중
	local yv, yw = V.qAxis(UP, self.yaw)
	self.relV, self.relW = V.qMul(-yv, yw, bo.part.qv, bo.part.qw)
	self.stretch, self.stretchT, self.wet, self.loose, self.pvx, self.pvz = 0, 0, 0, 0, nil, nil
	game:emit({ t = "grab", p = self.idx, pos = bp })
	return true
end

-- 손 힘 적용 (서브스텝마다)
function Runner:applyGrips(dt: number, game)
	local cg, n = game.cargo, game.holders
	self.liftK = min(1, self.liftK + dt * (if cg.lift > 0 then 12 else 2.6))
	local f = create(math.sin(self.yaw), 0, math.cos(self.yaw))
	local s = create(f.z, 0, -f.x)
	local pulls = cg.lift > 0 and not cg.tied
	local pullF = if pulls then cg:liftForce(n) else 0
	local feet, cMass = self.pos.y - REST, max(cg.mass * cg.gScale, cg.mass * 0.35)
	local share = max(cMass / n / 2, pullF / (n * 2 * 156 * 0.08))
	local over = clamp(cg.mass * cg.gScale * GRAV / (P.cap * n), 0, 3)
	local up, down, hz = if self.groundCargo then 0 else P.cap / 2, P.mass * GRAV * 0.8, P.cap * 0.62
	local e = self.liftK * self.liftK * (3 - 2 * self.liftK)
	local vT = create(self.vel.x, self.vel.y * 0.5, self.vel.z)
	local F, c, far = zero, zero, 0
	local shoulder = self.pos + UP * 0.22
	for _, gr in self.grips do
		local p = cg:toWorld(gr.owner, gr.l)
		gr.world = p
		local ty = feet + self.liftH * e + (1 - e) * (p.y - feet)
		cg.handY = ty
		if over > 1.02 then ty = min(ty, feet + 0.75) end
		local t = self.pos + f * P.reach + s * (gr.side * 0.27)
		t = create(t.x, ty, t.z)
		if self.heave > 0 then
			t += create(self.wishX * 0.25 - self.wishZ * self.heaveSide * 0.3, 0.3, self.wishZ * 0.25 + self.wishX * self.heaveSide * 0.3) * self.heave
		end
		local j = cg:pullPoint(gr.owner.part, p, t, vT, share, 12.5, 0.95, up, down, hz, dt)
		F -= j
		gr.f = mag(j) / dt
		c += p * 0.5
		far = max(far, mag(shoulder - p))
	end
	self.gripCenter = c
	if self.heave > 0 and not self.groundCargo then
		local m, ux, uz, sd = cg.mass * cg.gScale / n * self.heave * dt, self.wishX, self.wishZ, self.heaveSide
		Phys.impulseAt(cg.root, create((ux * 7 - uz * sd * 6) * m, (if cg.lift > 0 then 0 elseif over > 1.02 then GRAV * 1.12 else 8) * m, (uz * 7 + ux * sd * 6) * m), c)
	end
	-- 반작용: 옆으로는 끌려가고, 아래로 눌리는 건 다리가 버틴다
	local b = self.body
	local lift, rk = max(0, F.y), if self.grounded then 0.8 else 0.28
	b.v += create(F.x * rk, lift, F.z * rk) * b.im
	self.hoverK += (clamp(lift / dt / (P.mass * GRAV), 0, 1.4) - self.hoverK) * min(1, dt * 8)
	self.load = clamp(-F.y / dt / P.cap, 0, 1.2)
	-- 손목 힘: 혼자면 물건을 거의 수평으로, 둘이면 살짝만
	local part = self.grips[1].owner.part
	local cen = cg:center()
	local arm = hyp(cen.x - c.x, cen.z - c.z)
	if over < 1.02 and not self.groundCargo then
		local qv, qw = V.qAxis(UP, self.yaw)
		qv, qw = V.qMul(qv, qw, self.relV, self.relW) -- 목표
		if self.heave > 0 then -- 앞쪽을 들어 올리며 비튼다
			local h = create(-self.wishZ, 0, self.wishX)
			if mag(h) > 1e-3 then
				local av, aw = V.qAxis(vector.normalize(h), 0.32 * self.heave)
				qv, qw = V.qMul(av, aw, qv, qw)
			end
			local av, aw = V.qAxis(UP, 0.35 * self.heave * self.heaveSide)
			qv, qw = V.qMul(av, aw, qv, qw)
		end
		local ev, ew = V.qMul(part.qv, part.qw, -qv, qw)
		ev = if ew < 0 then ev * -2 else ev * 2
		local maxT = max(cg.mass * cg.gScale * GRAV, pullF) * (if n == 1 then (if game.soloRules then 1.08 else 0.5) * max(0.35, arm) else 0.16) * (1 + self.heave) + 12
		local I, W, w = max(cg.mass * 0.55, min(pullF * 0.027, part.I.x * 3.4)) / n, if n == 1 then 9 else 6, part.w
		local t = create(-(W * W * ev.x + 1.6 * W * w.x) * I, -(W * W * ev.y * 0.5 + 1.2 * W * w.y) * I, -(W * W * ev.z + 1.6 * W * w.z) * I)
		t = V.capLen(t, maxT)
		if part ~= cg.root then t = V.capLen(t, part.I.x * 60) end
		Phys.torque(part, t * dt)
	end
	-- 팔 늘어남과 미끄러짐
	local fr, slippery = self.gripQ, if cg.adj == "slippery" then cg.s else 0
	local armMax = P.armMax - (1 - fr) * 0.22 - slippery * 0.05
	self.stretch = clamp((far - 0.95) / (armMax - 0.95), 0, 2)
	self.stretchT = if far > armMax then self.stretchT + dt else max(0, self.stretchT - dt * 2)
	-- 팔딱거리는 물건: 튀는 순간 걷고 있으면 손이 헐거워진다. 멈추면 다시 고쳐 쥔다.
	if self.loose > 0 then
		self.loose = max(0, self.loose - dt * (if self.wish > 0.35 then 0.22 else 1.3))
		self.stretch = max(self.stretch, self.loose)
		if self.loose >= 1 then
			self.loose = 0
			return game:release(self, "slip")
		end
	end
	if far > P.armSnap or self.stretchT > P.slipTime * (0.55 + 0.45 * fr) then return game:release(self, "slip") end
	if slippery > 0 or fr < 1 then
		-- 급하게 당기거나 방향을 확 틀면 손이 미끄러진다
		local px, pz = self.pvx or self.vel.x, self.pvz or self.vel.z
		local ax, az = self.vel.x - px, self.vel.z - pz
		self.pvx, self.pvz = px + ax * min(1, dt * 6), pz + az * min(1, dt * 6)
		local jerk, pull = hyp(ax, az), hyp(F.x, F.z) / dt / (cMass * GRAV + 60)
		local tol = 2.35 - slippery * 0.62 + (if fr < 1 then 0.35 else 0)
		local rate = (jerk / tol - 1) * 2.6 + max(0, pull - 1.5) * 1.3
		self.wet = clamp(self.wet + (if rate > 0 then rate * dt * (1 + slippery) * (if self.grounded then 1 else 0.45) else -dt * 0.9), 0, 1)
		if self.wet >= 1 then return game:release(self, "slip") end
	end
	return false
end

return Runner
