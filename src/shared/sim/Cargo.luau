--!nonstrict
--!native
--!optimize 2
-- 뽑힌 물건의 몸을 물리 세계에 만들고, 형용사의 성질을 매 순간 적용한다.
local V = require("./Vec")
local Phys = require("./Phys")
local Defs = require("./CargoDefs")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local clamp, max, min = math.clamp, math.max, math.min
local zero, UP = vector.zero, V.up

local Cargo = {}
Cargo.__index = Cargo
Cargo.GRAV = 18
local GRAV = 18
local TH = 0.34 -- 가지의 굵기로 치는 값

function Cargo.new(phys, combo, pos: vector, yaw: number, massScale: number)
	local def, s, adj = Defs.DEF[combo.noun.id], combo.s, combo.adj.id
	local self: any = setmetatable({ phys = phys, combo = combo, def = def, adj = adj, s = s }, Cargo)
	self.baseMass = combo.noun.mass * (if adj == "heavy" then 1 + 0.62 * s else 1)
	self.massScale = massScale
	self.mass = self.baseMass * massScale
	-- 부딪힘 성질
	self.frag = combo.noun.frag * (if adj == "fragile" then 1 + 0.72 * s else 1) * (if adj == "bouncy" then 0.4 else 1)
	self.tough = combo.noun.tough - (if adj == "fragile" then 0.22 * s else 0)
	self.friction = if adj == "slippery" then 0.16 / (1 + s * 1.6) else 0.62
	self.restitution = if adj == "bouncy" then clamp(0.3 + 0.12 * s, 0, 0.7) else 0.06
	-- 둥둥: 중력이 줄다가 뒤집힌다
	self.gScale, self.lift = 1, 0
	if adj == "floaty" then
		local g = 1 - 0.68 * s
		if g >= 0 then self.gScale = g else self.gScale, self.lift = 0, -g end
	end
	-- 팔딱: 주기와 튀는 힘
	if adj == "flopping" then
		local k = (s - 0.5) / 2
		self.flopT = 3.0 * (0.5 / 3.0) ^ (k ^ 0.72)
		self.flopV = 1.7 + 1.9 * k
		self.flopWind = min(0.4, self.flopT * 0.42)
		self.flopClock, self.flopN = 0, 0
	end
	self.bounceV = if adj == "bouncy" then 2.2 + 2.6 * s else 0
	self.bounceLeft = 1
	self.parts, self.cols = {}, {}
	self.held, self.calm, self.squash = 0, 0, 0
	self.tied = self.lift > 0 -- 뜨는 물건은 처음 잡을 때까지 추에 묶여 있다
	self:_build(pos, yaw)
	return self
end

function Cargo:_collider(part, c, door: any?)
	local s = Phys.shape(c)
	table.insert(part.shapes, s)
	-- 무게중심에서 겉면까지 가장 먼 거리 (둘레를 훑을 넓이)
	part.reach = max(part.reach or 0, if door then 1.6 else mag(s.c - part.lcom) + s.rad)
	local o = { part = part, shape = s, grip = c.grip or 1, door = door }
	s.owner = o
	table.insert(self.cols, o)
	return o
end

function Cargo:_massProps(part, m: number)
	local b = part.box
	local k = 1.25 * m / 12
	local x, y, z = k * (b.y * b.y + b.z * b.z), k * (b.x * b.x + b.z * b.z), k * (b.x * b.x + b.y * b.y)
	-- 관절이 안 떨리게 가는 가지의 관성은 조금 부풀린다
	local lo = max(x, y, z) * 0.35
	Phys.setMass(part, m, part.com0, create(max(x, lo), max(y, lo), max(z, lo)))
end

