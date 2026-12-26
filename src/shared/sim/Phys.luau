--!nonstrict
--!native
--!optimize 2
-- 흐물 배달에 꼭 맞춘 작은 강체 물리.
--  · 붙박이와 움직이는 바닥은 모두 '돌릴 수 있는 상자'다. 땅은 높이표(heightfield) 하나다.
--  · 물건은 둥근 상자·캡슐·공·원기둥·유리잔 껍질의 묶음이고, 사람은 늘 서 있는 캡슐이다.
--  · 접촉은 "겉면 표본점 → 상자"와 "상자 모서리 → 겉면" 두 방향으로 찾아 문틀·계단 턱에도 제대로 걸린다.
--  · 충격 해법은 순차 임펄스(sequential impulses). 원본(Rapier)과 같은 120Hz로 돈다.
local V = require("./Vec")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local vabs, vmax = vector.abs, vector.max
local clamp, floor, sqrt, max, min, abs = math.clamp, math.floor, math.sqrt, math.max, math.min, math.abs
local zero, UP = vector.zero, V.up

local Phys = {}
Phys.__index = Phys

local stamp = 0 -- 여러 판이 같은 붙박이 상자를 나눠 써도 헷갈리지 않게 모듈에 하나만 둔다
local MARGIN = 0.02 -- 이만큼 앞에서부터 접촉으로 본다
local SLOP = 0.003
local ITER = 7
local CELL = 2

-- ── 상자 ─────────────────────────────────────
-- box: c 가운데, h 반크기, X/Y/Z 축, body 움직이는 바닥(없으면 붙박이)
local function boxAxes(b, qv, qw)
	b.X, b.Y, b.Z = V.qAxes(qv, qw)
	b.rad = mag(b.h)
	b.ext = vabs(b.X) * b.h.x + vabs(b.Y) * b.h.y + vabs(b.Z) * b.h.z
end

-- 점 p 에서 상자까지: 부호 있는 거리, 바깥을 보는 법선
local function boxDist(b, p: vector): (number, vector)
	local d = p - b.c
	local x, y, z = dot(d, b.X), dot(d, b.Y), dot(d, b.Z)
	local h = b.h
	local ex, ey, ez = abs(x) - h.x, abs(y) - h.y, abs(z) - h.z
	if ex <= 0 and ey <= 0 and ez <= 0 then
		-- 안에 들어왔다: 가장 얕은 면으로 밀어낸다. 옆이 다른 바닥과 이어진 면은 빼고, 윗면을 먼저 본다
		local cov = b.cover
		if ey > -0.16 and y > 0 and not cov[3] then
			return ey, b.Y
		end
		local best, n = -1e9, b.Y
		if ey > best and not cov[if y > 0 then 3 else 4] then
			best, n = ey, if y > 0 then b.Y else -b.Y
		end
		if ex > best and not cov[if x > 0 then 1 else 2] then
			best, n = ex, if x > 0 then b.X else -b.X
		end
		if ez > best and not cov[if z > 0 then 5 else 6] then
			best, n = ez, if z > 0 then b.Z else -b.Z
		end
		if best < -1e8 then
			best, n = ey, b.Y
		end
		return best, n
	end
	local ox, oy, oz = if ex > 0 then ex else 0, if ey > 0 then ey else 0, if ez > 0 then ez else 0
	local l = sqrt(ox * ox + oy * oy + oz * oz)
	local n = b.X * (if x > 0 then ox else -ox) + b.Y * (if y > 0 then oy else -oy) + b.Z * (if z > 0 then oz else -oz)
	return l, n / l
end
Phys.boxDist = boxDist

local function boxClosest(b, p: vector): vector
	local d, h = p - b.c, b.h
	return b.c + b.X * clamp(dot(d, b.X), -h.x, h.x) + b.Y * clamp(dot(d, b.Y), -h.y, h.y) + b.Z * clamp(dot(d, b.Z), -h.z, h.z)
end

local function inBox(b, p: vector, e: number): boolean
	local d, h = p - b.c, b.h
	return abs(dot(d, b.X)) < h.x + e and abs(dot(d, b.Y)) < h.y + e and abs(dot(d, b.Z)) < h.z + e
end

local function rayDown(b, p: vector, len: number): (number?, vector?)
	-- 아래로 쏜 줄이 상자에 닿는 거리와 법선
	local d, h = p - b.c, b.h
	local t0, t1, n = 0, len, nil
	local px, py, pz = dot(d, b.X), dot(d, b.Y), dot(d, b.Z)
	local dx, dy, dz = -b.X.y, -b.Y.y, -b.Z.y
	if abs(dx) < 1e-6 then
		if abs(px) > h.x then return nil end
	else
		local a, c = (-h.x - px) / dx, (h.x - px) / dx
		local s = -1
		if a > c then a, c, s = c, a, 1 end
		if a > t0 then t0, n = a, b.X * s end
		if c < t1 then t1 = c end
		if t0 > t1 then return nil end
	end
	if abs(dy) < 1e-6 then
		if abs(py) > h.y then return nil end
	else
		local a, c = (-h.y - py) / dy, (h.y - py) / dy
		local s = -1
		if a > c then a, c, s = c, a, 1 end
		if a > t0 then t0, n = a, b.Y * s end
		if c < t1 then t1 = c end
		if t0 > t1 then return nil end
	end
	if abs(dz) < 1e-6 then
		if abs(pz) > h.z then return nil end
	else
		local a, c = (-h.z - pz) / dz, (h.z - pz) / dz
		local s = -1
		if a > c then a, c, s = c, a, 1 end
		if a > t0 then t0, n = a, b.Z * s end
		if c < t1 then t1 = c end
		if t0 > t1 then return nil end
	end
	if not n then return nil end
	return t0, n
