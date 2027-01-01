--!nonstrict
--!native
--!optimize 2
-- 달리는 흐물이. 사람과 컴퓨터 선수가 똑같은 몸을 쓴다: 달리기, 점프, 몸 날리기, 던지기, 가로채기.
-- 몸은 세워 둔 알약 하나이고, 다리는 용수철이라 작은 턱은 저절로 넘는다.
-- sim = true 인 선수만 여기서 움직인다. 남의 선수는 통신으로 자리를 받아 온다(Link).
local V = require("../sim/Vec")
local S = require("./Shapes")
local Item = require("./Item")
local Rigid = require("./Rigid")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local sin, cos, max, min, abs, sqrt, exp, floor = math.sin, math.cos, math.max, math.min, math.abs, math.sqrt, math.exp, math.floor
local clamp, wrapPi, hyp = V.clamp, V.wrapPi, V.hyp
local dist, down = S.dist, S.down
local zero, UP = vector.zero, create(0, 1, 0)

local Runner = {}
Runner.__index = Runner
local P = { r = 0.34, half = 0.26, ride = 0.3, run = 6.5, acc = 46, air = 17, wet = 7.5 }
Runner.P = P
local REST = P.r + P.half + P.ride -- 서 있을 때 발밑에서 몸 가운데까지
local TIMERS = { "jumpCd", "actCd", "pickCd", "hitCd", "stun", "guard", "safe", "shoveT", "jumpBuf", "throwT", "reachT" }

function Runner.new(race, idx, info)
	local self = setmetatable({
		race = race, idx = idx, info = info, name = info.name, human = info.human == true, sim = info.sim ~= false, combo = info.combo,
		input = { x = 0, z = 0, jump = false, act = false }, pj = false, pa = false,
		pos = create(0, 5, 0), v = zero, vel = zero, pv = zero, yaw = 0, tv = zero, tw = 1,
		groundVel = zero, groundN = UP, L = { x = 0, y = 0, z = 0, i = 1, s = 0 },
		parcel = nil, cp = 1, place = 0, time = 0, out = false, falls = 0, hits = 0, steals = 0, best = 0, stepPhase = race.R() * 2, grounded = true,
		-- 나자빠졌을 때의 몸
		rb = { pos = zero, vel = zero, ang = zero, qv = zero, qw = 1, pts = { create(0, -P.half, 0), zero, create(0, P.half, 0) }, pr = P.r, R = P.r + P.half, inv = create(12, 20, 12), e = 0, mu = 0.75 },
	}, Runner)
	self:reset()
	return self
end
function Runner:reset()
	for _, k in TIMERS do self[k] = 0 end
	self.state, self.stateT, self.air, self.ground, self.diving, self.slideK, self.propT, self.bellyT = "run", 0, 0, nil, false, 0, 0, 0
	self.jumped, self.wet, self.gap = false, false, 9
end
function Runner:put(p, yaw)
	self.pos, self.v, self.vel, self.pv = p + create(0, REST, 0), zero, zero, zero
	self.tv, self.tw, self.yaw = zero, 1, yaw
	self:reset()
	self.warp = true -- 화면은 사이를 잇지 말고 바로 옮긴다
end
function Runner:item() return if self.parcel then self.parcel.it else Item.BARE end
function Runner:face() return create(sin(self.yaw), 0, cos(self.yaw)) end

-- 물건이 손을 떠난다
function Runner:_let(pos, vel, spin, hot, why)
	local c = self.parcel
	self.parcel = nil
	c:loose(pos, vel, spin, hot)
	self.race:send("loose", self, c, pos, vel, spin, hot, why)
end
function Runner:drop(why, vx, vz)
	if not self.parcel then return end
	local R, v, f = self.race.R, self.v, self:face()
	self:_let(self.pos + f * 0.2 + create(0, 1.15, 0), create(v.x * 0.55 + (vx or 0) + (R() - 0.5) * 1.6, max(0, v.y * 0.4) + 2.4, v.z * 0.55 + (vz or 0) + (R() - 0.5) * 1.6), create((R() - 0.5) * 7, (R() - 0.5) * 5, (R() - 0.5) * 7), 0, why)
	self.pickCd = if why == "slip" then 0.5 else 0.25
	self.race:emit({ t = "drop", p = self.idx, why = why, pos = self.pos })
