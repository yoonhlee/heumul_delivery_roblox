--!nonstrict
--!native
-- 장애물의 모습. 물리가 정한 자리를 한 틱마다 받아 그 사이를 이어 그린다
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local V, Mesh = require(Shared.sim.Vec), require(Shared.Mesh)
local W, Prop, Fx = require(script.Parent.W), require(script.Parent.Prop), require(script.Parent.Fx)
local create, clamp, sin, cos, abs, pi, max, min, floor = vector.create, math.clamp, math.sin, math.cos, math.abs, math.pi, math.max, math.min, math.floor
local rnd, hex, ns = math.random, Color3.fromHex, Fx.ns
local function sst(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function mix(a, b, k) return a + (b - a) * k end
local function AT(x, y, z) return CFrame.new(W.pos(create(x, y, z))) end
local H = {}
H.__index = H
local KIND = {}

-- 두 점을 잇는 막대 (밧줄 마디)
local function rod(p, a: Vector3, b: Vector3) W.move(p, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, pi / 2, 0)) end

-- ── 흔들다리 ──
local WOOD = { "#a87a4c", "#b98a58", "#966a41", "#ac8257" }
function KIND.bridge(br, m)
	local b = br.c
	local n, pitch = b.n, (b.x1 - b.x0) / b.n
	local self = { planks = {}, stubs = {}, S = {}, P = {} }
	for i, p in br.planks do
		if p.gone then
			table.insert(self.stubs, { i = i, a = Prop.build("stub", m) })
		else
			local q = Prop.build("plank" .. (i * 7 % 4), m, { recolor = function(c, w) return if w[13] == "WoodPlanks" then hex(WOOD[(i * 5) % 4 + 1]) else c end })
			for _, s in { -1, 1 } do
				local o = br.planks[i + s]
				if o and o.gone then q:add(W.part(nil, Vector3.new(0.52, 0.04, b.hw * 8 - 0.3), "#f0b62c", nil, { noshadow = true }), CFrame.new(s * (pitch / 2 - 0.11) * 4, 0.25, 0)) end
			end
			self.planks[i] = q
		end
	end
	local N = 15
	local function rope(r, c)
		local L = {}
		local len = (b.x1 - b.x0 + 0.36) / (N - 1)
		for i = 1, N - 1 do L[i] = W.part(m, Vector3.new(len * 4.12, r * 8, r * 8), c, "Fabric", { shape = "Cylinder" }) end
		return L
	end
	self.rails = {}
	for _, s in { -1, 1 } do
		local hang = {}
		for i = 0, n do hang[i] = W.part(m, Vector3.new(4, 0.16, 0.16), "#8a6a40", "Fabric", { shape = "Cylinder", noshadow = true }) end
		local net = {}
		for i = 1, n * 2 do net[i] = W.part(m, Vector3.new(4.9, 0.14, 0.14), "#9a7a4c", "Fabric", { shape = "Cylinder", noshadow = true }) end
		table.insert(self.rails, { s = s, top = rope(0.046, "#d2b78a"), mid = rope(0.027, "#c8ae82"), low = rope(0.05, "#b79d72"), hang = hang, net = net })
	end
	self.under = {}
	for _, z in { -0.36, 0, 0.36 } do table.insert(self.under, { z = z, r = rope(0.042, "#b99f74") }) end
	function self.tick()
		for i, p in br.planks do
			self.P[i] = self.S[i] or { p.y, p.z, p.roll, p.slope or 0 }
			self.S[i] = { p.y, p.z, p.roll, p.slope or 0 }
		end
	end
	self.tick()
	local Q = {}
	local HOME = { b.y, 0, 0 }
	function self.render(al, t)
		local moved = 0
		for i, c in self.S do
			local a = self.P[i]
			local q = Q[i] or {}
			for k = 1, 4 do
				local v = a[k] + (c[k] - a[k]) * al
				moved = max(moved, abs(v - (q[k] or 9)))
				q[k] = v
			end
			Q[i] = q
		end
		if moved < 2e-4 then return end
		local function at(x)
			local f = clamp((x - b.x0) / pitch - 0.5, -0.5, n - 0.5)
			local i = floor(f)
			local k = f - i
			local A, B = if i < 0 then HOME else Q[i + 1], if i + 1 > n - 1 then HOME else Q[i + 2]
			local kk = if i < 0 then (f + 0.5) * 2 elseif i + 1 > n - 1 then min(1, k * 2) else k
			return A[1] + (B[1] - A[1]) * kk, A[2] + (B[2] - A[2]) * kk, A[3] + (B[3] - A[3]) * kk
		end
		for i, p in self.planks do
			local q = Q[i]
			p:move(AT(b.x0 + (i - 0.5) * pitch, q[1] - 0.06, b.z + q[2]) * CFrame.Angles(0, 0, q[4]) * CFrame.Angles(q[3], 0, 0))
		end
		for _, s in self.stubs do
			local q = Q[s.i]
			s.a:move(AT(b.x0 + (s.i - 0.5) * pitch, q[1] - 0.27, b.z + q[2] - b.hw + 0.06) * CFrame.Angles(1.15 + q[3] + sin(t * 1.3) * 0.07, 0.1, 0.06))
		end
		for _, r in self.rails do
			local T, M, B = {}, {}, {}
			for j = 1, N do
				local u = (j - 1) / (N - 1)
				local x = b.x0 - 0.18 + (b.x1 - b.x0 + 0.36) * u
				local y, z, ro = at(x)
				local sag, e = 4 * u * (1 - u), min(1, min(u, 1 - u) * 14)
				local zz, by = b.z + z + r.s * (b.hw + 0.02), y - r.s * sin(ro) * b.hw
				local e2 = (1 - e) * (1 - e)
				local top, fl = by + 0.98 + (1 - sag) * 0.5 + e2 * 0.42, e2 * (b.open - b.hw + 0.05)
				B[j] = W.pos(create(x, by - 0.05, zz))
				T[j] = W.pos(create(x, top, zz + r.s * (0.12 + fl) + z * 0.25))
				M[j] = W.pos(create(x, by + (top - by) * 0.5, zz + r.s * (0.08 + fl * 0.8)))
			end
			for j = 1, N - 1 do
				rod(r.top[j], T[j], T[j + 1])
				rod(r.mid[j], M[j], M[j + 1])
				rod(r.low[j], B[j], B[j + 1])
			end
			local function pk(A, x)
				local f = clamp((x - (b.x0 - 0.18)) / (b.x1 - b.x0 + 0.36), 0, 1) * (N - 1)
				local i = min(N - 2, floor(f))
				return A[i + 1]:Lerp(A[i + 2], f - i)
			end
			for i = 0, n do
				local a, c = pk(T, b.x0 + i * pitch), pk(B, b.x0 + i * pitch)
				local h = r.hang[i]
				local l = (a - c).Magnitude
				if abs(h.Size.X - l) > 0.06 then h.Size = Vector3.new(l, 0.16, 0.16) end
				rod(h, a, c)
			end
			for i = 0, n - 1 do
				local x0 = b.x0 + i * pitch
				for q = 1, 2 do
					local a, c = pk(if q == 1 then B else M, x0), pk(if q == 1 then M else B, x0 + pitch)
					local h = r.net[i * 2 + q]
					local l = (a - c).Magnitude
					if abs(h.Size.X - l) > 0.06 then h.Size = Vector3.new(l, 0.14, 0.14) end
					rod(h, a, c)
				end
			end
		end
		for _, r in self.under do
			local last
			for j = 1, N do
				local x = b.x0 - 0.1 + (b.x1 - b.x0 + 0.2) * (j - 1) / (N - 1)
				local y, z, ro = at(x)
				local p = W.pos(create(x, y - 0.1 - sin(ro) * r.z, b.z + z + r.z))
				if last then rod(r.r[j - 1], last, p) end
				last = p
			end
		end
	end
	return self