end

-- ── 물건 겉면(볼록 도형) ─────────────────────────
-- 도형마다 자기 좌표계의 부호 거리 함수가 있다
local function sdf(s, p: vector): number
	local k = s.k
	if k == "cap" then
		local q = p - s.a
		local t = clamp(dot(q, s.ab) / s.ab2, 0, 1)
		return mag(q - s.ab * t) - s.r
	elseif k == "ball" then
		return mag(p - s.c) - s.r
	elseif k == "box" then
		local q = vabs(p - s.c) - s.hi
		local m = max(q.x, q.y, q.z)
		return mag(vmax(q, zero)) + (if m < 0 then m else 0) - s.r
	else -- 원기둥, 유리잔 껍질
		local q = p - s.c
		local rad = sqrt(q.x * q.x + q.z * q.z)
		local dr, dy = rad - s.r, abs(q.y) - s.half
		if s.r0 then -- 아래로 갈수록 좁아지는 잔
			dr = rad - (s.r0 + (s.r - s.r0) * clamp((q.y + s.half) / (s.half * 1.1), 0, 1) ^ 0.6)
		end
		if dr < 0 and dy < 0 then
			return max(dr, dy)
		end
		local a, b = max(dr, 0), max(dy, 0)
		return sqrt(a * a + b * b)
	end
end

local function sdfNormal(s, p: vector): vector
	local e = 0.004
	local n = create(
		sdf(s, p + create(e, 0, 0)) - sdf(s, p - create(e, 0, 0)),
		sdf(s, p + create(0, e, 0)) - sdf(s, p - create(0, e, 0)),
		sdf(s, p + create(0, 0, e)) - sdf(s, p - create(0, 0, e))
	)
	local l = mag(n)
	return if l > 1e-9 then n / l else UP
end

-- 겉면에서 p 와 가장 가까운 점. solid 면 안쪽 점은 자기 자신
local function closestLocal(s, p: vector, solid: boolean): vector
	local d = sdf(s, p)
	if d <= 0 and solid then
		return p
	end
	for _ = 1, 3 do
		p -= sdfNormal(s, p) * d
		d = sdf(s, p)
		if abs(d) < 1e-3 then
			break
		end
	end
	return p
end

