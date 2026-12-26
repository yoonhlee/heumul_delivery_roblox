--!nonstrict
--!native
--!optimize 2
-- 장애물 모음. 모두 game.clock(판이 시작된 뒤 흐른 시간)만 보고 움직여서, 같은 때 같은 짓을 하면 늘 같은 결과가 난다.
-- 그래서 2인용에서도 장애물은 서로 맞춰 줄 필요가 없다: 시계만 맞으면 두 화면이 똑같다.
-- 세게 치는 것들(눈덩이, 오토바이, 간판, 쿵돌이, 회오리)은 물리 충돌 대신 game:smack / game:bop 으로 정해진 만큼만 밀친다.
local V = require("./Vec")
local Phys = require("./Phys")
local create = vector.create
local clamp, min, max, abs, sin, cos, sign, pi = math.clamp, math.min, math.max, math.abs, math.sin, math.cos, math.sign, math.pi
local smooth, hyp = V.smooth, V.hyp
local H = {}

-- ax 'x': 길이 +x로 간다. ax 'z': 길이 -z로 간다. u = 앞으로 간 거리, v = 오른쪽
local function frame(ax: string, ox: number, oz: number)
	local z = ax == "z"
	return {
		ax = ax, ox = ox, oz = oz,
		rx = if z then 1 else 0, rz = if z then 0 else 1,
		at = function(u: number, v: number): (number, number)
			if z then return ox + v, oz - u end
			return ox + u, oz + v
		end,
		uv = function(x: number, zz: number): (number, number)
			if z then return oz - zz, x - ox end
			return x - ox, zz - oz
		end,
	}
end
H.frame = frame

