--!nonstrict
--!native
-- 잔치 장식: 만국기, 춤추는 풍선 인형, 애드벌룬. 광장과 경주 코스가 같이 쓴다. (자리는 미터)
local Cl = script.Parent.Parent
local W, UI = require(Cl.view.W), require(Cl.ui.UI)
local K = require(script.Parent.Kit)
local create, mag, norm, cross = vector.create, vector.magnitude, vector.normalize, vector.cross
local sin, cos, pi, floor, max, min, sqrt = math.sin, math.cos, math.pi, math.floor, math.max, math.min, math.sqrt
local A, V3 = CFrame.Angles, Vector3.new
local TAU = pi * 2
local Deco = {}

-- ── 만국기 한 줄 ── 줄을 축으로 한꺼번에 흔들린다
local FLAG = { "#f23a36", "#ffc928", "#2472dc", "#2fae62", "#ffffff", "#ff7cab", "#7d5cff" }
function Deco.flags(par, a, b, seed: number, pause)
	local d = mag(b - a)
	local x = (b - a) / d
	local z = norm(cross(x, create(0, 1, 0)))
	local y = cross(z, x)
	local n = max(3, floor(d / 0.62 + 0.5))
	local k = K.new()
	k:pen("mat")
	local function at(u) return create((u - 0.5) * d, -sin(u * pi) * d * 0.055, 0) end
	k:grid(3, 16, function(i, j) local t = i / 3 * TAU return at(j / 16) + create(0, cos(t) * 0.014, sin(t) * 0.014), create(0, cos(t), sin(t)), K.C("#f4efe4") end)
	for i = 0, n - 1 do
		local p, q = at((i + 0.18) / n), at((i + 0.82) / n)
		local m = (p + q) / 2
		local c = K.C(FLAG[(i + seed) % 7 + 1])
		local sw = 0.1 * sin(i * 2.1)
		for sd = -1, 1, 2 do
			local nn = norm(create(0.25 * sin(i * 1.7), 0.1, sd))
			local A1, A2, A3 = k:v(p, nn, c), k:v(q, nn, c), k:v(m + create(sw * 0.4, -0.46, sw), nn, K.shade(c, 0.92))
			if sd > 0 then k.b:tri(A1, A3, A2) else k.b:tri(A1, A2, A3) end
		end
	end
	local R = k:bake("flags", pause)
	if not R then return nil end
	local m = (a + b) / 2
	local base = CFrame.fromMatrix(W.pos(m), V3(x.x, x.y, x.z), V3(y.x, y.y, y.z), V3(z.x, z.y, z.z))
	R[1][1].CFrame = base * R[1][2]
	R[1][1].CastShadow = false -- 얇은 깃발의 그림자는 바닥에 톱니처럼 깨져 보인다
	R[1][1].Parent = par
	return { p = R[1][1], cf = base, off = R[1][2], k = seed * 1.3 }
end
function Deco.wave(L, T)
	for _, q in L do W.move(q.p, q.cf * A(0.22 * sin(T * 3.1 + q.k) + 0.1 * sin(T * 5.3 + q.k * 2), 0, 0) * q.off) end
end

-- ── 풍선 인형 ── 바람이 아래에서 위로 훑고 지나간다
local NS, H0, H1 = 9, 0.34, 4.34
local function sway(h, t)
	local k = h * h * 0.036 / (1 + h * 0.03)
	local x, z = sin(t - h * 0.75) * k + sin(t * 1.7 - h * 1.5) * k * 0.55, cos(t * 0.8 - h * 0.6) * k * 0.75
	return create(x, h * (1 - 0.05 * (0.5 + 0.5 * sin(t * 2 - h))) - (x * x + z * z) * 0.17 / max(h, 0.6), z)
