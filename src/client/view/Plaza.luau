--!nonstrict
--!native
-- 광장의 살아 있는 것들: 입 벌린 대회장 문, 시상대, 옥상 동상, 젤리 가게, 물건 창고, 만국기와 애드벌룬, 물건 줄, 배, 갈매기, 따라다니는 꼬마 흐물이.
-- 서버는 자리와 부딪히는 몸만 두고, 모습과 움직임은 각자 화면이 만든다.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = RS:WaitForChild("Net")
local Mesh, Sdf, JB, Skins, Wear, Words = require(Shared.Mesh), require(Shared.Sdf), require(Shared.JellyBody), require(Shared.Skins), require(Shared.race.Wear), require(Shared.race.Words)
local W, Fx, Birds = require(script.Parent.W), require(script.Parent.Fx), require(script.Parent.Birds)
local UI = require(script.Parent.Parent.ui.UI)
local Race = script.Parent.Parent.race
local Statue = require(Race.Statue)
local K, Deco, Goods, Crown = require(Race.Kit), require(Race.Deco), require(Race.Goods), require(Race.Crown)
local create, sin, cos, pi, clamp, abs, max, min, exp, floor = vector.create, math.sin, math.cos, math.pi, math.clamp, math.abs, math.max, math.min, math.exp, math.floor
local hex, rnd, ns, norm, cross = Color3.fromHex, math.random, Fx.ns, vector.normalize, vector.cross
local me = Players.LocalPlayer
local Plaza = { on = false }
local root, lobby
local ticks = {} -- 매 프레임 할 일: f(t, dt)
local LYING, UP = CFrame.Angles(0, pi / 2, 0), CFrame.Angles(0, 0, pi / 2)
local function sst(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end

-- 한 번 구운 메시를 베껴 쓴다. 못 굽는 곳이면 nil (그때는 부품으로)
local cache = {}
local function forge(key, f)
	if cache[key] == nil then cache[key] = f():bake(key) or false end
	return cache[key] and cache[key]:Clone() or nil
end
local function put(p, cf, s, par, mat, o)
	o = o or {}
	s = s or 1
	p.Size = p.Size * s
	p.CFrame = cf * CFrame.new(p:GetAttribute("Off") * s)
	p.Material = Enum.Material[mat or "SmoothPlastic"]
	p.CastShadow = not o.noshadow
	if o.t then p.Transparency = o.t end
	p.Reflectance = o.refl or 0
	p.Parent = par or root
	return p
end
-- 바닥을 딛고 말랑거리는 메시: 높이 k 배, 옆으로는 그만큼 퍼진다
local function soft(p, cf, s)
	local size, off = p.Size, p:GetAttribute("Off") * (s or 1)
	return function(k, at)
		local q = 1 / math.sqrt(k)
		p.Size = size * Vector3.new(q, k, q)
		W.move(p, (at or cf) * CFrame.new(off * Vector3.new(q, k, q)))
	end
end

-- ── 소용돌이 ── 안으로 말려드는 깔때기
local function swirl(key, r, depth, arms, C)
	return forge(key, function()
		local b = Mesh.new()
		local A, S = 72, 20
		local id = {}
		for s = 0, S do
			local u = s / S
			for a = 0, A - 1 do
				local th = a / A * 2 * pi
				local w = th * arms + 5.2 * (1 - u) ^ 0.7 * arms / 2
				local q = (w / (2 * pi)) % 1 * #C
				local i, f = floor(q), q % 1
				local c = C[i % #C + 1]:Lerp(C[(i + 1) % #C + 1], sst(0.62, 1, f))
				c = c:Lerp(Color3.new(1, 0.98, 0.9), 0.85 * (1 - sst(0.02, 0.34, u)))
				local rr = r * u * (1 + 0.012 * sin(w))
				id[s * A + a] = b:v(create(cos(th) * rr, sin(th) * rr, -depth * (1 - u) ^ 1.6 + 0.03 * sin(w)), create(0, 0, 1), c)
			end
		end
		for s = 0, S - 1 do
			for a = 0, A - 1 do
				local a1 = (a + 1) % A
				b:quad(id[s * A + a], id[(s + 1) * A + a], id[(s + 1) * A + a1], id[s * A + a1])
			end
		end
		return b
	end)
end
local function vortex(par, cf, r, depth, arms, colors, key, sp)
	local C = {}
	for i, h in colors do C[i] = hex(h) end
	local p = swirl(key, r, depth, arms, C)
	if p then
		p.Material, p.CastShadow, p.Parent = Enum.Material.Neon, false, par
		local off = CFrame.new(p:GetAttribute("Off"))
		table.insert(ticks, function(t) W.move(p, cf * CFrame.Angles(0, 0, -t * sp) * off) end)
	else -- 겹친 원판
		for i = 1, 4 do W.part(par, Vector3.new(0.3, r * 8 * (1.1 - i * 0.22), r * 8 * (1.1 - i * 0.22)), C[(i - 1) % #C + 1], "Neon", { shape = "Cylinder", noshadow = true, cf = cf * CFrame.new(0, 0, i * 0.06) * LYING }) end
	end
	local a = W.part(par, Vector3.new(r * 5, r * 5, 0.2), "#ffffff", nil, { t = 1, noshadow = true, cf = cf * CFrame.new(0, 0, 1.2) })
	Fx.emitter(a, { Texture = Fx.SPARK, Enabled = true, EmissionDirection = Enum.NormalId.Back, Rate = 9, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(30, 30), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = ns({ 0, 0 }, { 0.2, 0.8, 0.3 }, { 1, 0 }), Color = ColorSequence.new(hex("#fff3c4")), LightEmission = 0.8, LightInfluence = 0 })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = C[1], r * 12, 0.8
	l.Parent = a
end

-- ── 상자에 붙은 글자표 ──
local function label(par, cf, w, h, col)
	local p = W.part(par, Vector3.new(w * 4, h * 4, 0.08), "#fffaf0", nil, { noshadow = true, cf = cf })
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 34, 0.6, 700
	g.Parent = p
	local function line(y, hh, size, c, st)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Position, t.Size, t.FontFace, t.TextSize, t.TextColor3, t.Text = 1, UDim2.fromScale(0, y), UDim2.fromScale(1, hh), UI.DISP, size, c, ""
		t.Parent = g
		if st then
			local s = Instance.new("UIStroke")
			s.Thickness, s.Color, s.LineJoinMode, s.Parent = st, UI.INK, Enum.LineJoinMode.Round, t
		end
		return t
	end
	local bar = Instance.new("Frame")
	bar.BorderSizePixel, bar.Size, bar.Position, bar.BackgroundColor3, bar.Parent = 0, UDim2.fromScale(1, 0.09), UDim2.fromScale(0, 0.91), col, g
	return line(0.02, 0.60, h * 4 * 34 * 0.50, col, 5), line(0.60, 0.29, h * 4 * 34 * 0.21, UI.INK), p
end
local function parcel(par, cf, w, h, d, c)
	local m = Instance.new("Model")
	m.Parent = par
	local L = {}
	local function add(sz, col, mat, off) table.insert(L, { W.part(m, sz * 4, col, mat, { cf = cf * off }), off }) end
	add(Vector3.new(w, h, d), c or "#d3a067", "Cardboard", CFrame.identity)
	add(Vector3.new(w + 0.02, h + 0.02, d * 0.16), "#f3e0b4", nil, CFrame.identity)
	add(Vector3.new(w + 0.05, 0.05, d + 0.05), "#c08d56", "Cardboard", CFrame.new(0, h * 2 - 0.05, 0))
	return function(at) for _, q in L do W.move(q[1], at * q[2]) end end, m
end

-- ── 큰 눈: 가끔 깜빡인다 ──
local function eyes(par, base, L, r)
	local E = {}
	for _, q in L do
		local cf = base * q
		local a = W.part(par, Vector3.new(r * 1.5, r * 2.1, r * 0.9), "#1c0f14", nil, { shape = "Ball", refl = 0.1, noshadow = true })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = a
		a.Shape = Enum.PartType.Block
		a.Size, a.CFrame = Vector3.new(r * 1.5, r * 2.1, r * 0.9), cf
		local w1 = W.part(par, Vector3.one * r * 0.52, "#ffffff", "Neon", { shape = "Ball", noshadow = true, cf = cf * CFrame.new(-r * 0.22, r * 0.42, r * 0.34) })
		local w2 = W.part(par, Vector3.one * r * 0.26, "#ffffff", "Neon", { shape = "Ball", noshadow = true, cf = cf * CFrame.new(r * 0.24, -r * 0.34, r * 0.36) })
		table.insert(E, { a, cf, w1, w2 })
	end
	local nextAt, shut = 2 + rnd() * 3, nil
	return function(t, lift)
		if t > nextAt then nextAt = t + 2.4 + rnd() * 3.4 shut = t end
		local k = 1
		if shut then
			local u = (t - shut) / 0.17
			if u > 1 then shut = nil else k = 1 - sin(u * pi) * 0.92 end
		end
		for _, e in E do
			local cf = lift * e[2]
			e[1].Size = Vector3.new(r * 1.5 * (2 - k) ^ 0.2, r * 2.1 * k, r * 0.9)
			W.move(e[1], cf)
			W.move(e[3], if k > 0.6 then cf * CFrame.new(-r * 0.22, r * 0.42, r * 0.34) else CFrame.new(0, -500, 0))
			W.move(e[4], if k > 0.6 then cf * CFrame.new(r * 0.24, -r * 0.34, r * 0.36) else CFrame.new(0, -500, 0))
		end
	end
end

-- ── 대회장 문: 입을 크게 벌린 흐물이 ──
local function contestGate(at: CFrame)
	local g = Instance.new("Model")
	g.Name, g.Parent = "ContestGate", root
	local smin, smax, ell, cone, rbox = Sdf.smin, Sdf.smax, Sdf.ell, Sdf.cone, Sdf.rbox
	local function mouth(p) -- 아치
		local x, y = abs(p.x), p.y
		local q = if y > 1.55 then math.sqrt(x * x + (y - 1.55) ^ 2) - 1.32 else x - 1.32
		return max(q, -1.5 - p.z)
	end
	local function f(p)
		local q = create(abs(p.x), p.y, p.z)
		local d = ell(p, create(0, 2.15, -0.25), create(2.75, 3.15, 1.75))
		d = smin(d, ell(p, create(0, 0.5, -0.2), create(3.0, 1.2, 1.9)), 0.9)
		d = smin(d, ell(q, create(2.05, 0.28, 1.25), create(0.72, 0.52, 0.85)), 0.5)
		if p.x > 0 then d = smin(d, cone(p, create(2.35, 2.7, 0.1), create(3.35, 4.35, 0.45), 0.46, 0.40), 0.45) else d = smin(d, cone(p, create(-2.35, 2.5, 0.2), create(-3.2, 1.35, 1.0), 0.46, 0.42), 0.45) end
		d = smax(d, -mouth(p), 0.34)
		return max(d, -0.12 - p.y)
	end
	local red, deep, pink, inn = hex("#ff3f35"), hex("#b3121f"), hex("#ff8f86"), hex("#7d0f22")
	local body = forge("큰입", function()
		local function col(p, n)
			local c = red:Lerp(pink, clamp(0.36 * max(0, n.y) * sst(3.2, 5.2, p.y) + 0.12 * max(0, n.z), 0, 0.5))
			c = c:Lerp(deep, 0.42 * (1 - sst(0, 1.3, p.y)) + 0.22 * max(0, -n.y))
			c = c:Lerp(hex("#ff7f8c"), 0.75 * exp(-((abs(p.x) - 1.75) ^ 2 * 3 + (p.y - 3.05) ^ 2 * 9)) * (if p.z > 0 then 1 else 0))
			local m = mouth(p)
			return c:Lerp(inn, (1 - sst(-0.02, 0.22, m)) * sst(1.0, 0.35, p.z) * 0.92)
		end
		local b = Sdf.mesh(f, create(-4.1, -0.25, -2.4), create(4.1, 5.6, 2.6), 0.135, col)
		JB.gloss(b, f, create(0, 3.0, -0.25), create(-0.46, 0.74, 0.50), 0.62, 0.36, col, 4)
		JB.gloss(b, f, create(2.05, 0.28, 1.25), create(-0.30, 0.74, 0.60), 0.20, 0.12, col, 4)
		JB.gloss(b, f, create(-2.05, 0.28, 1.25), create(-0.30, 0.74, 0.60), 0.20, 0.12, col, 4)
		return b
	end)
	local squish
	if body then
		put(body, at, 1, g, nil, { refl = 0.03 })
		squish = soft(body, at)
	else
		for _, s in { -1, 1 } do W.part(g, Vector3.new(13, 8, 8), "#ff3f35", nil, { shape = "Cylinder", cf = at * CFrame.new(s * 8.6, 6, -1) * UP }) end
		W.part(g, Vector3.new(24, 10, 8), "#ff3f35", nil, { cf = at * CFrame.new(0, 16.5, -1) })
	end
	-- 혓바닥 깔개
	local tongue = forge("혓바닥", function()
		local b = Mesh.new()
		local X, Z = 14, 26
		local function P(u, z)
			local w = 0.92 * math.sqrt(max(0, 1 - max(0, (z - 1.7) / 1.0) ^ 2.4))
			return create(u * w, 0.03 + 0.085 * (1 - u ^ 4) * sst(2.72, 2.2, z) - 0.035 * exp(-(u * 5) ^ 2) + 0.05 * sst(0.6, -0.9, z), z)
		end
		for j = 0, Z do
			for i = 0, X do
				local u, z = i / X * 2 - 1, -1.1 + j / Z * 3.79
				b:v(P(u, z), create(0, 1, 0), hex("#ff7f93"):Lerp(hex("#e8506c"), 0.55 * exp(-(u * 5) ^ 2) + 0.3 * abs(u) ^ 3))
			end
		end
		for j = 0, Z - 1 do
			for i = 0, X - 1 do
				local a = j * (X + 1) + i + 1
				b:quad(a, a + X + 1, a + X + 2, a + 1)
			end
		end
		b:smooth()
		return b
	end)
	if tongue then put(tongue, at, 1, g, nil, { noshadow = true, refl = 0.05 }) else W.part(g, Vector3.new(7.4, 0.2, 13), "#ff7f93", nil, { cf = at * CFrame.new(0, 0.1, 3.5) }) end
	vortex(g, at * CFrame.new(0, 5.6, -3.3), 1.95, 0.5, 4, { "#ff6a3c", "#ffd36b", "#ff8f4a", "#fff0c0" }, "소용돌이1", 1.5)
	local blink = eyes(g, CFrame.identity, { CFrame.new(-3.5, 15.4, 5.05) * CFrame.Angles(-0.32, -0.2, 0), CFrame.new(3.5, 15.4, 5.05) * CFrame.Angles(-0.32, 0.2, 0) }, 1.32)
	local box = parcel(g, at * CFrame.new(0, 23.6, -1), 2.5, 1.25, 1.5)
	local a, b, lp = label(g, at, 2.3, 1.08, UI.RED)
	a.Text, b.Text = "배달 대회", "들어가면 매칭 시작"
	table.insert(ticks, function(t)
		local k = 1 + 0.012 * sin(t * 2.1)
		if squish then squish(k) end
		blink(t, at * CFrame.new(0, (k - 1) * 15.4, 0))
		local top = at * CFrame.new(0, 21.0 * k + 2.4, -1) * CFrame.Angles(0, 0, 0.022 * sin(t * 1.05))
		box(top)
		W.move(lp, top * CFrame.new(0, 0, 3.08))
	end)
end

-- ── 흐물이 상 ──
local function jelly(par, skin, key, cf, s, o, mat)
	local p = forge("상" .. key, function() return JB.statue(skin, o) end)
	if p then return put(p, cf, s, par, mat, { refl = 0.02 }) end
	local m = Instance.new("Model")
	m.Parent = par
	W.part(m, Vector3.new(4.2, 2.9, 2.9) * s, skin.color, nil, { shape = "Cylinder", cf = cf * CFrame.new(0, 2.6 * s, 0) * UP })
	W.part(m, Vector3.one * 2.9 * s, skin.color, nil, { shape = "Ball", cf = cf * CFrame.new(0, 4.6 * s, 0) })
	for _, x in { -0.5, 0.5 } do W.part(m, Vector3.one * 0.4 * s, "#1c0f14", nil, { shape = "Ball", cf = cf * CFrame.new(x * s, 4.9 * s, 1.35 * s) }) end
	return nil, m
end
local S1 = Skins.byId.strawberry
local LIFT = { hands = { create(0.36, 1.56, 0.10), create(-0.36, 1.56, 0.10) }, bend = { create(0.20, -0.06, 0.02), create(-0.20, -0.06, 0.02) } }
-- 큰 메시를 굽는 사이사이 쉬어 화면이 멎지 않게
local function rest()
	local t0 = os.clock()
	return function() if os.clock() - t0 > 0.004 then task.wait() t0 = os.clock() end end
end
local function up(cf: CFrame, s) -- Goods.draw 에 넘길 자리: 미터와 세 축
	local p, x, y, z = W.back(cf.Position), cf.XVector, cf.YVector, cf.ZVector
	return p, create(x.X, x.Y, x.Z), create(y.X, y.Y, y.Z), create(z.X, z.Y, z.Z), 0, s
end

-- ── 시상대: 지난 대회 1·2·3등이 제 물건을 들고 서 있다 ──
local TIER = { { 0, -0.2, 1.5, 1.2, "#ffc628", "#fff3cf" }, { -2.55, 0, 1.06, 1.12, "#c9d4de", "#f6fafc" }, { 2.55, 0, 0.78, 1.12, "#e39a5c", "#ffe3c6" } }
local AW, AH, AZ = 4.5, 7.5, -1.55 -- 공기 아치
local function podium(at: CFrame)
	local g = Instance.new("Model")
	g.Name, g.Parent = "Podium", root
	local k = K.new()
	for _, q in TIER do
		k:at(CFrame.new(q[1], q[3] / 2, q[2]), function() k:round(q[4], q[3], q[6], q[5], q[6], nil, 44, { dirt = 0 }) end)
	end
	k:pen("vinyl")
	local P = {}
	for i = 0, 12 do local a = pi * i / 12 P[i + 1] = create(-AW * cos(a) * (if i == 0 or i == 12 then 1 else 1.02), 0.3 + (if i == 0 or i == 12 then 0 else 1.5 + (AH - 1.8) * sin(a) ^ 0.8), AZ) end
	k:hose(P, 0.42, "#e8392b", "#fff6e6", 1.15, 24)
	for s = -1, 1, 2 do k:at(CFrame.new(s * AW, 0.26, AZ), function() k:lathe({ { 0.44, -0.26 }, { 0.72, -0.24 }, { 0.79, -0.06 }, { 0.70, 0.12 }, { 0.44, 0.2 } }, 28, "#ffc628") end) end
	-- 꼭대기의 풍선 다발
	local BC = { "#ffc928", "#f23a36", "#2fae62", "#2472dc", "#ff7cab" }
	for e = -1, 1, 2 do
		for i = 0, 7 do
			local a = pi * (0.5 + e * (0.19 + i * 0.034))
			local r = 0.30 + 0.07 * (i * 2 % 3)
			k:at(CFrame.new(-AW * 1.02 * cos(a), 1.8 + (AH - 1.8) * sin(a) ^ 0.8 + 0.30 + 0.16 * (i % 2), AZ + 0.30 * (i % 2 * 2 - 1)), function() k:ball(r, 18, BC[(i * 2 + e) % 5 + 1]) end)
		end
	end
	local R = k:bake("podium", rest())
	if R then for _, q in R do q[1].CFrame, q[1].Parent = at * q[2], g end else
		for _, q in TIER do W.part(g, Vector3.new(q[3], q[4] * 2, q[4] * 2) * 4, q[5], nil, { shape = "Cylinder", cf = at * CFrame.new(q[1] * 4, q[3] * 2, q[2] * 4) * UP }) end
		for s = -1, 1, 2 do W.part(g, Vector3.new(AH * 4, 3.2, 3.2), "#e8392b", nil, { shape = "Cylinder", cf = at * CFrame.new(s * AW * 4, AH * 2, AZ * 4) * UP }) end
		W.part(g, Vector3.new(AW * 8 + 3.2, 3.2, 3.2), "#e8392b", nil, { shape = "Cylinder", cf = at * CFrame.new(0, AH * 4, AZ * 4) })
	end
	local function card(cf, w, h, bg, n)
		local p = W.part(g, Vector3.new(w * 4, h * 4, 0.1), bg, nil, { noshadow = true, cf = cf })
		local sg = Instance.new("SurfaceGui")
		sg.Face, sg.SizingMode, sg.PixelsPerStud, sg.LightInfluence, sg.MaxDistance, sg.Parent = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.6, 420, p
		UI.list("Vertical", 0).Parent = sg
		local L = {}
		for i, q in n do L[i] = UI.disp(q[1], q[2], { LayoutOrder = i, TextColor3 = hex(q[3]), out = q[4], Parent = sg }) end
		return L
	end
	card(at * CFrame.new(0, (AH - 0.02) * 4, (AZ + 0.5) * 4), 4.5, 0.98, "#c2281b", { { "지난 대회 시상대", 112, "#fff6e6", 6 } })
	local plate = {}
	for i, q in TIER do plate[i] = card(at * CFrame.new(q[1] * 4, q[3] * 2.0, (q[2] + q[4]) * 4 + 0.16), 1.74, 0.62, "#2b1a14", { { `{i}등`, 52, q[5] }, { "", 28, "#ffffff" } }) end
	local crown = Crown.make(g)
	local st = {}
	local ver = 0
	local function fill(L)
		ver += 1
		local mine = ver
		for i, q in TIER do
			local e = L[i]
			if st[i] then st[i].bye() end
			if st[i] and st[i].good then for _, x in st[i].good.parts do x.p:Destroy() end st[i].good.dead = true end
			st[i] = nil
			plate[i][2].Text = if e then e.name else "누구일까요?"
			if not e then continue end
			local w = Wear.of(e)
			local c = hex(w.hex)
			local skin = Skins.byId[e.skin or ""] or { color = w.hex, inner = c:Lerp(Color3.new(1, 1, 1), 0.55):ToHex() }
			local s = 1.42
			local cf = at * CFrame.new(q[1] * 4, q[3] * 4, q[2] * 4)
			local combo = Words.decode(e.combo)
			w.no = e.no or i
			local ok, p, c, bye = pcall(Statue.new, w, combo.noun.id, i, g)
			if ok then
				p.CastShadow = true
				p.Size *= s
			else -- 메시를 쓸 수 없는 곳
				local m
				p, m = jelly(g, skin, "시상" .. skin.color, cf, s, LIFT)
				c, bye = create(0, if p then 1.6 else 1.5, 0), function() (p or m):Destroy() end
			end
			if mine ~= ver then bye() return end
			st[i] = { p = p, cf = cf, s = s, c = c, bye = bye, sq = p and soft(p, cf, s), good = Goods.view({ model = g }, combo) }
			task.wait()
		end
	end
	local function read()
		local v = workspace:GetAttribute("King")
		local ok, q = pcall(function() return game:GetService("HttpService"):JSONDecode(v) end)
		if ok and q and q.top then fill(q.top) return end
		-- 아직 대회가 없었으면 본보기 셋
		fill({ { name = "첫 배달왕을 기다려요", human = true, skin = "strawberry", combo = Words.code(Words.make("slightly", "flopping", "duck") :: any) }, { name = "다음은 누구?", human = true, skin = "lemon", combo = Words.code(Words.make("slightly", "flopping", "teapot") :: any) }, { name = "혹시 나?", human = true, skin = "melon", combo = Words.code(Words.make("slightly", "flopping", "robot") :: any) } })
	end
	workspace:GetAttributeChangedSignal("King"):Connect(function() task.spawn(read) end)
	read()
	table.insert(ticks, function(t)
		for i, q in st do
			local b = 0.03 * sin(t * 3.1 + i * 2.1)
			if q.sq then q.sq(1 + b) end
			if q.good then
				local s = q.s * 0.92
				Goods.draw(q.good, up(q.cf * CFrame.new(q.c.x * 4 * q.s, q.c.y * 4 * q.s * (1 + b), q.c.z * 4 * q.s) * CFrame.Angles(0, 0, 0.05 * sin(t * 1.9 + i)), s))
			end
			if i == 1 and q.good then
				local top = q.cf * CFrame.new(0, (q.c.y * (1 + b) + Goods.tall(q.good.id) * 0.46) * 4 * q.s + 0.9 + 0.22 * sin(t * 1.7), 0) * CFrame.Angles(0, t * 1.1, 0)
				for _, e in crown do W.move(e[1], top * e[2]) end
			end
		end
	end)
end

-- ── 물건 창고: 대회에 나오는 스무 가지 ──
local function depot()
	local L = {}
	for _, z in lobby.Depot:GetChildren() do
		local i = z:GetAttribute("I")
		if i then L[i] = { cf = z.CFrame, i = i, k = 0 } end
	end
	for i, q in L do
		local n = Words.NOUNS[i]
		local tag = W.part(root, Vector3.new(3.5, 0.72, 0.1), "#fffaf0", nil, { noshadow = true, cf = q.cf * CFrame.new(0, -0.54, 1.68) })
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance, g.Parent = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.6, 160, tag
		UI.list("Horizontal", 0).Parent = g
		UI.disp(n.ko, 27, { Parent = g })
		q.view = Goods.view({ model = root }, Words.make("slightly", "flopping", n.id) :: any)
		q.s = math.clamp(1.06 / Goods.tall(n.id), 0.6, 0.76)
		q.face = if ({ fridge = 1, tv = 1, bear = 1, robot = 1, guitar = 1, rocket = 1, octopus = 1 })[n.id] then 0 elseif n.id == "fish" then pi * 0.68 else pi
		task.wait()
	end
	table.insert(ticks, function(t, dt)
		local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		for _, q in L do
			if not q.view then continue end
			-- 다가가면 저 좀 봐 달라고 들썩인다
			local near = if r and (r.Position - q.cf.Position).Magnitude < 9 then 1 else 0
			q.k += (near - q.k) * min(1, dt * 6)
			local w = t * 5.2 + q.i * 1.9
			q.view.wob = 0.035 * q.k * sin(w * 2)
			Goods.draw(q.view, up(q.cf * CFrame.new(0, abs(sin(w)) * 0.55 * q.k, 0) * CFrame.Angles(0, q.face + 0.22 * sin(t * 0.6 + q.i) + 0.3 * q.k * sin(w * 0.5), 0), q.s))
		end
	end)
end

-- ── 잔치: 만국기·애드벌룬·춤추는 풍선 인형 ──
local function festival()
	local pause = rest()
	local P = {}
	for _, z in lobby.Poles:GetChildren() do
		if z.Color == hex("#ffc628") then table.insert(P, W.back(z.Position)) end
	end
	local F, B, D = {}, {}, {}
	local function pole(s, i) -- 가장 가까운 기둥 꼭대기
		local q, best, bd = ({ { 17.4, -5.4 }, { 17.6, 7.6 }, { 10.2, 16.0 }, { 3.5, 19.1 } })[i], nil, 9
		for _, p in P do
			local d = (p.x - q[1] * s) ^ 2 + (p.z - q[2]) ^ 2
			if d < bd then best, bd = p, d end
		end
		return best or create(q[1] * s, 6.2, q[2])
	end
	table.insert(ticks, function(t)
		Deco.wave(F, t)
		for _, o in B do Deco.drift(o, t) end
		for _, d in D do Deco.dance(d, t) end
	end)
	local n = 0
	local function line(a, b)
		n += 1
		local f = Deco.flags(root, a, b, n * 3, pause)
		if f then table.insert(F, f) end
	end
	for s = -1, 1, 2 do
		line(create(s * 12.9, 6.9, -16.8), pole(s, 1))
		line(pole(s, 1), pole(s, 2))
		line(pole(s, 2), pole(s, 3))
		line(pole(s, 3), pole(s, 4))
		line(create(s * 1.9, 10.9, -17.0), pole(s, 1))
		line(create(s * 1.9, 10.9, -17.0), pole(s, 2))
	end
	line(pole(-1, 4), pole(1, 4))
	for i, q in { { -10.6, "배달대회", "#e8392b", "#fff6e6" }, { 10.6, "흐물배달", "#2472dc", "#fff6e6" } } do
		table.insert(B, Deco.balloon(root, create(q[1], 6.6, -23.2), 2.2, q[2], q[3], q[4], i, pause))
	end
	for i, q in { { -11.9, -18.3, 0.3, "#ff7cab", "#ffc928" }, { 11.9, -18.3, -0.3, "#2fae62", "#ffc928" } } do
		local d = Deco.dancer(root, CFrame.new(q[1] * 4, 26.4, q[2] * 4) * CFrame.Angles(0, pi + q[3], 0), q[4], q[5], i, pause)
		if d then table.insert(D, d) end
	end
end

-- ── 젤리 가게 ──
local function shop()
	local slots = {}
	local function price(i)
		local s, d = Skins.LIST[i], Plaza.profile
		if d and d.skin == s.id then return "입는 중", UI.RED end
		if s.price == 0 or d and d.skins[s.id] then return "입기", hex("#2f9d6a") end
		return `{s.price} 젤리`, UI.INK
	end
	local tip = Instance.new("ScreenGui")
	tip.Name, tip.ResetOnSpawn, tip.DisplayOrder, tip.Parent = "ShopTip", false, 8, me.PlayerGui
	local say = UI.disp("", 30, { TextColor3 = UI.WHITE, out = 4 })
	say.Name, say.AnchorPoint, say.Position, say.Size, say.TextTransparency = "Say", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.74), UDim2.fromOffset(900, 60), 1
	say.Parent = tip
	UI.scaled(say)
	local sayAt = -9
	local function toast(s) say.Text, sayAt = s, os.clock() end
	Plaza.toast = toast
	for _, z in lobby.Shop:GetChildren() do
		local i = z:GetAttribute("I")
		if not i then continue end
		local s = Skins.LIST[i]
		local cf = z.CFrame
		local p = jelly(root, s, s.id, cf, 0.8, nil)
		local tag = W.part(root, Vector3.new(4.9, 0.74, 0.1), "#fffaf0", nil, { noshadow = true, cf = cf * CFrame.new(0, -0.52, 1.52) })
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance, g.Parent = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.6, 160, tag
		local a, b = UI.disp(s.name, 27, { LayoutOrder = 1 }), UI.disp("", 21, { LayoutOrder = 2 })
		UI.list("Horizontal", 9).Parent = g
		a.Parent, b.Parent = g, g
		local pr = Instance.new("ProximityPrompt")
		pr.ObjectText, pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight, pr.KeyboardKeyCode = `{s.name}맛 흐물이`, 0, 9, false, Enum.KeyCode.E
		pr.Parent = W.part(root, Vector3.one, "#ffffff", nil, { t = 1, noshadow = true, cf = cf * CFrame.new(0, 2.2, 0.6) })
		local q = { i = i, cf = cf, sq = p and soft(p, cf, 0.8), tag = b, pr = pr, hop = -9 }
		pr.Triggered:Connect(function()
			local r = Net.Ask:InvokeServer("skin", s.id)
			if not r then return end
			q.hop = os.clock()
			if r.no then toast(`젤리가 {s.price - r.profile.coins}개 모자라요. 대회에 나가 모아 오세요!`) else toast(`{s.name}맛으로 변신! {s.line}`) Fx.burst("spark", W.back((cf * CFrame.new(0, 3, 1)).Position), 14, hex(s.color)) end
			Plaza.setProfile(r.profile)
		end)
		slots[i] = q
	end
	Plaza.prices = function()
		for i, q in slots do
			local s, c = price(i)
			q.tag.Text = s
			UI.color(q.tag, c)
			q.pr.ActionText = if s == "입는 중" then "입는 중" elseif s == "입기" then "입기" else `{s}에 사기`
			q.pr.Enabled = s ~= "입는 중"
			q.mine = s == "입는 중"
		end
	end
	Plaza.prices()
	table.insert(ticks, function(t)
		say.TextTransparency = clamp((os.clock() - sayAt - 2.4) * 3, 0, 1)
		for _, st in say:GetChildren() do
			if st:IsA("UIStroke") then st.Transparency = say.TextTransparency end
		end
		for i, q in slots do
			if not q.sq then continue end
			local u = os.clock() - q.hop
			local h = if u < 0.7 then abs(sin(u / 0.35 * pi)) * 1.6 * (1 - u / 0.7) else 0
			local w = t * 2 + i * 1.7
			q.sq(1 + 0.022 * sin(w) + (if u < 0.7 then 0.12 * cos(u / 0.35 * 2 * pi) else 0), q.cf * CFrame.new(0, h, 0) * CFrame.Angles(0, if q.mine then sin(t * 3) * 0.35 else 0.16 * sin(t * 0.7 + i), if q.mine then sin(t * 6) * 0.05 else 0))
		end
	end)
end

-- ── 따라다니는 꼬마 흐물이: 지금 입은 맛을 보여 준다 ──
local pets = {}
local function petStep(t, dt)
	for p, q in pets do
		if not p.Parent or not p.Character then
			if q.p then q.p:Destroy() end
			pets[p] = nil
		end
	end
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local skin = p:GetAttribute("Skin")
		if not r or not skin or r.Position.Magnitude > 260 then continue end
		local q = pets[p]
		if not q or q.skin ~= skin then
			if q and q.p then q.p:Destroy() end
			local cf = r.CFrame * CFrame.new(3, 0, 3)
			q = { skin = skin, at = if q then q.at else cf.Position, v = 0, ph = 0, yaw = 0, y = r.Position.Y - 3 }
			q.p = jelly(root, Skins.byId[skin] or S1, skin, cf, 0.42)
			q.sq = q.p and soft(q.p, cf, 0.42)
			pets[p] = q
		end
		if not q.sq then continue end
		local hum = p.Character:FindFirstChildOfClass("Humanoid")
		local want = (r.CFrame * CFrame.new(2.6, 0, 2.8)).Position
		local d = Vector3.new(want.X - q.at.X, 0, want.Z - q.at.Z)
		local L = d.Magnitude
		if L > 40 then q.at, L = want, 0 end
		local sp = clamp((L - 0.6) * 4, 0, 26)
		if L > 0.01 then q.at += d.Unit * min(L, sp * dt) end
		local ground = r.Position.Y - (hum and hum.HipHeight or 2) - r.Size.Y / 2
		q.y += (ground - q.y) * min(1, dt * 8)
		q.v += (sp - q.v) * min(1, dt * 8)
		q.ph += dt * (if q.v > 1 then 2.6 + q.v * 0.05 else 0.6)
		local dir = if q.v > 1.5 then d else Vector3.new(r.Position.X - q.at.X, 0, r.Position.Z - q.at.Z)
		if dir.Magnitude > 0.1 then
			local y = math.atan2(dir.X, dir.Z)
			q.yaw += ((y - q.yaw + pi) % (2 * pi) - pi) * min(1, dt * 9)
		end
		local run = clamp(q.v / 8, 0, 1)
		local hop = abs(sin(q.ph * pi)) * run
		q.sq(1 + run * (0.16 * hop - 0.10) + (1 - run) * 0.025 * sin(t * 2.6), CFrame.new(q.at.X, q.y + hop * 1.5, q.at.Z) * CFrame.Angles(0, q.yaw, 0) * CFrame.Angles(run * 0.12, 0, 0))
	end
end

-- ── 방방 젤리 ──
local function bounces()
	local L = {}
	for _, z in CollectionService:GetTagged("Bounce") do
		local r, c = z:GetAttribute("R"), z.Color
		local at = z.Position - Vector3.new(0, 1.5, 0)
		local base = CFrame.new(at) * CFrame.Angles(0, math.atan2(-at.X, -at.Z), 0) -- 광장 가운데를 보고 존다
		local p = forge("방방" .. c:ToHex(), function()
			local b = Mesh.new()
			local A, S = 48, 20
			local WHITE, INK = Color3.new(1, 1, 1), hex("#1c0f14")
			local lite, dark = c:Lerp(WHITE, 0.62), Color3.new(c.R * 0.66, c.G * 0.60, c.B * 0.66)
			-- 바닥에 퍼진 젤리: 발치는 도톰하게 말려 들어가고 위는 둥글다. th 둘레, u 높이(0 바닥 ~ 1 꼭대기)
			local function P(th, u)
				local f = u * (pi / 2 + 0.42) - 0.42
				local w = 1 + 0.022 * sin(th * 5 + 1) * (1 - u)
				local rr = cos(f) ^ 0.82 * w * (1 + 0.07 * exp(-((u - 0.2) / 0.16) ^ 2))
				return create(sin(th) * rr, 0.20 + 0.44 * (if f > 0 then sin(f) ^ 0.92 else 0.5 * sin(f)), cos(th) * rr * 0.94)
			end
			local function out(th, u) -- 바깥쪽
				local d = 0.01
				return norm(cross(P(th + d, u) - P(th - d, u), P(th, min(1, u + d)) - P(th, u - d)))
			end
			local function col(u) return c:Lerp(lite, 0.55 * sst(0.45, 1, u) + 0.35 * exp(-((u - 0.12) / 0.09) ^ 2)):Lerp(dark, 0.5 * (1 - sst(0, 0.55, u)) * (1 - exp(-((u - 0.12) / 0.09) ^ 2))) end
			for s = 0, S do
				for a = 0, A - 1 do b:v(P(a / A * 2 * pi, s / S * 0.9995), create(0, 1, 0), col(s / S)) end
			end
			for s = 0, S - 1 do
				for a = 0, A - 1 do
					local q, a1 = s * A + a + 1, s * A + (a + 1) % A + 1
					b:quad(q, a1, a1 + A, q + A)
				end
			end
			b:smooth()
			-- 자는 얼굴
			local function line(L, r)
				local Q, R = {}, {}
				for i, q in L do Q[i], R[i] = P(q[1], q[2]) + out(q[1], q[2]) * 0.004, r * (if i == 1 or i == #L then 0.55 else 1) end
				b:tube(Q, R, 8, function() return INK end)
			end
			for _, sd in { -1, 1 } do
				local L = {}
				for i = 0, 8 do
					local t = i / 4 - 1
					L[i + 1] = { 0.34 * sd + t * 0.10, 0.50 - 0.045 * (1 - t * t) }
				end
				line(L, 0.0115)
			end
			local L = {}
			for i = 0, 8 do
				local t = i / 4 - 1
				L[i + 1] = { t * 0.075, 0.385 - 0.028 * (1 - t * t) }
			end
			line(L, 0.0095)
			-- 윤기 두 점과 발그레한 볼
			for _, g in { { -0.42, 0.80, 0.26, 0.055, WHITE, 0.94 }, { 0.62, 0.40, 0.12, 0.05, hex("#ff5d73"), 0.5 }, { -0.62, 0.40, 0.12, 0.05, hex("#ff5d73"), 0.5 } } do
				local N, k = 10, #b.p
				for i = 0, N do
					for j = 0, N do
						local x, y = i / N * 2 - 1, j / N * 2 - 1
						local th, u = g[1] + x * g[3], g[2] + y * g[4]
						local rr = if g[6] > 0.9 then (x ^ 4 + y ^ 4) ^ 0.25 else math.sqrt(x * x + y * y)
						b:v(P(th, u) + out(th, u) * 0.004, out(th, u), col(u):Lerp(g[5], sst(1, 0.5, rr) * g[6]))
					end
				end
				for i = 0, N - 1 do
					for j = 0, N - 1 do
						local q = k + i * (N + 1) + j + 1
						b:quad(q, q + N + 1, q + N + 2, q + 1)
					end
				end
			end
			return b
		end)
		if p then put(p, base, r, root, nil, { refl = 0.04 }) else W.part(root, Vector3.new(2.6, r * 8, r * 8), c, nil, { shape = "Cylinder", cf = base * CFrame.new(0, 1.2, 0) * UP }) end
		table.insert(L, { z = z, r = r * 4, base = base, sq = p and soft(p, base, r), hit = -9, top = base.Position.Y + r * 0.62 * 4 })
	end
	table.insert(ticks, function(t)
		local c = me.Character
		local h = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		for _, q in L do
			if h and hum and t - q.hit > 0.3 then
				local d = h.Position - q.base.Position
				local feet = h.Position.Y - hum.HipHeight - h.Size.Y / 2
				if d.X * d.X + d.Z * d.Z < q.r * q.r * 0.8 and feet < q.top + 0.5 and feet > q.base.Position.Y - 1 and h.AssemblyLinearVelocity.Y < 6 then
					q.hit = t
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
					h.AssemblyLinearVelocity = Vector3.new(h.AssemblyLinearVelocity.X, 92, h.AssemblyLinearVelocity.Z)
					if UI.sound then UI.sound("boing") end
				end
			end
			if q.sq then
				local u = t - q.hit
				q.sq(if u < 1.4 then 1 - 0.55 * exp(-u * 4.5) * cos(u * 17) else 1 + 0.012 * sin(t * 2 + q.r))
			end
		end
	end)
end

-- ── 물건 줄: 창고에서 나와 배달함으로 폴짝 ──
local function conveyor()
	local C = { "#d9a56b", "#c89058", "#e2b47c", "#cf9a62" }
	local L = {}
	local z0, z1 = -20.6, -14.75
	for i = 1, 5 do
		local w, h, d = 0.55 + rnd() * 0.45, 0.42 + rnd() * 0.35, 0.5 + rnd() * 0.3
		L[i] = { mv = parcel(root, CFrame.new(0, -500, 0), w, h, d, C[i % 4 + 1]), h = h, yaw = (rnd() - 0.5) * 0.3 }
	end
	table.insert(ticks, function(t)
		for i, q in L do
			local u = (t * 0.115 + i / 5) % 1
			local k = u / 0.86
			if k < 1 then q.mv(CFrame.new(0, (0.56 + q.h / 2) * 4 + sin(t * 23 + i) * 0.02, (z0 + (z1 - z0) * k) * 4) * CFrame.Angles(0, q.yaw, 0))
			else
				local s = (u - 0.86) / 0.14
				q.mv(CFrame.new(0, (0.56 + q.h / 2 + 1.5 * s * (1 - s) * 1.6 - 0.9 * s * s) * 4, (z1 + 1.15 * s) * 4) * CFrame.Angles(s * 1.4, q.yaw, 0))
			end
		end
	end)
end

-- ── 물결 타는 배, 번갈아 켜지는 전구, 갈매기, 꽃잎 ──
local function sway()
	local b = lobby:FindFirstChild("Boat")
	if b then
		local L, o = {}, CFrame.new(-4.6 * 4, -8, 38.4 * 4)
		for _, p in b:GetChildren() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				table.insert(L, { p, o:ToObjectSpace(p.CFrame) })
			end
		end
		table.insert(ticks, function(t)
			local at = o * CFrame.new(0, 0.35 * sin(t * 1.1), 0) * CFrame.Angles(0.02 * sin(t * 0.9 + 1), 0.015 * sin(t * 0.4), 0.035 * sin(t * 1.25))
			for _, q in L do W.move(q[1], at * q[2]) end
		end)
	end
	local A, B = lobby:FindFirstChild("BulbA"), lobby:FindFirstChild("BulbB")
	if A and B then
		local on, off, was = hex("#fff3c4"), hex("#a8691c"), nil
		table.insert(ticks, function(t)
			local k = floor(t * 1.7) % 2
			if k == was then return end
			was = k
			for i, f in { A, B } do
				local lit = (i - 1) == k
				for _, p in f:GetChildren() do p.Color, p.Material = if lit then on else off, if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic end
			end
		end)
	end
end
local function petals()
	local p = W.part(root, Vector3.new(150, 1, 150), "#ffffff", nil, { t = 1, noshadow = true, cf = CFrame.new(0, 34, -10) })
	Fx.emitter(p, { Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = true, EmissionDirection = Enum.NormalId.Bottom, Rate = 7, Lifetime = NumberRange.new(9, 12), Speed = NumberRange.new(2.5, 4), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0.5, 0, 0.3), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), Size = ns({ 0, 0.34, 0.1 }, { 1, 0.3 }), Squash = ns({ 0, -0.6, 0.4 }, { 0.5, 0.5, 0.4 }, { 1, -0.6, 0.4 }), Transparency = ns({ 0, 1 }, { 0.06, 0 }, { 0.92, 0 }, { 1, 1 }), Color = ColorSequence.new(hex("#ffd0de"), hex("#ffb0c8")), LightInfluence = 1 })
end

function Plaza.setProfile(d)
	Plaza.profile = d
	if Plaza.prices then Plaza.prices() end
end
function Plaza.start()
	lobby = workspace:WaitForChild("World"):WaitForChild("Lobby")
	root = Instance.new("Folder")
	root.Name = "Plaza"
	root.Parent = workspace
	Plaza.on = true
	W.O = Vector3.zero
	task.spawn(function()
		for _, z in CollectionService:GetTagged("ContestGate") do contestGate(z.CFrame) task.wait() end
		shop()
		local s = lobby:WaitForChild("HQ"):WaitForChild("Statue").CFrame
		local p = jelly(root, S1, "들기", s, 2.5, LIFT)
		local sq = p and soft(p, s, 2.5)
		local box = parcel(root, s, 2.5, 1.5, 1.7)
		table.insert(ticks, function(t)
			local b = 0.02 * sin(t * 2.4)
			if sq then sq(1 + b) end
			box(s * CFrame.new(0, 1.58 * 4 * 2.5 * (1 + b) + 3.0, 0.9) * CFrame.Angles(0, 0, 0.02 * sin(t * 1.2)))
		end)
		for _, z in CollectionService:GetTagged("Podium") do podium(z.CFrame) end
		festival()
		depot()
		bounces()
		conveyor()
		sway()
		local L = {}
		for i = 1, 5 do L[i] = { x = (i - 3) * 24, y = 62 + i * 9, z = -30 + i * 20, r = 90 + i * 22, v = 0.16 - i * 0.012, p = i * 2.2, s = 1.5 } end
		local fly = Birds.flock(root, L)
		if fly then table.insert(ticks, fly) end
		petals()
		table.insert(ticks, petStep)
		workspace:SetAttribute("Plaza", true)
	end)
end
-- 배달 중에는 통째로 치워 둔다
function Plaza.show(on: boolean)
	Plaza.on = on
	if root then root.Parent = if on then workspace else nil end
end
function Plaza.frame(dt)
	if not Plaza.on or not root then return end
	Plaza.t = (Plaza.t or 0) + dt
	for _, f in ticks do f(Plaza.t, dt) end
	W.flush()
end
return Plaza
