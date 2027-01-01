--!nonstrict
--!native
--!optimize 2
-- 컴퓨터 선수의 머리. 앞으로 1초 남짓을 여러 갈래로 미리 달려 보고 가장 나은 길을 고른다.
-- 빨라지거나 느려지는 꼼수는 없다. 잘하고 못하고는 눈썰미(때를 잘못 재기), 망설임, 한눈팔기로만 갈린다.
local V = require("../sim/Vec")
local S = require("./Shapes")
local Rng = require("./Rng")
local create, dot, mag = vector.create, vector.dot, vector.magnitude
local clamp, hyp, wrapPi = V.clamp, V.hyp, V.wrapPi
local qRot, qMul = V.qRot, V.qMul
local max, min, abs, sin, cos, floor, sqrt = math.max, math.min, math.abs, math.sin, math.cos, math.floor, math.sqrt
local dist, down = S.dist, S.down

local N, H = 10, 0.115
local TURN = { 0, 0.28, -0.28, 0.62, -0.62, 1.05, -1.05, 1.57, -1.57, 2.4, -2.4 }
local Brain = {}
Brain.__index = Brain

function Brain.new(race, r, info)
	local R = Rng(race.seed * 131 + r.idx * 977 + 5)
	local skill = info.skill or 0.6
	local self = setmetatable({ race = race, r = r, R = R, skill = skill, mem = {}, lane = R() * 2 - 1, bumped = -1, next = R() * 0.3, err = 0, errT = 0, nap = 0, stuck = 0, lastS = 0, spite = info.spite or R(), hop = 1 + R() * 4, jumpHold = 0, blind = false, wait = false }, Brain)
	self.delay = 0.08 + R() * 0.42 * (1.25 - skill)
	return self
end

function Brain:think(I, live)
	local r, race, dt, R = self.r, self.race, 1 / 60, self.R
	I.act, I.jump = false, false
	if self.jumpHold > 0 then
		self.jumpHold -= dt
		I.jump = true
	end
	if not live then
		self.hop -= dt
		if self.hop < 0 then
			self.hop = 1.2 + R() * 4
			if R() < 0.6 then self.jumpHold, I.jump = 0.1, true end
		end
		I.x, I.z = 0, 0
		return
	end
	if race.phase == "go" and race.runT < self.delay then I.x, I.z = 0, 0 return end
	if r.state == "splash" then
		self.next, self.stuck, I.x, I.z = 0, 0, 0, 0
		return
	end
	if self.nap > 0 then
		self.nap -= dt
		I.x *= 0.9
		I.z *= 0.9
		return
	end
	self.next -= dt
	if self.next <= 0 and r.state == "run" then
		self.next = 0.1 + R() * 0.06 + (1 - self.skill) * 0.05
		self:plan(I)
	end
	-- 막혀서 제자리면 딴 데로
	if abs(r.L.s - self.lastS) > 1.2 then self.lastS, self.stuck = r.L.s, 0 else self.stuck += dt end
	-- 실수의 근원: 눈대중 오차가 천천히 바뀌고, 가끔 한눈을 판다
	self.errT -= dt
	if self.errT < 0 then
		self.errT = 1.2 + R() * 2.5
		local k, lead = 1 - self.skill, self:_lead()
		self.err = math.round((R() * 2 - 1) * (0.6 + 3.2 * k) * lead)
		self.blind = R() < 0.05 + 0.26 * k * lead
		if R() < 0.02 + 0.12 * k * lead then self.nap = 0.15 + R() * 0.5 * lead end
		if R() < 0.3 then self.lane = clamp(self.lane + (R() - 0.5) * 0.9, -1, 1) end
	end
	self:_hands(I)
end
-- 사람들보다 한참 앞서면 방심하고, 뒤처지면 집중한다. 속도는 그대로다
function Brain:_lead()
	local s, n = 0, 0
	for _, q in self.race.runners do
		if q.human and q.place == 0 and not q.out then s, n = max(s, q.L.s), n + 1 end
	end
	return if n == 0 then 1 else clamp(1 + (self.r.L.s - s) / 26, 0.55, 2.3)
end