function Cargo:_build(pos: vector, yaw: number)
	local phys, def = self.phys, self.def
	local ad = if self.combo.noun.id == "glass" then 0.9 else 0.6
	local uid = 8
	local function mk(p, qv, qw, name, com, box, frac, m)
		uid += 1
		local part = { cargo = true, uid = uid, name = name, com0 = com, box = box, frac = frac, pos = p, qv = qv, qw = qw, shapes = {}, fr = self.friction, rest = self.restitution, gs = self.gScale, ld = 0.05, ad = ad }
		self:_massProps(part, m * frac)
		phys:addBody(part)
		table.insert(self.parts, part)
		return part
	end
	local qv, qw = V.qAxis(UP, yaw)
	local root = mk(pos, qv, qw, "root", def.root.com, def.root.box, def.root.m, self.mass)
	for _, c in def.root.cols do self:_collider(root, c) end
	self.root = root
	self.limbs = {}
	for _, l in def.limbs do
		local parent = if l.parent == 0 then root else self.limbs[l.parent]
		local rv, rw = V.qEuler(l.rest)
		local cv, cw = V.qMul(parent.qv, parent.qw, rv, rw)
		local p = Phys.toWorld(parent, l.at)
		local zdir = l.dir == "z-"
		local part = mk(p, cv, cw, l.name, if zdir then create(0, 0, -l.len / 2) else create(0, l.len / 2, 0), if zdir then create(TH, TH, l.len) else create(TH, math.abs(l.len), TH), l.m, self.mass)
		part.def, part.rv, part.rw, part.parent = l, rv, rw, parent
		for _, c in l.cols do self:_collider(part, c) end
		table.insert(phys.joints, { a = parent, b = part, la = l.at, lb = zero })
		table.insert(self.limbs, part)
	end
	self:_chain()
	self.doors = {}
	for _, d in def.doors or {} do
		local door = { side = d.side, hinge = d.hinge, c = d.col.c, a = 0, w = 0, blocked = 0, hitCd = 0 }
		local c = table.clone(d.col)
		c.c = zero
		door.col = self:_collider(root, c, door)
		door.col.shape.pose = { p = zero, qv = zero, qw = 1 }
		self:_placeDoor(door)
		table.insert(self.doors, door)
	end
end

-- 가지 끝까지의 관성 합 (관절 스프링용)
function Cargo:_chain()
	for i = #self.limbs, 1, -1 do
		local l = self.limbs[i]
		local I, M = l.m * dot(l.com0, l.com0) * 1.33 + 0.02 * l.m, l.m
		for _, k in self.limbs do
			if k.parent == l then
				I += k.chainI + k.chainM * l.def.len ^ 2 * 1.6
				M += k.chainM
			end
		end
		l.chainI, l.chainM = I, M
	end
end

function Cargo:setMassScale(k: number)
	self.massScale = k
	self.mass = self.baseMass * k
	for _, p in self.parts do self:_massProps(p, self.mass * p.frac) end
	self:_chain()
end

function Cargo:_placeDoor(d)
	local ang = d.side * d.a
	local c, s = math.cos(ang), math.sin(ang)
	local p, h = d.c, d.hinge
	local pose = d.col.shape.pose
	pose.p = create(h.x + p.x * c + p.z * s, p.y, h.z - p.x * s + p.z * c)
	pose.qv, pose.qw = create(0, math.sin(ang / 2), 0), math.cos(ang / 2)
end

-- 잡은 자리의 기준 좌표계 (문짝이면 문짝을 따라간다)
function Cargo:toLocal(o, p: vector): vector
	local q = Phys.toLocal(o.part, p)
	local d = o.door
	if d then
		local a = -d.side * d.a
		local c, s = math.cos(a), math.sin(a)
		local x, z = q.x - d.hinge.x, q.z - d.hinge.z
		return create(x * c + z * s, q.y, -x * s + z * c)
	end
	return q
end
function Cargo:toWorld(o, l: vector): vector
	local d = o.door
	if d then
		local a = d.side * d.a
		local c, s = math.cos(a), math.sin(a)
		l = create(d.hinge.x + l.x * c + l.z * s, l.y, d.hinge.z - l.x * s + l.z * c)
	end
	return Phys.toWorld(o.part, l)
end

function Cargo:center(): vector
	return self.root.com
end

local function push(parts, x: number, y: number, z: number) -- 모든 부분의 속도를 똑같이 바꾼다
	local d = create(x, y, z)
	for _, p in parts do p.v += d end
end
Cargo.push = push

function Cargo:setFriction(f: number)
	for _, p in self.parts do p.fr = f end
end