end
-- 맞아서 나자빠진다
function Runner:knock(vx, vy, vz, why, by)
	local st = self.state
	if st == "down" or st == "flat" or st == "done" or st == "splash" or self.safe > 0 then return false end
	local k = self:item().tough
	vx, vz = vx * k, vz * k
	local v, p = self.v, hyp(vx, vz)
	if self.parcel then self:drop("hit", vx * 0.3, vz * 0.3) end
	self.state, self.stateT, self.diving = "down", 0, false
	self.hits += 1
	self.v = create(v.x * 0.25 + vx, max(v.y * 0.3, 0) + vy, v.z * 0.25 + vz)
	local dx, dz = -sin(self.yaw), -cos(self.yaw)
	if p > 0.3 then dx, dz = vx / p, vz / p end
	local w = clamp(4 + p * 0.9, 5, 12)
	self.rb.ang = create(dz * w, (self.race.R() - 0.5) * 5, -dx * w)
	self.rb.qv, self.rb.qw = self.tv, self.tw
	self.race:emit({ t = "knock", p = self.idx, why = why, by = by and by.idx, v = p, pos = self.pos })
	return true
end
function Runner:flatten()
	if self.state == "flat" or self.state == "done" or self.safe > 0 then return end
	if self.parcel then self:drop("hit", (self.race.R() - 0.5) * 3, -3) end
	self.tv, self.tw = zero, 1
	self.state, self.stateT, self.diving = "flat", 0, false
	self.hits += 1
	local v = self.v
	self.v = create(v.x * 0.1, min(0, v.y), v.z * 0.1)
	self.race:emit({ t = "flat", p = self.idx, pos = self.pos })
end
function Runner:shove(d, k)
	local v = self.v
	self.v = create(v.x + cos(self.yaw) * d * k, if self.grounded then max(v.y, 1.6) else v.y, v.z - sin(self.yaw) * d * k)
	self.shoveT = 0.3
end
function Runner:stagger(t) self.stun = max(self.stun, t) end

function Runner:throwIt()
	local it, f = self.parcel.it, self:face()
	local u = 5.4 * sqrt(it.grav) * (0.6 + 0.4 * it.throwK)
	local vel = f * 9.6 * it.throwK + create(self.vel.x * 0.55, u + max(0, self.vel.y * 0.3), self.vel.z * 0.55)
	self:_let(self.pos + f * 0.55 + create(0, 1.2, 0), vel, create(f.z * 5, 0, -f.x * 5), 0.9, "throw")
	self.pickCd, self.actCd, self.throwT = 0.55, 0.5, 0.3
	self.race:emit({ t = "throw", p = self.idx, pos = self.pos })
end
-- 빈손일 때: 앞에 있는 사람의 물건을 가로챈다
function Runner:snatch()
	self.actCd, self.reachT = 0.55, 0.32
	local o = self.race:victim(self, 1.65, 1.1, 0.25)
	self.race:emit({ t = "reach", p = self.idx, ok = o ~= nil })
	if o then self.race:steal(self, o) end
end