function Brain:_hands(I)
	local r, race, R = self.r, self.race, self.R
	if r.actCd > 0 or r.stun > 0 or r.state ~= "run" then return end
	local seg, g = race.course.segs[r.L.i], race.course.goal
	local d = g.s0 + g.goal - r.L.s
	local s, c = sin(r.yaw), cos(r.yaw)
	if r.parcel then
		if seg.goal and not seg.goalR and d > 2.6 and d < 7.5 and self.mem.toss == nil then self.mem.toss = R() < 0.04 + 0.12 * self.spite end
		if self.mem.toss and d > 2.6 and d < 6.2 and abs(wrapPi(r.yaw - g.yaw)) < 0.25 and r.grounded then
			I.act, self.mem.toss = true, false
			return
		end
		-- 심술: 바로 앞사람에게 던진다. 던지고 나면 주워야 하니 아무 때나 하지는 않는다
		if self.spite > 0.7 and race.runT > 4 and R() < 0.0035 and d > 25 then
			for _, o in race.runners do
				if o == r or o.state ~= "run" or o.out then continue end
				local dx, dz = o.pos.x - r.pos.x, o.pos.z - r.pos.z
				local q = hyp(dx, dz)
				if q > 2.2 and q < 5 and (dx * s + dz * c) / q > 0.96 then I.act = true return end
			end
		end
	elseif r.pickCd <= 0 and R() < 0.12 + 0.2 * self.skill then
		for _, o in race.runners do
			if o == r or not o.parcel or o.guard > 0 or o.state == "done" or o.safe > 0 then continue end
			local dx, dz = o.pos.x - r.pos.x, o.pos.z - r.pos.z
			local q = hyp(dx, dz)
			if q < 1.5 and (dx * s + dz * c) / max(q, 1e-4) > 0.4 then I.act = true return end
		end
	end
end

