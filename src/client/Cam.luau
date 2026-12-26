--!nonstrict
-- 배달 카메라: 뒤에서 조금 위로 따라가며 물건과 동료를 늘 한 화면에 담는다. 계산은 미터, 마지막에 스터드로 바꾼다.
local create, mag = vector.create, vector.magnitude
local clamp, max, min, exp, sin, abs = math.clamp, math.max, math.min, math.exp, math.sin, math.abs
local UP = create(0, 1, 0)
local function sst(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function flat(v)
	local q = create(v.x, 0, v.z)
	local l = mag(q)
	return if l > 1e-3 then q / l else create(0, 0, -1)
end
local Cam = {}
Cam.__index = Cam
function Cam.new()
	return setmetatable({ pos = create(0, 16, 13), look = create(0, 13, 2), pv = vector.zero, lv = vector.zero, fov = 44, trauma = 0, t = 0, dir = create(0, 0, -1), snap = true, yaw = 0, pitch = 0, zoom = 1, idle = 0 }, Cam)
end
function Cam:shake(k: number) self.trauma = min(1, self.trauma + k) end

function Cam:_aim(o)
	local tall = if o.aspect < 1 then 1 else 0
	local ph = o.phase
	if ph == "ready" and o.tut then
		return if tall == 1 then create(0.3, 18.1, 14.4) else create(0.3, 17.9, 14.4), if tall == 1 then create(0.3, 11.2, 4.4) else create(0.3, 12.7, 4.9), if tall == 1 then 82 else 64
	elseif ph == "ready" then
		return create(0.5, 15.6, 14 + tall * 0.6), create(0.5, 14.35 - tall * 2.2, 2), if tall == 1 then 82 else 50
	elseif ph == "spin" then
		return create(0.1, 16, 11.6 + tall * 3), create(0.05, 15.45 - tall * 3, 1), if tall == 1 then 82 else 46
	elseif ph == "reveal" then
		return create(0.2, 14.9, 14.3), create(0, 13.75 - tall * 1.7, 5.6), if tall == 1 then 80 else 50
	end
	local c = o.cargo or o.last or create(0, 12.9, 6)
	local fo, w = c * 1.4, 1.4
	for _, p in o.players do
		fo += p
		w += 1
	end
	fo /= w
	local r = vector.magnitude(create(c.x - fo.x, 0, c.z - fo.z))
	for _, p in o.players do r = max(r, vector.magnitude(create(p.x - fo.x, 0, p.z - fo.z))) end
	local lv = o.lv
	local s = lv:project(fo.x, fo.z)
	local ax, _, az = lv:at(s - 1.2)
	local bx, _, bz = lv:at(s + 3.6)
	local d = create(bx - ax, 0, bz - az)
	local want = if mag(d) > 0.1 then flat(d) else self.dir
	self.dir = flat(self.dir + (want - self.dir) * (if self.snap then 1 else 1 - exp(-o.dt * 2.1)))
	local ti = o.tall or 0
	local D = clamp(7.4 + max(0, r - 2) * 1.15 + ti * 0.55 + tall * 3.5, 7.4, 17) * self.zoom
	local H = (3.9 + max(0, r - 2) * 0.55 + ti * 0.42) * self.zoom
	-- 손으로 돌린 만큼 (가만두면 스르르 돌아온다)
	local dir = self.dir
	if abs(self.yaw) > 0.001 then
		local c1, s1 = math.cos(self.yaw), sin(self.yaw)
		dir = create(dir.x * c1 + dir.z * s1, 0, dir.z * c1 - dir.x * s1)
	end
	self.view = dir
	H = clamp(H + self.pitch * D, 1.2, H + 6)
	local P = fo - dir * D
	P = create(P.x, fo.y + H, P.z)
	local A = fo + dir * 1.6
	A = create(A.x, fo.y + 0.25 + ti * 0.42 - tall * 1.5, A.z)
	local F = if tall == 1 then 60 else 46
	if fo.z > -3.5 and fo.z < 16 and abs(fo.x) < 8 then
		local z, y, x = min(P.z, 14.4), min(P.y, 18.6), clamp(P.x, -5.6, 5.6)
		local k = sst(-3.5, 1.5, fo.z)
		if k > 0 then P = create(x, y, z) end
	end
	-- 창고 문을 지날 때는 카메라도 문틀 아래로 몸을 낮춘다. 몸이 다 빠져나올 때까지 (안 그러면 추첨판이 화면을 막는다)
	if fo.z < 16 and fo.z > -16 and abs(fo.x) < 8 then
		local cz = if self.snap then P.z else max(P.z, min(self.pos.z, P.z + 6))
		local dk = sst(10.2, 6.2, P.z) * sst(-2.6, -0.9, cz)
		if dk > 0 then
			P += create((clamp(P.x, -0.7, 0.7) - P.x) * dk, (min(P.y, 14.2 + clamp(P.z - 4, 0, 6) * 0.14) - P.y) * dk, 0)
			A += create(0, (max(A.y, min(13.1, fo.y + 1.4)) - A.y) * dk * 0.75, 0)
		end
	end
	local mode = o.mode
	if mode and mode ~= "ok" then
		self.endP = self.endP or P
		P = self.endP
	else
		self.endP, self.fallP = nil, nil
	end
	if mode == "fall" and o.last then
		self.fallP = self.fallP or o.last
		local e = self.fallP
		A += (o.last - A) * 0.86
		P += create((e.x - self.dir.x * 3.4 - P.x) * 0.8, 1.4, (e.z - self.dir.z * 3.4 - P.z) * 0.8)
		F = 46 + tall * 12
	elseif mode == "ascend" and o.last then
		A += (o.last - A) * 0.85
		F = 50
	elseif mode == "break" and o.last then
		A += (o.last - A) * 0.7
		F = 42
	elseif mode == "ok" then
		local Q, f = lv.pad, lv.face
		local fx, fz = f[1], f[2]
		local back = 6.1 + tall * 3
		P = create(Q.x - fx * back - fz * 0.9 * (1 - tall), Q.y + 2.35 + tall * 0.5, Q.z - fz * back + fx * 0.9 * (1 - tall))
		A = create(Q.x + fx * 0.9, Q.y + 1.25 + (if ti > 0 then 0.7 else 0) - tall * 1.2, Q.z + fz * 0.9)
		F = if tall == 1 then 66 else 42 + (if ti > 0 then 6 else 0)
	end
	return P, A, F
end
local function spring(x, v, t, w, dt)
	local e = x - t
	local n = max(1, math.ceil(dt / 0.02))
	local h = dt / n
	for _ = 1, n do
		v = (v - e * (w * w * h)) / (1 + 2 * w * h)
		e += v * h
	end
	return t + e, v
end
-- o: phase, players {위치}, cargo, last, tall, mode, lv, aspect, dt, spinX, spinY, zoom
function Cam:update(dt: number, o)
	self.t += dt
	o.dt = dt
	if o.spinX and (abs(o.spinX) > 0.0005 or abs(o.spinY) > 0.0005) then
		self.yaw = clamp(self.yaw + o.spinX, -2.4, 2.4)
		self.pitch = clamp(self.pitch + o.spinY, -0.3, 0.7)
		self.idle = 0
	else
		self.idle += dt
		if self.idle > 1.6 then
			local k = exp(-dt * 1.7)
			self.yaw *= k
			self.pitch *= k
		end
	end
	if o.zoom then self.zoom = clamp(self.zoom + o.zoom, 0.72, 1.7) end
	local P, A, F
	if o.cine then P, A, F = o.cine[1], o.cine[2], o.cine[3] else P, A, F = self:_aim(o) end
	if self.snap then
		self.pos, self.look, self.fov, self.pv, self.lv, self.snap = P, A, F, vector.zero, vector.zero, false
	end
	local k = if o.phase == "carry" then 1 else 1.15
	self.pos, self.pv = spring(self.pos, self.pv, P, (if self.pos.z < -0.8 and self.pos.z > -9 and P.y > self.pos.y and abs(self.pos.x) < 6 then 5.4 elseif abs(self.yaw) > 0.05 then 9 else 3.6) * k, dt)
	self.look, self.lv = spring(self.look, self.lv, A, 5.2 * k, dt)
	self.fov += (F - self.fov) * (1 - exp(-dt * 3))
	self.trauma = max(0, self.trauma - dt * 1.5)
	if not o.cine then
		local p = self.pos
		local q = if p.z > 0 then sst(3.2, 1.2, p.z) else sst(-1.4, -0.6, p.z)
		if q > 0 and abs(p.x) < 4 and p.y > 11 and p.y < 19 then self.pos = create(p.x + (clamp(p.x, -1, 1) - p.x) * q, p.y + (min(p.y, 14.3) - p.y) * q, p.z) end
	end
	local q = self.trauma * self.trauma
	local function n(a, b) return sin(self.t * a) * 0.6 + sin(self.t * a * 1.73 + b) * 0.4 end
	return self.pos + create(n(31, 1) * q * 0.22, n(37, 2) * q * 0.22, 0), self.look, n(27, 3) * q * 0.03, self.fov
end
return Cam