-- 원본 정의(cargo 표)를 충돌 도형으로 바꾼다. pts: 바닥과 닿는지 볼 표본 공들 {자리, 반지름}
function Phys.shape(c): any
	local s: any = { k = c.k, grip = c.grip or 1 }
	local p = c.c or zero
	s.pts = {}
	if c.k == "cap" then
		local ax = if c.axis == "z" then create(0, 0, 1) elseif c.axis == "x" then create(1, 0, 0) else UP
		s.a, s.b, s.r = p - ax * c.half, p + ax * c.half, c.r
		s.ab = s.b - s.a
		s.ab2 = dot(s.ab, s.ab)
		s.c, s.rad = p, c.half + c.r
		s.pts = { { s.a, c.r }, { s.b, c.r } }
	elseif c.k == "ball" then
		s.c, s.r, s.rad = p, c.r, c.r
		s.pts = { { p, c.r } }
	elseif c.k == "box" then
		s.c, s.r = p, c.r
		s.hi = c.h - create(c.r, c.r, c.r)
		s.rad = mag(c.h)
		for i = 0, 7 do
			local q = create(if i % 2 == 0 then -1 else 1, if i // 2 % 2 == 0 then -1 else 1, if i // 4 == 0 then -1 else 1)
			table.insert(s.pts, { p + q * s.hi, c.r })
		end
	elseif c.k == "cyl" then
		s.k, s.c, s.r, s.half = "cyl", p, c.r, c.half
		s.rad = sqrt(c.r * c.r + c.half * c.half)
		local n = if c.r > 0.3 then 8 else 6
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			for _, y in { -c.half, c.half } do
				table.insert(s.pts, { p + create(math.cos(a) * c.r, y, math.sin(a) * c.r), 0 })
			end
		end
	else -- hull: 유리잔 몸통. 옆모습 표 {반지름, 높이}
		local P = c.prof
		local y0, y1 = P[1][2], P[#P][2]
		local r1 = 0
		for _, q in P do r1 = max(r1, q[1]) end
		s.k, s.c, s.r, s.r0, s.half = "cyl", create(0, (y0 + y1) / 2, 0), r1, P[1][1], (y1 - y0) / 2
		s.rad = sqrt(r1 * r1 + s.half * s.half)
		for j, q in P do
			if j % 2 == 1 or j == #P then
				for i = 0, 9 do
					local a = (i + j * 0.5) / 10 * math.pi * 2
					table.insert(s.pts, { create(math.cos(a) * q[1], q[2], math.sin(a) * q[1]), 0 })
				end
			end
		end
	end
	return s
end

-- ── 세계 ─────────────────────────────────────
function Phys.new(gravity: number)
	return setmetatable({
		g = gravity,
		boxes = {}, -- 모든 상자 (붙박이 + 움직이는 것)
		grid = {}, -- 붙박이만 담은 칸
		moving = {}, -- 그중 움직이는 상자만
		movers = {}, -- 움직이는 바닥 {boxes, v, w, pos}
		bodies = {}, -- 구르는 것들
		joints = {},
		contacts = {},
		nc = 0,
		cache = {},
		height = nil, -- 땅 높이 (x, z) -> y
		heightFr = 0.8,
	}, Phys)
end

-- 상자 하나. o: { hitP, hitC, ground, fr, tag, off?… }
function Phys:addBox(c: vector, h: vector, qv: vector?, qw: number?, o: any): any
	local b: any = o or {}
	b.c, b.h = c, h
	b.fr = b.fr or 0.7
	if b.hitP == nil then b.hitP = true end
	if b.hitC == nil then b.hitC = true end
	if b.ground == nil then b.ground = true end
	b.on = true
	b.cover = { false, false, false, false, false, false }
	boxAxes(b, qv or zero, qw or 1)
	table.insert(self.boxes, b)
	b.id = #self.boxes
	return b
end

-- 붙박이를 칸에 담고, 이웃과 맞붙어 가려진 면과 모서리를 미리 솎아 낸다
function Phys:bake()
	local S = {}
	for _, b in self.boxes do
		if not b.mover then
			table.insert(S, b)
		end
	end
	local function covered(b, p)
		for _, o in S do
			if o ~= b and abs(p.x - o.c.x) < o.ext.x + 0.01 and abs(p.z - o.c.z) < o.ext.z + 0.01 and abs(p.y - o.c.y) < o.ext.y + 0.01 and inBox(o, p, 0.006) then
				return true
			end
		end
		return false
	end
	for _, b in S do
		local ax, h = { b.X, b.Y, b.Z }, { b.h.x, b.h.y, b.h.z }
		-- 면: 바깥으로 살짝 나간 표본이 전부 다른 상자 속이면 가려진 면
		for a = 1, 3 do
			for si = 1, 2 do
				local s = if si == 1 then 1 else -1
				local u, v = a % 3 + 1, (a + 1) % 3 + 1
				local all = true
				for i = -2, 2 do
					for j = -2, 2 do
						local p = b.c + ax[a] * (s * (h[a] + 0.02)) + ax[u] * (h[u] * i * 0.49) + ax[v] * (h[v] * j * 0.49)
						if not covered(b, p) then all = false break end
					end
					if not all then break end
				end
				b.cover[(a - 1) * 2 + si] = all
			end
		end
		self:_edges(b, covered)
		local x0, x1, z0, z1 = floor((b.c.x - b.ext.x - 0.1) / CELL), floor((b.c.x + b.ext.x + 0.1) / CELL), floor((b.c.z - b.ext.z - 0.1) / CELL), floor((b.c.z + b.ext.z + 0.1) / CELL)
		for x = x0, x1 do
			for z = z0, z1 do
				local k = x * 4096 + z
				local g = self.grid[k]
				if not g then g = {} self.grid[k] = g end
				table.insert(g, b)
			end
		end
	end
end

-- 튀어나온 모서리만 {가운데에서 본 자리, 축, 반길이}
function Phys:_edges(b, covered: any?)
	local ax, h = { b.X, b.Y, b.Z }, { b.h.x, b.h.y, b.h.z }
	b.edges = {}
	for a = 1, 3 do
		local u, v = a % 3 + 1, (a + 1) % 3 + 1
		for su = -1, 1, 2 do
			for sv = -1, 1, 2 do
				local o = ax[u] * (su * h[u]) + ax[v] * (sv * h[v])
				local t0, t1 = -h[a], h[a]
				if covered then
					local out = (ax[u] * su + ax[v] * sv) * 0.03
					local N, lo, hi = 24, nil, nil
					for i = 0, N do
						local t = -h[a] * 0.995 + h[a] * 1.99 * i / N
						if not covered(b, b.c + o + out + ax[a] * t) and not covered(b, b.c + o + ax[u] * (su * 0.03) - ax[v] * (sv * 0.03) + ax[a] * t) and not covered(b, b.c + o - ax[u] * (su * 0.03) + ax[v] * (sv * 0.03) + ax[a] * t) then
							lo = lo or t
							hi = t
						end
					end
					if not lo then continue end
					t0, t1 = lo, hi
				end
				if t1 - t0 > 0.02 then
					table.insert(b.edges, { l = create(if a == 1 then 0 elseif u == 1 then su * h[1] else sv * h[1], if a == 2 then 0 elseif u == 2 then su * h[2] else sv * h[2], if a == 3 then 0 elseif u == 3 then su * h[3] else sv * h[3]), a = a, t0 = t0, t1 = t1 })
				end
			end
		end
	end
end

-- 움직이는 바닥: 상자 여러 개가 한 몸으로 움직인다
function Phys:addMover(pos: vector): any
	local m = { pos = pos, qv = zero, qw = 1, npos = pos, nqv = zero, nqw = 1, v = zero, w = zero, boxes = {}, belt = nil }
	table.insert(self.movers, m)
	return m
end

function Phys:addMoverBox(m, lc: vector, h: vector, qv: vector?, qw: number?, o: any): any
	o = o or {}
	o.mover = m
	local b = self:addBox(m.pos + lc, h, qv, qw, o)
	b.lc, b.lqv, b.lqw = lc, qv or zero, qw or 1
	self:_edges(b, nil)
	table.insert(m.boxes, b)
	table.insert(self.moving, b)
	return b
end

local function placeMover(m)
	local rot = m.qw < 0.999999
	for _, b in m.boxes do
		if rot or b.turned then
			b.turned = rot
			b.c = m.pos + V.qRot(m.qv, m.qw, b.lc)
			local v, w = V.qMul(m.qv, m.qw, b.lqv, b.lqw)
			boxAxes(b, v, w)
		else
			b.c = m.pos + b.lc
		end
	end
end

-- 곧바로 옮긴다 (속도를 주지 않는다)
function Phys:setMover(m, pos: vector, qv: vector?, qw: number?)
	m.pos, m.npos = pos, pos
	if qv then
		m.qv, m.qw, m.nqv, m.nqw = qv, qw, qv, qw
	end
	m.v, m.w = zero, zero
	placeMover(m)
end

function Phys:moveMover(m, pos: vector, qv: vector?, qw: number?)
	m.npos = pos
	if qv then
		m.nqv, m.nqw = qv, qw
	end
end

function Phys:addBody(b): any
	b.v, b.w = b.v or zero, b.w or zero
	b.qv, b.qw = b.qv or zero, b.qw or 1
	b.gs = b.gs or 1
	b.shapes = b.shapes or {}
	table.insert(self.bodies, b)
	Phys.refresh(b)
	return b
end

function Phys:removeBody(b)
	local i = table.find(self.bodies, b)
	if i then
		table.remove(self.bodies, i)
	end
	for j = #self.joints, 1, -1 do
		local q = self.joints[j]
		if q.a == b or q.b == b then
			table.remove(self.joints, j)
		end
	end
end

-- 자세에서 축과 무게중심을 다시 구한다. pos 는 원점, com 은 무게중심
function Phys.refresh(b)
	b.X, b.Y, b.Z = V.qAxes(b.qv, b.qw)
	b.com = b.pos + b.X * b.lcom.x + b.Y * b.lcom.y + b.Z * b.lcom.z
end

function Phys.setMass(b, m: number, lcom: vector, I: vector)
	b.m, b.im, b.lcom = m, 1 / m, lcom
	b.I = I
	b.ii = create(1 / I.x, 1 / I.y, 1 / I.z)
end

local function invI(b, t: vector): vector
	if b.locked then
		return zero
	end
	local ii = b.ii
	return b.X * (dot(b.X, t) * ii.x) + b.Y * (dot(b.Y, t) * ii.y) + b.Z * (dot(b.Z, t) * ii.z)
end
Phys.invI = invI

function Phys.impulse(b, j: vector)
	b.v += j * b.im
end

function Phys.impulseAt(b, j: vector, p: vector)
	b.v += j * b.im
	b.w += invI(b, cross(p - b.com, j))
end

function Phys.torque(b, t: vector)
	b.w += invI(b, t)
end

function Phys.pointVel(b, p: vector): vector
	return b.v + cross(b.w, p - b.com)
end

function Phys.toLocal(b, p: vector): vector
	local d = p - b.pos
	return create(dot(d, b.X), dot(d, b.Y), dot(d, b.Z))
end

function Phys.toWorld(b, p: vector): vector
	return b.pos + b.X * p.x + b.Y * p.y + b.Z * p.z
end

function Phys.dirWorld(b, p: vector): vector
	return b.X * p.x + b.Y * p.y + b.Z * p.z
end

-- 도형(문짝처럼 몸 안에서 따로 도는 것 포함)의 자기 좌표로
local function shapeLocal(b, s, p: vector): vector
	local q = Phys.toLocal(b, p)
	if s.pose then
		q = V.qRot(-s.pose.qv, s.pose.qw, q - s.pose.p)
	end
	return q
end
local function shapeWorld(b, s, q: vector): vector
	if s.pose then
		q = s.pose.p + V.qRot(s.pose.qv, s.pose.qw, q)
	end
	return b.pos + b.X * q.x + b.Y * q.y + b.Z * q.z
end
Phys.shapeWorld = shapeWorld

-- 도형 겉면에서 p 와 가장 가까운 점, 안쪽인지
function Phys.closest(b, s, p: vector, solid: boolean): (vector, boolean)
	local q = shapeLocal(b, s, p)
	local inside = sdf(s, q) <= 0
	if inside and solid then
		return p, true
	end
	return shapeWorld(b, s, closestLocal(s, q, solid)), inside
end

-- 가까운 상자 모으기: [lo, hi] 와 겹치는 것
function Phys:near(lo: vector, hi: vector, out)
	table.clear(out)
	local n = 0
	stamp += 1
	local st = stamp
	local grid = self.grid
	local x0, x1, y0, y1, z0, z1 = lo.x, hi.x, lo.y, hi.y, lo.z, hi.z
	for x = floor(x0 / CELL), floor(x1 / CELL) do
		for z = floor(z0 / CELL), floor(z1 / CELL) do
			local g = grid[x * 4096 + z]
			if g then
				for _, b in g do
					if b.st ~= st then
						b.st = st
						local c, e = b.c, b.ext
						if c.y - e.y < y1 and c.y + e.y > y0 and c.x - e.x < x1 and c.x + e.x > x0 and c.z - e.z < z1 and c.z + e.z > z0 then
							n += 1
							out[n] = b
						end
					end
				end
			end
		end
	end
	for _, b in self.moving do
		if b.on then
			local c, e = b.c, b.ext
			if c.x - e.x < x1 and c.x + e.x > x0 and c.z - e.z < z1 and c.z + e.z > z0 and c.y - e.y < y1 and c.y + e.y > y0 then
				n += 1
				out[n] = b
			end
		end
	end
	return n
end

-- ── 접촉 ─────────────────────────────────────
-- A: 구르는 몸, B: 상자나 다른 몸. n 은 A를 밀어내는 쪽
function Phys:_add(A, B, p: vector, n: vector, sep: number, mu: number, e: number, key: number, box, shape)
	local i = self.nc + 1
	self.nc = i
	local c = self.contacts[i]
	if not c then
		c = {}
		self.contacts[i] = c
	end
	c.A, c.B, c.p, c.n, c.sep, c.mu, c.e, c.key, c.box, c.shape = A, B, p, n, sep, mu, e, key, box, shape
	return c
end

local NEAR = {}

-- 물건 도형 하나와 주변 상자들
function Phys:_shapeVsBoxes(A, s, sid: number, boxes, nb: number, dt: number)
	local wc = shapeWorld(A, s, s.c)
	local fr, rest = A.fr, A.rest or 0
	local reach = s.rad + MARGIN + mag(A.v) * dt + 0.02
	for bi = 1, nb do
		local b = boxes[bi]
		if not b.hitC then continue end
		local d0 = wc - b.c
		if abs(d0.x) > b.ext.x + reach or abs(d0.y) > b.ext.y + reach or abs(d0.z) > b.ext.z + reach then continue end
		if boxDist(b, wc) > reach then continue end
		local mu = min(fr, b.fr)
		local mv = b.mover
		local vb = if mv then mv.v else zero
		local lim = MARGIN + max(0, mag(A.v - vb)) * dt + mag(A.w) * s.rad * dt
		local touched = false
		-- 1) 표본점 → 상자
		for i, q in s.pts do
			local p = shapeWorld(A, s, q[1])
			local d, n = boxDist(b, p)
			d -= q[2]
			if d < lim then
				-- 이어 붙인 바닥의 옆면은 턱이 아니다: 바로 아래를 다른 바닥이 받치고 있으면 넘어간다
				if abs(n.y) < 0.75 and self:_seam(b, p, q[2], boxes, nb) then continue end
				self:_add(A, mv, p - n * q[2], n, d, mu, rest, sid * 64 + i + b.id * 65536, b, s)
				if d < 0.01 then touched = true end
			end
		end
		-- 2) 상자 모서리 → 겉면
		for ei, ed in b.edges do
			local dir = if ed.a == 1 then b.X elseif ed.a == 2 then b.Y else b.Z
			local o = b.c + b.X * ed.l.x + b.Y * ed.l.y + b.Z * ed.l.z
			local tc = dot(wc - o, dir)
			local perp = mag(wc - o - dir * tc)
			if perp > reach or tc < ed.t0 - reach or tc > ed.t1 + reach then continue end
			local lo, hi = max(ed.t0, tc - s.rad), min(ed.t1, tc + s.rad)
			if lo > hi then
				lo = clamp(tc, ed.t0, ed.t1)
				hi = lo
			end
			local la, lb = shapeLocal(A, s, o + dir * lo), shapeLocal(A, s, o + dir * hi)
			local t0, t1 = 0, 1
			local lab = lb - la
			for _ = 1, 9 do
				local m1, m2 = t0 + (t1 - t0) * 0.382, t0 + (t1 - t0) * 0.618
				if sdf(s, la + lab * m1) < sdf(s, la + lab * m2) then t1 = m2 else t0 = m1 end
			end
			local t = (t0 + t1) / 2
			if t < 0.03 then t = 0 elseif t > 0.97 then t = 1 end
			local lp = la + lab * t
			local d = sdf(s, lp)
			if d < lim and d > -0.25 then
				local ln = sdfNormal(s, lp)
				if s.pose then ln = V.qRot(s.pose.qv, s.pose.qw, ln) end
				local n = -Phys.dirWorld(A, ln)
				local p = shapeWorld(A, s, lp)
				-- 모서리의 바깥쪽을 향할 때만 (안쪽을 향하면 면 접촉이 맡는다)
				local ou, ov = p - b.c, 0
				local lx, ly, lz = dot(ou, b.X), dot(ou, b.Y), dot(ou, b.Z)
				ov = (if ed.a ~= 1 then dot(n, b.X) * math.sign(lx) else 0)
				local ov2 = (if ed.a ~= 2 then dot(n, b.Y) * math.sign(ly) else 0)
				local ov3 = (if ed.a ~= 3 then dot(n, b.Z) * math.sign(lz) else 0)
				if ov < -0.02 or ov2 < -0.02 or ov3 < -0.02 then continue end
				self:_add(A, mv, p, n, d, mu, rest, sid * 64 + 40 + ei + b.id * 65536, b, s)
				if d < 0.01 then touched = true end
			end
		end
		if touched then
			A.touchBox = b
		end
	end