function Cargo:substep(dt: number, nHeld: number, emit)
	self.held = nHeld
	local root = self.root
	-- 흐물 가지: 쉬는 자세로 돌아가려는 약한 스프링 (암시적 적분이라 안 튄다)
	for _, l in self.limbs do
		local P = l.parent
		local tv, tw = V.qMul(P.qv, P.qw, l.rv, l.rw)
		local ev, ew = V.qMul(l.qv, l.qw, -tv, tw)
		local e = V.qLog(ev, ew)
		local w, z = l.def.w, l.def.z
		local j = (e * (w * w) + (l.w - P.w) * (2 * z * w)) * (-dt / (1 + 2 * z * w * dt + w * w * dt * dt))
		-- 비틀림(긴 축)과 꺾임은 관성이 크게 달라서 따로 준다
		local zd = l.def.dir == "z-"
		local u = if zd then l.Z else l.Y
		local tq, It = dot(j, u), if zd then l.I.z else l.I.y
		j = V.capLen(j * (l.chainI * 0.5) + u * (tq * (min(It * 0.5, l.chainI * 0.5) - l.chainI * 0.5)), l.chainI * 240 * dt)
		Phys.torque(l, j)
		Phys.torque(P, -j)
	end
	-- 등장할 때는 똑바로, 너무 세지 않게 내려온다
	if not self.active then
		local av = root.w
		local t = cross(UP, root.Y) * (-60 * dt)
		t = create(t.x - av.x * 9 * dt, -av.y * 3 * dt, t.z - av.z * 9 * dt)
		Phys.torque(root, t * (max(root.I.x, root.I.z) * (if #self.limbs > 0 then 2.2 else 1)))
		for _, p in self.parts do
			if p.v.y < -8.5 then p.v += create(0, (-8.5 - p.v.y) * 0.4, 0) end
		end
	end
	-- 둥둥
	if self.adj == "floaty" then
		local lift = self.lift
		local drag = if lift > 0 then 1.1 else 0.35
		-- 팔이나 꼬리를 잡힌 채 몸통이 머리 위로 떠오르면 풍선처럼 그 높이에 머문다 (손이 빠지지 않게)
		local ease = if nHeld > 0 and lift > 0 and #self.limbs > 0 then 1 - 1.3 * clamp((root.com.y - (self.handY or 1e9) - 0.35) / 0.6, 0, 1) else 1
		local lf = if lift > 0 then self:liftForce(nHeld) else 0
		for _, p in self.parts do
			local v = p.v
			local up = if self.tied then (if math.abs(v.y) < 9 then -p.m * GRAV * 0.8 else 0) elseif lift > 0 then lf * p.frac * ease else 0
			p.v += create(-v.x * 0.25 * dt, up * dt * p.im - v.y * drag * dt, -v.z * 0.25 * dt)
		end
		-- 뜬 물건은 천천히 똑바로 서려고 한다 (띄우는 힘이 머리 쪽에 걸린 풍선처럼)
		local t = cross(UP, root.Y) * (-(root.I.x * 3.0 + (if lift > 0 and not self.tied then lf * 0.95 else 0)) * dt)
		if lift > 0 then
			local k = root.I.x * 2.5 * dt
			t -= create(root.w.x * k, 0, root.w.z * k)
		end
		Phys.torque(root, t)
	end
	-- 팔딱
	if self.adj == "flopping" and self.active then
		self.flopClock += dt
		local t, T, wind = self.flopClock, self.flopT, self.flopWind
		self.squash = if t > T - wind then (t - (T - wind)) / wind else max(0, self.squash - dt * 9)
		if t > T - wind and not self.winding then
			self.winding = true
			emit({ t = "flopWind" })
		end
		if t >= T then
			self.flopClock -= T
			self.winding = false
			self.flopN += 1
			local n, v = self.flopN, self.flopV * (if nHeld > 0 then 0.92 else 1)
			-- 같은 순서로 도는 방향. 놓쳤을 때는 거의 제자리에서 튀어 다시 잡을 틈을 준다
			local a, h = n * 2.399963, (if nHeld > 0 then 0.35 else 0.2) * v
			push(self.parts, math.cos(a) * h, v, math.sin(a) * h)
			local I = root.I
			Phys.torque(root, create(math.sin(a) * I.x * v * 0.32, (if n % 2 == 1 then 1 else -1) * I.y * v * 0.42, -math.cos(a) * I.z * v * 0.32))
			self.calm = min(0.7, T)
			self.flopKick = 1
			emit({ t = "flop", v = v })
		end
	end
	self.calm = max(0, self.calm - dt)
	-- 냉장고 문
	for _, d in self.doors do self:_door(d, dt, emit) end
	-- 놓아둔 물건이 혼자 까딱거리지 않게 잔움직임만 재운다
	if nHeld == 0 and self.adj ~= "flopping" and self.lift == 0 and mag(root.v) < 0.5 and mag(root.w) < 1.1 then
		root.w *= math.exp(-dt * 6)
	end
	-- 너무 빨라지지 않게
	for _, p in self.parts do
		p.v = V.capLen(p.v, 16)
		p.w = V.capLen(p.w, 11)
	end
end

-- 뜨는 힘(N): 물건 무게가 아니라 든 사람 몸무게 기준. 한 명만 남아도 땅에 겨우 붙들 수 있다.
function Cargo:liftForce(nHeld: number): number
	local PW = 50 * GRAV
	local want = self.lift * 0.62 * PW * (if self.massScale < 1 then 1 else 1.5)
	return if nHeld > 0 then min(want, 0.86 * PW * nHeld) else max(self.mass * GRAV * 0.4 * self.lift, self.mass * 2.4)
end

function Cargo:_door(d, dt: number, emit)
	local root = self.root
	local v = root.v
	local pv = d.pv or v
	d.pv = v
	local a = V.capLen(create(-(v.x - pv.x) / dt, -(v.y - pv.y) / dt - GRAV, -(v.z - pv.z) / dt), 60)
	a = create(dot(a, root.X), dot(a, root.Y), dot(a, root.Z))
	local c, s = math.cos(d.a), math.sin(d.a)
	d.hitCd = max(0, d.hitCd - dt)
	d.blocked = max(0, d.blocked - dt)
	d.g = (d.g or 0) + (a.z - (d.g or 0)) * min(1, dt * 22)
	if d.a <= 0 and d.w <= 0 then
		if d.g > GRAV * 0.42 and d.blocked <= 0 and self.touched and not d.gripped then
			d.w = 1.2
			emit({ t = "doorOpen" })
		else
			d.a, d.w = 0, 0
			return
		end
	end
	d.w += (a.x * d.side * s + a.z * c) * 1.5 / 0.74 * dt
	d.w = clamp(d.w * (1 - 1.1 * dt), -9, 9)
	if d.gripped then -- 문짝을 쥔 손이 문을 눌러 닫는다
		d.w -= d.a * 90 * dt
		d.w *= 1 - min(1, 9 * dt)
	end
	if d.blocked > 0 and d.w > 0 then d.w = 0 end
	d.a += d.w * dt
	if d.a > 1.95 then
		d.a = 1.95
		d.w *= -0.3
	end
	if d.a <= 0 then
		d.a = 0
		if d.w < -1.5 then emit({ t = "doorSlam", v = -d.w }) end
		d.w = if d.w < -3 then -d.w * 0.22 else 0
	end
	self:_placeDoor(d)
end

-- 한 점에 스프링처럼 매달린 손. 암시적이라 가벼운 가지를 잡아도 안정적이다. 가한 충격량을 돌려준다.
function Cargo:pullPoint(b, P: vector, T: vector, vT: vector, mShare: number, w: number, z: number, up: number, down: number, hz: number, dt: number): vector
	local r = P - b.com
	local k, c = mShare * w * w, 2 * mShare * z * w
	local g = 1 / (dt * (c + dt * k))
	local beta = dt * k * g
	local function col(e)
		return e * (b.im + g) + cross(Phys.invI(b, cross(r, e)), r)
	end
	local c1, c2, c3 = col(create(1, 0, 0)), col(create(0, 1, 0)), col(create(0, 0, 1))
	local x1, x2, x3 = cross(c2, c3), cross(c3, c1), cross(c1, c2)
	local det = 1 / dot(c1, x1)
	local e = -(b.v + cross(b.w, r) - vT + (P - T) * beta)
	local x, y, zz = dot(x1, e) * det, dot(x2, e) * det, dot(x3, e) * det
	local h, hm = V.hyp(x, zz), hz * dt
	if h > hm then
		x *= hm / h
		zz *= hm / h
	end
	local j = create(x, clamp(y, -down * dt, up * dt), zz)
	Phys.impulseAt(b, j, P)
	return j
end

-- p 에서 가장 가까운 겉면. 돌려주는 값: 거리, 점, 주인
function Cargo:closest(p: vector): (number, vector, any)
	local bd, bp, bo = 1e9, p, nil
	for _, o in self.cols do
		local q, inside = Phys.closest(o.part, o.shape, p, true)
		local d = if inside then 0 else mag(q - p)
		if d < bd then bd, bp, bo = d, q, o end
	end
	return bd, bp, bo
end

function Cargo:remove()
	for _, p in self.parts do self.phys:removeBody(p) end
	table.clear(self.parts)
end

return Cargo