local EMPTY = { x = 0, z = 0, jump = false, act = false }
function Runner:step(dt)
	local r = self.race
	local v = self.v
	self.pv, self.vel = self.vel, v
	self.stateT += dt
	for _, k in TIMERS do
		local q = self[k]
		if q > 0 then self[k] = max(0, q - dt) end
	end
	local st = self.state
	if st == "splash" then -- 퐁당 빠졌다가 떠올라 허우적거린다
		local u = self.stateT
		local y = r.sea + (if u < 0.22 then -0.7 else 0.36 + 0.07 * sin(u * 9))
		self.grounded = false
		self.v = create(0, clamp((y - self.pos.y) * 11, -7, 6), 0)
		self.pos += self.v * dt
		self.tv, self.tw = V.qSlerp(self.tv, self.tw, zero, 1, 0.2)
		return
	end
	local parts = r:near(self)
	local it = self:item()
	local held = self.parcel ~= nil
	local g = it.g
	local inp = self.input
	local jp, ap = inp.jump and not self.pj, inp.act and not self.pa
	self.pj, self.pa = inp.jump, inp.act
	if st == "flat" then
		local gv = self.groundVel
		v = create(v.x * 0.8 + gv.x * 0.2, min(v.y, 0), v.z * 0.8 + gv.z * 0.2)
		if self.stateT > 1.05 then
			self.state, self.stateT, self.safe = "run", 0, 0.5
			v = create(0, 3.4, 0)
			r:emit({ t = "unflat", p = self.idx })
		end
		v = self:_probe(v, dt, false, parts)
		self:_move(v, dt, g, parts, true)
		return
	end
	if st == "down" then
		local b = self.rb
		b.pos, b.vel, b.skip = self.pos, v, true
		Rigid.step(b, dt, parts, 21, 0, 1.1)
		self.pos, v = b.pos, b.vel
		self.tv, self.tw = b.qv, b.qw
		local G, gv = r:groundBelow(self.pos, 0.75, parts)
		local sp = mag(v)
		local rel = if G then hyp(v.x - gv.x, v.z - gv.z) else sp
		self.grounded = G ~= nil
		self.groundVel = if G then create(gv.x, 0, gv.z) else zero
		self.ground = G and G.b
		if (self.stateT > 0.62 and G and rel < 2.6) or (self.stateT > 1.25 and G) or self.stateT > 2.6 then
			if hyp(inp.x, inp.z) > 0.2 then self.yaw = math.atan2(inp.x, inp.z) end
			self.state, self.stateT, self.stun, self.hitCd, self.upT = "run", 0, 0.22, 0.55, 0.3
			v = create(v.x * 0.4, max(v.y, 1.2), v.z * 0.4)
			r:emit({ t = "getup", p = self.idx })
		end
		self.v = v
		return
	end
	if self.tw < 0.99999 then self.tv, self.tw = V.qSlerp(self.tv, self.tw, zero, 1, 1 - exp(-dt * 12)) end

	v = self:_probe(v, dt, true, parts)
	if self.state == "down" then
		self:_move(self.v, dt, g, parts, false)
		return
	end
	local wet, gv = self.grounded and self.wet, self.groundVel
	-- 틈에 낀 몸: 발밑은 비었는데 떨어지지도 않는다. 무언가 받치고 있으니 뛸 수 있다
	self.propT = if not self.grounded and abs(v.y) < 1.4 and v.y - self.pv.y > -0.45 * g * dt then self.propT + dt else 0
	local prop = self.propT > 0.1
	local ix, iz = inp.x, inp.z
	local il = hyp(ix, iz)
	if il > 1 then ix, iz = ix / il, iz / il end
	local wish = min(1, il)
	-- 몸 날리기: 배로 미끄러지는 동안에는 방향만 조금 튼다
	if self.diving and self.propT > 0.16 then self:_up(0.12) end
	if self.diving then
		local h = hyp(v.x - gv.x, v.z - gv.z)
		if self.grounded and self.stateT > 0.08 then
			self.bellyT += dt
			local k = max(0, 1 - (if wet then 0 else 12 * dt / max(h, 0.1)))
			v = create(gv.x + (v.x - gv.x) * k, v.y, gv.z + (v.z - gv.z) * k)
			if self.bellyT > (if wet then 0.5 else 0.24) and (h < 3.2 or self.bellyT > 0.5) and not (wet and h > 5) then self:_up(0.2) end
		end
		local px, pz = cos(self.yaw), -sin(self.yaw)
		local side = (ix * px + iz * pz) * 9 * dt
		v += create(px * side, 0, pz * side)
		if wet then v += self:_slope(dt, 0.9) end
	else
		-- 달리기
		local sp = P.run * it.speed * (self.info.pace or 1)
		if self.stun > 0 then sp *= 0.32 end
		local acc = if self.stun > 0 or self.shoveT > 0 then 12 elseif wet then P.wet elseif self.grounded then P.acc else P.air
		local v0 = v
		local dx, dz = (ix * sp + gv.x - v.x) / 0.075, (iz * sp + gv.z - v.z) / 0.075
		if wet then
			local n = self.groundN
			local hs = max(hyp(n.x, n.z), 1e-6)
			local nx, nz = n.x / hs, n.z / hs
			local along = dx * nx + dz * nz
			if hs > 0.05 and along < 0 and ix * nx + iz * nz >= -0.1 then dx, dz = dx - along * nx, dz - along * nz end
			v += self:_slope(dt, 0.82)
			local vv = hyp(v0.x, v0.z)
			if vv > 13.5 then v = create(v.x * 13.5 / vv, v.y, v.z * 13.5 / vv) end
		end
		if not self.grounded and self.shoveT <= 0 then -- 뜬 동안에는 달려온 기세가 남는다
			local vv = hyp(v0.x, v0.z)
			if vv > sp + 0.3 then
				local ux, uz = v0.x / vv, v0.z / vv
				local al = dx * ux + dz * uz
				if al < 0 and ix * ux + iz * uz > 0.1 then dx, dz = dx - al * ux * 0.92, dz - al * uz * 0.92 end
			end
		end
		local dl = hyp(dx, dz)
		if dl > acc then dx, dz = dx * acc / dl, dz * acc / dl end
		v += create(dx * dt, 0, dz * dt)
		self.slideK += ((if wet and hyp(v0.x, v0.z) > 6 then 1 else 0) - self.slideK) * min(1, dt * 7)
		if wish > 0.12 then
			local top = 13.5 * dt
			self.yaw = wrapPi(self.yaw + clamp(wrapPi(math.atan2(ix, iz) - self.yaw), -top, top))
		end
		-- 점프, 공중에서 한 번 더 누르면 몸 날리기. 땅에 닿기 직전에 누른 것은 다음 점프로 받아 준다
		if jp then
			if not self.grounded and not prop and self.air > 0.12 and self.stun <= 0 and not (v.y < -3 and self.gap < 0.8) then v = self:_dive(v) else self.jumpBuf = 0.15 end
		end
		if self.jumpBuf > 0 and (self.grounded or prop or self.air < 0.1) and self.jumpCd <= 0 and self.stun < 0.1 then
			v = create(v.x, max(v0.y, 0) * 0.3 + it.vJ + max(0, gv.y) * 0.6, v.z)
			self.grounded, self.air, self.jumpBuf, self.jumpCd, self.jumped = false, 0.11, 0, 0.18, true
			r:emit({ t = "jump", p = self.idx, pos = self.pos })
		end
		-- 살짝 누르면 낮게
		if self.jumped and not inp.jump and v.y > 3.2 and not self.grounded then v = create(v.x, v.y - 26 * dt, v.z) end
		if ap and self.actCd <= 0 and self.stun <= 0 then
			self.v = v
			if held then self:throwIt() else self:snatch() end
		end
	end
	local hv = hyp(v.x - gv.x, v.z - gv.z)
	if self.grounded then
		local o = self.stepPhase
		self.stepPhase += (if hv > 0.3 then 1.1 + hv * 0.62 else 0) * dt
		if floor(o) ~= floor(self.stepPhase) and hv > 1 and not self.diving and self.slideK < 0.5 then r:emit({ t = "step", p = self.idx, pos = self.pos, v = hv }) end
	end
	self:_move(v, dt, g, parts, false)
	if self.parcel then self.parcel:carry(self, clamp((self.vel.x - self.pv.x) / dt, -60, 60), clamp((self.vel.z - self.pv.z) / dt, -60, 60), dt) end