end

function Phys:_seam(b, p: vector, r: number, boxes, nb: number): boolean
	local q = p - UP * (r + 0.09)
	local top = p.y - r
	if top < b.c.y + b.ext.y - 0.12 then
		return false
	end
	for i = 1, nb do
		local o = boxes[i]
		if o ~= b and o.ground and abs(q.y - o.c.y) < o.ext.y + 0.02 and inBox(o, q, 0.03) then
			return true
		end
	end
	return false
end

-- 땅(높이표)과 표본점
function Phys:_shapeVsLand(A, s, sid: number, dt: number)
	local H = self.height
	if not H then return end
	local wc = shapeWorld(A, s, s.c)
	if wc.y - s.rad > H(wc.x, wc.z) + 1.5 then return end
	local lim = MARGIN + mag(A.v) * dt
	for i, q in s.pts do
		local p = shapeWorld(A, s, q[1])
		local h = H(p.x, p.z)
		if p.y - q[2] - h < lim + 0.6 then
			local n = vector.normalize(create(h - H(p.x + 0.3, p.z), 0.3, h - H(p.x, p.z + 0.3)))
			local d = (p.y - h) * n.y - q[2]
			if d < lim then
				self:_add(A, nil, p - n * q[2], n, max(d, -0.4), min(A.fr, self.heightFr), 0, sid * 64 + i, "land", s)
			end
		end
	end