-- 어디로 갈까
function Brain:target()
	local r, race = self.r, self.race
	local C, L = race.course, r.L
	local s = C.segs[L.i]
	self.wait = false
	if not r.parcel then -- 빈손: 가까운 물건 → 상자 → 앞사람 것
		local best, bd = nil, 1e9
		for _, p in race.parcels do
			if p.state ~= "loose" then continue end
			local x = p.pos
			local d = hyp(x.x - r.pos.x, x.z - r.pos.z) + abs(x.y - r.pos.y + 0.5) * 2
			if x.y < r.pos.y - 2.2 or d > 13 then continue end
			if d < bd then best, bd = x, d end
		end
		for i = max(1, L.i - 2), min(#C.segs, L.i + 1) do
			local q = C.segs[i]
			for _, b in q.boxes or {} do
				local d = abs(q.s0 + b[2] - L.s) * (if i < L.i then 1.35 else 0.9) + abs(b[1] - L.x) * 0.4
				if d < bd then best, bd = q:toWorld(b[1], 0, b[2]), d end
			end
		end
		if self.spite > 0.35 then
			for _, o in race.runners do
				if o.parcel and o ~= r and o.guard <= 0 and o.state == "run" then
					local d = hyp(o.pos.x - r.pos.x, o.pos.z - r.pos.z) * 1.5 + 1
					if d < bd and d < 8 then best, bd = o.pos, d end
				end
			end
		end
		if best then return best.x, best.z end
	end
	if s.guide then
		local gx, gz, w = s.guide(self, L)
		if gx then
			self.wait = w == true
			if gz <= s.L + 0.5 or L.i == #C.segs then
				local p = s:toWorld(gx, 0, gz)
				return p.x, p.z
			end
		end
	end
	-- 길 가운데에서 제 자리만큼 비켜서
	local ah = L.z + 6.5
	if ah > s.L and L.i < #C.segs then
		local n = C.segs[L.i + 1]
		local w = n:toWorld(self.lane * (n.W / 2 - 1.3) * 0.6, 0, max(0.8, ah - s.L))
		return w.x, w.z
	end
	local lim = if s.goalR then s.goalR[3] elseif s.goal then s.goal + 4 else 1e9
	local w = s:toWorld(self.lane * (s.W / 2 - 1.2) * 0.8, 0, min(ah, lim))
	return w.x, w.z
end

-- 근처 조각들의 앞날 자리. 같은 순간에는 모두가 함께 쓴다
function Brain:_near()
	local race, r = self.race, self.r
	local C, t0 = race.course, race.t
	local out, pos = {}, r.pos
	for _, a in race.trio[r.L.i] do
		local b = a.b
		if b.dead or b.kind == "rail" or b.kind == "gate" then continue end
		local dx, dz = pos.x - b.pos.x, pos.z - b.pos.z
		local rr = b.R + 9.5
		if dx * dx + dz * dz > rr * rr then continue end
		if not b.fixed and b.fT ~= t0 then
			b.fT = t0
			for q = 1, N + 6 do
				local p, v, w = b.pose(t0 + (q - 3) * H)
				for _, c in b.parts do
					local f = c.F
					if not f then
						f = { P = table.create(N + 6, vector.zero), v = table.create(N + 6, vector.zero), w = table.create(N + 6, 1) }
						c.F = f
					end
					if c.same then
						f.P[q], f.v[q], f.w[q] = p, v, w
					else
						f.P[q] = qRot(v, w, c.p) + p
						f.v[q], f.w[q] = qMul(v, w, c.v, c.w)
					end
				end
			end
		end
		local role = a.role
		out[#out + 1] = { a = a, b = b, s = a.s, R = a.R, F = if b.fixed then nil else a.F, P = a.P, v = a.qv, w = a.qw, ground = (role == "floor" or role == "solid") and not b.off, hit = role == "hit" and a.soft <= 7, bump = role == "bump", solid = role == "solid", stack = b.kind == "stack" }
	end
	return out
end

function Brain:plan(I)
	local r, race, R = self.r, self.race, self.R
	local gx, gz = self:target()
	local seg = race.course.segs[r.L.i]
	local dx, dz = gx - r.pos.x, gz - r.pos.z
	local D, base = hyp(dx, dz), math.atan2(dx, dz)
	local near, it = self:_near(), r:item()
	local sp, vj, gr = 6.5 * it.speed * (r.info.pace or 1), it.vJ, it.g
	local canJ = r.grounded and r.jumpCd <= 0 and r.stun < 0.1
	local mob = {}
	for _, o in race.runners do
		if o ~= r and not o.out and o.state ~= "done" and hyp(o.pos.x - r.pos.x, o.pos.z - r.pos.z) < 4 then table.insert(mob, o) end
	end
	local best, bh, bs, bj, bd = 1e9, 0, 0, false, false
	local jig = if self.stuck > 2.2 then (R() - 0.5) * 2.6 else 0
	local leap = if self.stuck > 1.4 and seg.kind ~= "doors" then 0.9 else 0 -- 막혔으면 뛰어 본다
	local function test(a, s, j)
		local c = self:_roll(base + a + jig, sp * s, j, near, D, gx, gz, vj, gr, mob) + abs(a) * 0.12 + (if j then 0.3 - leap else 0) + R() * 0.12 * (1.3 - self.skill)
		if c < best then best, bh, bs, bj = c, base + a + jig, s, j end
	end
	if D > 0.5 and not (self.wait and D < 0.9) then
		for _, a in TURN do
			test(a, 1, false)
			if canJ and abs(a) < 1.1 then test(a, 1, true) end
		end
	end
	test(0, 0, false)
	if self.wait and D > 0.3 then test(0, 0.4, false) end
	if not r.grounded and not r.diving and r.air > 0.3 and self.skill > 0.45 and r.v.y < 0.5 and self:_drop(near) then bd = true end
	-- 떠 있는 김에 몸을 날린다 (미끄럼틀)
	if seg.wet and r.L.z > 3 and r.grounded and not r.diving and R() < 0.02 * (0.5 + self.skill) then bj = true end
	I.x, I.z = sin(bh) * bs, cos(bh) * bs
	if bj then self.jumpHold, I.jump = 0.3, true end
	if bd then r.pj, self.jumpHold, I.jump = false, 0.1, true end
end
-- 이대로 떨어지면 바다인가: 몸을 날려야 닿는 자리에 바닥이 있으면 날린다
function Brain:_drop(near)
	local r = self.r
	local y, v, s, c = r.pos.y - 0.9, r.v, sin(r.yaw), cos(r.yaw)
	local function at(d)
		local g = self:_ground(near, 4, r.pos.x + s * d, y + 1.2, r.pos.z + c * d)
		return g > y - 2.6 and g < 1e5
	end
	local t, h = (v.y + sqrt(v.y * v.y + 2 * 21 * 0.8)) / 21, hyp(v.x, v.z)
	return not at(max(0.2, h * t)) and at(h * t + 2.2)
end
function Brain:_ground(near, q, x, y, z)
	local g = -1e9
	local p = create(x, y, z)
	q = min(N + 6, q + 2)
	for _, n in near do
		if not n.ground or (n.stack and (n.b.st.fake or self.bumped ~= n.b.id)) then continue end
		local F = n.F
		local P = if F then F.P[q] else n.P
		local dx, dz, R = x - P.x, z - P.z, n.R
		if dx * dx + dz * dz > R * R then continue end
		local h = down(n.s, P, if F then F.v[q] else n.v, if F then F.w[q] else n.w, p)
		if h > g then
			g = h
			self.gb = n
		end
	end
	return g
end

-- 한 갈래를 앞으로 굴려 본다. 작을수록 좋은 길
function Brain:_roll(yaw, sp, jump, near, D0, gx, gz, vj, gr, mob)
	local r = self.r
	local wx, wz = sin(yaw) * sp, cos(yaw) * sp
	local x, y, z = r.pos.x, r.pos.y - 0.9, r.pos.z
	local vx, vy, vz = r.v.x, r.v.y, r.v.z
	local air, cost, hit, md, E = not r.grounded, 0, false, D0, self.err
	if jump then vy, air = vj, true end
	local gvx, gvz = if air then 0 else r.groundVel.x, if air then 0 else r.groundVel.z
	for i = 1, N do
		local k = if air then 0.28 elseif r.wet then 0.12 else 0.82
		vx += (wx + gvx - vx) * k
		vz += (wz + gvz - vz) * k
		local nx, nz = x + vx * H, z + vz * H
		-- 벽
		for _, n in near do
			if not n.solid then continue end
			local F = n.F
			local P = if F then F.P[i + 2] else n.P
			local R, dx, dz = n.R + 0.6, nx - P.x, nz - P.z
			if dx * dx + dz * dz > R * R then continue end
			if n.stack and (n.b.st.fake or self.bumped ~= n.b.id) then continue end -- 진짜 벽인지는 부딪혀 봐야 안다
			local d, m = dist(n.s, P, if F then F.v[i + 2] else n.v, if F then F.w[i + 2] else n.w, create(nx, y + 0.75, nz))
			if d < 0.34 then
				nx += m.x * (0.34 - d)
				nz += m.z * (0.34 - d)
				cost += 0.035
			end
		end
		local g = self:_ground(near, i, nx, y + (if air then 0.35 else 0.5), nz)
		if g > 1e5 then
			cost += 0.05
			vx *= 0.3
			vz *= 0.3
			g = self:_ground(near, i, x, y + 0.5, z)
			if g > 1e5 then g = y end
		else
			x, z = nx, nz
		end
		if air then
			local oy = y
			y += vy * H - 0.5 * gr * H * H
			vy -= gr * H
			if vy < 0 and g > y - 0.02 and g < oy + 0.4 then y, air, vy = g, false, 0 end
		end
		if not air then
			if g > y - 0.5 then y = g elseif g < y - 0.5 then air, vy = true, 0 end
		end
		if not air and g > -1e8 then -- 바닥이 실어 나르는 빠르기
			local n = self.gb
			local b, F = n.b, n.F
			if b.belt then
				gvx, gvz = b.belt.x, b.belt.z
			elseif not F then
				gvx, gvz = 0, 0
			elseif b.kind == "drum" then
				local w = b.ang
				gvx, gvz = -w.z * b.look.r, w.x * b.look.r
			else
				local q = min(N + 5, i + 2)
				local A, B, av, bv, aw, bw = F.P[q], F.P[q + 1], F.v[q], F.v[q + 1], F.w[q], F.w[q + 1]
				local lx, lz, dq = x - A.x, z - A.z, 2 * math.atan2(bv.y * aw - bw * av.y, bw * aw + bv.y * av.y)
				gvx, gvz = (B.x - A.x + lz * dq) / H, (B.z - A.z - lx * dq) / H
			end
		end
		local d = hyp(gx - x, gz - z) + (i - 1) * 0.10
		if d < md then md = d end
		if not air and d < 0.75 + (i - 1) * 0.10 then return cost + (md - D0) * 0.62 end -- 목표에 닿았으면 거기까지만 본다
		if self.blind then continue end
		-- 맞을 것 같으면
		for _, n in near do
			if not n.hit and not n.bump then continue end
			local q, F = clamp(i + 2 + E, 1, N + 6), n.F
			local P = if F then F.P[q] else n.P
			local R, dx, dz = n.R + 1.2, x - P.x, z - P.z
			if dx * dx + dz * dz > R * R then continue end
			local fv, fw = if F then F.v[q] else n.v, if F then F.w[q] else n.w
			local d1 = dist(n.s, P, fv, fw, create(x, y + 0.45, z))
			local d2 = dist(n.s, P, fv, fw, create(x, y + 1.25, z))
			local e, w = min(d1, d2) - 0.34, if n.bump then 0.35 else 1
			if e < 0.08 then
				if not hit then cost += (7 - (i - 1) * 0.35) * w end
				hit = hit or not n.bump
			elseif e < 0.75 then
				cost += (0.75 - e) * 0.5 * w
			end
		end
		if i <= 4 then
			for _, o in mob do
				local ox, oz = o.pos.x + o.vel.x * H * i - x, o.pos.z + o.vel.z * H * i - z
				if ox * ox + oz * oz < 0.7 then cost += 0.10 end
			end
		end
	end
	if air then -- 어디에 떨어지나
		local land = false
		for _ = 1, 12 do
			x += vx * H
			z += vz * H
			y += vy * H - 0.5 * gr * H * H
			vy -= gr * H
			vx += (wx - vx) * 0.28
			vz += (wz - vz) * 0.28
			local g = self:_ground(near, N - 1, x, y + 0.6, z)
			if g > 1e5 then
				x -= vx * H
				z -= vz * H
			elseif vy < 0 and g > y - 0.1 then
				land = true
				break
			end
			if y < r.pos.y - 9 then break end
		end
		if not land then cost += 11 end
	end
	return cost + (min(md, hyp(gx - x, gz - z) + 1) - D0) * 0.62
end
return Brain
