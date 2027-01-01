--!nonstrict
--!native
--!optimize 2
-- 코스 조립: 구간(Segs)을 차례로 이어 붙여 장애물 몸통과 길을 만든다.
-- 장애물의 움직임은 거의 다 "시각 t의 자리"를 돌려주는 함수라서, 서버와 모든 화면이 시계만 맞으면 똑같은 것을 본다.
local V = require("../sim/Vec")
local Rng = require("./Rng")
local Shapes = require("./Shapes")
local create, mag = vector.create, vector.magnitude
local qRot, qMul, qAxis, qInv, qLog = V.qRot, V.qMul, V.qAxis, V.qInv, V.qLog
local X, Y, Z = create(1, 0, 0), create(0, 1, 0), create(0, 0, 1)
local sin, cos = math.sin, math.cos
local zero = vector.zero

local Course = {}
Course.__index = Course

-- y → x → z 차례로 돌린 자세
local function qe(x, y, z)
	local qv, qw = qAxis(Y, y or 0)
	if x and x ~= 0 then qv, qw = qMul(qv, qw, qAxis(X, x)) end
	if z and z ~= 0 then qv, qw = qMul(qv, qw, qAxis(Z, z)) end
	return qv, qw
end
Course.qe = qe

local Seg = {}
Seg.__index = Seg
local function newSeg(course, i, kind, o, yaw)
	local qv, qw = qe(0, yaw, 0)
	return setmetatable({ course = course, i = i, kind = kind, opt = o, o = zero, yaw = yaw, qv = qv, qw = qw, L = 20, W = 12, dy = 0, turn = 0, s0 = 0, bodies = {}, parts = {}, movers = {}, m = if o.mirror then -1 else 1 }, Seg)
end
-- 구간 좌표 ↔ 경주 좌표
function Seg:toWorld(x, y, z) return qRot(self.qv, self.qw, create(x, y, z)) + self.o end
function Seg:toLocal(p)
	local s, c = sin(self.yaw), cos(self.yaw)
	local x, z = p.x - self.o.x, p.z - self.o.z
	return c * x - s * z, p.y - self.o.y, s * x + c * z
end