end

-- 서 있는 캡슐(사람)과 상자들. 넘어진 사람도 같은 셈을 쓴다
function Phys:_capVsBoxes(P, boxes, nb: number, dt: number)
	local ax = P.Y
	local a, c2 = P.com - ax * P.half, P.com + ax * P.half
	local ab = c2 - a
	local L2 = dot(ab, ab)
	for bi = 1, nb do
		local b = boxes[bi]
		if not b.hitP or (P.flat and not b.hitFlat) then continue end
		local vb = if b.mover then b.mover.v else zero
		local lim = MARGIN + mag(P.v - vb) * dt
		-- 선분과 상자의 가장 가까운 짝 (번갈아 투영)
		local t = 0.5
		for _ = 1, 5 do
			local q = boxClosest(b, a + ab * t)
			t = clamp(dot(q - a, ab) / L2, 0, 1)
		end
		local p = a + ab * t
		local d, n = boxDist(b, p)
		if d - P.r < lim then
			if P.locked and abs(n.y) < 0.75 and self:_seam(b, p, P.r, boxes, nb) then continue end
			self:_add(P, b.mover, p - n * P.r, n, d - P.r, min(P.fr, b.fr), 0, b.id * 65536 + 1, b, nil)
		end
		if not P.locked then
			for i, q in { a, c2 } do
				local d2, n2 = boxDist(b, q)
				if d2 - P.r < lim then
					self:_add(P, b.mover, q - n2 * P.r, n2, d2 - P.r, min(P.fr, b.fr), 0, b.id * 65536 + 1 + i, b, nil)
				end
			end
		end
	end
	local H = self.height
	if H then
		for i, q in { a, c2 } do
			local h = H(q.x, q.z)
			if q.y - P.r < h + 0.3 + mag(P.v) * dt then
				local n = vector.normalize(create(h - H(q.x + 0.3, q.z), 0.3, h - H(q.x, q.z + 0.3)))
				local d = (q.y - h) * n.y - P.r
				if d < MARGIN then
					self:_add(P, nil, q - n * P.r, n, max(d, -0.4), min(P.fr, self.heightFr), 0, i, "land", nil)
				end
			end
		end
	end