end

-- ── 미닫이 철문 ──
function KIND.gate(gt, m)
	local c = gt.c
	local w = (c.z1 - c.z0) / 2
	local mid = (c.z0 + c.z1) / 2
	local self = { shake = 0, p = gt.open, c = gt.open }
	local L = { Prop.build("leaf0", m), Prop.build("leaf1", m) }
	local bulbs = {}
	for _, s in { -1, 1 } do
		local cf = AT(c.x - 0.40, c.y + 2.55, if s < 0 then c.z0 - 0.35 else c.z1 + 0.35) * CFrame.Angles(0, 0, pi / 2)
		Prop.build("gateLamp", m, { cf = cf })
		local p = W.part(m, Vector3.new(0.72, 0.62, 0.62), "#7a2418", "SmoothPlastic", { shape = "Cylinder", noshadow = true, cf = cf * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, pi / 2) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Enabled = hex("#ff4a2a"), 12, 1.6, false
		l.Parent = p
		table.insert(bulbs, { p = p, l = l })
	end
	function self.tick() self.p, self.c = self.c, gt.open self.shake *= 0.86 end
	function self.event(e) if e.t == "gateHit" then self.shake = 1 elseif e.t == "gateShut" then self.shake = 0.4 end end
	function self.render(al, t, S)
		local o = self.p + (self.c - self.p) * al
		for i, l in L do
			local s = if i == 1 then -1 else 1
			l:move(AT(c.x + (if self.shake > 0.01 then sin(t * 60) * self.shake * 0.03 else 0), c.y + c.h / 2 + 0.03, mid + s * w * (0.5 + o)))
		end
		local on = (gt.warn or gt.phase == "closing") and sin(t * 22) > 0
		if on ~= self.on then
			self.on = on
			for _, b in bulbs do
				b.p.Color, b.p.Material, b.l.Enabled = hex(if on then "#ff4326" else "#7a2418"), if on then Enum.Material.Neon else Enum.Material.SmoothPlastic, on
			end
		end
	end
	return self
end

-- ── 바람: 눈가루 줄기와 바람 자루 ──
function KIND.wind(h, m)
	local c = h.c
	local self = { p = { 0, 0 }, c = { 0, 0 }, lift = 0 }
	local x, z = h.F.at(c.len / 2, -c.dir * 8)
	local box = W.part(m, Vector3.new(c.len * 4, 18, 1), "#ffffff", nil, { t = 1, noshadow = true, cf = CFrame.lookAt(W.pos(create(x, c.y + 2.1, z)), W.pos(create(x, c.y + 2.1, z + c.dir))) })
	local ax = Enum.NormalId.Front
	local thick = Fx.emitter(box, { EmissionDirection = ax, Rate = 0, Enabled = true, Lifetime = NumberRange.new(0.75, 1.15), Speed = NumberRange.new(62, 86), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = ns({ 0, 1.6 }, { 1, 2.2 }), Size = ns({ 0, 1.2 }, { 0.5, 2.6 }, { 1, 2.2 }), Transparency = ns({ 0, 1 }, { 0.25, 0.5 }, { 0.7, 0.55 }, { 1, 1 }), Color = ColorSequence.new(hex("#fdfeff")), SpreadAngle = Vector2.new(3, 3), LightInfluence = 0.7, LightEmission = 0.15 })
	local thin = Fx.emitter(box, { EmissionDirection = ax, Texture = Fx.SPARK, Rate = 0, Enabled = true, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(66, 100), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = ns({ 0, 2.6 }, { 1, 2.6 }), Size = ns({ 0, 0.5 }, { 1, 0.4 }), Transparency = ns({ 0, 0.4 }, { 1, 0.7 }), SpreadAngle = Vector2.new(5, 5), LightInfluence = 0.6 })
	local socks = {}
	local L = { { 0.4, c.hw + 0.5 } }
	for _, s in c.shelters do table.insert(L, { s.u + 2.9, -c.hw - 0.35 }) end
	for _, s in L do
		local px, pz = h.F.at(s[1], s[2])
		W.part(m, Vector3.new(21.2, 0.42, 0.42), "#e8ecee", nil, { shape = "Cylinder", cf = AT(px, c.y + 0.25, pz) * CFrame.Angles(0, 0, pi / 2) })
		W.part(m, Vector3.one * 0.75, "#d8483a", nil, { shape = "Ball", cf = AT(px, c.y + 2.98, pz) })
		local seg = {}
		for j = 0, 9 do
			local r = mix(0.30, 0.13, (j + 0.5) / 10)
			seg[j] = W.part(m, Vector3.new(0.8, r * 8, r * 8), if (j // 2) % 2 == 0 then "#f0642c" else "#fbf6ee", "Fabric", { shape = "Cylinder" })
		end
		table.insert(socks, { p = create(px, c.y + 2.72, pz), seg = seg, ph = s[1] })
	end
	function self.tick() self.p, self.c = self.c, { h.k, h.warn } end
	function self.render(al, t, S, dt)
		local k, w = mix(self.p[1], self.c[1], al), mix(self.p[2], self.c[2], al)
		local e = max(k, w * 0.32)
		self.lift += (e - self.lift) * min(1, dt * 6)
		local rate = floor(k * 10 + w * 2)
		if rate ~= self.rate then
			self.rate = rate
			thick.Rate, thin.Rate = rate * 9, rate * 14
		end
		local L2 = self.lift
		for _, s in socks do
			local a0 = mix(1.42, 0.06, sst(0, 1, L2)) + 0.05 * sin(t * 1.3 + s.ph)
			local f, p = 0.35 + 0.65 * L2, s.p
			for j = 0, 9 do
				local u = j / 10
				local a = a0 + u * 0.25 * (1 - L2) + sin(t * (5 + 9 * L2) - u * 5 + s.ph) * 0.14 * f * u
				local y = sin(t * (4 + 7 * L2) - u * 4 + s.ph * 2) * 0.16 * f * u
				local d = vector.normalize(create(sin(y), -sin(a), cos(a) * c.dir))
				local q = p + d * 0.175
				rod(s.seg[j], W.pos(p), W.pos(q))
				p = q
			end
		end
	end
	return self
end

-- ── 눈덩이 / 오토바이 ──
function KIND.balls(h, m)
	local r, list = h.c.r, {}
	local self = {}
	for i, it in h.items do
		local a = Prop.solid("snowball", m, { mat = "Snow", back = function() return { { W.part(nil, Vector3.one * r * 8, "#f2f6fb", "Snow", { shape = "Ball" }), CFrame.identity } } end })
		local j = Prop.build("junk" .. (i % 2), m)
		a.m.Parent, j.m.Parent = nil, nil
		list[i] = { it = it, a = a, j = j, on = false }
	end
	for _, l in h.c.lanes do -- 다져진 홈
		local y = h.c.y or 0
		for i = 2, #h.P do
			local a, b = h.P[i - 1], h.P[i]
			if abs(a.v) > 12 and abs(b.v) > 12 then continue end
			local x = (h.F.at(l.u, 0))
			local x1, z1 = h.F.at(l.u, a.v)
			local x2, z2 = h.F.at(l.u, b.v)
			local p1, p2 = W.pos(create(x1, a.y + 0.02, z1)), W.pos(create(x2, b.y + 0.02, z2))
			local len = (p2 - p1).Magnitude
			if len > 0.5 then W.part(m, Vector3.new(4.6, 0.06, len), "#c9d7ec", "Snow", { noshadow = true, t = 0.35, cf = CFrame.lookAt((p1 + p2) / 2, p2) }) end

		end
	end
	function self.tick()
		for _, o in list do
			local it = o.it
			local on = it.on and not it.hit
			local n = { it.x, it.y, it.z, it.d }
			o.p = if on and o.on then o.c else n
			o.c, o.on = n, on
			if on and it.y > 5 and rnd() < 0.5 then Fx.burst("dust", create(it.x + (rnd() - 0.5), it.y + 0.15, it.z - it.dir * 0.4), 1, "#f7fbff", 0.9) end
		end
	end
	function self.render(al)
		for i, o in list do
			if o.on ~= o.shown then
				o.shown = o.on
				o.a.m.Parent, o.j.m.Parent = if o.on then m else nil, if o.on then m else nil
			end
			if o.on then
				local a, b = o.p, o.c
				local cf = AT(mix(a[1], b[1], al), mix(a[2], b[2], al) + r, mix(a[3], b[3], al)) * CFrame.Angles(0, 0.4 * i, 0) * CFrame.Angles((o.it.dir or 1) * mix(a[4], b[4], al) / r, 0, 0)
				o.a:move(cf)
				o.j:move(cf)
			end
		end
	end
	return self
end
function KIND.bikes(h, m)
	local list, self = {}, {}
	local J = { "#b070ff", "#ff8a2c" }
	for i, it in h.items do
		local g = Instance.new("Model")
		local k = (i - 1) % 2
		local a, b = Prop.build("bike" .. k, g), Prop.build("helmet" .. k, g)
		local r = Prop.solid("rider", g, { tint = hex(J[k + 1]), refl = 0.06, keep = true, back = function() return { { W.part(nil, Vector3.new(1.8, 2.8, 1.8), J[k + 1], nil, { shape = "Ball" }), CFrame.new(0, 4.3, -0.4) } } end })
		local l = W.part(g, Vector3.new(0.2, 0.2, 0.2), "#ffffff", nil, { t = 1, noshadow = true })
		a:add(l, CFrame.new(0, 4, 2.4) * CFrame.Angles(0.12, pi, 0))
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Color, s.Brightness = Enum.NormalId.Front, 55, 44, hex("#ffdf9e"), 3.4
		s.Parent = l
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a1.CFrame = CFrame.new(0, 0, -20)
		a0.Parent, a1.Parent = l, l
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1, bm.FaceCamera, bm.Width0, bm.Width1 = a0, a1, true, 0.6, 9
		bm.Color, bm.LightEmission, bm.LightInfluence, bm.Transparency = ColorSequence.new(hex("#ffe2ab")), 1, 0, ns({ 0, 0.72 }, { 1, 1 })
		bm.Parent = l
		list[i] = { it = it, g = g, a = a, b = b, r = r, on = false }
	end
	local sig = {}
	if h.c.sig then
		for i, q in { { "#ff2a1c", 14.90 }, { "#ffb81c", 14.60 }, { "#2dff86", 14.30 } } do
			sig[i] = { c = hex(q[1]), L = {} }
			for _, e in { -1, 1 } do table.insert(sig[i].L, W.part(m, Vector3.new(0.12, 0.9, 0.9), q[1], nil, { shape = "Cylinder", noshadow = true, cf = AT(e * 3.3, q[2], h.c.sig + 0.03) * CFrame.Angles(0, pi / 2, 0) })) end
		end
	end
	function self.tick(g)
		local st = 3
		for _, o in list do
			local it = o.it
			local t = (g.now - it.l.phase) % it.l.period
			if t > h.tin - 0.3 and t < h.tout then st = 1 elseif st ~= 1 and t > h.tin - 1.0 and t <= h.tin - 0.3 then st = 2 end
			local n = { it.x, it.y, it.z, it.hop }
			o.p = if it.on and o.on then o.c else n
			o.c, o.on = n, it.on
			if it.on and abs(it.x) < 20 and rnd() < 0.4 then Fx.burst("drops", create(it.x - it.dir * 0.6, it.y + 0.06, it.z), 1, "#cfdcff", 0.6) end
		end
		if #sig > 0 and st ~= self.st then
			self.st = st
			for i, q in sig do
				for _, p in q.L do p.Material, p.Color = if i == st then Enum.Material.Neon else Enum.Material.SmoothPlastic, if i == st then q.c else q.c:Lerp(Color3.new(0.03, 0.03, 0.04), 0.82) end
			end
		end
	end
	function self.render(al, t)
		for i, o in list do
			if o.on ~= o.shown then
				o.shown = o.on
				o.g.Parent = if o.on then m else nil
			end
			if o.on then
				local a, b = o.p, o.c
				local hop = mix(a[4], b[4], al)
				local cf = AT(mix(a[1], b[1], al), mix(a[2], b[2], al) + 0.012 * sin(t * 40 + i), mix(a[3], b[3], al)) * CFrame.Angles(0, (if o.it.dir > 0 then 1 else -1) * pi / 2, 0) * CFrame.Angles(-sin(hop * pi) * 0.35, 0, 0)
				o.a:move(cf)
				o.b:move(cf)
				o.r:move(cf)
			end
		end
	end
	return self
end

-- ── 곤돌라, 승강기 ──
function KIND.ride(h, m)
	local gond = h.c.kind == "gondola"
	local hu, hv = h.c.half[1], h.c.half[2]
	local self = { fade = 0 }
	local body = Prop.build(if gond then "gondola" else "lift", m)
	local roof = if gond then Prop.build("gondolaRoof", m) else nil
	if h.c.side > 0 then
		for _, s in { -1, 1 } do
			for _, y in { 0.45, 0.88 } do body:add(W.part(nil, Vector3.new(hu * 2 - 0.1, 0.07, 0.06) * 4, "#f4d03c"), CFrame.new(0, y * 4, s * (hv - 0.06) * 4)) end
			for i = -2, 2 do body:add(W.part(nil, Vector3.new(0.06, 0.9, 0.05) * 4, "#f4d03c"), CFrame.new(i * hu * 0.48 * 4, 1.8, s * (hv - 0.06) * 4)) end
		end
	end
	if not gond then -- 화물칸 등
		for _, x in { -1, 1 } do
			local p = body:add(W.part(nil, Vector3.new(0.5, 0.3, 0.5), "#fff2d0", "Neon", { noshadow = true }), CFrame.new(x * 4, 11.7, 0))
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = hex("#ffe2b0"), 18, 1.1
			l.Parent = p
		end
	end
	-- 순한맛 차단봉
	local bars = {}
	for _, q in h.bars do
		local w = hv + (if q.ride then -0.02 else 0.14)
		local P = Prop.build("stub", nil)
		P.m:Destroy()
		P = setmetatable({ parts = {}, offs = {}, base = {}, m = Instance.new("Model"), cf = CFrame.identity }, Prop)
		P.m.Parent = m
		for _, s in { -1, 1 } do
			P:add(W.part(nil, Vector3.new(4, 0.56, 0.56), "#ff9fc0", nil, { shape = "Cylinder" }), CFrame.new(0, 1.9, s * w * 4) * CFrame.Angles(0, 0, pi / 2))
			P:add(W.part(nil, Vector3.one * 0.8, "#ffd34d", nil, { shape = "Ball" }), CFrame.new(0, 4.1, s * w * 4))
		end
		local st = {}
		for _, s in { -1, 1 } do
			for yi, y in { 0.84, 0.46 } do
				for i = 0, 5 do table.insert(st, { p = W.part(P.m, Vector3.new(0.2, 0.56, w * 4 / 6), if i % 2 == 0 then "#ff6f9c" elseif yi == 1 then "#ffd34d" else "#ffffff"), s = s, y = y, i = i }) end
			end
		end
		local bx = q.b
		table.insert(bars, { q = q, P = P, st = st, w = w, k = if q.open then 0 else 1, b = bx })
	end
	local function snap() local p = h:at() return { p = p, qv = h.qv, qw = h.qw } end
	self.c = snap()
	self.p = self.c
	function self.tick() self.p, self.c = self.c, snap() end
	function self.render(al, t, S)
		local a, b = self.p, self.c
		local p = a.p + (b.p - a.p) * al
		local qv, qw = V.qSlerp(a.qv, a.qw, b.qv, b.qw, al)
		local cf = W.cf(p, qv, qw)
		body:move(cf)
		if roof then
			roof:move(cf)
			-- 카메라가 지붕 너머로 안을 봐야 하면 지붕이 걷힌다
			local e = W.back(workspace.CurrentCamera.CFrame.Position)
			local f = S.cv and S.cv.at or (S.jelly[S.me] and S.jelly[S.me].at) or p
			local hide = e.y - p.y > 3.1 and p.x - e.x < 13 and e.x < p.x + 2.5 and f.x > p.x - 3.1
			self.fade += ((if hide then 0.96 else 0) - self.fade) * 0.12
			roof:fade(self.fade)
		end
		for _, q in bars do
			q.k += ((if q.q.open then 0 else 1) - q.k) * 0.16
			local e = q.b
			local bcf = CFrame.fromMatrix(W.pos(e.c), W.vec(e.X) / 4, W.vec(e.Y) / 4, W.vec(e.Z) / 4) * CFrame.new(0, -3.2, 0)
			q.P:move(bcf)
			for _, s in q.st do
				local L = max(0.03, q.k) * q.w * 4
				s.p.Transparency = if q.k > 0.03 then 0 else 1
				if abs(s.p.Size.Z - L / 6) > 0.02 then s.p.Size = Vector3.new(0.2, 0.56, L / 6) end
				W.move(s.p, bcf * CFrame.new(0, s.y * 4, s.s * (q.w * 4 - (s.i + 0.5) / 6 * L)))
			end
		end
	end
	return self
end

-- ── 시장 벨트 ──
function KIND.belt(h, m)
	local self, L = {}, {}
	for _, it in h.items do
		local o, w, d = it.home, it.hx * 2, it.hz * 2
		W.part(m, Vector3.new(w, 0.05, d) * 4, "#2b2d33", "DiamondPlate", { cf = AT(o.x, o.y - 0.011, o.z) })
		for _, s in { -1, 1 } do
			W.part(m, Vector3.new(w, 0.06, 0.09) * 4, "#9aa1a8", "Metal", { cf = AT(o.x, o.y + 0.012, o.z + s * (it.hz + 0.03)) })
			W.part(m, Vector3.new(d, 0.18, 0.18) * 4, "#3a3d44", nil, { shape = "Cylinder", cf = AT(o.x + s * it.hx, o.y - 0.075, o.z) * CFrame.Angles(0, pi / 2, 0) })
		end
		local n = floor(w / 1.3 + 0.5)
		local q = { it = it, n = n, w = w, L = {}, s = 0, p = 0 }
		for i = 1, n do
			for _, s in { -1, 1 } do table.insert(q.L, { i = i, s = s, p = W.part(m, Vector3.new(0.4, 0.012, d * 0.62) * 4, "#e8951c", nil, { noshadow = true }) }) end
		end
		table.insert(L, q)
	end
	function self.tick(g, dt)
		for _, q in L do q.p = q.s q.s += h.c.speed * q.it.k * dt end
	end
	function self.render(al)
		for _, q in L do
			local o, dir, s = q.it.home, q.it.l.dir, mix(q.p, q.s, al)
			for _, c in q.L do
				local u = ((c.i / q.n + s / q.w) % 1 - 0.5) * q.w
				local e = min(1, (q.w / 2 - abs(u)) / 0.28)
				c.p.Transparency = if e < 1 then 1 - max(0, e) else 0
				W.move(c.p, AT(o.x + u * dir, o.y + 0.016, o.z + c.s * q.it.hz * 0.44) * CFrame.Angles(0, c.s * dir * 0.72, 0))
			end
		end
	end
	return self
end

-- ── 흔들리는 네온 간판 ──
function KIND.swing(h, m)
	local c, self, L = h.c, {}, {}
	local T, C = { "얼큰국밥", "노래방", "24시" }, { "#ff3b6b", "#36e0ff", "#ffd23c" }
	for i, it in h.items do
		local x, z = h.F.at(it.l.u, 0)
		local a = Prop.build("swing", m)
		local col, faces = hex(C[(i - 1) % 3 + 1]), {}
		for _, s in { -1, 1 } do
			local g, p = Prop.panel(nil, CFrame.identity, c.half[2] * 2 - 0.14, c.half[3] * 2 - 0.14, 150, { lit = 0, bright = 2.4 })
			a:add(p, CFrame.new(s * (c.half[1] + 0.03) * 4, -c.len * 4, 0) * CFrame.Angles(0, -s * pi / 2, 0))
			local f = Instance.new("Frame")
			f.BackgroundTransparency, f.AnchorPoint, f.Position, f.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.84)
			local k = Instance.new("UIStroke")
			k.Color, k.Thickness = col, 7
			k.Parent = f
			Instance.new("UICorner", f).CornerRadius = UDim.new(0.1, 0)
			f.Parent = g
			local t = Prop.text(g, T[(i - 1) % 3 + 1], "#fff6f4", UDim2.fromScale(0.78, 0.62), UDim2.fromScale(0.5, 0.5), { stroke = C[(i - 1) % 3 + 1], thick = 6 })
			table.insert(faces, { g = g, t = t })
		end
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness = col, 16, 1.6
		local lp = a:add(W.part(nil, Vector3.one * 0.2, "#ffffff", nil, { t = 1, noshadow = true }), CFrame.new(0, -c.len * 4 - 3.6, 0))
		lamp.Parent = lp
		local sh = W.part(m, Vector3.new(1.4, 0.02, c.half[2] * 2 + 0.5) * 4, "#05040a", nil, { t = 0.55, noshadow = true })
		L[i] = { it = it, a = a, x = x, z = z, p = it.a, c = it.a, faces = faces, lamp = lamp, sh = sh, fl = 1 }
	end
	function self.tick(g)
		for i, o in L do
			o.p, o.c = o.c, o.it.a
			local n = sin(g.now * 13 + i * 5) * sin(g.now * 7.3 + i * 2)
			o.fl += ((if n > 0.62 then 0.25 else 1) - o.fl) * 0.5
			if n > 0.9 and rnd() < 0.25 then Fx.burst("spark", create(o.it.x, o.it.y + 0.7, o.it.z), 3, "#b3d9ff", 0.7) end
		end
	end
	function self.render(al)
		for _, o in L do
			local an = mix(o.p, o.c, al)
			o.a:move(AT(o.x, c.py, o.z) * CFrame.Angles(-an * h.F.rz, 0, an * h.F.rx))
			local v = c.len * sin(an)
			W.move(o.sh, AT(o.x + v * h.F.rx, if abs(v) < c.hw + c.half[2] * 0.4 then 12.016 else -50, o.z + v * h.F.rz))
			local q = floor(o.fl * 8)
			if q ~= o.q then
				o.q = q
				for _, f in o.faces do f.g.Brightness = 0.5 + 2.1 * o.fl end
				o.lamp.Brightness = 1.6 * o.fl
			end
		end
	end
	return self
end

-- ── 쏟아지는 모래 ── 골이 진 모래 줄기. 위아래로 같은 무늬가 되풀이되어 한 주기씩 미끄러뜨리면 끝없이 흐른다
local SAND = {}
local function stream(key, len, per, hw, dep, seed, c1, c2)
	if SAND[key] == nil then
		local b, R = Mesh.new(), Random.new(seed)
		local A, Y = 46, math.ceil((len + per) / (per / 9))
		local sh = {}
		for i = 1, 7 do sh[i] = { R:NextInteger(2, 13), R:NextNumber() * 6.28, R:NextInteger(1, 3), R:NextNumber() * 6.28 } end
		local a, c = hex(c1), hex(c2)
		local pos, lum = {}, {}
		for j = 0, Y do
			local y = -j * per / 9
			for i = 0, A - 1 do
				local t = i / A * pi * 2
				local k = 0
				for q, f in sh do k += sin(t * f[1] + f[2] + 0.9 * sin(y / per * pi * 2 * f[3] + f[4] + t * 2)) * (if q < 4 then 0.13 else 0.08) end
				local x, z = cos(t), sin(t)
				z = math.sign(z) * abs(z) ^ 0.7
				pos[j * A + i] = create(x * dep * (1 + k * 1.7), y, z * hw * (1 + k * 0.28))
				lum[j * A + i] = k
			end
		end
		for j = 0, Y do
			for i = 0, A - 1 do
				local u, v = pos[j * A + (i + 1) % A] - pos[j * A + (i - 1) % A], pos[min(Y, j + 1) * A + i] - pos[max(0, j - 1) * A + i]
				b:v(pos[j * A + i], vector.normalize(vector.cross(u, v)), a:Lerp(c, sst(-0.3, 0.34, lum[j * A + i])))
			end
		end
		for j = 0, Y - 1 do
			for i = 0, A - 1 do
				local p, q = j * A + i + 1, j * A + (i + 1) % A + 1
				b:quad(p, q, q + A, p + A)
			end
		end
		SAND[key] = b:bake("Sand") or false
	end
	return SAND[key]
end
-- 바닥을 덮고 흘러 나가는 모래
local function flow(hw)
	local key = "flow" .. hw
	if SAND[key] == nil then
		local b, N = Mesh.new(), require(Shared.Noise)
		local X, Z, per, L = 44, 26, 0.9, 4.4
		local function H(x, z)
			local e = abs(z) / (hw * (1 + 0.10 * sin(x / per * pi * 2) + 0.06 * sin(z * 5 + x / per * pi * 4)))
			return 0.10 * (1 - e * e) + 0.022 * sin(x / per * pi * 2 + 2.2 * sin(z * 2.6) + z * 1.3) * (1 - e) + 0.012 * sin(x / per * pi * 4 + z * 7)
		end
		local a, c = hex("#d59a62"), hex("#f4c88f")
		for j = 0, X do
			for i = 0, Z do
				local x, z = -j / X * L, (i / Z * 2 - 1) * hw * 1.12
				local h, e = H(x, z), 0.02
				b:v(create(x, h, z), vector.normalize(create((H(x - e, z) - H(x + e, z)) / (2 * e), 1, (H(x, z - e) - H(x, z + e)) / (2 * e))), a:Lerp(c, clamp(0.5 + (h - 0.05) * 7 + (N.fbm(z * 6, 3, 2) - 0.5) * 0.8, 0, 1)))
			end
		end
		for j = 0, X - 1 do
			for i = 0, Z - 1 do
				local p = j * (Z + 1) + i + 1
				b:quad(p, p + Z + 1, p + Z + 2, p + 1)
				b:quad(p, p + 1, p + Z + 2, p + Z + 1)
			end
		end
		SAND[key] = b:bake("SandFlow") or false
	end
	return SAND[key]
end
function KIND.falls(h, m)
	local self, L = {}, {}
	for i, it in h.items do
		local o, w = it.home, it.hz
		local U = {}
		-- at: 줄기가 시작하는 자리(축은 -Y가 흐르는 쪽), per: 무늬 주기(m), sp: 빠르기(m/s)
		local function add(mesh, at, per, sp, t, axis, wide)
			if not mesh then return end
			local p = mesh:Clone()
			p.Material, p.Transparency, p.CastShadow, p.Parent = Enum.Material.Sand, t, t == 0, m
			table.insert(U, { p = p, at = at, per = per * 4, sp = sp * 4, t = t, axis = axis, size = p.Size, off = p:GetAttribute("Off"), wide = wide })
		end
		local lean = CFrame.Angles(0, 0, -0.155)
		task.spawn(function()
			add(stream("core", 8.1, 1.6, w * 0.74, 0.17, 5, "#c98a52", "#f3c78e"), AT(o.x + 2.92, o.y + 8.1 + 1.6, o.z) * lean, 1.6, 9, 0, -Vector3.yAxis, 1)
			add(stream("veil", 8.1, 2.1, w * 0.92, 0.30, 8, "#e0a468", "#ffdcae"), AT(o.x + 3.0, o.y + 8.1 + 2.1, o.z) * lean, 2.1, 7.2, 0.62, -Vector3.yAxis, 1)
			add(stream("spill", 7, 0.7, w * 1.02, 0.14, 11, "#c08048", "#ecbd84"), AT(o.x - 2.36, o.y + 0.06, o.z) * CFrame.Angles(0, 0, -0.07), 0.7, 7.5, 0, -Vector3.yAxis, 1)
			add(flow(w * 0.98), AT(o.x + 1.95, o.y + 0.0, o.z), 0.9, 3.4, 0, -Vector3.xAxis, 1)
		end)
		local top = W.part(m, Vector3.new(1.6, 1, w * 6.4), "#ffffff", nil, { t = 1, noshadow = true, cf = AT(o.x + 2.85, o.y + 8, o.z) })
		local grains = Fx.emitter(top, { EmissionDirection = Enum.NormalId.Bottom, Enabled = true, Rate = 0, Lifetime = NumberRange.new(1.15, 1.35), Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(-4.5, -34, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = ns({ 0, 0.6 }, { 1, 1.8 }), Size = ns({ 0, 1.3, 0.4 }, { 1, 2.2, 0.6 }), Transparency = ns({ 0, 0.5 }, { 0.1, 0.1 }, { 0.9, 0.3 }, { 1, 1 }), Color = ColorSequence.new(hex("#f2bd80"), hex("#d9965a")), LightInfluence = 1 })
		local bot = W.part(m, Vector3.new(3.4, 0.5, w * 7.6), "#ffffff", nil, { t = 1, noshadow = true, cf = AT(o.x + 1.5, o.y + 0.2, o.z) })
		local dust = Fx.emitter(bot, { EmissionDirection = Enum.NormalId.Top, Enabled = true, Rate = 0, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(60, 60), Drag = 1.8, Rotation = NumberRange.new(0, 360), Size = ns({ 0, 1.2 }, { 1, 5, 1 }), Transparency = ns({ 0, 0.55 }, { 1, 1 }), Color = ColorSequence.new(hex("#f6c48c")), LightInfluence = 1 })
		L[i] = { it = it, U = U, grains = grains, dust = dust, p = 0, c = 0, wn = 0 }
	end
	function self.tick()
		for _, o in L do
			o.p, o.c, o.wn = o.c, o.it.k, o.it.warn
			if o.wn > 0 and rnd() < 0.5 then Fx.bit(o.it.home + create(2.3, 7.2, (rnd() - 0.5) * 1.4 * o.it.hz), create(-0.5 - rnd(), 0, (rnd() - 0.5) * 0.4), Vector3.new(0.2 + rnd() * 0.3, 0.15 + rnd() * 0.2, 0.2 + rnd() * 0.3), if rnd() < 0.5 then "#b8744a" else "#d99a62", { wedge = true, mat = "Sandstone", g = 12, drag = 0.1, life = 1.4, w = 6, floor = o.it.home.y + 0.05 }) end
		end
	end
	function self.render(al, t)
		for _, o in L do
			local k = clamp(mix(o.p, o.c, al), 0, 1)
			local f = max(k, o.wn * 0.16)
			for q, u in o.U do
				local g = if q >= 3 then k else f -- 넘쳐 흐르는 것은 제대로 쏟아질 때만
				if g < 0.02 then
					if u.on ~= false then u.on = false W.move(u.p, CFrame.new(0, -500, 0)) end
					continue
				end
				u.on = true
				local z = 0.12 + 0.88 * g
				local sz = Vector3.new(u.size.X * (if q == 4 then 1 else 0.35 + 0.65 * g), u.size.Y * (if q == 4 then g else 1), u.size.Z * z)
				if u.gz ~= z then u.gz = z u.p.Size = sz end
				local r = sz / u.size
				W.move(u.p, u.at * CFrame.new(u.axis * ((t * u.sp) % u.per)) * CFrame.new(u.off * r))
			end
			local e = floor(f * 12 + 0.5)
			if e ~= o.e then
				o.e = e
				o.grains.Rate, o.dust.Rate = 60 * f, if o.c > 0.3 then 34 else 5 * f
			end
		end
	end
	return self
end

-- ── 무너지는 돌판 ──
function KIND.crumble(h, m)
	local c, self, L = h.c, {}, {}
	for i, it in h.items do
		local a = Prop.solid(if it.solid then "slab0" else "slab" .. (i % 3 + 1), m, { mat = "Sandstone", back = function() return { { W.part(nil, Vector3.new(c.w - 0.06, 0.6, c.hw * 2) * 4, if it.solid then "#d9a06c" else "#edc79a", "Sandstone"), CFrame.new(0, -1.2, 0) } } end })
		local cr = {}
		if not it.solid then
			local R = Random.new(i * 7)
			local x, z = 0, -c.hw * 0.9
			while z < c.hw * 0.85 do
				local nx, nz = clamp(x + (R:NextNumber() - 0.5) * 0.7, -0.6, 0.6), z + 0.3 + R:NextNumber() * 0.25
				local d = Vector3.new((nx - x) * 4, 0, (nz - z) * 4)
				local p = W.part(nil, Vector3.new(0.16 + R:NextNumber() * 0.12, 0.05, d.Magnitude + 0.1), "#4a2c1c", nil, { t = 1, noshadow = true })
				a:add(p, CFrame.lookAt(Vector3.new((x + nx) * 2, 0.02, (z + nz) * 2), Vector3.new((x + nx) * 2, 0.02, (z + nz) * 2) + d))
				table.insert(cr, p)
				if R:NextNumber() < 0.6 then
					local s = if R:NextNumber() < 0.5 then -1 else 1
					local q = W.part(nil, Vector3.new(0.12, 0.05, 1.3), "#4a2c1c", nil, { t = 1, noshadow = true })
					a:add(q, CFrame.new(nx * 4 + s * 0.5, 0.02, nz * 4) * CFrame.Angles(0, s * 1.1, 0) * CFrame.new(0, 0, 0.2))
					table.insert(cr, q)
				end
				x, z = nx, nz
			end
		end
		L[i] = { it = it, a = a, cr = cr, p = it.y, c = it.y, r = sin(i * 31.7) * 0.5 }
	end
	function self.tick()
		for _, o in L do
			local it = o.it
			o.p = if it.st == "back" and o.st == "fall" then it.y else o.c
			o.c, o.st = it.y, it.st
			if it.st == "crack" and rnd() < 0.2 then Fx.bit(create(it.x + (rnd() - 0.5) * 1.3, it.y - 0.55, it.z + (rnd() - 0.5) * 3), create(0, -0.5, 0), Vector3.one * (0.15 + rnd() * 0.3), "#c08a5c", { g = 9, drag = 0.1, life = 0.9 }) end
		end
	end
	function self.render(al, t)
		for i, o in L do
			local it = o.it
			local k = if it.st == "crack" then 0.25 + 0.75 * clamp(it.t / c.hold, 0, 1) elseif it.st == "fall" then 1 else 0
			local sh = if it.st == "crack" then 0.012 + 0.03 * k else 0
			local fall = it.st == "fall"
			o.a:move(AT(it.x + sin(t * 61 + i) * sh * 0.5, mix(o.p, o.c, al) + sin(t * 73 + i * 2) * sh * 0.4, it.z) * CFrame.Angles(if fall then o.r * it.t * 1.6 else 0, 0, if fall then o.r * it.t * 2.4 else sin(t * 57 + i) * sh * 0.25))
			local q = floor(k * 10)
			if q ~= o.q then
				o.q = q
				for j, p in o.cr do p.Transparency = if j / #o.cr <= k then 0 else 1 end
			end
		end
	end
	return self
end

-- ── 쿵돌이 ──
function KIND.stomp(h, m)
	local c, self, L = h.c, {}, {}
	for i, it in h.items do
		local a = Prop.solid("stomper", m, { mat = "Slate", back = function()
			local out = { { W.part(nil, Vector3.new(2.3, 2.9, 3.9) * 4, "#a8806c", "Slate"), CFrame.new(0, 5.8, 0) }, { W.part(nil, Vector3.new(2.7, 0.4, 4.1) * 4, "#8f6a58", "Slate"), CFrame.new(0, 11.4, 0) } }
			for _, s in { -1, 1 } do
				for _, z in { -1, 1 } do table.insert(out, { W.part(nil, Vector3.new(0.3, 1.2, 1.4), "#fff0d0"), CFrame.new(s * 4.6, 6.7, z * 2.8) }) table.insert(out, { W.part(nil, Vector3.new(0.36, 0.6, 0.6), "#1c120e"), CFrame.new(s * 4.65, 6.7, z * 2.8) }) end
				table.insert(out, { W.part(nil, Vector3.new(0.3, 1.1, 5), "#3a2018"), CFrame.new(s * 4.6, 2.8, 0) })
			end
			return out
		end })
		local sh = W.part(m, Vector3.new(c.half[1] * 2 + 0.3, 0.02, c.half[2] * 2 + 0.3) * 4, "#1a0c06", nil, { t = 0.9, noshadow = true, cf = AT(it.x, c.y + 0.016, it.z) })
		L[i] = { it = it, a = a, sh = sh, p = it.y, c = it.y, f = 0 }
	end
	function self.tick() for _, o in L do o.p, o.c = o.c, o.it.y end end
	function self.event(e, S)
		if e.t == "stomp" then
			local q = W.back(workspace.CurrentCamera.CFrame.Position)
			S.cam:shake(clamp(0.75 - math.sqrt((q.x - e.pos.x) ^ 2 + (q.z - e.pos.z) ^ 2) * 0.035, 0, 0.55))
		end
	end
	function self.render(al, t, S)
		local e = W.back(workspace.CurrentCamera.CFrame.Position)
		local f = S.cv and S.cv.at or (S.jelly[S.me] and S.jelly[S.me].at)
		for i, o in L do
			local it, y = o.it, mix(o.p, o.c, al)
			local k = it.shake * it.shake
			o.a:move(AT(it.x + sin(t * 57 + i) * 0.05 * k, y + abs(sin(t * 43)) * 0.04 * k, it.z + sin(t * 71) * 0.03 * k))
			-- 화면을 가리면 비친다
			local q = if f then clamp((f.x - it.x - 0.1), 0, 1) * clamp((it.x - e.x + 3) / 1.5, 0, 1) else 0
			o.f += (q * 0.8 - o.f) * 0.2
			o.a:fade(o.f)
			local n = 1 - clamp((y - c.y) / c.hi, 0, 1)
			local s = floor(max(n, it.shake * 0.35) * 20) / 20
			if s ~= o.s then
				o.s = s
				o.sh.Transparency = 0.9 - 0.5 * s
			end
		end
	end
	return self
end

-- ── 모래 회오리 ── 골이 나선으로 감긴 흙먼지 기둥. 겉에는 떨어져 나온 먼지 띠가 돈다
local function profile(h) return 0.30 + 0.42 * h + 0.80 * h * h * h end
local function shaft(r0, c1, c2, c3)
	local b, N = Mesh.new(), require(Shared.Noise)
	local A, Y = 44, 46
	local P, D = {}, {}
	for j = 0, Y do
		local h = j / Y
		for i = 0, A - 1 do
			local a = i / A * pi * 2
			-- 굵기가 다른 세 가닥이 위로 갈수록 느슨하게 감긴다
			local s = a + 9.5 * h - 3.2 * h * h
			local k = 0.55 * abs(sin(s * 1.5)) ^ 0.7 + 0.30 * abs(sin(s * 2.5 + h * 7 + 1)) ^ 0.8 + 0.30 * N.fbm(cos(s) * 1.6 + 5, sin(s) * 1.6 + h * 5, 3)
			local r = r0 * profile(h) * (0.66 + 0.42 * k) * (0.5 + 0.5 * sst(-0.02, 0.10, h) + 0.45 * (1 - sst(0, 0.09, h)))
			D[j * A + i] = k
			P[j * A + i] = create(cos(a) * r, h * 5.4 + (if j == Y then (k - 0.6) * 0.8 else 0), sin(a) * r)
		end
	end
	for j = 0, Y do
		for i = 0, A - 1 do
			local k, h = D[j * A + i], j / Y
			local u, v = P[j * A + (i + 1) % A] - P[j * A + (i - 1) % A], P[min(Y, j + 1) * A + i] - P[max(0, j - 1) * A + i]
			local c = c1:Lerp(c2, sst(0.45, 0.95, k)):Lerp(c3, sst(0.8, 1.15, k) * 0.8)
			b:v(P[j * A + i], vector.normalize(vector.cross(v, u)), c:Lerp(c2, h * 0.3))
		end
	end
	for j = 0, Y - 1 do
		for i = 0, A - 1 do
			local p, q, r, t = j * A + i + 1, j * A + (i + 1) % A + 1, (j + 1) * A + i + 1, (j + 1) * A + (i + 1) % A + 1
			b:quad(p, r, t, q)
			if j > Y * 0.6 then b:quad(p, q, t, r) end -- 위쪽 아가리는 안쪽도 보인다
		end
	end
	return b
end
local function wisps(r0, n, c1, c2)
	local b, R = Mesh.new(), Random.new(23)
	for k = 1, n do
		local a0, h0, len, up, wd, out = R:NextNumber() * 6.28, 0.04 + 0.92 * (k / n) ^ 0.8, R:NextNumber(0.9, 2.0), R:NextNumber(0.02, 0.10), R:NextNumber(0.16, 0.42), R:NextNumber(1.02, 1.38)
		local ring, S = {}, 12
		for i = 0, S do -- 양 끝이 뾰족한 통통한 먼지 가닥
			local u = i / S
			local h = clamp(h0 + up * u, 0, 1)
			local a, r = a0 - u * len, r0 * profile(h) * out
			local d = create(cos(a), 0, sin(a))
			local w = wd * (0.5 + 0.8 * h) * sin(pi * (0.02 + 0.96 * u)) ^ 0.8
			local c, cc = d * r + create(0, h * 5.4, 0), c1:Lerp(c2, R:NextNumber())
			ring[i] = {}
			for q = 0, 5 do
				local e = q / 6 * pi * 2
				local o = create(0, 1, 0) * (cos(e) * w * 0.5) + d * (sin(e) * w * 0.34)
				ring[i][q] = b:v(c + o, vector.normalize(o + create(0, 1e-4, 0)), cc)
			end
		end
		for i = 0, S - 1 do
			for q = 0, 5 do b:quad(ring[i][q], ring[i][(q + 1) % 6], ring[i + 1][(q + 1) % 6], ring[i + 1][q]) end
		end
	end
	return b
end
local fun = {}
function KIND.twist(h, m)
	local c, self, L = h.c, {}, {}
	for i, it in h.items do
		local g = Instance.new("Model")
		g.Parent = m
		local lay = {}
		for k, q in { { "#94573a", "#d6a074", 0.12 }, { "#e6b387", "#f9dcb8", 0.45 } } do
			local P = setmetatable({ parts = {}, offs = {}, base = {}, m = g, cf = CFrame.identity }, Prop)
			lay[k] = P
			task.spawn(function()
				if fun[k] == nil then
					local a, b = hex(q[1]), hex(q[2])
					fun[k] = (if k == 1 then shaft(c.r, a, b, hex("#f2cda4")) else wisps(c.r, 30, a, b)):bake("Funnel") or false
				end
				if fun[k] then
					local p = fun[k]:Clone()
					p.Material, p.Transparency, p.CastShadow = Enum.Material.Sand, q[3], k == 1
					P:add(p, CFrame.new(p:GetAttribute("Off")))
				else
					for j = 0, 8 do
						local y = j / 8
						local r = c.r * profile(y) * (if k == 1 then 1 else 1.2)
						P:add(W.part(nil, Vector3.new(1.3, r * 8, r * 7), q[if j % 2 == 0 then 1 else 2], "Sand", { shape = "Cylinder", t = if k == 1 then 0.12 else 0.6 }), CFrame.new(sin(j) * 0.4, y * 21, cos(j) * 0.4) * CFrame.Angles(0, j, pi / 2 + 0.12))
					end
				end
			end)
		end
		local base = W.part(g, Vector3.new(c.r * 8, 0.4, c.r * 8), "#ffffff", nil, { t = 1, noshadow = true })
		local skirt = Fx.emitter(base, { EmissionDirection = Enum.NormalId.Top, Enabled = true, Rate = 60, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(78, 78), Drag = 1.4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(120, 260), Size = ns({ 0, 1.6 }, { 1, 4.6, 1 }), Transparency = ns({ 0, 0.55 }, { 1, 1 }), Color = ColorSequence.new(hex("#f0b478")), LightInfluence = 1 })
		local up = Fx.emitter(base, { EmissionDirection = Enum.NormalId.Top, Enabled = true, Rate = 26, Lifetime = NumberRange.new(0.9, 1.3), Speed = NumberRange.new(14, 22), SpreadAngle = Vector2.new(14, 14), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(200, 360), Size = ns({ 0, 1.8 }, { 1, 7, 1.5 }), Transparency = ns({ 0, 0.8 }, { 0.3, 0.62 }, { 1, 1 }), Color = ColorSequence.new(hex("#e8a468"), hex("#ffdcb0")), LightInfluence = 1 })

		local sh = W.part(g, Vector3.new(0.05, c.r * 13, c.r * 13), "#8a4a26", nil, { shape = "Cylinder", t = 0.72, noshadow = true })
		L[i] = { it = it, lay = lay, base = base, sh = sh, p = create(it.x, it.y, it.z), c = create(it.x, it.y, it.z) }
	end
	function self.tick()
		for _, o in L do
			local it = o.it
			o.p, o.c = o.c, create(it.x, it.y, it.z)
			if rnd() < 0.25 then
				local a, r = rnd() * 6.28, c.r * (0.9 + rnd() * 0.5)
				Fx.bit(o.c + create(cos(a) * r, 0.2 + rnd() * 2, sin(a) * r), create(sin(a) * 5, 2 + rnd() * 2, -cos(a) * 5), Vector3.new(0.3, 0.05, 0.2), if rnd() < 0.5 then "#7a8a3a" else "#a8683c", { g = 3, drag = 0.8, life = 1, w = 12 })
			end
		end
	end
	function self.render(al, t)
		for i, o in L do
			local p = o.p + (o.c - o.p) * al
			local at = CFrame.new(W.pos(p))
			local w = CFrame.Angles(sin(t * 1.8 + i) * 0.05, 0, sin(t * 2.1 + i * 2) * 0.05)
			o.lay[1]:move(at * w * CFrame.Angles(0, -t * 7.5 + i, 0))
			o.lay[2]:move(at * w * CFrame.Angles(0.02, -t * 5.2, 0.02))
			W.move(o.base, at * CFrame.new(0, 0.4, 0))
			W.move(o.sh, at * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, pi / 2 + 0.173))
		end
	end
	return self
end

-- ── 순한맛 난간과 구조 풍선 ──
local function rails(g, m)
	for _, r in g.lv.def.rails or {} do
		local xa, za, xb, zb, ya, yb = r[1], r[2], r[3], r[4], r[5], r[6]
		local n = max(2, floor(math.sqrt((xb - xa) ^ 2 + (zb - za) ^ 2) / 1.6 + 0.5))
		local function P(k, y) return W.pos(create(mix(xa, xb, k), mix(ya, yb, k) + y, mix(za, zb, k))) end
		for i = 0, n do
			local p = P(i / n, 0.43)
			W.part(m, Vector3.new(4.3, 0.44, 0.44), if i % 2 == 1 then "#ffffff" else "#ff9fc0", nil, { shape = "Cylinder", cf = CFrame.new(p) * CFrame.Angles(0, 0, pi / 2) })
			W.part(m, Vector3.one * 0.7, "#ffd34d", nil, { shape = "Ball", cf = CFrame.new(P(i / n, 1.0)) })
		end
		for _, h in { 0.42, 0.91 } do
			local a, b = P(0, h), P(1, h)
			W.part(m, Vector3.new((b - a).Magnitude, 0.32, 0.32), "#ffd34d", nil, { shape = "Cylinder", cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, pi / 2, 0) })
		end
	end
end
local function balloon(g, m)
	local self, G = { k = 0 }, Instance.new("Model")
	local L, C = {}, { "#ffffff", "#ffd08a", "#a8e0ff" }
	for i, q in { { -0.5, 0, 0.1, 1 }, { 0.5, 0.12, -0.1, 0.92 }, { 0, 0.42, 0, 0.84 } } do
		local P = Prop.solid("balloon", G, { tint = hex(C[i]), refl = 0.08, keep = true, back = function() return { { W.part(nil, Vector3.new(4, 4.8, 4) * q[4], "#ff5a76", nil, { shape = "Ball" }), CFrame.identity } } end })
		L[i] = { P = P, o = create(q[1], q[2], q[3]), s = W.part(G, Vector3.new(1, 0.06, 0.06), "#fff6ea", nil, { shape = "Cylinder", noshadow = true }) }
	end
	function self.tick(_, dt)
		local on = (g.rescueT or 0) > 0 and g.cargo ~= nil
		if on then self.p = g.cargo:center() end
		self.k = clamp(self.k + (if on then dt * 5 else -dt * 3), 0, 1)
		self.on = on
		if not on and self.p then self.p += create(0, dt * 4, 0) end
	end
	function self.render(_, t)
		local v = self.k > 0.01
		if v ~= self.v then self.v = v G.Parent = if v then m else nil end
		if not v then return end
		local c = self.p + create(0, 2.6 + sin(t * 2.2) * 0.08, 0)
		for i, q in L do
			local at = W.pos(c + q.o * self.k)
			q.P:move(CFrame.new(at) * CFrame.Angles(sin(t * 1.7 + i) * 0.08, t * 0.2, cos(t * 1.9 + i) * 0.08))
			local a, b = at - Vector3.new(0, 2.9, 0), W.pos(self.p + create(0, 0.6, 0))
			q.s.Size = Vector3.new((a - b).Magnitude, 0.06, 0.06)
			rod(q.s, a, b)
		end
	end
	return self
end

function H.new(g, parent)
	local self = setmetatable({ g = g, m = Instance.new("Model"), L = {}, t = 0 }, H)
	self.m.Name = "Hazards"
	self.m.Parent = parent
	for _, k in { "bridge", "gate", "wind", "balls", "bikes", "ride", "belt", "swing", "falls", "crumble", "stomp", "twist" } do
		if g[k] then table.insert(self.L, KIND[k](g[k], self.m)) end
	end
	if g.diff.rails then rails(g, self.m) end
	if g.diff.rescue > 0 then table.insert(self.L, balloon(g, self.m)) end
	return self
end
function H:tick(dt, S) for _, v in self.L do v.tick(self.g, dt, S) end end
function H:event(e, S) for _, v in self.L do if v.event then v.event(e, S) end end end
function H:render(a, dt, g, S)
	self.t += dt
	for _, v in self.L do v.render(a, self.t, S, dt) end
end
function H:destroy() self.m:Destroy() end
return H