end
local function dancerKit(a, b)
	local L = {}
	local HH, B0 = 4.7, 0.34
	local function rad(h)
		local d, q = HH - h, 0.36
		return B0 * (1 - 0.1 * h / HH) * (if d < q then sqrt(max(0, 1 - ((q - d) / q) ^ 2)) else 1)
	end
	for i = 1, NS do
		local k = K.new()
		k:pen("vinyl")
		local y0, y1 = H0 + (H1 - H0) * (i - 1) / NS, H0 + (H1 - H0) * i / NS
		local m = (y0 + y1) / 2
		local R = {}
		local function row(h, r, c, mm) table.insert(R, { r, h - m, nil, nil, mm or 1, c }) end
		local function col(h) return if h > 3.46 and h < 4.22 then K.C("#fff6e2") else K.C(a) end
		-- 위아래로 조금 물려서 꺾여도 틈이 없다
		row(y0 - 0.1, rad(y0) * 0.9, col(y0))
		for q = 0, 6 do local h = y0 + (y1 - y0) * q / 6 row(h, rad(h), col(h)) end
		if i == NS then for q = 1, 7 do local h = y1 + (HH - y1) * sin(q / 7 * pi / 2) row(h, max(0.002, rad(h)), K.C(a)) end else row(y1 + 0.1, rad(y1) * 0.9, col(y1)) end
		k:turn(R, (function() local C = {} for q = 0, 20 do C[q + 1] = { q / 20 * TAU, K.C(a), 1 } end return C end)())
		for _, h in { 3.46, 4.22 } do
			if h > y0 and h <= y1 then
				k:lathe({ { rad(h), h - m - 0.05 }, { rad(h) + 0.03, h - m - 0.03 }, { rad(h) + 0.03, h - m + 0.03 }, { rad(h), h - m + 0.05 } }, 20, b)
			end
		end
		if y0 < 4.06 and y1 > 3.7 then -- 얼굴
			local function on(x, h)
				local r = rad(h) + 0.014
				return create(sin(x / r) * r, h - m, -cos(x / r) * r), create(sin(x / r), 0, -cos(x / r))
			end
			local function blob(x, h, rx, ry, c)
				if h < y0 or h >= y1 then return end
				k:grid(14, 2, function(q, j) local t, u = q / 14 * TAU, j / 2 local p, n = on(x + cos(t) * rx * u, h + sin(t) * ry * u) return p, n, K.C(c) end)
			end
			for e = -1, 1, 2 do
				blob(e * 0.115, 3.98, 0.056, 0.082, "#0b0810")
				blob(e * 0.215, 3.83, 0.045, 0.032, "#ff9a8c")
			end
			if 3.75 >= y0 and 3.75 < y1 then k:grid(14, 1, function(q, j) local t = pi * (1.08 + 0.84 * q / 14) local r = 0.135 + (j - 0.5) * 0.042 * sin(pi * (0.12 + 0.76 * q / 14)) local p, n = on(cos(t) * r, 3.83 + sin(t) * r) return p, n, K.C("#0b0810") end) end
		end
		L[i] = k
	end
	local function tassel(k, o, d, l, w)
		local q = norm(d)
		local s = create(q.z, 0, -q.x)
		s = if mag(s) < 0.05 then create(1, 0, 0) else norm(s)
		local n = cross(s, q)
		for sd = -1, 1, 2 do
			k:grid(1, 6, function(u, v)
				local g = v / 6 * l
				return o + q * g + create(0, -0.34 * g * g, 0) + s * ((u - 0.5) * w * (1 - 0.35 * v / 6)) + n * (sd * 0.003), n * sd, K.C(b)
			end)
		end
	end
	for e = -1, 1, 2 do
		local k = K.new()
		k:pen("vinyl")
		local pts = {}
		for i = 0, 6 do local t = i / 6 pts[i + 1] = create(e * (0.1 + 1.26 * t), 0.02 + 0.3 * t + 0.62 * t * t, 0) end
		local at, len = K.curve(pts, 4)
		k:grid(14, 14, function(i, j)
			local u = min(1, j / 11)
			local c = if j > 11 then (j - 11) / 3 * pi / 2 else 0
			local p, t = at(u * len)
			local r0 = 0.155 * (1 - 0.22 * u)
			local nn = create(-t.y, t.x, 0)
			local d = nn * cos(i / 14 * TAU) + create(0, 0, sin(i / 14 * TAU))
			return p + t * (sin(c) * r0 * 0.8) + d * (r0 * cos(c)), norm(d * cos(c) + t * sin(c) + d * 0.01), K.C(a)
		end)
		local p, t = at(len)
		for q = 0, 5 do
			local w = q / 6 * TAU + 0.3
			local d = create(-t.y, t.x, 0) * cos(w) + create(0, 0, sin(w))
			tassel(k, p + t * 0.05 + d * 0.05, t + d * 0.62, 0.46, 0.085)
		end
		table.insert(L, k)
	end
	local k = K.new()
	k:pen("vinyl")
	for q = 0, 8 do
		local w, r = q / 9 * TAU + 0.2, if q % 2 == 1 then 0.75 else 0.42
		tassel(k, create(cos(w) * 0.05, -0.015, sin(w) * 0.05), create(cos(w) * r, 1, sin(w) * r), if q % 2 == 1 then 0.52 else 0.62, 0.095)
	end
	table.insert(L, k)
	return L
