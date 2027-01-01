--!nonstrict
--!native
-- 경주 카메라: 달릴 때는 등 뒤에서, 소개할 때는 코스를 훑고, 끝나면 우승자를 돈다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local V = require(Shared.Vec)
local S = require(Shared.race.Shapes)
local W = require(script.Parent.Parent.view.W)
local create, mag = vector.create, vector.magnitude
local sin, cos, exp, min, max = math.sin, math.cos, math.exp, math.min, math.max
local clamp, wrap, hyp = V.clamp, V.wrapPi, V.hyp
local zero = vector.zero
local camera = workspace.CurrentCamera
local Rig = {}
Rig.__index = Rig
local function sst(a, b, x)
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
function Rig.new(course)
	return setmetatable({ C = course, P = zero, A = zero, fov = 55, yaw = 0, who = 1, mode = "fly", t = 0, n = 0, snap = true, trauma = 0, fy = 0, fx = zero, dn = 0, up = 0, nw = 0, pull = zero, sk = 0, tip = 0, ox = create(0, 6, 0), rush = 0, focus = zero }, Rig)
end
function Rig:shake(k) self.trauma = min(1, self.trauma + k) end
function Rig:set(mode, o)
	self.mode, self.t, self.snap = mode, 0, true
	for k, v in o or {} do self[k] = v end
	if o and o.cut == false then self.snap = false end
end
-- 떨어진 사람이 바닥에 가리지 않는 쪽: 물 위에서 카메라 자리까지 줄을 그어 본다
local LOOKS = { { -3.6, 0 }, { -1.5, 0 }, { 0.8, 0 }, { 2.4, 0 }, { 0, 3.4 }, { 0, -3.4 }, { 4.6, 0 }, { 3, 4.5 }, { 3, -4.5 }, { 0, 7 }, { 0, -7 } }
function Rig:_over(race, r, h, road, s, k)
	local key = if r.state == "splash" then 2 else 1
	if self.ovT == key then return self.ov end
	self.ovT = key
	local y = min(h.y, 1.4)
	local top = road + 5.4
	local from = create(self.fx.x, y, self.fx.z)
	local parts = race:nearSeg(r.L.i)
	self.ov = create(-s * 1.5, 7, -k * 1.5)
	for _, q in LOOKS do
		local d = create(s * q[1] + k * q[2], top - y, k * q[1] - s * q[2])
		local clear = true
		for i = 1, 16 do
			local p = from + d * (i / 16)
			for _, a in parts do
				if a.role == "floor" and not a.b.dead and not a.b.off and mag(p - a.P) < a.R and S.dist(a.s, a.P, a.qv, a.qw, p) < 0.1 then clear = false break end
			end
			if not clear then break end
		end
		if clear then
			local l = mag(d)
			self.ov = d * (min(l, 6.6) / l)
			break
		end
	end
	return self.ov
end
-- 카메라에 바짝 붙었거나, 카메라와 내 선수 사이에 낀 것은 비친다. 0 또렷 · 1 안 보임
function Rig:fade(c)
	local eye = self.eye
	if not eye then return 0 end
	local d = c - eye
	local l = mag(d)
	local f = clamp((3.3 - l) / 1.3, 0, 1)
	if self.see and self.hush > 0 then
		local a = self.see - eye
		local nl = mag(a)
		local nt = vector.dot(d, a) / max(nl, 0.01)
		f = max(f, self.hush * (1 - max(sst(0.85, 1.5, math.sqrt(max(0, l * l - nt * nt))), sst(nl - 1.8, nl - 1.0, nt))))
	end
	return f
end
-- 몸이 화면 아래로 벗어난 사람: 물건만 덩그러니 남지 않게 함께 지운다
function Rig:below(c)
	local cf = self.cf
	if not cf then return 0 end
	local v = cf:PointToObjectSpace(W.pos(c))
	return if v.Z > -0.5 then 1 else sst(0.98, 1.22, -v.Y / -v.Z / math.tan(math.rad(self.fov / 2)))