end
-- 사람 캡슐과 물건 도형: 선분 위에서 겉면까지 가장 가까운 곳을 찾는다
function Phys:_capVsShape(P, A, s, sid: number, dt: number)
	local wc = shapeWorld(A, s, s.c)
	if mag(wc - P.com) > s.rad + P.half + P.r + 0.2 then return end
	local a, b = shapeLocal(A, s, P.com - P.Y * P.half), shapeLocal(A, s, P.com + P.Y * P.half)
	local ab = b - a
	local t0, t1 = 0, 1
	for _ = 1, 8 do
		local m1, m2 = t0 + (t1 - t0) * 0.382, t0 + (t1 - t0) * 0.618
		if sdf(s, a + ab * m1) < sdf(s, a + ab * m2) then t1 = m2 else t0 = m1 end
	end
	local q = a + ab * ((t0 + t1) / 2)
	local d = sdf(s, q) - P.r
	if d < MARGIN + mag(P.v - A.v) * dt then
		local ln = sdfNormal(s, q)
		if s.pose then ln = V.qRot(s.pose.qv, s.pose.qw, ln) end
		local n = Phys.dirWorld(A, ln) -- 물건에서 사람 쪽
		local p = shapeWorld(A, s, q) - n * (P.r + d * 0.5)
		self:_add(P, A, p, n, d, min(P.fr, A.fr), 0, sid + 128, nil, s)
	end
end