end
local made = {}
function Deco.dancer(par, base: CFrame, a: string, b: string, seed: number, pause)
	local L = made[a]
	if not L then
		L = {}
		for i, k in dancerKit(a, b) do
			local R = k:bake("dancer", pause)
			if not R then return nil end
			L[i] = R[1]
		end
		made[a] = L
	end
	local o = { base = base, seed = seed * 5, L = {} }
	for i, e in L do
		local p = e[1]:Clone()
		p.Parent = par
		o.L[i] = { p, e[2], p.Size }
	end
	return o
end
function Deco.dance(d, T)
	local t = T * 3.4 + d.seed
	local p0 = sway(H0, t)
	for i = 1, NS do
		local h1 = H0 + (H1 - H0) * i / NS
		local p1 = sway(h1, t)
		local y = norm(p1 - p0)
		local x = norm(cross(y, create(0, 0, 1)))
		local z = cross(x, y)
		local m = (p0 + p1) * 2
		local cf = CFrame.fromMatrix(V3(m.x, m.y, m.z), V3(x.x, x.y, x.z), V3(y.x, y.y, y.z), V3(z.x, z.y, z.z))
		W.move(d.L[i][1], d.base * cf * d.L[i][2])
		if i == 7 then
			for e = 1, 2 do
				local g = if e == 1 then -1 else 1
				W.move(d.L[NS + e][1], d.base * cf * CFrame.new(0, 0.1, 0) * A(0.25 * sin(T * 5.1 + d.seed + e * 2), 0.3 * sin(T * 3.7 + d.seed + e), g * (0.1 + 0.42 * sin(T * 7.4 + d.seed + g * 1.1))) * d.L[NS + e][2])
			end
		elseif i == NS then
			W.move(d.L[NS + 3][1], d.base * cf * CFrame.new(0, (4.7 - (H1 - (H1 - H0) / NS / 2)) * 4 - 0.1, 0) * A(0.3 * sin(T * 8 + d.seed), 0, 0.3 * cos(T * 6.3 + d.seed)) * d.L[NS + 3][2])
		end
		p0 = p1
	end
end