end
local function up3(s, v) return s.o + V.qRot(s.qv, s.qw, v) end
function Rig:update(dt, race, poses, al)
	local C, view = self.C, camera.ViewportSize
	local tall = view.X < view.Y
	self.t += dt
	self.n += dt
	local F, sm, P, A = 56, 0, self.P, self.A
	local snap = self.snap
	local function ease(a, b, k) return if snap then b else a + (b - a) * (1 - exp(-dt * k)) end
	local r, pose = race.runners[self.who], poses[self.who]
	self.see = nil
	if self.mode == "race" then
		local h = pose:chestAt(al)
		local road = C:at(r.L.s).y
		local _, want = C:at(min(r.L.s + 5, C.length))
		local feet = max(h.y - 0.75, road - 0.9)
		local sunk = max(0, road - 0.9 - (h.y - 0.75))
		self.yaw = if snap then want else wrap(self.yaw + clamp(wrap(want - self.yaw) * (1 - exp(-dt * 2.4)), -dt * 1.5, dt * 1.5))
		self.fy = ease(self.fy, feet, if feet < self.fy then 7 else 4.5)
		-- 내리막에서는 앞이 보이게 조금 더 높이서 내려다본다
		local s1 = C:at(min(r.L.s + 9, C.length)).y - road
		self.dn = ease(self.dn, clamp(-s1 / 9, 0, 0.5), 2)
		self.up = ease(self.up, clamp(s1 / 9, 0, 0.4), 2)
		local D, H = (if tall then 9.4 else 7.6) - self.dn * 1.2, (if tall then 6.2 else 4.7) + self.dn * 2.6 + self.up
		local s, k = sin(self.yaw), cos(self.yaw)
		self.fx = ease(self.fx, create(h.x, 0, h.z), 11)
		-- 양옆에 망치가 선 다리에서는 가운데로, 조금 더 높이
		local sg = C.segs[r.L.i]
		self.nw = ease(self.nw, if sg.kind == "hammers" then 1 elseif sg.kind == "pend" then 0.55 else 0, 2)
		local pull = self.nw * 0.62 * r.L.x
		self.pull = ease(self.pull, create(cos(sg.yaw) * pull, 0, -sin(sg.yaw) * pull), 5)
		local fx = self.fx
		P = create(fx.x - s * D, self.fy + H + self.nw * 1.5, fx.z - k * D) - self.pull
		A = create(fx.x + s * 3.4, self.fy + 1.15 - self.dn * 4.6 + self.up * 1.6, fx.z + k * 3.4)
		self.sk = if snap then 0 else self.sk + (min(sunk, 9) - self.sk) * (1 - exp(-dt * 5))
		if self.sk > 0.01 then -- 바다에 빠지면 길 가장자리 너머로 고개를 내밀어 내려다본다
			local q, O = sst(0.4, 4.2, self.sk), self:_over(race, r, h, road, s, k)
			self.ox += (O - self.ox) * (1 - exp(-dt * 7))
			local by = max(h.y, 0.4) + 0.3
			A += (create(fx.x, by, fx.z) - A) * q
			P += (create(fx.x + self.ox.x, max(by + self.ox.y, h.y + 3), fx.z + self.ox.z) - P) * q
			self.tip = q
		else
			self.ovT, self.tip, self.ox = 0, 0, create(-s * 1.5, 6, -k * 1.5)
		end
		self.rush = if snap then 0 else ease(self.rush, clamp((hyp(r.pv.x, r.pv.z) - 7.2) / 5.5, 0, 1), 3)
		F = (if tall then 66 else 55) + self.rush * 11
		self.focus, self.see, self.hush = h, h, 0.84
		if not snap and self.t < 1.1 then sm = 1 - sst(0, 1.1, self.t) end
	elseif self.mode == "fly" then -- 코스 훑기: 도착 문 앞에서 출발점까지 뒤로 물러나며 날아온다. 언덕 마을이 늘 뒤에 걸린다
		local u = clamp(self.t / (self.dur or 7.2), 0, 1)
		local e = u * u * (3 - 2 * u) * 0.75 + u * 0.25
		local top = C.length - 27
		local a, y = C:at(top * (1 - e))
		self.yaw = if snap then y else wrap(self.yaw + wrap(y - self.yaw) * (1 - exp(-dt * 1.6)))
		local ya = self.yaw + (0.62 - 0.34 * e) * (self.side or 1)
		self.fp = if snap then a else self.fp + (a - self.fp) * (1 - exp(-dt * 5))
		local D = 15 + 3 * sin(u * math.pi)
		-- 아치가 선 다리는 그 위로 넘는다
		local lift, at = 0, top * (1 - e) - D * 0.9
		for _, g in C.segs do
			if g.frames then lift = max(lift, sst(g.s0 - 14, g.s0 - 2, at) * (1 - sst(g.s0 + g.L, g.s0 + g.L + 12, at))) end
		end
		P = create(self.fp.x - sin(ya) * D, self.fp.y + 6.5 + 3.5 * sin(u * math.pi) + 4.6 * lift, self.fp.z - cos(ya) * D)
		A = self.fp + create(sin(self.yaw) * 3, 1.6, cos(self.yaw) * 3)
		F = if tall then 70 else 52
		self.focus = A
	elseif self.mode == "grid" then -- 줄지어 선 선수들을 넓게 보여 주고, 내 선수 앞으로 다가선다
		local q = C.start.slots[(r.slot or 8)] or { 0, 7 }
		local k = sst(0.15, 1.55, self.t)
		local a, b = create(-7.5 + self.t * 0.8, 4.4, 22), create(q[1] + 0.35, 1.95, q[2] + 4.7 - self.t * 0.12)
		local c, d = create(0, 1.5, 6), create(q[1], 1.55, q[2])
		P, A = up3(C.start, a + (b - a) * k + create(0, 1.9 * sin(k * math.pi), 0)), up3(C.start, c + (d - c) * k)
		if r then self.see, self.hush = pose:chestAt(al) + create(0, 0.5, 0), sst(0.05, 0.5, k) end
		F = if tall then 62 - 8 * k else 44 - 2 * k
		self.focus = A
	elseif self.mode == "goal" then -- 통과한 사람들
		local g, a = C.goal, self.t * 0.1
		local q = g.goalR
		if q then
			P, A = up3(g, create(sin(a) * 7 - 3.5, q[2] + 3.6, q[3] - 9.5)), up3(g, create(0, q[2] + 1.9, q[3]))
		else
			P, A = up3(g, create(-3.6 + sin(a) * 2.4 + (if tall then 2.6 else 0), 3.9, g.goal + 0.4)), up3(g, create(0.2, 1.15, g.goal + 10.6))
		end
		F = if tall then 66 else 48
		self.focus = A
	elseif self.mode == "ring" then -- 결승: 초인종을 누른 순간을 문 앞에서
		local g = C.goal
		local q = g.goalR
		local e = sst(0, 2.2, self.t)
		P, A = up3(g, create(-3.5 + 0.5 * e, q[2] + 2.3, q[3] - 5.1 + 0.5 * e)), up3(g, create(0.25, q[2] + 1.35, q[3]))
		F = if tall then 62 else 46 - 4 * e
		if r then self.see, self.hush = pose:chestAt(al) + create(0, 0.3, 0), 1 end
		self.focus = A
	elseif self.mode == "win" then
		local h = pose:chestAt(al)
		local y = C.goal.yaw + math.pi + (self.a0 or 0.5) * cos(self.t * 0.22)
		local D = (if tall then 11 else 9) - 0.9 * sst(0, 3, self.t)
		P, A = create(h.x + sin(y) * D, h.y + 0.35, h.z + cos(y) * D), create(h.x, h.y - 0.1, h.z)
		F = if tall then 60 else 40
		self.focus = h
	elseif self.mode == "free" then
		P, A, F = self.fP, self.fA, self.fF or 50
		self.focus = A
	end
	if snap then
		self.P, self.A, self.fov = P, A, F
	else
		local k = if sm > 0 then max(1 - exp(-dt * 5), 1 - sm) else 1
		self.P += (P - self.P) * k
		self.A += (A - self.A) * k
		self.fov += (F - self.fov) * (if sm > 0 then k else 1 - exp(-dt * 4))
	end
	self.snap = false
	local p = self.P
	if p.y < 0.9 then p = create(p.x, 0.9, p.z) end
	local q = if self.mode == "race" then self.tip else 0
	local cf = CFrame.lookAt(W.pos(p), W.pos(self.A), Vector3.new(sin(self.yaw) * q, 1.001 - q, cos(self.yaw) * q))
	self.trauma = max(0, self.trauma - dt * 1.7)
	local z = self.trauma * self.trauma
	if z > 0 then cf *= CFrame.Angles(sin(self.n * 47) * 0.02 * z, sin(self.n * 39 + 2) * 0.018 * z, sin(self.n * 53 + 1) * 0.025 * z) end
	camera.CFrame, camera.FieldOfView = cf, self.fov
	camera.Focus = CFrame.new(W.pos(self.focus))
	self.cf, self.eye = cf, p
end
-- 화면 자리(픽셀)와 앞에 있는지
function Rig.project(p)
	local v, on = camera:WorldToViewportPoint(W.pos(p))
	return v.X, v.Y, v.Z > 0, on
end
return Rig