-- 한 사람이 감당하는 무게. 무거워서 느릿느릿 걸을수록 발을 땅에 박고 버텨서 바람과 모래에 덜 밀린다
local function heft(g): number
	local k = 1
	for _, p in g.players do
		if p.grips then k = min(k, p.speedK) end
	end
	return clamp(1.2 - g.cargo.mass / #g.players / 75, if g.dragging then 0.16 else 0.3, 1.1) * clamp(k / 0.62, 0.4, 1)
end

-- 켜졌다 꺼지는 박자. t=0부터 off초 쉬고 on초 분다. warn초 전부터 낌새가 보인다.
local function pulse(t: number, c, phase: number?): (number, number)
	local p = (t - (phase or c.phase or 0)) % (c.on + c.off)
	if p < c.off then
		return 0, clamp((p - (c.off - c.warn)) / c.warn, 0, 1)
	end
	return smooth(0, 0.28, p - c.off) * (1 - smooth(c.on - 0.25, c.on, p - c.off)), 1
end
local function calm(c, phase, t0: number, t1: number): boolean
	local t = t0
	while t <= t1 do
		if (pulse(t, c, phase)) > 0.1 then return false end
		t += 0.1
	end
	return true
end

local function class(id: string)
	local C: any = { id = id }
	C.__index = C
	function C:reset() end
	function C:base(g, c)
		self.g, self.c, self.F = g, c, frame(c.ax or "x", c.ox, c.oz)
		self.sOf = function(u) return (g.lv:project(self.F.at(u, 0))) end
	end
	return C
end
local function inst(C, g, c, id: string?): any
	local self = setmetatable({}, C)
	self:base(g, c)
	self.id = id or C.id
	return self
end
local function push(parts, x, y, z)
	local d = create(x, y, z)
	for _, p in parts do p.v += d end
end

-- ── 바람: 구역 안의 모두를 한쪽으로 민다. 바위 뒤(shelter)는 안전하다 ──
local Wind = class("wind")
H.Wind = Wind
function Wind.new(g, c)
	local self = inst(Wind, g, c)
	self.k, self.warn = 0, 0
	return self
end
function Wind:reset() self.k, self.warn, self.told = 0, 0, false end
function Wind:cover(x, z): boolean
	local u, v = self.F.uv(x, z)
	if v * self.c.dir >= 1.15 then return false end
	for _, s in self.c.shelters do
		if abs(u - s.u) < s.w then return true end
	end
	return false
end
function Wind:_in(p: vector): boolean
	local c = self.c
	local u, v = self.F.uv(p.x, p.z)
	return u > 0 and u < c.len and abs(v) < c.hw + 1.2 and p.y > c.y - 0.5 and p.y < c.y + 5 and not self:cover(p.x, p.z)
end
function Wind:step(dt, g)
	local c, was = self.c, self.k
	self.k, self.warn = pulse(g.now, c)
	if self.warn > 0 and not self.told then
		self.told = true
		g:emit({ t = "windWarn" })
	end
	if self.warn == 0 then self.told = false end
	if was == 0 and self.k > 0 then g:emit({ t = "windOn", dur = c.on }) end
	if self.k <= 0 then return end
	local a, F = c.acc * self.k * c.dir, self.F
	for _, p in g.players do
		if p.state ~= "gone" and self:_in(p.pos) then
			p.body.v += create(F.rx, 0, F.rz) * (a * dt)
			p.blown = 0.2
		end
	end
	local cg = g.cargo
	if cg and g.phase == "carry" and self:_in(cg.root.com) then
		-- 미끄럽거나 팔딱이는 물건은 이미 버거우니 바람을 덜 탄다
		local w = 0.62 * heft(g) * (if cg.adj == "slippery" or cg.adj == "flopping" then 1 - 0.22 * min(1.6, cg.s) else 1)
		push(cg.parts, F.rx * a * w * dt, 0, F.rz * a * w * dt)
	end
end
function Wind:gates()
	local c, out = self.c, {}
	local L = { 0 }
	for _, s in c.shelters do table.insert(L, s.u) end
	table.insert(L, c.len)
	for i = 1, #L - 1 do
		local a = L[i] + (if i > 1 then c.shelters[i - 1].w - 0.4 else 0)
		local b = L[i + 1] - (if i == #L - 1 then 0 else c.shelters[i].w - 0.5)
		table.insert(out, { s0 = self.sOf(a), s1 = self.sOf(b), slack = 0.3, ok = function(_, t1) return calm(c, nil, self.g.now, self.g.now + t1) end })
	end
	return out
end

-- ── 길을 가로지르는 것: 눈덩이, 배달 오토바이 ──
local Crosser = class("crosser")
H.Crosser = Crosser
function Crosser.new(g, c)
	local self = inst(Crosser, g, c, c.kind)
	local d, P = 0, {}
	for i, p in c.prof do
		if i > 1 then d += hyp(p[1] - c.prof[i - 1][1], p[2] - c.prof[i - 1][2]) end
		P[i] = { v = p[1], y = p[2], d = d }
	end
	self.P, self.len, self.T = P, d, d / c.speed
	-- 한 줄에 여럿이 앞뒤로 따라온다: 앞의 것이 끝까지 굴러간 뒤에야 처음으로 돌아가도록 나눠 맡는다
	self.items = {}
	for _, l in c.lanes do
		local n = math.ceil(self.T / l.period + 0.02)
		for k = 0, n - 1 do
			table.insert(self.items, { l = { u = l.u, dir = l.dir or 1, y = l.y, period = l.period * n, phase = l.phase + l.period * k }, v = 0, y = -40, y0 = -40, d = 0, on = false, hit = false, x = 0, z = 0, hop = 0, dir = 1 })
		end
	end
	local function tv(v)
		for i = 2, #P do
			local a, b = P[i - 1], P[i]
			if (v - a.v) * (v - b.v) <= 0 then return (a.d + (b.d - a.d) * (v - a.v) / (if b.v == a.v then 1 else b.v - a.v)) / c.speed end
		end
		return 0
	end
	local w, s = c.hw + c.r, sign(c.prof[1][1])
	self.tin, self.tout = tv(s * w), tv(-s * w)
	return self
end
function Crosser:reset()
	for _, it in self.items do it.on, it.hit, it.hop, it.near = false, false, 0, false end
end
function Crosser:step(dt, g)
	local c, F = self.c, self.F
	for _, it in self.items do
		local t, was = (g.now - it.l.phase) % it.l.period, it.on
		it.on = t < self.T
		if not it.on then
			it.y, it.hit, it.hop, it.near = -40, false, 0, false
			continue
		end
		if not was then
			local x, z = F.at(it.l.u, 0)
			g:emit({ t = "crossStart", kind = c.kind, tin = self.tin, pos = create(x, it.l.y or c.y or 0, z) })
		end
		it.d = t * c.speed
		local i, P = 2, self.P
		while i < #P and P[i].d < it.d do i += 1 end
		local a, b, sg = P[i - 1], P[i], it.l.dir
		local k = (it.d - a.d) / (if b.d == a.d then 1 else b.d - a.d)
		it.v, it.y0, it.dir = (a.v + (b.v - a.v) * k) * sg, a.y + (b.y - a.y) * k, sign(b.v - a.v) * sg
		if it.hop > 0 then it.hop = max(0, it.hop - dt / 0.8) end
		it.y = it.y0 + sin(it.hop * pi) * 1.9
		it.x, it.z = F.at(it.l.u, it.v)
		if not it.near and t > self.tin - 0.5 then
			it.near = true
			g:emit({ t = "crossNear", kind = c.kind, pos = create(it.x, it.y, it.z) })
		end
		if it.hit then continue end
		local dir, at, h = create(F.rx * it.dir, 0, F.rz * it.dir), create(it.x, it.y + c.r * 0.9, it.z), false
		for _, pl in g.players do
			if pl.state == "walk" and hyp(pl.pos.x - it.x, pl.pos.z - it.z) < c.r + 0.3 and abs(pl.pos.y - 0.4 - at.y) < c.r + 0.6 then
				h = true
				g:bop(pl, dir.x * c.kp, 2.6, dir.z * c.kp)
			end
		end
		if g:smack(at, c.r, dir, c.kc, c.dv, 1.4) then h = true end
		if h then
			it.hit, it.hop = true, if c.kind == "ball" then 0 else 1
			g:emit({ t = "crossHit", kind = c.kind, pos = at })
			if c.kind == "ball" then it.gone = t end
		end
	end
end
function Crosser:gates()
	local c, by, out = self.c, {}, {}
	for _, it in self.items do
		by[it.l.u] = by[it.l.u] or {}
		table.insert(by[it.l.u], it)
	end
	for u, its in by do
		table.insert(out, { s0 = self.sOf(u - c.r - 0.35), s1 = self.sOf(u + c.r + 0.25), ok = function(t0, t1)
			local t = t0
			while t <= t1 + 0.1 do
				for _, it in its do
					local p = (self.g.now + t - it.l.phase) % it.l.period
					if p > self.tin - 0.12 and p < self.tout + 0.08 then return false end
				end
				t += 0.08
			end
			return true
		end })
	end
	return out
end

-- ── 매달려 흔들리는 것: 고장 난 네온 간판 ──
local Swing = class("swing")
H.Swing = Swing
function Swing.new(g, c)
	local self = inst(Swing, g, c)
	self.items = {}
	for _, l in c.items do table.insert(self.items, { l = l, a = 0, w = 0, hitT = -9, x = 0, y = 0, z = 0, v = 0 }) end
	self:step(0, g)
	return self
end
function Swing:reset()
	for _, it in self.items do it.hitT = -9 end
end
function Swing:angle(it, t: number): number
	return self.c.amp * sin((t / self.c.period + it.l.phase) * pi * 2)
end
function Swing:step(dt, g)
	local c, F, t = self.c, self.F, g.now
	for _, it in self.items do
		it.a = self:angle(it, t)
		it.w = c.amp * pi * 2 / c.period * cos((t / c.period + it.l.phase) * pi * 2)
		it.v, it.y = c.len * sin(it.a), c.py - c.len * cos(it.a)
		it.x, it.z = F.at(it.l.u, it.v)
		if dt == 0 then continue end
		if abs(it.a) < 0.12 and not it.sw then
			it.sw = true
			g:emit({ t = "whoosh", pos = create(it.x, it.y, it.z) })
		elseif abs(it.a) > 0.3 then
			it.sw = false
		end
		if t - it.hitT < 0.9 then continue end
		local s = sign(it.w)
		local dir, h, hv = create(F.rx * s, 0, F.rz * s), false, c.half[2]
		for _, o in { -0.5, 0.5 } do
			local e = o * hv * 1.3
			local at = create(it.x + F.rx * e * cos(it.a), it.y + e * sin(it.a), it.z + F.rz * e * cos(it.a))
			for _, pl in g.players do
				local u = F.uv(pl.pos.x, pl.pos.z)
				local dv = (pl.pos.x - at.x) * F.rx + (pl.pos.z - at.z) * F.rz
				if pl.state == "walk" and abs(u - it.l.u) < c.half[1] + 0.3 and abs(dv) < hv * 0.6 + 0.3 and abs(pl.pos.y - at.y) < c.half[3] + 0.7 then
					h = true
					g:bop(pl, dir.x * 4.2, 2.8, dir.z * 4.2)
				end
			end
			if not h and g:smack(at, hv * 0.55, dir, c.kc, c.dv, 1.2, { u = it.l.u, F = F, hu = c.half[1] }) then h = true end
		end
		if h then
			it.hitT = t
			g:emit({ t = "swingHit", pos = create(it.x, it.y, it.z) })
		end
	end
end
function Swing:gates()
	local c, out = self.c, {}
	local lim = 0.75 + c.half[2]
	for _, it in self.items do
		table.insert(out, { s0 = self.sOf(it.l.u - c.half[1] - 0.35), s1 = self.sOf(it.l.u + c.half[1] + 0.25), solo = true, ok = function(t0, t1)
			local t = t0
			while t <= t1 do
				if abs(c.len * sin(self:angle(it, self.g.now + t))) < lim then return false end
				t += 0.08
			end
			return true
		end })
	end
	return out
end

-- ── 쿵돌이: 떨다가 쿵 내려찍는 돌머리. 사람은 납작해지고, 물건은 머리로 받친다 ──
local Stomp = class("stomp")
H.Stomp = Stomp
local HEAD = 1.4 -- 돌머리 반높이
Stomp.HEAD = HEAD
function Stomp.new(g, c)
	local self = inst(Stomp, g, c)
	self.T = c.up + c.warn + c.fall + c.down + c.rise
	local hu, hv = c.half[1], c.half[2]
	self.items = {}
	for _, l in c.items do
		local x, z = self.F.at(l.u, 0)
		local m = g.phys:addMover(create(x, c.y + c.hi + HEAD, z))
		local b = g.phys:addMoverBox(m, vector.zero, if c.ax == "z" then create(hv, HEAD, hu) else create(hu, HEAD, hv), nil, nil, { fr = 0.4, haz = self, tag = "stomp" })
		b.on = false
		table.insert(self.items, { l = l, x = x, z = z, y = c.y + c.hi, m = m, b = b, floor = c.y, st = "up", shake = 0 })
	end
	return self
end
function Stomp:reset()
	for _, it in self.items do
		it.st, it.y, it.b.on, it.shake = "up", self.c.y + self.c.hi, false, 0
	end
end
-- 발 밑에 물건 끄트머리가 끼어 있으면 돌발을 벽으로 만들지 않는다 (끼인 물건이 튕겨 나가 단번에 박살나지 않게)
function Stomp:_cargoUnder(it, g): boolean
	local cg = g.cargo
	if not cg or g.phase ~= "carry" then return false end
	local hu, hv = self.c.half[1] + 0.06, self.c.half[2] + 0.06
	local hx, hz = if self.c.ax == "z" then hv else hu, if self.c.ax == "z" then hu else hv
	for _, o in cg.cols do
		local w = Phys.shapeWorld(o.part, o.shape, o.shape.c)
		local q = create(clamp(w.x, it.x - hx, it.x + hx), clamp(w.y, it.floor, it.floor + HEAD * 2), clamp(w.z, it.z - hz, it.z + hz))
		local p, inside = Phys.closest(o.part, o.shape, q, true)
		if inside or vector.magnitude(p - q) < 0.02 then return true end
	end
	return false
end
function Stomp:step(dt, g)
	local c, F = self.c, self.F
	local top = c.y + c.hi
	for _, it in self.items do
		local t = (g.now - it.l.phase) % self.T
		local a = c.up
		local b = a + c.warn
		local d = b + c.fall
		local e = d + c.down
		local was = it.st
		local function inU(p: vector, m: number)
			local u, v = F.uv(p.x, p.z)
			return abs(u - it.l.u) < c.half[1] + m and abs(v) < c.half[2] + m
		end
		it.st = if t < a then "up" elseif t < b then "warn" elseif t < d then "fall" elseif t < e then "down" else "rise"
		it.shake = if it.st == "warn" then (t - a) / c.warn else 0
		if it.st == "warn" and was ~= "warn" then g:emit({ t = "stompWarn", pos = create(it.x, top, it.z) }) end
		if it.st == "fall" and was ~= "fall" then it.floor, it.sq = c.y, false end
		if it.st == "up" or it.st == "warn" then
			it.y, it.b.on = top, false
		elseif it.st == "fall" then
			local k = (t - b) / c.fall
			local y = top - c.hi * k * k
			if not it.sq and y < c.y + 1.9 then
				it.sq = true
				local cg = g.cargo
				if cg and g.phase == "carry" and inU(cg.root.com, 0.35) then
					local q, tp = cg.root.com, -9
					local sky = create(q.x, c.y + 9, q.z)
					for _, o in cg.cols do tp = max(tp, (Phys.closest(o.part, o.shape, sky, true)).y) end
					it.floor = clamp(tp, c.y + 0.35, c.y + 3)
					g:smack(create(q.x, it.floor, q.z), 3, create(0, -1, 0), 0, c.dv, 0)
				end
				for _, p in g.players do
					if inU(p.pos, 0.12) and p.state ~= "gone" and it.floor < c.y + 1.3 then g:flatten(p, c.fall * (1 - k) + c.down + 0.5) end
				end
			end
			it.y = max(y, it.floor)
		elseif it.st == "down" then
			it.y = it.floor
			if was == "fall" then
				g:emit({ t = "stomp", pos = create(it.x, it.floor, it.z) })
				local free = it.floor < c.y + 0.1 and not self:_cargoUnder(it, g)
				for _, p in g.players do
					if p.state ~= "flat" and inU(p.pos, 0.36) then free = false end
				end
				it.b.on = free
			end
		else
			local k = (t - e) / c.rise
			it.y = it.floor + (top - it.floor) * smooth(0, 1, k)
			if k > 0.35 then it.b.on = false end
		end
		g.phys:moveMover(it.m, create(it.x, it.y + HEAD, it.z))
	end
end
function Stomp:gates()
	local c, out = self.c, {}
	for _, it in self.items do
		table.insert(out, { s0 = self.sOf(it.l.u - c.half[1] - 0.4), s1 = self.sOf(it.l.u + c.half[1] + 0.3), ok = function(t0, t1)
			local t = t0
			while t <= t1 + 0.1 do
				local p = (self.g.now + t - it.l.phase) % self.T
				if p > c.up + c.warn + c.fall * 0.5 and p < self.T - c.rise * 0.45 then return false end
				t += 0.08
			end
			return true
		end })
	end
	return out
end

-- ── 모래 회오리: 길을 좌우로 쓸고 다닌다. 스치면 끌려가고, 가운데 들어가면 붕 떠서 빙글빙글 ──
local Twister = class("twister")
H.Twister = Twister
function Twister.new(g, c)
	local self = inst(Twister, g, c)
	self.items = {}
	for _, l in c.items do table.insert(self.items, { l = l, x = 0, y = 0, z = 0, v = 0, sp = -9 }) end
	self:step(0, g)
	return self
end
function Twister:reset()
	for _, it in self.items do it.sp = -9 end
	for _, p in self.g.players or {} do p.spunT = nil end
end
function Twister:vAt(it, t: number): number
	return self.c.amp * sin((t / self.c.period + it.l.phase) * pi * 2)
end
function Twister:step(dt, g)
	local c = self.c
	for _, it in self.items do
		it.v = self:vAt(it, g.now)
		it.x, it.z = self.F.at(it.l.u, it.v)
		local _, _, y = g.lv:project(it.x, it.z)
		it.y = y
		if dt == 0 then continue end
		for _, pl in g.players do
			if pl.state == "gone" then continue end
			local dx, dz = pl.pos.x - it.x, pl.pos.z - it.z
			local d = max(hyp(dx, dz), 1e-3)
			if d > c.r * 1.7 or pl.pos.y > it.y + 4 then continue end
			local k, held = 1 - smooth(c.r * 0.7, c.r * 1.7, d), pl.grips and g.dragging
			local a = dt * (if held then 0.35 else 1) -- 아주 무거운 것을 붙잡고 있으면 닻처럼 버틴다
			pl.body.v += create((-dz / d * 16 - dx / d * 9) * k * a, 0, (dx / d * 16 - dz / d * 9) * k * a)
			if not held and d < c.r * 0.72 and g.now - (pl.spunT or -9) > 2 then
				pl.spunT = g.now
				g:bop(pl, -dz / d * 3.4, 6.4, dx / d * 3.4)
				g:emit({ t = "spun", pos = create(it.x, it.y, it.z) })
			end
		end
		local cg = g.cargo
		if not cg or g.phase ~= "carry" or not cg.touched then continue end
		local q = cg.root.com
		local dx, dz = q.x - it.x, q.z - it.z
		local d = max(hyp(dx, dz), 1e-3)
		if d > c.r * 1.6 or q.y > it.y + 3.6 then continue end
		local k, m = 1 - smooth(c.r * 0.6, c.r * 1.6, d), clamp(45 / cg.mass, 0.3, 1.15)
		local up = if q.y - it.y < 2.2 then 18 * cg.gScale * 0.55 + 12 * m else 6
		push(cg.parts, (-dz / d * 13 - dx / d * 7) * k * m * dt, up * k * dt, (dx / d * 13 - dz / d * 7) * k * m * dt)
		Phys.torque(cg.root, create(0, cg.root.I.y * 9 * k * m * dt, 0))
		if k > 0.5 and g.now - it.sp > 1.5 then
			it.sp = g.now
			g:emit({ t = "spun", pos = create(it.x, it.y, it.z) })
		end
	end
end
function Twister:gates() -- 회오리가 저쪽에 가 있는 동안 반대쪽으로 돌아간다
	local c, out = self.c, {}
	for _, it in self.items do
		local w: any = { s0 = self.sOf(it.l.u - c.r - 0.5), s1 = self.sOf(it.l.u + c.r + 0.2), anchor = true, side = 0 }
		w.ok = function(t0, t1)
			for _, sd in { 1, -1 } do
				local good, t = true, t0
				while t <= t1 and good do
					if self:vAt(it, self.g.now + t) * sd > 0.35 then good = false end
					t += 0.1
				end
				if good then
					w.side = sd
					return true
				end
			end
			return false
		end
		table.insert(out, w)
	end
	return out
end

-- ── 저절로 흐르는 바닥: 시장 벨트(늘 흐름), 모래 폭포(박자 맞춰 쏟아짐) ──
local Belt = class("belt")
H.Belt = Belt
function Belt.new(g, c)
	local self = inst(Belt, g, c, c.kind)
	self.items = {}
	for _, l in c.items do
		local x, z = self.F.at(l.u, 0)
		local zd = c.ax == "z"
		local hx, hz, slope = if zd then c.hw else l.w / 2, if zd then l.w / 2 else c.hw, c.slope or 0
		local y, a = c.y + l.u * slope, math.atan(slope)
		local m = g.phys:addMover(create(x, y, z))
		m.belt = vector.zero
		local qv, qw
		if zd and a ~= 0 then qv, qw = V.qAxis(create(1, 0, 0), a) end
		g.phys:addMoverBox(m, create(0, -0.088, 0), create(hx, 0.1, if zd then hz / cos(a) else hz), qv, qw, { fr = c.mu or 0.7, haz = self, tag = c.kind, hitFlat = true })
		table.insert(self.items, { l = l, m = m, home = create(x, y, z), k = if c.on then 0 else 1, warn = 0, hx = hx, hz = hz, hv = 1, run = 0 })
	end
	return self
end
function Belt:reset()
	for _, it in self.items do it.k, it.warn, it.hv, it.told = if self.c.on then 0 else 1, 0, 1, false end
end
function Belt:step(dt, g)
	local c, F = self.c, self.F
	for _, it in self.items do
		local h = it.home
		local q = if g.dragging and g.phase == "carry" and g.cargo then g.cargo.root.com else nil
		local on = q and abs(q.x - h.x) < it.hx + 0.6 and abs(q.z - h.z) < it.hz + 0.6
		it.hv += ((if on then (if c.on then 0.4 else 0.5) else 1) - it.hv) * 0.08 -- 끌어야 할 만큼 무거운 것이 올라오면 벨트도 모래도 버거워서 느려진다
		if c.on then
			local k, warn = pulse(g.now, c, it.l.phase)
			if k > 0 and it.k == 0 then g:emit({ t = "pour", pos = h, dur = c.on }) end
			if warn > 0 and not it.told then g:emit({ t = "pourWarn", pos = h }) end
			it.told, it.k, it.warn = warn > 0, k, warn
		else
			it.k = it.hv
		end
		local v = c.speed * it.l.dir * it.k * (if c.on then it.hv else 1)
		it.run += v * dt
		it.m.belt = create(F.rx * v, 0, F.rz * v)
		if c.push and it.k > 0 then -- 쏟아지는 모래가 몸을 때린다
			local dx, dz, a = F.rx * it.l.dir, F.rz * it.l.dir, c.push * it.k * dt
			for _, p in g.players do
				if p.state == "walk" and abs(p.pos.x - h.x) < it.hx + 0.2 and abs(p.pos.z - h.z) < it.hz and abs(p.pos.y - h.y) < 3 then
					local w = if p.grips and g.cargo then heft(g) else 1
					p.body.v += create(dx * a * w, 0, dz * a * w)
				end
			end
			local cg = g.cargo
			if cg and g.phase == "carry" then
				local r = cg.root.com
				if abs(r.x - h.x) < it.hx + 0.3 and abs(r.z - h.z) < it.hz + 0.2 and abs(r.y - h.y) < 3 then
					local w = heft(g) * 0.8
					push(cg.parts, dx * a * w, if cg.lift > 0 then -9 * it.k * dt else 0, dz * a * w)
				end
			end
		end
	end
end
function Belt:gates()
	local c, out = self.c, {}
	for _, it in self.items do
		if c.on then
			table.insert(out, { s0 = self.sOf(it.l.u - it.l.w / 2 - 0.3), s1 = self.sOf(it.l.u + it.l.w / 2 + 0.2), rush = true, ok = function(t0, t1) return calm(c, it.l.phase, self.g.now + max(0, t0 - 0.15), self.g.now + t1) end })
		elseif c.speed > 1.3 then
			table.insert(out, { s0 = self.sOf(it.l.u - it.l.w / 2), s1 = self.sOf(it.l.u + it.l.w / 2), rush = true, ok = function() return true end })
		end
	end
	return out
end
-- 봇: 벨트 위에서는 거슬러 올라가는 쪽으로 붙는다
function Belt:lean(x, z): number
	if self.c.on then return 0 end
	local u = self.F.uv(x, z)
	for _, it in self.items do
		if abs(u - it.l.u) < it.l.w / 2 + 0.9 then return -it.l.dir * min(1.5, 0.2 + 0.52 * self.c.speed) end
	end
	return 0
end

-- ── 무너지는 다리: 밟으면 금이 가고, 조금 뒤 통째로 꺼진다. 한참 지나면 돌이 다시 떠오른다 ──
local Crumble = class("crumble")
H.Crumble = Crumble
function Crumble.new(g, c)
	local self = inst(Crumble, g, c)
	self.items = {}
	for i = 0, c.n - 1 do
		local u = (i + 0.5) * c.w
		local x, z = self.F.at(u, 0)
		local m = g.phys:addMover(create(x, c.y - 0.3, z))
		local it: any = { i = i, u = u, x = x, z = z, m = m, solid = table.find(c.solid, i) ~= nil, st = "ok", t = 0, y = c.y, vy = 0 }
		it.b = g.phys:addMoverBox(m, vector.zero, if c.ax == "z" then create(c.hw, 0.3, c.w / 2 - 0.004) else create(c.w / 2 - 0.004, 0.3, c.hw), nil, nil, { fr = 0.7, haz = self, slab = it, tag = "slab", hitFlat = true })
		table.insert(self.items, it)
	end
	return self
end
function Crumble:reset()
	for _, it in self.items do
		it.st, it.t, it.y, it.vy, it.b.on = "ok", 0, self.c.y, 0, true
		self.g.phys:setMover(it.m, create(it.x, it.y - 0.3, it.z))
	end
end
function Crumble:_press(it, g)
	if it.solid or it.st ~= "ok" then return end
	it.st, it.t = "crack", 0
	g:emit({ t = "crackle", pos = create(it.x, it.y, it.z) })
end
function Crumble:stepOn(_, box) self:_press(box.slab, self.g) end
function Crumble:step(dt, g)
	local c, cg = self.c, g.cargo
	if cg and g.phase == "carry" and (g.dragging or g.holders == 0) and cg.gScale > 0.05 then
		local q = cg.root.com
		local u, v = self.F.uv(q.x, q.z)
		local i = math.floor(u / c.w)
		if i >= 0 and i < c.n and abs(v) < c.hw + 0.4 and q.y - c.y < 2.4 and q.y > c.y - 0.5 then self:_press(self.items[i + 1], g) end
	end
	-- 혼자 끌다시피 드는 것은 한참 뒤에 딸려 오므로 돌이 그만큼 더 버틴다
	local hold = c.hold * (if g.dragging then 3.6 elseif g.holders == 1 and g.combo and g.combo.noun.id == "sloth" then 1.6 else 1)
	for _, it in self.items do
		it.t += dt
		if it.st == "crack" and it.t > hold then
			it.st, it.t, it.vy, it.b.on = "fall", 0, 0, false
			g:emit({ t = "crumble", pos = create(it.x, it.y, it.z) })
		elseif it.st == "fall" then
			it.vy -= 20 * dt
			it.y = max(-6, it.y + it.vy * dt)
			if it.t > c.back then
				it.st, it.t, it.y = "back", 0, c.y - 5
				g:emit({ t = "stoneBack", pos = create(it.x, c.y, it.z) })
			end
		elseif it.st == "back" then
			local k = smooth(0, 1.1, it.t)
			it.y = c.y - 5 * (1 - k) * (1 - k)
			if it.t > 1.1 then
				local function on(x, y, z) return abs(x - it.x) < 1.6 and abs(z - it.z) < c.hw + 0.4 and y < c.y + 0.75 and y > c.y - 3 end
				local busy = false
				for _, p in g.players do
					if on(p.pos.x, p.pos.y - 0.6, p.pos.z) then busy = true end
				end
				if cg and on(cg.root.com.x, cg.root.com.y - 0.5, cg.root.com.z) then busy = true end
				if busy then it.t = 1.1 else it.st, it.y, it.b.on = "ok", c.y, true end
			end
		end
		g.phys:moveMover(it.m, create(it.x, it.y - 0.3, it.z))
	end
end
function Crumble:gates()
	return { { s0 = self.sOf(-0.2), s1 = self.sOf(self.c.n * self.c.w), rush = true, slack = 0.4, ok = function()
		for _, it in self.items do
			if it.st ~= "ok" then return false end
		end
		return true
	end } }
end

-- ── 타고 가는 것: 곤돌라, 화물 승강기. 물건과 사람이 다 타면 종을 치고 떠난다. 한쪽에 몰리면 기운다 ──
local Ride = class("ride")
H.Ride = Ride
function Ride.new(g, c)
	local self = inst(Ride, g, c, c.kind)
	local hu, hv = c.half[1], c.half[2]
	self.ride = true
	self.s0, self.s1 = (g.lv:project(c.a[1], c.a[3])), (g.lv:project(c.b[1], c.b[3]))
	local ph = g.phys
	self.m = ph:addMover(create(c.a[1], c.a[2], c.a[3]))
	ph:addMoverBox(self.m, create(0, -0.1, 0), create(hu, 0.1, hv), nil, nil, { fr = c.mu or 0.5, haz = self, tag = "ride", hitFlat = true })
	if c.side > 0 then
		for _, d in { -1, 1 } do
			ph:addMoverBox(self.m, create(0, c.side / 2, d * (hv - 0.06)), create(hu, c.side / 2, 0.06), nil, nil, { fr = c.mu or 0.5, haz = self, tag = "ride", hitFlat = true })
		end
	end
	-- 순한맛 차단봉: 사람만 막는다(물건은 지나간다). 정류장에 붙어 있을 때만 그쪽이 열린다
	self.bars = {}
	if g.diff.rails then
		local function bar(m, p, h, at, ride)
			local b = ph:addMoverBox(m, p, h, nil, nil, { fr = 0, hitC = false, ground = false, tag = "bar" })
			table.insert(self.bars, { b = b, at = at, open = false, ride = ride })
		end
		for _, q in { { -1, "A", c.a }, { 1, "B", c.b } } do
			local d, at, e = q[1], q[2], q[3]
			bar(self.m, create(d * (hu + 0.06), 0.8, 0), create(0.05, 0.8, hv), at, true)
			bar(ph:addMover(create(e[1] + d * (hu + 0.2), e[2] + 0.8, e[3])), vector.zero, create(0.05, 0.8, hv + 0.12), at, false)
		end
	end
	self:reset()
	return self
end
function Ride:reset()
	self.st, self.u, self.t, self.roll, self.pitch, self.vr, self.vp, self.bell, self.last = "A", 0, 0, 0, 0, 0, 0, 0, nil
	self:_put(true)
end
function Ride:at(): vector
	local a, b, k = self.c.a, self.c.b, self.u
	return create(a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k)
end
function Ride:_put(now: boolean)
	for _, b in self.bars do
		b.open = b.at == self.st
		b.b.on = not b.open
	end
	local av, aw = V.qAxis(create(0, 0, 1), self.pitch)
	local bv, bw = V.qAxis(create(1, 0, 0), self.roll)
	self.qv, self.qw = V.qMul(av, aw, bv, bw)
	if now then self.g.phys:setMover(self.m, self:at(), self.qv, self.qw) else self.g.phys:moveMover(self.m, self:at(), self.qv, self.qw) end
end
function Ride:on(x, y, z, m: number): boolean
	local p = self:at()
	return abs(x - p.x) < self.c.half[1] + m and abs(z - p.z) < self.c.half[2] + 0.2 and y > p.y - 0.6 and y < p.y + 4
end
function Ride:step(dt, g)
	local c, cg, p0 = self.c, g.cargo, self:at()
	local q = cg and cg.root.com
	local nOn, near, mr, mp = 0, false, 0, 0
	local function add(x, z, m)
		mr += m * (z - p0.z)
		mp += m * (x - p0.x)
	end
	for _, p in g.players do
		if p.state == "gone" then continue end
		if self:on(p.pos.x, p.pos.y - 0.9, p.pos.z, -0.1) then
			nOn += 1
			add(p.pos.x, p.pos.z, 50)
		elseif p.s < self.s0 + 1 then
			near = true
		end
	end
	local cOn = q ~= nil and g.phase == "carry" and self:on(q.x, q.y - 0.4, q.z, -0.15)
	if cOn then add(q.x, q.z, min(110, cg.mass * cg.gScale)) end
	self.t += dt
	local function go(st) self.st, self.t = st, 0 end
	if self.st == "A" then
		if nOn > 0 and (cOn or (q and g.cargoS > self.s1 - 1.5)) then
			if self.bell == 0 then g:emit({ t = "bell", pos = p0 + V.up * 2 }) end
			self.bell += dt * (if nOn == #g.players then 1 else 0.22)
			if self.bell > 1 then
				self.bell = 0
				go("go")
				g:emit({ t = "rideGo", kind = c.kind, dur = c.time })
			end
		else
			self.bell = max(0, self.bell - dt * 3)
		end
	elseif self.st == "go" or self.st == "back" then
		local k = clamp(self.t / (if self.st == "go" then c.time else c.time * 0.7), 0, 1)
		local e = k * k * (3 - 2 * k)
		self.u = if self.st == "go" then e else 1 - e
		if k >= 1 then
			go(if self.st == "go" then "B" else "A")
			g:emit({ t = "rideStop", kind = c.kind, pos = self:at() })
		end
	elseif nOn == 0 and near and self.t > (if cOn then 1.4 else 0.8) then
		go("back")
		g:emit({ t = "rideGo", kind = c.kind, dur = c.time * 0.7 })
	end
	-- 기울기: 무게가 몰린 쪽으로
	local free = if self.st == "A" or self.st == "B" then 0.35 else 1
	local sway = if self.st == "go" then sin(self.t * 1.7) * c.sway * sin(pi * self.u) else 0
	local tr = clamp(mr * c.tilt * free / 100, -c.max, c.max) + sway
	local tp = clamp(-mp * c.tilt * 0.4 * free / 100, -c.max, c.max) * 0.5
	if cOn and cg.adj == "slippery" and g.holders > 0 then -- 붙들고 있으면 미끄러운 물건도 바닥을 따라온다
		local k, l = (1.1 + 1.3 * min(1.6, cg.s)) * dt, self.last or p0
		local vx, vz = (p0.x - l.x) / dt, (p0.z - l.z) / dt
		for _, p in cg.parts do p.v += create((vx - p.v.x) * k, 0, (vz - p.v.z) * k) end
	end
	self.last = p0
	self.vr += ((tr - self.roll) * 16 - self.vr * 3.2) * dt
	self.vp += ((tp - self.pitch) * 16 - self.vp * 3.2) * dt
	self.roll += self.vr * dt
	self.pitch += self.vp * dt
	self:_put(false)
end
function Ride:gates()
	local h = self.c.half[1]
	return { { s0 = self.s0 - h - 0.1, s1 = self.s0 - h + 0.3, ok = function()
		return (self.st == "A" and self.t > 0.2) or (self.st == "B" and self.g.cargoS > self.s0 + h + 1)
	end } }
end

return H