-- ── 애드벌룬 ── 줄에 매인 줄무늬 풍선 아래로 세로 글씨 천이 늘어진다
local BR = 1.55
local function balloonKit(a, b)
	local k = K.new()
	k:pen("vinyl")
	local R = {}
	for i = 0, 26 do -- 아래가 살짝 뾰족한 공
		local t = pi * i / 26
		local y, r = -cos(t), sin(t)
		R[i + 1] = { max(0.002, r * BR * (1 - 0.10 * max(0, -y) ^ 2)), y * BR * (if y < 0 then 1.12 else 0.98), nil, nil, 1 }
	end
	k:lathe(R, 48, a, b, 12)
	for _, q in { { 0.34, -1.68, 0.05 }, { 0.20, -1.86, 0.045 } } do -- 아래 고리
		local L = {}
		for j = 0, 10 do local t = j / 10 * TAU L[j + 1] = { q[1] + q[3] * cos(t), q[2] + q[3] * sin(t), cos(t), sin(t) } end
		k:lathe(L, 24, "#f4efe4")
	end
	k:at(CFrame.new(0, BR * 0.97, 0), function() k:ball(0.13, 12, "#ffc928") end)
	return k
end
local function cloth(par, w, h, text, bg, fg)
	local p = W.part(par, V3(w * 4, h * 4, 0.12), bg, "Fabric", {})
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = f, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0.9, 900
		local L = {}
		for _, c in utf8.codes(text) do table.insert(L, utf8.char(c)) end
		for i, c in L do
			UI.disp(c, w * 4 * 24 * 0.80, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, (i - 0.5) / #L), Size = UDim2.fromScale(1, 1 / #L), TextColor3 = K.C(fg), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false, Parent = g })
		end
		g.Parent = p
	end
	return p
end
function Deco.balloon(par, at, rope: number, text: string, a: string, b: string, seed: number, pause)
	local R = balloonKit(a, b):bake("adballoon", pause)
	local o = { at = at, seed = seed, rope = rope, h = 5.4, text = cloth(par, 1.3, 5.4, text, "#fffaf0", a) }
	if R then
		o.p, o.off = R[1][1], R[1][2]
		o.p.Parent = par
	else
		o.p, o.off = W.part(par, Vector3.one * BR * 8, a, nil, { shape = "Ball" }), CFrame.identity
	end
	o.bars = { W.part(par, V3(5.7, 0.28, 0.28), "#ffc928", nil, {}), W.part(par, V3(5.7, 0.28, 0.28), "#ffc928", nil, {}) }
	o.line = W.part(par, V3(0.12, 1, 0.12), "#e9e2d2", nil, { noshadow = true })
	o.top = W.part(par, V3(0.12, 1, 0.12), "#e9e2d2", nil, { noshadow = true })
	return o
end
local function between(p, a: Vector3, b: Vector3)
	local d = (b - a).Magnitude
	if math.abs(p.Size.Y - d) > 0.05 then p.Size = V3(0.12, d, 0.12) end
	W.move(p, CFrame.lookAt((a + b) / 2, b, V3(0, 0, 1)) * A(pi / 2, 0, 0))
end
function Deco.drift(o, T)
	local k, root = o.seed * 2.1, W.pos(o.at)
	local lean = A(0.035 * sin(T * 0.5 + k) + 0.02, 0, 0.045 * sin(T * 0.37 + k * 1.7))
	local y0 = o.rope * 4
	local base = CFrame.new(root) * lean * A(0, 0.10 * sin(T * 0.31 + k), 0)
	local mid = base * CFrame.new(0, y0 + o.h * 2, 0) * A(0.03 * sin(T * 1.3 + k), 0, 0.02 * sin(T * 1.1 + k))
	W.move(o.text, mid)
	W.move(o.bars[1], mid * CFrame.new(0, o.h * 2, 0))
	W.move(o.bars[2], mid * CFrame.new(0, -o.h * 2, 0))
	local top = base * CFrame.new(0, y0 + o.h * 4 + 9.6 + 0.3 * sin(T * 0.9 + k), 0) * A(0.05 * sin(T * 0.8 + k), 0.4 * sin(T * 0.16 + k), 0.05 * sin(T * 0.7 + k * 1.3))
	W.move(o.p, top * o.off)
	between(o.line, root, (mid * CFrame.new(0, -o.h * 2, 0)).Position)
	between(o.top, (mid * CFrame.new(0, o.h * 2, 0)).Position, (top * CFrame.new(0, -7.4, 0)).Position)
end
return Deco