-- 몸통 하나. parts: { s 모양, p 자리, qv·qw 회전, role, pow, look }
-- role: floor 바닥 · solid 벽 · hit 맞으면 나자빠짐 · bump 튕김
-- move(t, P, qv, qw) → 그 시각의 자리 / step(b, race, dt) + place(b, P, qv, qw) → 사정에 따라 달라지는 것
function Seg:add(d)
	local C = self.course
	local lp = d.p or zero
	local lv, lw = d.qv, d.qw
	if not lv then lv, lw = qe(d.rx, d.ry, d.rz) end
	local b = { id = #C.bodies + 1, seg = self.i, kind = d.kind or "part", look = d.look or {}, fixed = not (d.move or d.step), live = d.live, step = d.step, dead = false, st = d.st or {}, parts = {}, R = 0, vel = zero, ang = zero, lp = lp }
	local so, sv, sw = self.o, self.qv, self.qw
	local function wrap(p, v, w)
		local a, c = qMul(sv, sw, v, w)
		return qRot(sv, sw, p) + so, a, c
	end
	if d.move then
		local f = d.move
		b.pose = function(t) return wrap(f(t, lp, lv, lw)) end
	elseif d.step then
		local f = d.place
		b.pose = function() return wrap(f(b, lp, lv, lw)) end
	else
		local p, v, w = wrap(lp, lv, lw)
		b.pose = function() return p, v, w end
	end
	b.pos, b.qv, b.qw = b.pose(0)
	for i, a in d.parts do
		local q = { b = b, s = a.s, p = a.p or zero, v = a.qv or zero, w = a.qw or 1, role = a.role or "solid", pow = a.pow or 1, look = a.look or {}, soft = a.soft or 0, R = a.s.R, j = i }
		q.same = q.p == zero and q.v == zero
		b.parts[i] = q
		b.R = math.max(b.R, mag(q.p) + a.s.R)
		table.insert(self.parts, q)
	end
	Course.place(b)
	if d.belt then b.belt = qRot(sv, sw, d.belt) end
	table.insert(C.bodies, b)
	table.insert(self.bodies, b)
	if not b.fixed then table.insert(self.movers, b) end
	return b
end
-- 조각마다의 자리를 몸통 자리에 맞춘다
function Course.place(b)
	local p, v, w = b.pos, b.qv, b.qw
	for _, a in b.parts do
		if a.same then
			a.P, a.qv, a.qw = p, v, w
		else
			a.P = qRot(v, w, a.p) + p
			a.qv, a.qw = qMul(v, w, a.v, a.w)
		end
	end
end
-- 몸통을 시각 t로 옮기고 빠르기를 구한다
function Course.moveTo(b, t, dt)
	local p0, v0, w0 = b.pos, b.qv, b.qw
	local p, v, w = b.pose(t)
	b.pos, b.qv, b.qw = p, v, w
	if dt > 0 then
		b.vel = (p - p0) / dt
		local iv, iw = qInv(v0, w0)
		b.ang = qLog(qMul(v, w, iv, iw)) / dt
	else
		b.vel, b.ang = zero, zero
	end
	Course.place(b)
end

-- 자주 쓰는 바닥판: 윗면이 y인 상자
function Seg:floor(x, y, z, w, l, o)
	o = o or {}
	local h = o.h or 0.9
	local look = { w = w, h = h, l = l }
	for k, q in o.look or {} do look[k] = q end
	return self:add({ kind = o.kind or "floor", p = create(x, y - h / 2, z), rx = o.rx, ry = o.ry, rz = o.rz, belt = o.belt, look = look, parts = { { s = Shapes.box(w, h, l), role = "floor", look = o.look } } })
end

local SEG -- Segs 가 채운다
function Course.new(spec, seed)
	SEG = SEG or require("./Segs")(Course)
	-- 도착점이 정해진 코스는 한 번 헛돌려 보고 출발점을 거꾸로 구한다: 길이가 달라져도 결승선은 늘 같은 자리
	local origin = spec.origin or zero
	if spec.goalAt and not spec.dry then
		local q = table.clone(spec)
		q.dry, q.origin = true, zero
		origin = spec.goalAt - Course.new(q, seed)["end"]
	end
	local self = setmetatable({ spec = spec, seed = seed, R = Rng(seed * 7919 + 17), bodies = {}, segs = {}, cps = {}, length = 0 }, Course)
	local R = self.R
	local at, yaw = origin, spec.yaw or 0
	for i, e in spec.segs do
		local kind, o = e[1], table.clone(e[2] or {})
		if type(kind) == "table" then kind = kind[math.floor(R() * #kind) + 1] end
		if o.mirror == nil then o.mirror = R() < 0.5 end
		local s = newSeg(self, i, kind, o, yaw)
		s.o, s.s0 = at, self.length
		self.segs[i] = s
		SEG[kind](s, o, R)
		self:_seal(i - 1)
		if s.turn ~= 0 then
			local c = s:toWorld(0, s.dy, s.L / 2)
			yaw += s.turn
			at = create(c.x + sin(yaw) * s.L / 2, c.y, c.z + cos(yaw) * s.L / 2)
		else
			at = s:toWorld(0, s.dy, s.L)
		end
		self.length += s.L
	end
	self.start, self.goal = self.segs[1], self.segs[#self.segs]
	self["end"] = at
	-- 움직이는 것과 멈춘 것을 나눠 둔다
	self.byId = self.bodies
	return self
end
-- 앞 구간의 끝을 이번 구간의 폭에 맞춰 마무리한다. 좁아지는 자리에는 막이 튜브를 놓아서 앞만 보고 달리다 빠지지 않게
function Course:_seal(i)
	local s, n, p = self.segs[i], self.segs[i + 1], self.segs[i - 1]
	if not (s and n) then return end
	local function w(q) return math.max(11.6, math.min(15.4, q.inW or q.W)) end
	if s.seal then return s.seal(w(p), w(n), p.inW or p.W, n.inW or n.W) end
	if not n.seal and s.W - n.W > 1 then
		for e = -1, 1, 2 do
			local a, b = n.W / 2 + 0.32, s.W / 2 - 0.36
			local qv, qw = qe(math.pi / 2, math.pi / 2, 0)
			s:add({ kind = "guard", p = create(e * (a + b) / 2, 0.24 + s.dy, s.L - 0.36), qv = qv, qw = qw, look = { r = 0.3, l = b - a + 0.3, c = if e > 0 then 1 else 0 }, parts = { { s = Shapes.cap(0.3, b - a - 0.3), role = "solid" } } })
		end
	end
end
-- 어느 구간의 어디쯤인지. 가까운 구간만 차례로 넘겨 본다 → L = { x, y, z 구간 좌표, i 구간 번호, s 길을 따라 잰 거리 }
function Course:locate(p, i, out)
	local S = self.segs
	i = math.clamp(i, 1, #S)
	local x, y, z
	for _ = 1, 4 do
		local s = S[i]
		x, y, z = s:toLocal(p)
		if s.turn ~= 0 and z > s.L / 2 and i < #S then
			x, y, z = S[i + 1]:toLocal(p)
			if z >= 0 then
				i += 1
				continue
			end
			z += s.L
			y += s.dy
			break
		end
		if z > s.L and i < #S then
			i += 1
			continue
		end
		if z < 0 and i > 1 then
			local q = S[i - 1]
			local _, _, qz = q:toLocal(p)
			if qz < q.L or q.turn ~= 0 then
				i -= 1
				continue
			end
		end
		break
	end
	out.x, out.y, out.z, out.i = x, y, z, i
	out.s = S[i].s0 + math.max(-2, math.min(S[i].L, z))
	return out
end
-- 길을 따라 s미터 지점 (카메라용): 자리와 방향
function Course:at(s)
	local S = self.segs
	local i = 1
	while i < #S and s > S[i].s0 + S[i].L do i += 1 end
	local g = S[i]
	local z = math.clamp(s - g.s0, 0, g.L)
	local k = z / g.L
	return g:toWorld(0, if g.rise then g.rise(z) else g.dy * k, z), g.yaw + math.clamp(k * 1.6 - 0.3, 0, 1) * g.turn
end
return Course