-- ── 한 걸음 ───────────────────────────────────
function Phys:step(dt: number)
	local g = self.g
	for _, m in self.movers do
		if m.belt then
			m.v, m.w = m.belt, zero
		else
			m.v = (m.npos - m.pos) / dt
			local dv, dw = V.qMul(m.nqv, m.nqw, -m.qv, m.qw)
			m.w = V.qLog(dv, dw) / dt
		end
	end
	self.nc = 0
	local B = self.bodies
	local nn = -1
	for _, b in B do
		if not b.off then
			b.v += create(0, -g * b.gs * dt, 0)
			local ld, ad = b.ld or 0, b.ad or 0
			if ld > 0 then b.v /= 1 + ld * dt end
			if ad > 0 then b.w /= 1 + ad * dt end
			b.touchBox = nil
		end
	end
	for bi, b in B do
		if b.off then continue end
		if b.player then
			local r = 0.7 + mag(b.v) * dt
			local n = self:near(b.com - create(r, r, r), b.com + create(r, r, r), NEAR)
			nn = -1
			self:_capVsBoxes(b, NEAR, n, dt)
			if not b.flat then
				for bj, o in B do
					if o.off or o == b then continue end
					if o.player then
						if bj > bi and not o.flat then
							local d = b.com - o.com
							if b.locked and o.locked and abs(d.y) < b.half * 2 then d = create(d.x, 0, d.z) end
							local l = mag(d)
							if l < b.r + o.r + MARGIN and l > 1e-4 then
								self:_add(b, o, o.com + d * 0.5, d / l, l - b.r - o.r, 0, 0, 3, nil, nil)
							end
						end
					elseif o.cargo then
						for si, s in o.shapes do
							self:_capVsShape(b, o, s, si, dt)
						end
					end
				end
			end
		else
			local n = nn
			if n < 0 then -- 한 물건의 여러 부분은 둘레 상자를 같이 쓴다
				local lo, hi, v = b.com, b.com, 0
				for _, o in B do
					if o.cargo then
						local r = o.reach
						lo, hi, v = vector.min(lo, o.com - create(r, r, r)), vmax(hi, o.com + create(r, r, r)), max(v, mag(o.v))
					end
				end
				v = v * dt + MARGIN
				n = self:near(lo - create(v, v, v), hi + create(v, v, v), NEAR)
				nn = n
			end
			for si, s in b.shapes do
				if n > 0 then self:_shapeVsBoxes(b, s, si, NEAR, n, dt) end
				self:_shapeVsLand(b, s, si, dt)
			end
		end
	end
	-- 준비
	local C, nc, idt = self.contacts, self.nc, 1 / dt
	local old, new = self.cache, {}
	for i = 1, nc do
		local c = C[i]
		local A, D, n, p = c.A, c.B, c.n, c.p
		local ra = p - A.com
		c.ra = ra
		local van = A.v + cross(A.w, ra)
		local k = A.im
		local iAn = invI(A, cross(ra, n))
		k += dot(cross(iAn, ra), n)
		local dyn = D and D.im
		c.dyn = dyn
		local vb = zero
		if dyn then
			local rb = p - D.com
			c.rb = rb
			c.iBn = invI(D, cross(rb, n))
			k += D.im + dot(cross(c.iBn, rb), n)
			vb = D.v + cross(D.w, rb)
		elseif D then
			vb = D.v + (if D.belt then zero else cross(D.w, p - D.pos))
		end
		c.vb = vb
		c.iAn, c.kn = iAn, 1 / k
		local rel = van - vb
		local vn = dot(rel, n)
		local sep = c.sep
		local bias
		if sep > 0 then
			bias = sep * idt
		else
			bias = -min(0.18 * idt * max(0, -sep - SLOP), 2.2)
		end
		if c.e > 0 and vn < -0.5 and sep < 0.03 then
			bias = min(bias, c.e * vn)
		end
		c.bias = bias
		-- 마찰 방향: 미끄러지는 쪽 하나와 그 옆
		local t = rel - n * vn
		local tl = mag(t)
		if tl > 1e-3 then
			t /= tl
		else
			t = if abs(n.x) < 0.7 then vector.normalize(cross(n, create(1, 0, 0))) else vector.normalize(cross(n, UP))
		end
		local t2 = cross(n, t)
		c.t, c.t2 = t, t2
		local iA1, iA2 = invI(A, cross(ra, t)), invI(A, cross(ra, t2))
		local k1, k2 = A.im + dot(cross(iA1, ra), t), A.im + dot(cross(iA2, ra), t2)
		if dyn then
			local rb = c.rb
			c.iB1, c.iB2 = invI(D, cross(rb, t)), invI(D, cross(rb, t2))
			k1 += D.im + dot(cross(c.iB1, rb), t)
			k2 += D.im + dot(cross(c.iB2, rb), t2)
		end
		c.iA1, c.iA2, c.k1, c.k2 = iA1, iA2, 1 / k1, 1 / k2
		c.jt, c.jt2 = 0, 0
		-- 지난번 힘으로 데워서 시작한다
		local key = c.key + (A.uid or 0) * 268435456
		c.ck = key
		local j = old[key]
		c.jn = if j then j * 0.85 else 0
		if c.jn > 0 then
			A.v += n * (c.jn * A.im)
			A.w += iAn * c.jn
			if dyn then
				D.v -= n * (c.jn * D.im)
				D.w -= c.iBn * c.jn
			end
		end
	end
	for _, q in self.joints do
		local a, b = q.a, q.b
		local ra, rb = Phys.dirWorld(a, q.la - a.lcom), Phys.dirWorld(b, q.lb - b.lcom)
		q.ra, q.rb = ra, rb
		-- 세 축 유효질량 역행렬
		local function col(e)
			return e * (a.im + b.im) - cross(ra, invI(a, cross(ra, e))) - cross(rb, invI(b, cross(rb, e)))
		end
		local c1, c2, c3 = col(create(1, 0, 0)), col(create(0, 1, 0)), col(create(0, 0, 1))
		local x1, x2, x3 = cross(c2, c3), cross(c3, c1), cross(c1, c2)
		local det = dot(c1, x1)
		q.r1, q.r2, q.r3 = x1 / det, x2 / det, x3 / det
		q.bias = V.capLen((a.com + ra - b.com - rb) * (0.25 * idt), 6)
		q.j = (q.j or zero) * 0.9
		a.v += q.j * a.im
		a.w += invI(a, cross(ra, q.j))
		b.v -= q.j * b.im
		b.w -= invI(b, cross(rb, q.j))
	end
	-- 풀기
	for _ = 1, ITER do
		for _, q in self.joints do
			local a, b = q.a, q.b
			local e = b.v + cross(b.w, q.rb) - a.v - cross(a.w, q.ra) - q.bias
			local j = create(dot(q.r1, e), dot(q.r2, e), dot(q.r3, e))
			q.j += j
			a.v += j * a.im
			a.w += invI(a, cross(q.ra, j))
			b.v -= j * b.im
			b.w -= invI(b, cross(q.rb, j))
		end
		for i = 1, nc do
			local c = C[i]
			local A, D, dyn = c.A, c.B, c.dyn
			local n = c.n
			local ra = c.ra
			-- 마찰
			local mj = c.mu * c.jn
			if mj > 0 then
				local rel = A.v + cross(A.w, ra) - (if dyn then D.v + cross(D.w, c.rb) else c.vb)
				local o1, o2 = c.jt, c.jt2
				local a1, a2 = o1 - dot(rel, c.t) * c.k1, o2 - dot(rel, c.t2) * c.k2
				local l = sqrt(a1 * a1 + a2 * a2)
				if l > mj then
					a1 *= mj / l
					a2 *= mj / l
				end
				c.jt, c.jt2 = a1, a2
				local d1, d2 = a1 - o1, a2 - o2
				local j = c.t * d1 + c.t2 * d2
				A.v += j * A.im
				A.w += c.iA1 * d1 + c.iA2 * d2
				if dyn then
					D.v -= j * D.im
					D.w -= c.iB1 * d1 + c.iB2 * d2
				end
			end
			-- 밀어내기
			local rel = A.v + cross(A.w, ra) - (if dyn then D.v + cross(D.w, c.rb) else c.vb)
			local o = c.jn
			local nn = o - (dot(rel, n) + c.bias) * c.kn
			if nn < 0 then nn = 0 end
			local d = nn - o
			if d ~= 0 then
				c.jn = nn
				A.v += n * (d * A.im)
				A.w += c.iAn * d
				if dyn then
					D.v -= n * (d * D.im)
					D.w -= c.iBn * d
				end
			end
		end
	end
	for i = 1, nc do
		local c = C[i]
		if c.jn > 0 then
			new[c.ck] = c.jn
		end
	end
	self.cache = new
	-- 옮기기
	for _, b in B do
		if b.off then continue end
		b.com += b.v * dt
		if not b.locked then
			local w = b.w
			local l = mag(w)
			if l > 1e-6 then
				local a = l * dt
				local v2, w2 = V.qMul(w * (math.sin(a / 2) / l), math.cos(a / 2), b.qv, b.qw)
				b.qv, b.qw = V.qNorm(v2, w2)
				b.X, b.Y, b.Z = V.qAxes(b.qv, b.qw)
			end
		else
			b.w = zero
		end
		b.pos = b.com - b.X * b.lcom.x - b.Y * b.lcom.y - b.Z * b.lcom.z
	end
	for _, m in self.movers do
		if not m.belt and (m.npos ~= m.pos or m.nqv ~= m.qv) then
			m.pos, m.qv, m.qw = m.npos, m.nqv, m.nqw
			placeMover(m)
		end
	end
