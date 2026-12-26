--!nonstrict
--!native
--!optimize 2
-- 흐물이 한 명. 뼈의 흔들림은 물리 한 틱(1/60초)마다 셈하고, 그림은 그 사이를 이어 그린다.
-- 메시 API 가 꺼져 있으면 공과 막대로 된 몸으로 대신한다.
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Skins, Body, V = require(Shared.Skins), require(Shared.JellyBody), require(Shared.sim.Vec)
local W = require(script.Parent.W)
local create, dot, cross, norm, mag = vector.create, vector.dot, vector.cross, vector.normalize, vector.magnitude
local sin, cos, clamp, min, max, abs, floor, sqrt, pi, hyp = math.sin, math.cos, math.clamp, math.min, math.max, math.abs, math.floor, math.sqrt, math.pi, V.hyp
local wrap, qRot, qMul, qAxis = V.wrapPi, V.qRot, V.qMul, V.qAxis
local UP, zero, one = create(0, 1, 0), vector.zero, vector.one
local NODES, SEGS, RING, ARM, SH = Body.NODES, Body.SEGS, Body.RING, Body.ARM, Body.SHOULDER
local Jelly = {}
Jelly.__index = Jelly

local function unit(v, d) local l = mag(v) return if l > 1e-6 then v / l else (d or UP) end
-- a→b 를 위로 하는 틀 (x, y, z 축)
local function frame(a, b, hint)
	local y = unit(b - a)
	local z = unit(hint - y * dot(hint, y), create(0, 0, 1))
	return { cross(y, z), y, z }
end
local function rot(F, p) return F[1] * p.x + F[2] * p.y + F[3] * p.z end
local function basis(qv, qw) return { V.qAxes(qv, qw) } end

function Jelly.new(skin, parent, idx)
	local s = Skins.byId[skin] or Skins.LIST[1]
	local self = setmetatable({ skin = s, idx = idx or 1, m = Instance.new("Model"), t = 0, fresh = true, blinkT = 1 + (idx or 1), shock = 0, blink = 0, squint = 0, gaspK = 0, flat = 0, flatV = 0 }, Jelly)
	self.m.Name = "Jelly"
	self.chest, self.chestV, self.head, self.headV = zero, zero, zero, zero
	self.sq, self.sqV, self.hyaw, self.hyawV = 0, 0, 0, 0
	self.feet, self.from, self.swing = { zero, zero }, { zero, zero }, { 1, 1 }
	self.arms = {}
	for i, side in { 1, -1 } do
		local a = { side = side, n = table.create(NODES, zero), o = table.create(NODES, zero), pn = table.create(NODES, zero), slap = 0, press = 0, thick = 1 }
		self.arms[i] = a
	end
	self.cur = {}
	local ok, e = pcall(self._mesh, self)
	if not ok then
		if not Jelly.warned then Jelly.warned = true warn("메시 API 를 쓸 수 없어 단순한 흐물이로 그립니다:", e) end
		self:_parts()
	end
	self.m.Parent = parent
	return self
end

