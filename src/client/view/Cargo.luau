--!nonstrict
--!native
--!optimize 2
-- 배달 물건: 물리 몸을 따라가는 겉모습. 목·팔다리·문짝은 뼈로 휘고, 얻어맞으면 출렁이고, 금이 가고, 끝내 조각난다.
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Model, Defs, V = require(Shared.Model), require(Shared.sim.CargoDefs), require(Shared.sim.Vec)
local W = require(script.Parent.W)
local create, dot, cross, norm, mag = vector.create, vector.dot, vector.cross, vector.normalize, vector.magnitude
local clamp, sqrt, exp, max, min, sin = math.clamp, math.sqrt, math.exp, math.max, math.min, math.sin
local zero, one, UP = vector.zero, vector.one, create(0, 1, 0)
local Cargo = {}
Cargo.__index = Cargo
Cargo.INNER = { giraffe = "#f6efe2", cake = "#ffe9c2", sloth = "#f6efe2", fridge = "#eef3f3", fish = "#fff1e6", glass = "#e8f6f6" }
local function sst(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
function Cargo.crackOf(hp) return if hp >= 70 then 0 elseif hp >= 35 then 0.16 + (70 - hp) / 35 * 0.32 else 0.55 + (35 - hp) / 35 * 0.42 end

-- 형용사가 겉모습을 바꾼다
local WHITE = Color3.new(1, 1, 1)
local function tint(adj, k)
	if adj == "heavy" then -- 무쇠
		return function(c) local l = c.R * 0.3 + c.G * 0.55 + c.B * 0.15 return Color3.new(l * 0.50 + 0.10, l * 0.53 + 0.11, l * 0.58 + 0.13):Lerp(c, 0.30 - 0.12 * k) end, 0.16 + 0.10 * k, "Metal"
	elseif adj == "fragile" then -- 얇은 백자
		return function(c) return c:Lerp(Color3.fromHex("#fdfaf3"), 0.34 + 0.22 * k) end, 0.14 + 0.1 * k
	elseif adj == "slippery" then -- 기름칠
		return function(c) return c:Lerp(WHITE, 0.04) end, 0.18 + 0.16 * k
	elseif adj == "bouncy" then -- 말랑 젤리
		return function(c) local h, s, v = c:ToHSV() return Color3.fromHSV(h, min(1, s * 1.16), min(1, v * 1.08 + 0.02)) end, 0.10
	elseif adj == "floaty" then
		return function(c) return c:Lerp(WHITE, 0.12 + 0.08 * k) end, 0.02
	end
	return function(c) return c end, 0.02
end
local BASE = { fridge = 0.10, cake = 0.04, fish = 0.08, glass = 0.12 }

-- 쉬는 자세의 가지 자리와 축
local function rest(id)
	local R = { { p = zero, qv = zero, qw = 1 } }
	for i, l in Defs.DEF[id].limbs do
		local P = R[l.parent + 1]
		local rv, rw = V.qEuler(l.rest)
		local qv, qw = V.qMul(P.qv, P.qw, rv, rw)
		R[i + 1] = { p = P.p + V.qRot(P.qv, P.qw, l.at), qv = qv, qw = qw }
	end
	return R
end

local PIN = 2.9
function Cargo.new(cargo, parent)
	local combo = cargo.combo
	local id = combo.noun.id
	local k = clamp((combo.s - 0.5) / 2, 0, 1)
	local self = setmetatable({ c = cargo, id = id, k = k, adj = combo.adj.id, glass = id == "glass", m = Instance.new("Model"), jig = 0, jigV = 0, pjig = 0, jd = UP, sq = 0, psq = 0, crack = 0, crackT = 0, shown = -1, da = {}, pda = {} }, Cargo)
	self.m.Name = "Cargo"
	for i in cargo.doors or {} do self.da[i], self.pda[i] = 0, 0 end
	self.R = rest(id)
	local ok, e = pcall(self._mesh, self)
	if not ok then
		if not Cargo.warned then Cargo.warned = true warn("메시 API 를 쓸 수 없어 물건을 부품으로 그립니다:", e) end
		self:_parts()
	end
	if ok then task.spawn(self._prep, self) end
	self.m.Parent = parent
	return self
end

-- 두꺼운 곳(굽, 기둥, 잔 바닥)은 물빛으로 짙어진다
local TEAL = Color3.fromHex("#4fa3ac")
local function glassy(p, c: Color3): Color3
	local r = math.sqrt(p.x * p.x + p.z * p.z)
	local k = if p.y < 1.05 then 0.75 - 0.35 * clamp(r / 0.5, 0, 1) else 0.62 * (1 - sst(1.05, 1.5, p.y)) + 0.18
	return c:Lerp(Color3.new(c.R * TEAL.R, c.G * TEAL.G, c.B * TEAL.B), k)
end

function Cargo:_mesh()
	local D = Model.get(self.id)
	assert(D, "모형이 없습니다")
	local em = AssetService:CreateEditableMesh()
	local fn, refl, mat = tint(self.adj, self.k)
	self.tint = fn
	local C, crk, seen = table.create(D.nv), {}, {}
	local line = if self.glass then Color3.new(1, 1, 1) elseif self.adj == "heavy" then Color3.fromHex("#14100e") else Color3.fromHex("#3a1f17")
	local P, N = table.create(D.nv), table.create(D.nv)
	for i = 1, D.nv do
		P[i], N[i] = em:AddVertex(D.p[i] * 4), em:AddNormal(D.n[i])
		local h = D.c[i]
		if D.h[i] > 0 then
			local c = fn(Model.color(h))
			if self.glass then c = glassy(D.p[i], c) end
			local cid = em:AddColor(c, 1)
			C[i] = cid
			table.insert(crk, { id = cid, c = c, h = D.h[i] })
		else
			local c = fn(Model.color(h))
			local key = h
			if self.glass then
				c = glassy(D.p[i], c)
				c = Color3.new(math.round(c.R * 24) / 24, math.round(c.G * 24) / 24, math.round(c.B * 24) / 24)
				key = c:ToHex()
			end
			if not seen[key] then seen[key] = em:AddColor(c, 1) end
			C[i] = seen[key]
		end
	end
	local limbs = {}
	local bones = #self.R + #self.da
	if bones > 1 then
		for i = 1, D.nv do
			local b, w = D.b[i], D.w[i]
			if b.x > 0 or (b.y > 0 and w.y > 0) or (b.z > 0 and w.z > 0) then table.insert(limbs, i) end
		end
	end
	for _, t in D.t do
		local a, b, c = t.x, t.y, t.z
		local f = em:AddTriangle(P[a], P[b], P[c])
		em:SetFaceNormals(f, { N[a], N[b], N[c] })
		em:SetFaceColors(f, { C[a], C[b], C[c] })
	end
	self.mid = (D.lo + D.hi) * 0.5
	if #limbs > 0 then
		self.mid = (D.lo + D.hi) * 0.5
		for _, s in { 1, -1 } do -- 가지가 휘어도 부품 크기가 안 변하게 구석을 붙든다
			local q = self.mid + create(PIN, PIN + 0.8, PIN) * s
			local v1, v2, v3 = em:AddVertex(q * 4), em:AddVertex((q - create(0.001 * s, 0, 0)) * 4), em:AddVertex((q - create(0, 0.001 * s, 0)) * 4)
			local f = em:AddTriangle(v1, v2, v3)
			em:SetFaceNormals(f, { N[1], N[1], N[1] })
			em:SetFaceColors(f, { C[1], C[1], C[1] })
		end
		local L = { v = {}, n = {}, p = {}, q = {}, b = {}, w = {}, op = {}, on = {} }
		for j, i in limbs do L.v[j], L.n[j], L.p[j], L.q[j], L.b[j], L.w[j] = P[i], N[i], D.p[i], D.n[i], D.b[i] + one, D.w[i] end
		self.L = L
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Name, part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = "Body", true, false, false, false
	part.Color, part.Reflectance = WHITE, max(refl, BASE[self.id] or 0)
	part.Material = if self.glass then Enum.Material.Glass elseif mat then Enum.Material[mat] else Enum.Material.SmoothPlastic
	if self.glass then
		part.Transparency = 0.62
		part.DoubleSided = true
		self:_trim()
		if self.adj == "heavy" then part.Transparency = 0.12 end
	end
	part.Parent = self.m
	self.size = part.Size
	self.em, self.part, self.crk, self.line = em, part, crk, line
end

-- 유리잔: 금테, 굽, 창문 비친 자국을 따로 얹어 투명해도 모양이 읽히게 한다
local GOLD, FOOT, SHINE = "#f0b23c", "#9fd3d6", "#ffffff"
function Cargo:_trim()
	local D = Model.get("glass")
	local top, rt, foot = 0, 0, 0
	local prof = {}
	for i = 1, D.nv do
		local p = D.p[i]
		local r = math.sqrt(p.x * p.x + p.z * p.z)
		if p.y > top then top = p.y end
		if p.y < 0.12 and r > foot then foot = r end
		local k = math.floor(p.y * 12 + 0.5)
		if not prof[k] or prof[k] < r then prof[k] = r end
	end
	for i = 1, D.nv do
		local p = D.p[i]
		if p.y > top - 0.05 then rt = max(rt, math.sqrt(p.x * p.x + p.z * p.z)) end
	end
	local heavy = self.adj == "heavy"
	local function bake(t, seen)
		local part = AssetService:CreateMeshPartAsync(Content.fromObject(t.em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		part.Name, part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = "Trim", true, false, false, false, false
		part.Color, part.Material, part.Transparency, part.Reflectance = WHITE, Enum.Material.SmoothPlastic, seen, t.refl or 0
		part.Parent = self.m
		table.insert(self.trim, { p = part, size = part.Size, mid = (t.lo + t.hi) * 0.5 })
	end
	local function start(refl)
		local t = { em = AssetService:CreateEditableMesh(), lo = vector.one * 99, hi = vector.one * -99, refl = refl }
		function t.v(p, n)
			t.lo, t.hi = vector.min(t.lo, p), vector.max(t.hi, p)
			return t.em:AddVertex(p * 4), t.em:AddNormal(n)
		end
		function t.quad(A, B, C, D2, c)
			for _, q in { { A, B, C }, { A, C, D2 } } do
				local f = t.em:AddTriangle(q[1][1], q[2][1], q[3][1])
				t.em:SetFaceNormals(f, { q[1][2], q[2][2], q[3][2] })
				t.em:SetFaceColors(f, { c, c, c })
			end
		end
		return t
	end
	self.trim = {}
	local t = start(0.12)
	local function ring(R, y, r, color, flat)
		local c = t.em:AddColor(Color3.fromHex(color), 1)
		local g = {}
		for i = 0, 40 do
			local a = i / 40 * 2 * math.pi
			local row = {}
			for j = 0, 7 do
				local b = j / 8 * 2 * math.pi
				local d = create(math.cos(a) * math.cos(b), sin(b), sin(a) * math.cos(b))
				row[j] = table.pack(t.v(create(math.cos(a) * R, y, sin(a) * R) + d * create(r, r * flat, r), d))
			end
			row[8] = row[0]
			g[i] = row
		end
		for i = 0, 39 do for j = 0, 7 do t.quad(g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j], c) end end
	end
	ring(rt - 0.008, top - 0.004, 0.026, if heavy then "#8a8f96" else GOLD, 1)
	ring(foot - 0.015, 0.035, 0.02, if heavy then "#5b6168" else FOOT, 1)
	bake(t, 0)
	if heavy then return end
	t = start(0)
	local c = t.em:AddColor(Color3.fromHex(SHINE), 1)
	local function rad(y)
		local f = y * 12
		local k = math.floor(f)
		local a, b = prof[k] or prof[k + 1] or 0.5, prof[k + 1] or prof[k] or 0.5
		return a + (b - a) * (f - k)
	end
	-- 창틀 모양 반사: 넓은 한 줄 + 좁은 한 줄, 앞뒤 두 곳
	for _, s in { { 0.75, 0.17, 1.3, 1.92 }, { 1.03, 0.05, 1.36, 1.86 }, { 3.9, 0.14, 1.34, 1.9 }, { 4.12, 0.045, 1.4, 1.84 } } do
		local last
		for i = 0, 10 do
			local y = s[3] + (s[4] - s[3]) * i / 10
			local w = s[2] * math.sqrt(max(0.05, 1 - (i / 5 - 1) ^ 4))
			local r = rad(y) + 0.012
			local row = {}
			for j = 0, 4 do
				local a = s[1] + w * (j / 4 * 2 - 1)
				local n = create(math.cos(a), 0, sin(a))
				row[j] = table.pack(t.v(create(n.x * r, y, n.z * r), n))
			end
			if last then for j = 0, 3 do t.quad(last[j], row[j], row[j + 1], last[j + 1], c) end end
			last = row
		end
	end
	bake(t, 0.25)
end

local COL = { giraffe = { "#e9bd6c", "#a3662f" }, cake = { "#e8f1f5", "#ff8fab", "#fff4e4", "#ff8fab" }, sloth = { "#8d6b48", "#dcbf93", "#8d6b48" }, fridge = { "#7fd0c0" }, fish = { "#f2562c" }, glass = { "#d8f2f6" } }
function Cargo:_parts()
	self.bits = {}
	local fn, refl, mat = tint(self.adj, self.k)
	local function add(size, off, color, part, door, ball)
		local p = W.part(self.m, size, fn(Color3.fromHex(color)), if self.glass then "Glass" else mat, { refl = refl, t = if self.glass then 0.45 else 0 })
		if ball then Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere end
		table.insert(self.bits, { p = p, part = part, off = off, door = door, c = p.Color })
		return p
	end
	local C = COL[self.id]
	for i, o in self.c.cols do
		local s = o.shape
		local at = CFrame.new(s.c.x * 4, s.c.y * 4, s.c.z * 4)
		local c = C[(i - 1) % #C + 1]
		if self.id == "giraffe" then c = C[1] end
		if s.k == "box" then add(Vector3.new(s.hi.x + s.r, s.hi.y + s.r, s.hi.z + s.r) * 8, at, c, o.part, o.door)
		elseif s.k == "ball" then add(Vector3.one * s.r * 8, at, c, o.part, nil, true)
		elseif s.k == "cyl" then add(Vector3.new(s.half * 8, s.r * 8, s.r * 8), at * CFrame.Angles(0, 0, math.pi / 2), c, o.part).Shape = Enum.PartType.Cylinder
		else
			local l = mag(s.ab)
			local sz = if math.abs(s.ab.y) > 0.01 then Vector3.new(s.r * 8, l * 4 + s.r * 8, s.r * 8) else Vector3.new(s.r * 8, s.r * 8, l * 4 + s.r * 8)
			add(sz, at, c, o.part, nil, true)
		end
	end
	local P = self.c.parts
	local function eye(part, x, y, z, r)
		for _, s in { 1, -1 } do
			add(Vector3.one * r * 8, CFrame.new(x * s * 4, y * 4, z * 4), "#0b0908", part, nil, true)
			add(Vector3.one * r * 2.6, CFrame.new((x * s - r * 0.2) * 4, (y + r * 0.45) * 4, (z + r * 0.75) * 4), "#ffffff", part, nil, true)
		end
	end
	if self.id == "giraffe" then
		eye(P[4], 0.17, 1.05, 0.2, 0.05)
		for i = 1, 16 do -- 얼룩
			local a, y = i * 2.4, (i % 5) / 5
			add(Vector3.new(0.5, 0.9, 0.9), CFrame.new(0, 1.42 * 4, 0) * CFrame.Angles(0, 0, a) * CFrame.new(1.62, 0, (y - 0.45) * 5), C[2], P[1])
		end
	elseif self.id == "sloth" then eye(P[1], 0.165, 1.74, 0.55, 0.05)
	elseif self.id == "fish" then eye(P[1], 0.38, 0.7, 0.8, 0.09)
	elseif self.id == "cake" then add(Vector3.one * 1.3, CFrame.new(0, 1.86 * 4, 0), "#e5202e", P[1], nil, true) end
end

function Cargo:kick(v, dir)
	self.jigV -= v
	if dir and mag(dir) > 0.01 then self.jd = norm(dir) end
end
function Cargo:setHp(hp) self.crackT = Cargo.crackOf(hp) end
function Cargo:event(e)
	if e.t == "hit" then self:kick(clamp(e.v * (if self.adj == "bouncy" then 1 else 0.35), 0, 5), e.dir)
	elseif e.t == "bounce" then self:kick(clamp(e.v * 1.1, 1, 6), e.dir)
	elseif e.t == "crack" then self:setHp(e.hp) end
end

function Cargo:tick(dt)
	local c = self.c
	self.psq, self.sq = self.sq, c.squash
	self.pjig = self.jig
	local b = self.adj == "bouncy"
	local w, z = if b then 15 - 3 * self.k else 27, if b then 0.09 else 0.24
	self.jigV += (-w * w * self.jig - 2 * z * w * self.jigV) * dt
	self.jig = clamp(self.jig + self.jigV * dt, -0.3, 0.3)
	self.crack += (self.crackT - self.crack) * 0.35
	for i, d in c.doors or {} do
		self.pda[i] = self.da[i]
		self.da[i] = d.side * d.a
	end
end

local X, Y, Z, O = {}, {}, {}, {}
function Cargo:_cracks()
	if math.abs(self.crack - self.shown) < 0.004 then return end
	self.shown = self.crack
	local ids, cs = {}, {}
	for i, q in self.crk do
		local on = sst(q.h * 0.92, q.h * 0.92 + 0.1, self.crack)
		ids[i], cs[i] = q.id, q.c:Lerp(self.line, on)
	end
	if #ids > 0 then self.em:BatchSetValues(ids, cs) end
end

-- 가지와 문짝을 휜다 (뿌리 기준 좌표)
function Cargo:_pose(a)
	local c = self.c
	local rp, rv, rw = W.lerp(c.root, a)
	self.at, self.rv, self.rw = rp, rv, rw
	local iv, iw = V.qInv(rv, rw)
	X[1], Y[1], Z[1], O[1] = create(1, 0, 0), UP, create(0, 0, 1), zero
	for i = 2, #c.parts do
		local p, qv, qw = W.lerp(c.parts[i], a)
		local R = self.R[i]
		local lv, lw = V.qMul(iv, iw, qv, qw)
		local mv, mw = V.qMul(lv, lw, -R.qv, R.qw)
		X[i], Y[i], Z[i] = V.qAxes(mv, mw)
		O[i] = V.qRot(iv, iw, p - rp) - (X[i] * R.p.x + Y[i] * R.p.y + Z[i] * R.p.z)
	end
	for i, d in c.doors or {} do
		local an = self.pda[i] + (self.da[i] - self.pda[i]) * a
		local s, k = sin(an), math.cos(an)
		local j = i + 1
		X[j], Y[j], Z[j] = create(k, 0, -s), UP, create(s, 0, k)
		O[j] = d.hinge - (X[j] * d.hinge.x + Y[j] * d.hinge.y + Z[j] * d.hinge.z)
	end
end
function Cargo:_skin(L)
	local op, on = L.op, L.on
	for j, p in L.p do
		local b, w, n = L.b[j], L.w[j], L.q[j]
		local i = b.x
		local v = (X[i] * p.x + Y[i] * p.y + Z[i] * p.z + O[i]) * w.x
		local q = (X[i] * n.x + Y[i] * n.y + Z[i] * n.z) * w.x
		if w.y > 0 then
			i = b.y
			v += (X[i] * p.x + Y[i] * p.y + Z[i] * p.z + O[i]) * w.y
			q += (X[i] * n.x + Y[i] * n.y + Z[i] * n.z) * w.y
		end
		if w.z > 0 then
			i = b.z
			v += (X[i] * p.x + Y[i] * p.y + Z[i] * p.z + O[i]) * w.z
			q += (X[i] * n.x + Y[i] * n.y + Z[i] * n.z) * w.z
		end
		op[j], on[j] = v * 4, q
	end
end

function Cargo:render(a, dt, g)
	self:_pose(a)
	local pos, rv, rw = self.at, self.rv, self.rw
	if self.off then pos += self.off end
	local iv, iw = V.qInv(rv, rw)
	-- 찌부와 출렁임: 몸의 세 축에 나눠 담는다
	local sq = self.psq + (self.sq - self.psq) * a
	local jg = clamp(self.pjig + (self.jig - self.pjig) * a, -0.28, 0.28)
	local s1, s2 = 1 - 0.2 * sq, 1 + jg
	local jl = V.qRot(iv, iw, self.jd)
	local t1, t2 = 1 / sqrt(s1), 1 / sqrt(s2)
	local uy = V.qRot(iv, iw, UP)
	uy *= uy
	local S = (uy * s1 + (one - uy) * t1) * (jl * jl * s2 + (one - jl * jl) * t2) * (self.scale or 1) * (if self.adj == "floaty" then 1.03 + 0.02 * sin(os.clock() * 2.4) else 1)
	if self.L then
		self:_skin(self.L)
		self.em:BatchSetValues(self.L.v, self.L.op)
		self.em:BatchSetValues(self.L.n, self.L.on)
	end
	if self.part then
		self:_cracks()
		self.part.Size = Vector3.new(self.size.X * S.x, self.size.Y * S.y, self.size.Z * S.z)
		local c = self.mid * S
		local cf = W.cf(pos, rv, rw)
		W.move(self.part, cf * CFrame.new(c.x * 4, c.y * 4, c.z * 4))
		for _, t in self.trim or {} do
			t.p.Size = Vector3.new(t.size.X * S.x, t.size.Y * S.y, t.size.Z * S.z)
			c = t.mid * S
			W.move(t.p, cf * CFrame.new(c.x * 4, c.y * 4, c.z * 4))
		end
		return
	end
	local cfs = {}
	for i, q in self.c.parts do
		local p, qv, qw = W.lerp(q, a)
		cfs[q] = W.cf(p + (self.off or zero), qv, qw)
	end
	for _, b in self.bits do
		local cf = cfs[b.part]
		local d = b.door
		b.p.Color = b.c:Lerp(Color3.fromHex("#6b4a3c"), self.crack * 0.4)
		if d then cf = cf * CFrame.new(d.hinge.x * 4, d.hinge.y * 4, d.hinge.z * 4) * CFrame.Angles(0, d.a * d.side, 0) * CFrame.new(d.c.x * 4, d.c.y * 4, d.c.z * 4) else cf = cf * b.off end
		W.move(b.p, cf)
	end
end

-- ── 박살 ── 조각은 나올 때 미리 만들어 두고, 깨지는 순간 지금 자세 그대로 놓고 흩뿌린다. 안쪽은 하얀 도자기.
local TH = 0.045
local function piece(D, s, list, fn, inner, glass)
	local sum, n, tally = zero, 0, {}
	local seen = {}
	for _, i in list do
		local t = D.t[i]
		for k = 1, 3 do
			local v = if k == 1 then t.x elseif k == 2 then t.y else t.z
			if seen[v] then continue end
			seen[v] = true
			sum += D.p[v]
			n += 1
			local b, w = D.b[v], D.w[v]
			tally[b.x] = (tally[b.x] or 0) + w.x
			if w.y > 0 then tally[b.y] = (tally[b.y] or 0) + w.y end
			if w.z > 0 then tally[b.z] = (tally[b.z] or 0) + w.z end
		end
	end
	local c = sum / n
	local bone, best = 0, -1
	for b, w in tally do if w > best then bone, best = b, w end end
	local em = AssetService:CreateEditableMesh()
	local ic = em:AddColor(inner, 1)
	local vid, nid, vin, nin, cid = {}, {}, {}, {}, {}
	local E, r = {}, 0
	for _, i in list do
		local t = D.t[i]
		local F = { t.x, t.y, t.z }
		local V3, N3, C3 = {}, {}, {}
		local body = i <= D.nb and not glass
		for k = 1, 3 do
			local v = F[k]
			if not vid[v] then
				local p = D.p[v] - c
				r = max(r, mag(p))
				vid[v], nid[v] = em:AddVertex(p * 4), em:AddNormal(D.n[v])
			end
			if body and not vin[v] then vin[v], nin[v] = em:AddVertex((D.p[v] - D.n[v] * TH - c) * 4), em:AddNormal(-D.n[v]) end
			local h = D.c[v]
			if not cid[h] then cid[h] = em:AddColor(fn(Model.color(h)), 1) end
			V3[k], N3[k], C3[k] = vid[v], nid[v], cid[h]
		end
		local f = em:AddTriangle(V3[1], V3[2], V3[3])
		em:SetFaceNormals(f, N3)
		em:SetFaceColors(f, C3)
		if body then
			f = em:AddTriangle(vin[F[1]], vin[F[3]], vin[F[2]])
			em:SetFaceNormals(f, { nin[F[1]], nin[F[3]], nin[F[2]] })
			em:SetFaceColors(f, { ic, ic, ic })
			for k = 1, 3 do
				local u, v = F[k], F[k % 3 + 1]
				local rk = v * 65536 + u
				if E[rk] then E[rk] = nil else E[u * 65536 + v] = true end
			end
		end
	end
	for key in E do -- 깨진 테두리의 두께
		local u, v = key // 65536, key % 65536
		local fnn = cross(D.p[v] - D.p[u], D.n[u])
		if mag(fnn) < 1e-7 then continue end
		local ni = em:AddNormal(norm(fnn))
		local f1, f2 = em:AddTriangle(vid[u], vin[v], vid[v]), em:AddTriangle(vid[u], vin[u], vin[v])
		for _, f in { f1, f2 } do
			em:SetFaceNormals(f, { ni, ni, ni })
			em:SetFaceColors(f, { ic, ic, ic })
		end
	end
	local _, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	em:Destroy()
	local mid = zero -- 부품의 중심은 메시 상자의 중심
	do
		local lo, hi = create(9, 9, 9), create(-9, -9, -9)
		for v in vid do
			lo, hi = vector.min(lo, D.p[v]), vector.max(hi, D.p[v])
			if vin[v] then
				local q = D.p[v] - D.n[v] * TH
				lo, hi = vector.min(lo, q), vector.max(hi, q)
			end
		end
		mid = (lo + hi) * 0.5
	end
	return { s = s, c = mid, bone = bone + 1, part = part, r = max(0.05, r * 0.42) }
end
function Cargo:_prep()
	local D = Model.get(self.id)
	local lists = {}
	for i = 1, D.nt do
		local s = D.ts[i]
		local l = lists[s]
		if not l then l = {} lists[s] = l end
		l[#l + 1] = i
	end
	local out, src, glass = {}, self.part, self.glass
	self.pre = out
	local inner = self.tint(Color3.fromHex(Cargo.INNER[self.id]))
	for s, l in lists do
		task.wait()
		if self.dead then break end
		local ok, q = pcall(piece, D, s, l, self.tint, inner, glass)
		if not ok then warn("조각 메시:", q) return end
		local p = q.part
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = "Shard", true, false, false, false
		p.Color, p.Material, p.Reflectance = WHITE, src.Material, src.Reflectance
		if glass then p.Transparency, p.DoubleSided = 0.5, true end
		if self.dead then p:Destroy() break end
		table.insert(out, q)
	end
end

local Shards = {}
Shards.__index = Shards
Cargo.Shards = Shards
function Cargo:shatter(parent, vel: vector, eye: vector, cast, onHit)
	local s = setmetatable({ list = {}, m = Instance.new("Model"), cast = cast, onHit = onHit, t = 0 }, Shards)
	s.m.Name = "Shards"
	self:_pose(1)
	if self.pre and #self.pre > 0 then
		local root = W.cf(self.at, self.rv, self.rw)
		for _, q in self.pre do
			local b = q.bone
			local cf = root * CFrame.fromMatrix(O[b] * 4, X[b], Y[b], Z[b]) * CFrame.new(q.c * 4)
			q.p, q.base = W.back(cf.Position), cf.Rotation
			q.part.CFrame = cf
			q.part.Parent = s.m
			table.insert(s.list, q)
		end
		self.pre = nil
		table.sort(s.list, function(a, b) return a.s < b.s end)
	else
		s:_parts(self)
	end
	-- 흩뿌린다. 몇 조각은 일부러 카메라 쪽으로
	local pos = self.at + create(0, 0.8, 0)
	local toCam = norm(eye - pos)
	local rnd = Random.new()
	local function r() return rnd:NextNumber() - 0.5 end
	for i, q in s.list do
		local d = q.p - pos
		local l = mag(d)
		d = if l > 0.01 then d / l else UP
		q.v = d * (2.2 + rnd:NextNumber() * 3.2) + create(vel.x * 0.35, 1.6 + rnd:NextNumber() * 2.8, vel.z * 0.35)
		if i >= 4 and i <= 6 then
			local T = 0.62 + rnd:NextNumber() * 0.25
			local to = eye + toCam * 0.4 + create(r() * 2.2, r() * 1.3, r() * 2.2)
			q.v = (to - q.p) / T + UP * (0.5 * 13 * T)
		end
		q.w = create(r(), r(), r()) * 15
		q.qv, q.qw, q.pp, q.pqv, q.pqw, q.rest, q.hits = zero, 1, q.p, zero, 1, 0, 0
	end
	local face = s.list[1]
	if face then
		face.v = create(vel.x * 0.2 + toCam.x * 0.9, 3.6, vel.z * 0.2 + toCam.z * 0.9)
		face.w *= 0.3
	end
	s.m.Parent = parent
	return s
end
function Shards:_parts(view)
	for i, b in view.bits or {} do
		local n = if b.p.Size.Magnitude > 3 then 4 else 1
		for j = 1, n do
			local z = b.p.Size * (if n > 1 then 0.42 else 0.9)
			local p = W.part(self.m, Vector3.new(max(0.3, z.X * 0.5), z.Y * 0.8, z.Z * 0.8), b.c, nil, { class = "WedgePart", refl = b.p.Reflectance })
			p.CFrame = b.p.CFrame * CFrame.new((j % 2 - 0.5) * z.X, (j // 2 - 0.8) * z.Y, 0)
			table.insert(self.list, { p = W.back(p.Position), r = 0.16, part = p, base = p.CFrame.Rotation, s = #self.list })
		end
	end
end
function Shards:tick(dt)
	for _, s in self.list do
		s.pp, s.pqv, s.pqw = s.p, s.qv, s.qw
		if s.rest > 0.4 then continue end
		s.v -= UP * (13 * dt)
		s.p += s.v * dt
		local a = mag(s.w)
		if a > 0.01 then
			local rv, rw = V.qAxis(s.w / a, a * dt)
			s.qv, s.qw = V.qNorm(V.qMul(rv, rw, s.qv, s.qw))
		end
		local f = self.cast(create(s.p.x, max(s.p.y, s.pp.y) + 0.7, s.p.z))
		if f and s.p.y - s.r < f then
			local vy = -s.v.y
			s.p = create(s.p.x, f + s.r, s.p.z)
			if vy > 0.9 then
				s.hits += 1
				if s.hits <= 3 and self.onHit then self.onHit(min(1, vy / 7), s.p) end
				s.v = create(s.v.x * 0.62, vy * 0.28, s.v.z * 0.62)
				s.w = s.w * 0.5 + create(s.v.z * 2, 0, -s.v.x * 2)
			else
				s.v = create(s.v.x * 0.8, 0, s.v.z * 0.8)
				s.w *= 0.75
				s.rest += dt
			end
		end
		if s.p.y < -1 then s.rest = 9 end
	end
end
function Shards:render(a)
	for _, s in self.list do
		if s.still then continue end
		s.still = s.rest > 0.4 and s.pp == s.p
		local v, w = V.qSlerp(s.pqv, s.pqw, s.qv, s.qw, a)
		W.move(s.part, W.cf(s.pp + (s.p - s.pp) * a, v, w) * s.base)
	end
end
function Shards:destroy() self.m:Destroy() end

function Cargo:destroy()
	self.dead = true
	self.m:Destroy()
	if self.em then self.em:Destroy() self.em = nil end
	for _, q in self.pre or {} do q.part:Destroy() end
end
return Cargo