end

-- 발밑으로 쏘는 줄: 상자·땅·(원하면) 물건. 가장 가까운 것 {d, n, box | body}
-- 여러 줄을 한자리에서 쏠 때는 aim 으로 둘레 상자를 한 번만 모은다
local RN, rn = {}, 0
function Phys:aim(p: vector, len: number)
	rn = self:near(p - create(0.25, len, 0.25), p + create(0.25, 0.02, 0.25), RN)
end
function Phys:castDown(p: vector, len: number, cargo: any?)
	local bd, bn, bb, bo = len, nil, nil, nil
	local n = rn
	for i = 1, n do
		local b = RN[i]
		if b.ground then
			local d, nn = rayDown(b, p, bd)
			if d and d < bd then
				bd, bn, bb = d, nn, b
			end
		end
	end
	local H = self.height
	if H then
		local h = H(p.x, p.z)
		if p.y - h < bd and p.y - h > -0.5 then
			bd = max(p.y - h, 0)
			bn, bb = vector.normalize(create(h - H(p.x + 0.3, p.z), 0.3, h - H(p.x, p.z + 0.3))), "land"
		end
	end
	if cargo then
		for _, b in cargo do
			for _, s in b.shapes do
				local wc = shapeWorld(b, s, s.c)
				if V.hyp(wc.x - p.x, wc.z - p.z) > s.rad or wc.y - s.rad > p.y or wc.y + s.rad < p.y - bd then continue end
				local t = 0
				for _ = 1, 12 do
					local q = shapeLocal(b, s, p - UP * t)
					local d = sdf(s, q)
					if d < 0.004 then
						if t > 0.02 and t < bd then
							local ln = sdfNormal(s, q)
							if s.pose then ln = V.qRot(s.pose.qv, s.pose.qw, ln) end
							bd, bn, bb, bo = t, Phys.dirWorld(b, ln), nil, b
						end
						break
					end
					t += d
					if t > bd then break end
				end
			end
		end
	end
	if not bn then
		return nil
	end
	return bd, bn, bb, bo
end

return Phys