end
function Runner:_up(t)
	self.diving, self.stun, self.upT = false, t, 0.3
	self.race:emit({ t = "getup", p = self.idx })
end
function Runner:_dive(v)
	local f, h = self:face(), hyp(v.x, v.z)
	self.diving, self.stateT, self.bellyT, self.jumped = true, 0, 0, false
	self.race:emit({ t = "dive", p = self.idx, pos = self.pos })
	return f * max(h + 1.6, 7.9) + create(0, max(v.y * 0.25, 0) + 2.6, 0)
end
function Runner:_slope(dt, k)
	local n = self.groundN
	if n.y > 0.999 then return zero end
	local f = 21 * k * dt * n.y
	return create(n.x * f, 0, n.z * f)
end
-- 발밑: 내려다보는 다섯 가닥 + 다리 스프링
local OX, OZ = { 0, 0.2, -0.2, 0, 0 }, { 0, 0, 0, 0.2, -0.2 }
function Runner:_probe(v, dt, legs, parts)
	local r, pos = self.race, self.pos
	local reach = REST + (if self.air > 0.1 then 0.95 else 0.36)
	local best, hn, ha = 1e9, UP, nil
	if self.jumpCd <= 0.06 then
		for _, a in parts do
			if a.look.head then continue end
			local d = pos - a.P
			local rr = a.R + 0.3
			if d.x * d.x + d.z * d.z > rr * rr or d.y < -rr then continue end
			local o = a.b
			if o.dead or o.off then continue end
			local s, aP, qv, qw = a.s, a.P, a.qv, a.qw
			for i = 1, 5 do
				local y, n = down(s, aP, qv, qw, create(pos.x + OX[i], pos.y, pos.z + OZ[i]))
				local h = pos.y - y
				if h < best and h > 0.05 and h <= reach then best, hn, ha = h, n, a end
			end
		end
	end
	self.gap = if ha then best - REST else 9
	local was, vy = self.grounded, v.y
	if ha and best < REST + (if was then 0.3 else 0.03) and hn.y > 0.45 then
		local b = ha.b
		self.ground, self.groundN, self.wet, self.groundY = b, hn, ha.look.wet == 1, pos.y - best
		local gv = r:surf(b, create(pos.x, pos.y - best, pos.z))
		self.groundVel = gv
		if not b.fixed and self.state == "run" and abs(b.ang.y) > 0.01 and abs(b.ang.x) + abs(b.ang.z) < 0.1 then self.yaw = wrapPi(self.yaw + b.ang.y * dt) end
		self.grounded, self.jumped = true, false
		if not was then
			self.landV = -vy
			r:emit({ t = "land", p = self.idx, v = -vy, pos = pos })
			if self.parcel and legs then
				local e = self.parcel.it.bounce
				if e > 0 and -vy > 2.6 and not self.diving and not self.wet then
					self.grounded, self.air, self.jumpCd = false, 0, 0.12
					r:emit({ t = "boing", p = self.idx, pos = pos, v = -vy })
					return create(v.x, min(-vy * e, 8.5), v.z)
				end
			end
			if vy < -17 and not self.wet then
				self:knock(v.x * 0.3, 2, v.z * 0.3, "fall")
				return self.v
			end
		end
		self.air = 0
		if legs then
			local ry = v.y - gv.y + clamp(((v.x - gv.x) * hn.x + (v.z - gv.z) * hn.z) / max(hn.y, 0.5), -5, 5)
			v += create(0, clamp(21 - 529 * (best - REST) - 34.5 * ry, -16, 120) * dt, 0)
		end
	else
		self.grounded, self.wet, self.ground = false, false, nil
		self.air += dt
		self.groundVel *= exp(-dt * 0.4)
	end
	return v
end
-- 움직이고, 파고든 만큼 밀려난다
local HY = { -P.half, 0, P.half }
function Runner:_move(v, dt, g, parts, flat)
	v = create(v.x, v.y - g * dt, v.z)
	local p = self.pos + v * dt
	for it = 1, 2 do
		local any = false
		for _, a in parts do
			local d = p - a.P
			local rr = a.R + 0.62
			if dot(d, d) > rr * rr then continue end
			local o = a.b
			if o.dead or o.off or flat and a.look.head then continue end
			for i = 1, 3 do
				local c = create(p.x, p.y + HY[i], p.z)
				local q, n = dist(a.s, a.P, a.qv, a.qw, c)
				if q >= P.r then continue end
				any = true
				local vs = o.vel
				if not o.fixed then vs += cross(o.ang, c - n * P.r - o.pos) end
				local vn = dot(v - vs, n)
				if vn < 0 then v -= n * vn end
				p += n * min(P.r - q, 0.2)
			end
		end
		if not any then break end
	end
	self.pos, self.v = p, v
end
Runner.EMPTY = EMPTY
return Runner