-- ── 메시 몸 ──
local glint
local BUB, BSEG = 16, 7
local Lighting = game:GetService("Lighting")
function Jelly:_mesh()
	local g, F, s = Body.geometry(), Body.face(), self.skin
	local col = Body.colors(s)
	local em = AssetService:CreateEditableMesh()
	local P, N, C, seen = {}, {}, {}, {}
	local function color(c)
		local k = c:ToHex()
		if not seen[k] then seen[k] = em:AddColor(c, 1) end
		return seen[k]
	end
	local function vert(p, n, c, own)
		P[#P + 1] = em:AddVertex(p * 4)
		N[#N + 1] = em:AddNormal(n)
		C[#C + 1] = if own then em:AddColor(c, 1) else color(c)
		return #P
	end
	local cv, cid = {}, {} -- 매 프레임 다시 칠할 색: 바탕색과 번호
	local function paint(c)
		cv[#cv + 1] = create(c.R, c.G, c.B)
		cid[#cid + 1] = C[#C]
	end
	local function tri(a, b, c)
		local f = em:AddTriangle(P[a], P[b], P[c])
		em:SetFaceNormals(f, { N[a], N[b], N[c] })
		em:SetFaceColors(f, { C[a], C[b], C[c] })
	end
	-- 몸
	local nb = #g.m.p
	local idx, wt, lp, ln = table.create(nb), table.create(nb), table.create(nb), table.create(nb)
	for i, p in g.m.p do
		local c0 = col(p, g.m.n[i])
		vert(p, g.m.n[i], c0, true)
		paint(c0)
		local I, Wt, L = {}, {}, {}
		for k, q in g.w[i] do I[k], Wt[k], L[k] = q[1], q[2], p - Body.REST[q[1]] end
		idx[i], wt[i], lp[i], ln[i] = I, Wt, L, g.m.n[i]
	end
	for _, t in g.m.t do tri(t[1], t[2], t[3]) end
	local zone = table.create(nb, 0)
	for i, p in g.m.p do zone[i] = if p.y > 1.2 then 1 elseif p.y > 0.42 and p.y < 0.86 then 2 else 0 end
	-- 얼굴 (머리뼈에 붙는다)
	local f0 = #P
	for i, q in F.p do vert(q[1], create(0, 0, 1), F.c[i]) end
	-- 납작해지는 조각이 있어도 면은 다 넣어 둔다
	for _, t in F.t do tri(t[1] + f0, t[2] + f0, t[3] + f0) end
	-- 팔
	local a0 = #P
	local c1, c2 = Color3.fromHex(s.color), Color3.fromHex(s.inner)
	for a = 1, 2 do
		local base = #P
		for k = 0, SEGS do
			for r = 0, RING - 1 do
				local th = r / RING * 2 * pi
				local c0 = c1:Lerp(c2, 0.05 + 0.012 * k)
				vert(create(cos(th) * 0.1 + (if a == 1 then 0.4 else -0.4), 0.9 - k * 0.04, sin(th) * 0.1), create(cos(th), 0, sin(th)), c0, true)
				paint(c0)
			end
		end
		for k = 0, SEGS - 1 do
			for r = 0, RING - 1 do
				local q = (r + 1) % RING
				local v1, v2, v3, v4 = base + k * RING + r + 1, base + k * RING + q + 1, base + (k + 1) * RING + r + 1, base + (k + 1) * RING + q + 1
				tri(v1, v2, v4) tri(v1, v4, v3)
			end
		end
	end
	-- 속기포: 살갗 바로 위에 뜬 작은 원판. 보는 쪽에 따라 조금씩 밀려 속에 든 것처럼 보인다
	local b0, R = #P, Random.new(11)
	local bub = {}
	local cb = c1:Lerp(c2, 0.55)
	for _ = 1, 400 do
		if #bub >= BUB then break end
		local i = R:NextInteger(1, nb)
		local p = g.m.p[i]
		if p.y < 0.22 or p.y > 1.42 or (p.z > 0.05 and p.y > 0.98 and abs(p.x) < 0.27) then continue end
		local far = true
		for _, q in bub do if mag(g.m.p[q.i] - p) < 0.16 then far = false end end
		if not far then continue end
		table.insert(bub, { i = i, r = 0.011 + 0.017 * R:NextNumber() ^ 2, d = 0.25 + 0.5 * R:NextNumber() })
		local m = vert(p, g.m.n[i], cb)
		for k = 1, BSEG do vert(p + create(0.01 * cos(k), 0.01 * sin(k), 0), g.m.n[i], cb) end
		for k = 1, BSEG do tri(m, m + k, m + k % BSEG + 1) end
	end
	-- 메시의 크기가 늘 같도록 구석에 점 같은 세모 둘
	for _, k in { 1, -1 } do
		local c = create(2.4, 2.4, 2.4) * k
		tri(vert(c, UP, c1), vert(c - create(0.001 * k, 0, 0), UP, c1), vert(c - create(0, 0.001 * k, 0), UP, c1))
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Name, part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = "Body", true, false, false, false
	part.Color, part.Material, part.Reflectance = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, if s.glow then 0.22 else 0.05
	part.CastShadow = true
	part.Parent = self.m
	self.em, self.part = em, part
	local move = table.move
	local n = b0 + #bub * (BSEG + 1)
	self.vid, self.nid = move(P, 1, n, 1, {}), move(N, 1, n, 1, {})
	self.vp, self.vn = table.create(n, zero), table.create(n, zero)
	self.sk = { idx = idx, wt = wt, lp = lp, ln = ln, nb = nb, f0 = f0, a0 = a0, face = F.p, b0 = b0, bub = bub, cv = cv, cid = cid, cn = table.create(#cv, part.Color), inn = create(c2.R, c2.G, c2.B), zone = zone }
	self.glints = { glint(self.m, 0.32, 0.30), glint(self.m, 0.36, 0.15) }
end
-- 또렷한 반사 한 점: 공 모양에 착 붙는 창문 꼴 조각. 가장자리로 갈수록 옅어지게 세 겹
function glint(par, r, w)
	local out = { r = r }
	for k, q in { { 1, 0.82 }, { 0.72, 0.68 }, { 0.44, 0.35 } } do
		local em = AssetService:CreateEditableMesh()
		local c = em:AddColor(Color3.new(1, 1, 1), 1)
		local V, NN = {}, {}
		for i = 0, 6 do
			for j = 0, 6 do
				local x, y = i / 3 - 1, j / 3 - 1
				-- 네모와 동그라미의 사이
				local l = math.max(abs(x), abs(y))
				if l > 0 then
					local f = l / hyp(x, y)
					f = 0.45 + 0.55 * f
					x, y = x * f, y * f
				end
				local d = unit(create(x * w * q[1], y * w * 0.72 * q[1], 1))
				V[i * 7 + j + 1], NN[i * 7 + j + 1] = em:AddVertex((d - create(0, 0, 1)) * (r + 0.004 * k) * 4 + create(0, 0, 0.016 * k)), em:AddNormal(d)
			end
		end
		for i = 0, 5 do
			for j = 0, 5 do
				local a = i * 7 + j + 1
				for _, t in { { a, a + 7, a + 8 }, { a, a + 8, a + 1 } } do
					local f = em:AddTriangle(V[t[1]], V[t[2]], V[t[3]])
					em:SetFaceNormals(f, { NN[t[1]], NN[t[2]], NN[t[3]] })
					em:SetFaceColors(f, { c, c, c })
				end
			end
		end
		local p = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Glint", true, false, false, false, false
		p.Color, p.Material, p.Transparency, p.Parent = Color3.new(1, 1, 1), Enum.Material.Neon, q[2], par
		local lo = -(1 - unit(create(w * q[1], w * 0.72 * q[1], 1)).z) * (r + 0.004 * k) + 0.004 * k
		out[k] = { p = p, z = (lo + 0.004 * k) * 0.5 }
	end
	return out
end

-- ── 부품 몸 ──
function Jelly:_parts()
	local s = self.skin
	local c, inn = Color3.fromHex(s.color), Color3.fromHex(s.inner)
	local function blob(name, size, color)
		local p = W.part(self.m, size * 4, color, "SmoothPlastic", { name = name, refl = 0.04 })
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
		return p
	end
	local L = {}
	L.belly = blob("Belly", Vector3.new(0.70, 0.66, 0.62), c:Lerp(inn, 0.08))
	L.chest = blob("Chest", Vector3.new(0.60, 0.60, 0.56), c)
	L.head = blob("Head", Vector3.new(0.68, 0.64, 0.64), c:Lerp(inn, 0.05))
	L.feet, L.legs, L.eyes, L.glint, L.arm = {}, {}, {}, {}, {}
	for i = 1, 2 do
		L.feet[i] = blob("Foot", Vector3.new(0.26, 0.18, 0.34), c)
		L.legs[i] = W.part(self.m, Vector3.new(1.4, 0.96, 0.96), c, "SmoothPlastic", { shape = "Cylinder" })
		L.eyes[i] = blob("Eye", Vector3.new(0.10, 0.14, 0.05), Color3.fromHex("#1c0f14"))
		L.glint[i] = blob("Glint", Vector3.new(0.034, 0.04, 0.02), Color3.new(1, 1, 1))
		L.arm[i] = {}
		for k = 1, 6 do L.arm[i][k] = W.part(self.m, Vector3.new(0.4, 0.64, 0.64), c, "SmoothPlastic", { shape = "Cylinder" }) end
		L.arm[i].hand = blob("Hand", Vector3.new(0.24, 0.24, 0.24), c:Lerp(inn, 0.15))
	end
	self.L = L
end

function Jelly:recoil(k) for _, a in self.arms do a.slap = 0.42 * (k or 1) end end
function Jelly:gasp(t) self.shock = max(self.shock, t or 0.8) end
function Jelly:squash(v) self.sqV -= v end

-- 물리 한 틱마다
function Jelly:tick(p, dt, g)
	local s = self
	s.t += dt
	local t = s.t
	s.prev = s.cur
	for _, a in s.arms do
		a.pp, a.pThick, a.psh = a.press, a.thick, a.sh
		a.press += ((if p.grips then 1 else 0) - a.press) * 0.3
		for i = 1, NODES do a.pn[i] = a.n[i] end
	end
	s.pface = { s.blink, s.squint, s.gaspK }
	s.pflat = s.flat
	local on = p.state == "flat"
	if on then
		s.flat += (1 - s.flat) * 0.5
		s.flatV = 0
	elseif s.flat ~= 0 or s.flatV ~= 0 then
		s.flatV += (-s.flat * 420 - s.flatV * 13) * dt
		s.flat += s.flatV * dt
		if abs(s.flat) < 0.002 and abs(s.flatV) < 0.05 then s.flat, s.flatV = 0, 0 end
	end
	local fresh = s.fresh or p.teleported or s.seen ~= p.body
	p.teleported, s.fresh, s.seen = false, false, p.body
	local pos, vel = p.pos, p.vel
	local feetY, down, gone = pos.y - 0.9, p.state == "down", p.state == "gone"
	local vx, vz = vel.x, vel.z
	local hv = hyp(vx - p.groundVel.x, vz - p.groundVel.z)
	local tv, tw = p.tiltV, p.tiltW
	local yv, yw = qAxis(UP, p.yaw)
	local bv, bw = qMul(tv, tw, yv, yw)
	local B = basis(bv, bw)
	local function at(x, y, z) return pos + B[1] * x + B[2] * (y - 0.9) + B[3] * z end
	-- 출렁이는 윗몸: 스프링에 매달린 점 두 개가 늦게 따라온다
	local cT, hT = at(0, 1.0, 0), at(0, 1.46, 0.02)
	if fresh then
		s.chest, s.head, s.chestV, s.headV, s.hyaw, s.hyawV = cT, hT, zero, zero, p.yaw, 0
		for i = 1, 2 do
			s.feet[i] = at(if i == 2 then -0.16 else 0.16, 0.075, 0.03)
			s.from[i], s.swing[i] = s.feet[i], 1
		end
	end
	local pv = vel * 0.86
	s.chestV += (cT - s.chest) * (17 * 17 * dt)
	s.chestV -= (s.chestV - pv) * (2 * 0.3 * 17 * dt)
	s.chest += s.chestV * dt
	local lean = s.chest - cT
	if mag(lean) > 0.3 then s.chest = cT + norm(lean) * 0.3 end
	local hT2 = hT + (s.chest - cT) * 1.25
	s.headV += (hT2 - s.head) * (12.5 * 12.5 * dt)
	s.headV -= (s.headV - pv) * (2 * 0.2 * 12.5 * dt)
	s.head += s.headV * dt
	local hl = s.head - hT2
	if mag(hl) > 0.42 then
		s.head = hT2 + norm(hl) * 0.42
		s.headV *= 0.8
	end
	-- 머리는 한 박자 늦게 돈다
	s.hyawV += (wrap(p.yaw - s.hyaw) * 95 - s.hyawV * 7.5) * dt
	s.hyaw = wrap(s.hyaw + s.hyawV * dt)
	local tw2 = wrap(s.hyaw - p.yaw)
	if abs(tw2) > 1.25 then s.hyaw = p.yaw + math.sign(tw2) * 1.25 end
	-- 위아래 찌부
	s.sqV += (-s.sq * 260 - s.sqV * 11) * dt
	s.sq = clamp(s.sq + s.sqV * dt, -0.42, 0.35)
	local load = p.load * 0.06
	local bob = if p.grounded and hv > 0.4 then abs(sin(p.stepPhase * pi)) * 0.045 - 0.02 else sin(t * 2.1 + s.idx) * 0.006
	local hy = clamp(s.sq * 0.4 + bob - load, -0.2, 0.14)
	-- 발: 디딘 발은 땅에 박혀 있고, 내딛는 발만 앞으로 간다
	local right, fwd = B[1], B[3]
	local free = not p.grounded or down or gone
	local function ground(x, z)
		local o = create(x, feetY + 0.55, z)
		g.phys:aim(o, 1.3)
		local d = g.phys:castDown(o, 1.3)
		return if d then o.y - d else feetY
	end
	for i = 1, 2 do
		local side = if i == 2 then -1 else 1
		local f = s.feet[i]
		if free then
			local sw = sin(t * (if gone then 17 else 11) + i * pi) * 0.16 * (if down or gone then 1 else 0.5)
			local q = at(side * (0.17 + (if down then 0.06 else 0)), 0.09 + (if p.grounded then 0 else -0.05), 0.02 + sw)
			s.feet[i] = f + (q - f) * (if fresh then 1 else 0.38)
			s.swing[i], s.from[i] = 1, s.feet[i]
			continue
		end
		local home = pos + right * (side * 0.165) + fwd * 0.03
		local moving = hv > 0.35
		local ph = floor(p.stepPhase)
		local stepping = moving and ph % 2 == i - 1
		if stepping and s.last ~= ph * 2 + i then
			s.last = ph * 2 + i
			s.from[i], s.swing[i] = f, 0
		end
		if s.swing[i] < 1 then
			local fr = if moving then clamp((p.stepPhase % 1) * 1.12, 0, 1) else min(1, s.swing[i] + dt * 6)
			s.swing[i] = max(s.swing[i], fr)
			if not stepping and moving then s.swing[i] = 1 end
			local u = s.swing[i]
			local e = u * u * (3 - 2 * u)
			local st = 0.46 / max(hv, 0.6) * min(1, hv / 1.4) * 0.52
			local tx, tz = home.x + vx * st, home.z + vz * st
			local gy = ground(tx, tz)
			local a = s.from[i]
			s.feet[i] = create(a.x + (tx - a.x) * e, a.y + (gy + 0.075 - a.y) * e + sin(u * pi) * 0.17, a.z + (tz - a.z) * e)
		else
			local d = hyp(f.x - home.x, f.z - home.z)
			if not moving and d > 0.1 then
				s.from[i] = f
				s.swing[i] = if s.swing[3 - i] < 1 then 1 else 0
			end
			local x, z = f.x, f.z
			if d > 0.62 then x, z = home.x, home.z end
			local gy = ground(x, z)
			s.feet[i] = create(x + p.groundVel.x * dt, f.y + (gy + 0.075 - f.y) * 0.5, z + p.groundVel.z * dt)
		end
	end
	-- 뼈: { 자리, 축, 배율 }
	local C = {}
	local hip = at(0, 0.46 + hy, 0)
	local F1 = frame(hip, s.chest + (cT - s.chest) * 0.55, fwd)
	local sx = 1 - s.sq * 0.45 + load * 0.5
	C[1] = { hip, F1, create(sx, 1 + s.sq * 0.5, sx) }
	local chB = hip + F1[2] * (0.26 * (1 + s.sq * 0.55))
	local hf = qRot(tv, tw, create(sin(s.hyaw), 0, cos(s.hyaw)))
	local F2 = frame(chB, s.chest + (s.head - s.chest) * 0.35, fwd + (hf - fwd) * 0.35)
	C[2] = { chB, F2, create(1 - s.sq * 0.35, 1 + s.sq * 0.6, 1 - s.sq * 0.35) }
	local hdB = chB + F2[2] * (0.34 * (1 + s.sq * 0.65)) + F2[3] * 0.01
	local F3 = frame(hdB, s.head, hf)
	local hs = 1 + clamp(mag(s.head - hdB) - 0.4, -0.1, 0.12) * 0.6
	C[3] = { hdB, F3, create(1 - s.sq * 0.2, hs + s.sq * 0.3, 1 - s.sq * 0.2) }
	for i = 1, 2 do
		local side = if i == 2 then -1 else 1
		local top = hip + F1[1] * (side * 0.15 * sx) - F1[2] * 0.02
		local ft = s.feet[i]
		local k = mag(top - ft) / 0.365
		local th = 1 / sqrt(max(0.5, k))
		C[i * 2 + 2] = { top, frame(ft, top, fwd), create(th, k, th) }
		local FF = if free then B else basis(yv, yw)
		local lift = if s.swing[i] < 1 then sin(s.swing[i] * pi) * 0.5 else 0
		if lift > 0.01 then
			local c, q = cos(lift), sin(lift)
			FF = { FF[1], FF[2] * c + FF[3] * q, FF[3] * c - FF[2] * q }
		end
		C[i * 2 + 3] = { ft, FF, one }
	end
	s.cur = C
	-- 팔: 마디 아홉 개짜리 고무줄
	local holding = p.grips ~= nil
	local reach = not holding and (p.input.grab or p.leverHold) and not down and not gone
	local balls = { { chB + F1[2] * -0.1, 0.42 }, { chB + F2[2] * 0.23, 0.36 }, { hdB + F3[2] * 0.21, 0.36 } }
	for _, a in s.arms do
		local sh = chB + rot(F2, create(a.side * (SH.x - 0.12), SH.y - 0.72, SH.z))
		a.sh = sh
		if fresh then
			for i = 1, NODES do
				a.n[i] = sh + create(a.side * 0.05, -(i - 1) * ARM / (NODES - 1), 0)
				a.o[i], a.pn[i] = a.n[i], a.n[i]
			end
			a.psh = sh
		end
		a.slap = max(0, a.slap - dt)
		local hand, stiff = nil, 0
		if holding then
			local q = if p.grips[1].side == a.side then p.grips[1] else p.grips[2]
			hand, stiff = q.world, 1
		elseif a.slap > 0.16 then
			hand, stiff = hdB + rot(F3, create(a.side * 0.1, 0.2, 0.33)), 0.42
		elseif reach then
			local wob = sin(t * 9 + a.side) * 0.03
			hand = if p.leverHold then create(3.7 + a.side * 0.05, 13.25 - (if g.phase == "spin" then 0.55 else 0), 0.95) else at(a.side * 0.2, 0.92 + wob, 0.74)
			stiff = 0.3
		elseif p.cheer > 0 and not down and not gone then
			local k = sin(t * 13 + a.side * 0.6 + s.idx * 1.7)
			hand, stiff = at(a.side * (0.40 + 0.07 * k), 1.80 + 0.05 * cos(t * 13), 0.06), 0.34
		end
		local L = if holding then max(ARM, mag(sh - hand)) else ARM
		local seg = L / (NODES - 1)
		a.thick += ((if holding then clamp((ARM / L) ^ 0.62, 0.42, 1) else 1) - a.thick) * 0.35
		local n = a.n
		local drop = create(0, (if holding then 7 else 15) * dt * dt, 0)
		for i = 2, NODES do
			local d = (n[i] - a.o[i]) * 0.975
			local l = mag(d)
			if l > 0.3 then d *= 0.3 / l end
			a.o[i] = n[i]
			n[i] += d - drop
		end
		n[1] = sh
		if hand then
			if stiff == 1 then n[NODES] = hand else
				n[NODES] += (hand - n[NODES]) * stiff
				if reach or p.cheer > 0 then
					for i = 2, NODES - 1 do n[i] += (sh + (hand - sh) * ((i - 1) / (NODES - 1)) - n[i]) * 0.22 end
				end
			end
		end
		for it = 0, 8 do
			for i = 1, NODES - 1 do
				local v = n[i + 1] - n[i]
				local d = max(mag(v), 1e-6)
				local e = v * ((d - seg) / d)
				local wa, wb = if i == 1 then 0 else 0.5, if i + 1 == NODES and stiff == 1 then 0 else 0.5
				local w = if wa + wb > 0 then wa + wb else 1
				n[i] += e * (wa / w)
				n[i + 1] -= e * (wb / w)
			end
			if it % 3 == 2 then -- 몸통 속으로 안 들어가게
				for i = 3, NODES do
					if i == NODES and stiff == 1 then continue end
					for k, b in balls do
						if a.slap > 0 and k == 3 then continue end
						local v = n[i] - b[1]
						local d = mag(v)
						if d < b[2] and d > 1e-5 then n[i] += v * ((b[2] - d) * 0.8 / d) end
					end
					if p.grounded and n[i].y < feetY + 0.07 then n[i] = create(n[i].x, feetY + 0.07, n[i].z) end
				end
			end
		end
	end
	if fresh then
		s.prev = C
		for _, a in s.arms do for i = 1, NODES do a.pn[i] = a.n[i] end end
	end
	-- 표정
	s.blinkT -= dt
	if s.blinkT < 0 then s.blinkT = 1.6 + (t * 7.3 % 1) * 3 end
	s.blink += ((if s.blinkT < 0.13 then 1 else 0) - s.blink) * 0.6
	s.shock = max(0, s.shock - dt)
	local sq = if on then 1 elseif p.cheer > 0 then (if sin(t * 2.6 + s.idx) > -0.35 then 1 else 0) elseif holding then clamp((p.stretch - 0.35) * 1.7, 0, 1) elseif down then 1 elseif s.arms[1].slap > 0 then 1 else 0
	s.squint += (sq - s.squint) * 0.3
	s.gaspK += ((if s.shock > 0 or gone then 1 else 0) - s.gaspK) * 0.4
	s.yaw, s.base = p.yaw, create(pos.x, feetY, pos.z)
end

local Bp, Bx, By, Bz, Nx, Ny, Nz = {}, {}, {}, {}, {}, {}, {}
local AP = table.create(NODES, zero)
function Jelly:render(p, al)
	local pos = W.lerp(p.body, al)
	self.at = pos
	if self.part and (self.part.Parent == nil) then return end
	local A, C = self.prev, self.cur
	if not A or not A[1] or not C[1] then return end
	-- 뼈를 잇는다
	for i = 1, 7 do
		local a, c = A[i], C[i]
		local q, s = a[1] + (c[1] - a[1]) * al, a[3] + (c[3] - a[3]) * al
		local F, G = a[2], c[2]
		local x = F[1] + (G[1] - F[1]) * al
		local y = unit(F[2] + (G[2] - F[2]) * al)
		local z = unit(cross(x, y), create(0, 0, 1))
		x = cross(y, z)
		Bp[i], Nx[i], Ny[i], Nz[i] = q, x, y, z
		Bx[i], By[i], Bz[i] = x * s.x, y * s.y, z * s.z
	end
	-- 쿵 밟히면: 뒤로 벌렁 누운 채 부침개가 됐다가 볼록 되살아난다
	local k = (self.pflat or 0) + (self.flat - (self.pflat or 0)) * al
	local O = self.base
	local flat = nil
	if abs(k) > 1e-3 then
		local q = clamp(k, 0, 1)
		local sy, sx = if k > 0 then 1 - 0.875 * q else 1 - k * 0.55, if k > 0 then 1 + 0.34 * q else 1 + k * 0.28
		local h, an = self.yaw, -pi / 2 * min(1, q * 1.15)
		local ax = create(cos(h), 0, -sin(h))
		local av, aw = qAxis(ax, an)
		local off = create(sin(h) * 0.86 * q, 0.345 * q + 0.30 * sy * q, cos(h) * 0.86 * q)
		flat = function(v)
			local r = qRot(av, aw, v - O)
			return O + create(r.x * sx, r.y * sy, r.z * sx) + off
		end
	end
	local pf = self.pface
	local bl, sq, gs = pf[1] + (self.blink - pf[1]) * al, pf[2] + (self.squint - pf[2]) * al, pf[3] + (self.gaspK - pf[3]) * al
	if self.L then return self:_renderParts(al, flat, bl) end
	local K, vp, vn = self.sk, self.vp, self.vn
	local idx, wt, lp, ln = K.idx, K.wt, K.lp, K.ln
	local C0 = O + UP * 0.8 -- 부품의 가운데
	for i = 1, K.nb do
		local I, Wt, L, n0 = idx[i], wt[i], lp[i], ln[i]
		local v, n = zero, zero
		for j = 1, #I do
			local b, w, l = I[j], Wt[j], L[j]
			v += (Bp[b] + Bx[b] * l.x + By[b] * l.y + Bz[b] * l.z) * w
			n += (Nx[b] * n0.x + Ny[b] * n0.y + Nz[b] * n0.z) * w
		end
		if flat then v = flat(v) end
		vp[i], vn[i] = (v - C0) * 4, n
	end
	-- 얼굴
	local H = Body.REST[3]
	local set = if sq > 0.5 then 3 elseif gs > 0.5 then 4 elseif bl > 0.5 then 2 else 1
	local FN = Nz[3]
	for i, q in K.face do
		local l = q[set] - H
		local v = Bp[3] + Bx[3] * l.x + By[3] * l.y + Bz[3] * l.z
		if flat then v = flat(v) end
		local j = K.f0 + i
		vp[j], vn[j] = (v - C0) * 4, FN
	end
	-- 팔
	local j = K.a0
	for _, a in self.arms do
		local len = 0
		for i = 1, NODES do
			AP[i] = a.pn[i] + (a.n[i] - a.pn[i]) * al
			if i > 1 then len += mag(AP[i] - AP[i - 1]) end
		end
		AP[1] = a.psh + (a.sh - a.psh) * al
		local press, thick = a.pp + (a.press - a.pp) * al, a.pThick + (a.thick - a.pThick) * al
		local hu = min(0.4, 0.21 * (1 - 0.42 * press) / max(len, 0.1))
		local function curve(u)
			local f = u * (NODES - 1)
			local i = min(NODES - 2, floor(f))
			local t = f - i
			local p0, p1, p2, p3 = AP[max(1, i)], AP[i + 1], AP[i + 2], AP[min(NODES, i + 3)]
			local t2, t3 = t * t, t * t * t
			return (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
		end
		local n0 = create(0, 0, 1)
		local pc, pr
		local u1, r1 = Body.hand(0, hu, thick, press)
		local c1 = curve(u1)
		for s = 0, SEGS do
			local c, r = c1, r1
			if s < SEGS then
				u1, r1 = Body.hand(s + 1, hu, thick, press)
				c1 = curve(u1)
			end
			pc, pr = pc or c, pr or r
			local d = c1 - pc
			local l = mag(d)
			local tan = if l > 1e-5 then d / l else UP
			local m = unit(n0 - tan * dot(n0, tan), create(1, 0, 0))
			n0 = m
			local b = cross(tan, m)
			local slope = clamp(-(r1 - pr) / max(l, 1e-4), -4, 4)
			for q = 0, RING - 1 do
				local th = q / RING * 2 * pi
				local n = m * cos(th) + b * sin(th)
				local v = c + n * r
				if flat then v = flat(v) end
				j += 1
				vp[j], vn[j] = (v - C0) * 4, unit(n + tan * slope)
			end
			pc, pr = c, r
		end
	end
	self:_shine(C0, flat)
	self.em:BatchSetValues(self.vid, vp)
	self.em:BatchSetValues(self.nid, vn)
	W.move(self.part, CFrame.new(W.pos(C0)))
end

-- 젤리답게: 얇은 가장자리는 맑고, 해 반대편 아랫배에는 속빛이 맺히고, 하늘 쪽은 뿌옇게 빛난다
function Jelly:_shine(C0, flat)
	local K, vp, vn = self.sk, self.vp, self.vn
	local eye = W.back(workspace.CurrentCamera.CFrame.Position)
	local V = unit(eye - (C0 + UP * 0.2), create(0, 0, 1))
	local sd = Lighting:GetSunDirection()
	local L = if sd.Y > 0.12 then create(sd.X, sd.Y, sd.Z) else create(-0.35, 0.8, 0.45)
	L = unit(L + create(0, 0.25, 0))
	local Hv = unit(unit(L + V) + V * 0.3)
	local G = unit(L - V * dot(L, V)) -- 화면에서 본 해의 쪽
	local cv, cn, inn = K.cv, K.cn, K.inn
	local wht = (inn + one * 1.6) * (1 / 2.6)
	local nb, zone = K.nb, K.zone
	local gp, gw = { zero, zero }, { 0, 0 }
	for i = 1, #cv do
		local n = vn[if i <= nb then i else i - nb + K.a0]
		local c = cv[i]
		local e = 1 - min(1, abs(dot(n, V)))
		c += (inn - c) * (0.14 + 0.50 * e * e * (0.3 + 0.7 * e))
		local g = -dot(n, G)
		if g > 0 then c += (inn - c) * (0.46 * g * g * min(1, e * 1.7)) end
		local h = dot(n, Hv)
		if h > 0.55 then
			local q = (h - 0.55) / 0.45
			c += (wht - c) * (0.34 * q * q)
			if h > 0.88 and i <= nb and zone[i] > 0 then -- 반사점이 앉을 자리: 그쪽을 보는 살갗의 무게중심
				q = (h - 0.88) * (h - 0.88)
				local z = zone[i]
				gp[z] += vp[i] * q
				gw[z] += q
			end
		end
		cn[i] = Color3.new(c.x, c.y, c.z)
	end
	self.em:BatchSetValues(K.cid, cn)
	-- 속기포
	local j = K.b0
	for _, b in K.bub do
		local n = unit(vn[b.i], UP)
		local t = unit(cross(n, create(0.13, 1, 0.09)), create(1, 0, 0))
		local u = cross(n, t)
		local sh = (V - n * dot(V, n)) * (-b.d * 0.11)
		local m = vp[b.i] * 0.25 + sh + n * 0.0045
		local nv = dot(n, V)
		local r = if flat then 0 else b.r * clamp(nv * 2.2 - 0.3, 0, 1)
		j += 1
		vp[j], vn[j] = m * 4, n
		for k = 1, BSEG do
			local a = k / BSEG * 2 * pi
			j += 1
			vp[j], vn[j] = (m + (t * cos(a) + u * sin(a)) * r) * 4, n
		end
	end
	-- 반사점: 머리와 배의 둥근 면에서 빛이 되비치는 자리
	local x = unit(cross(UP, Hv), create(1, 0, 0))
	local y = cross(Hv, x)
	for i, q in self.glints do
		local on = gw[i] > 1e-6 and not flat
		local p = if on then gp[i] * (0.25 / gw[i]) + C0 + Hv * 0.010 else C0
		for _, g in ipairs(q) do
			g.p.LocalTransparencyModifier = if on then 0 else 1
			W.move(g.p, CFrame.fromMatrix(W.pos(p + Hv * g.z), x, y, Hv))
		end
	end
end

function Jelly:_renderParts(al, flat, bl)
	local L = self.L
	local function cf(p, x, y, z) return CFrame.fromMatrix(W.pos(if flat then flat(p) else p), x, y, z) end
	local function bone(b, off) return Bp[b] + Bx[b] * off.x + By[b] * off.y + Bz[b] * off.z end
	W.move(L.belly, cf(bone(1, create(0, 0.17, 0)), Nx[1], Ny[1], Nz[1]))
	W.move(L.chest, cf(bone(2, create(0, 0.20, 0)), Nx[2], Ny[2], Nz[2]))
	W.move(L.head, cf(bone(3, create(0, 0.21, 0.01)), Nx[3], Ny[3], Nz[3]))
	for i, s in { 1, -1 } do
		local f = i * 2 + 3
		W.move(L.feet[i], cf(bone(f, create(0.01 * s, 0.01, 0.02)), Nx[f], Ny[f], Nz[f]))
		local g = i * 2 + 2
		W.move(L.legs[i], cf(bone(g, create(0, -0.17, 0)), Ny[g], -Nx[g], Nz[g]))
		W.move(L.eyes[i], cf(bone(3, create(0.122 * s, 0.18, 0.285)), Nx[3], if bl > 0.5 then Nz[3] else Ny[3], if bl > 0.5 then -Ny[3] else Nz[3]))
		W.move(L.glint[i], cf(bone(3, create(0.122 * s - 0.013, if bl > 0.5 then 0 else 0.207, if bl > 0.5 then 0 else 0.31)), Nx[3], Ny[3], Nz[3]))
		local a = self.arms[i]
		local function node(k) return a.pn[k] + (a.n[k] - a.pn[k]) * al end
		for k = 1, 6 do
			local p, q = node(1 + floor((k - 1) * 8 / 6 + 0.5)), node(1 + floor(k * 8 / 6 + 0.5))
			local x = unit(q - p)
			local y = unit(cross(create(0.1, 0.2, 1), x), UP)
			L.arm[i][k].Size = Vector3.new(mag(q - p) * 4 + 0.35, 0.66 * a.thick, 0.66 * a.thick)
			W.move(L.arm[i][k], cf((p + q) * 0.5, x, y, cross(x, y)))
		end
		W.move(L.arm[i].hand, cf(node(NODES), Nx[2], Ny[2], Nz[2]))
	end
end

function Jelly:destroy()
	self.m:Destroy()
	if self.em then self.em:Destroy() self.em = nil end
end
return Jelly
