--!nonstrict
--!native
--!optimize 2
-- 배달 물건 빚기. 발밑이 y=0, 앞이 +z. 단위는 미터.
-- 여섯 가지는 미리 뽑아 둔 모형을 줄여 쓰고, 열네 가지는 여기서 점토처럼 빚는다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sdf, Model = require(Shared.Sdf), require(Shared.Model)
local K = require(script.Parent.Kit)
local create, norm, cross, dot, mag = vector.create, vector.normalize, vector.cross, vector.dot, vector.magnitude
local sin, cos, pi, abs, min, max, sqrt, floor, clamp, atan2, exp = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.sqrt, math.floor, math.clamp, math.atan2, math.exp
local ell, cone, smin, smax, ball = Sdf.ell, Sdf.cone, Sdf.smin, Sdf.smax, Sdf.ball
local C, A = K.C, CFrame.Angles
local function P(x, y, z) return CFrame.new(x, y, z) end
local function fr(x) return x - floor(x) end
local function sst(a, b, x) x = clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end
local T = {}
-- k: 크기, at: 머리에 닿는 자리(모양 좌표), c: 굴러다닐 때의 가운데, lay: 눕는 물건, back: 뒤를 본다
T.FIT = {
	giraffe = { k = 0.29, at = create(0, 0, -0.05), c = create(0, 2.2, 0.05), lay = true, bend = true }, cake = { k = 0.42, at = vector.zero, c = create(0, 0.95, 0) }, sloth = { k = 0.41, at = create(0, 0.02, 0.1), c = create(0, 1, 0.1), back = true, bend = true },
	fridge = { k = 0.43, at = create(0, 0, -0.06), c = create(0, 1.13, -0.06) }, fish = { k = 0.42, at = create(0, 0.03, -0.2), c = create(0, 0.6, -0.2), bend = true }, glass = { k = 0.43, at = vector.zero, c = create(0, 1.05, 0) },
	cactus = { bend = true }, icecream = { bend = true }, octopus = { bend = true }, bear = { bend = true }, guitar = { c = create(0, 0.66, 0) },
}
-- 인 손의 자리 { 높이, 반폭 }
T.HOLD = {
	giraffe = { 0.115, 0.40 }, cake = { 0.44, 0.10 }, sloth = { 0.34, 0.30 }, fridge = { 0.33, 0.34 }, fish = { 0.185, 0.20 }, glass = { 0.185, 0.48 }, duck = { 0.22, 0.33 }, cactus = { 0.17, 0.25 }, piano = { 0.26, 0.47 }, snowman = { 0.26, 0.36 },
	octopus = { 0.13, 0.44 }, rocket = { 0.34, 0.24 }, guitar = { 0.26, 0.34 }, tv = { 0.34, 0.45 }, melon = { 0.36, 0.40 }, teapot = { 0.24, 0.36 }, bear = { 0.28, 0.30 }, jar = { 0.38, 0.41 }, icecream = { 0.30, 0.22 }, robot = { 0.36, 0.31 },
}
-- 이름표가 뜰 높이
T.TALL = { giraffe = 2.1, cake = 1.5, sloth = 1.45, fridge = 1.55, fish = 1.1, glass = 1.5, duck = 1.4, cactus = 1.6, piano = 1.5, snowman = 1.65, octopus = 1.35, rocket = 1.75, guitar = 1.85, tv = 1.6, melon = 1.35, teapot = 1.4, bear = 1.5, jar = 1.45, icecream = 1.75, robot = 1.6 }

-- 반짝이는 눈 하나: 볼록한 검은 알 + 흰 점 둘
local function eye(k, x, y, z, r, tall, dir)
	dir = norm(dir or create(x * 0.5, 0, 1))
	local cf = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x + dir.x, y + dir.y, z + dir.z)) * A(0, pi, 0)
	k:at(cf, function()
		k:egg(create(r, r * (tall or 1.3), r * 0.55), 14, "#1a1016")
		k:at(P(-r * 0.28, r * 0.45, r * 0.42), function() k:egg(create(r * 0.32, r * 0.36, r * 0.16), 8, "#ffffff") end)
		k:at(P(r * 0.3, -r * 0.45, r * 0.42), function() k:egg(create(r * 0.17, r * 0.18, r * 0.1), 7, "#ffffff") end)
	end)
end
-- 웃는 입: 표면 함수 f(x, y) → z 위를 따라가는 가는 관
local function smile(k, f, w, y, d, r, col)
	local L = {}
	for i = 0, 8 do
		local u = i / 4 - 1
		local yy = y + d * u * u
		L[i + 1] = create(u * w, yy, f(u * w, yy) + r * 0.3)
	end
	k:tub(L, r, 6, col or "#1a1016", { dome = 0.9 })
end
local function onto(f, x, y, z0) -- 앞(z)에서 쏘아 표면을 찾는다
	local p = create(x, y, z0 or 0.8)
	for _ = 1, 50 do
		local d = f(p)
		if d < 0.0005 then break end
		p -= create(0, 0, d * 0.85)
	end
	return p.z
end

local M = {}
-- ── 고무 오리 ──
function M.duck(k)
	k:pen("vinyl")
	local function f(p)
		local q = create(abs(p.x), p.y, p.z)
		local d = ell(p, create(0, 0.235, -0.03), create(0.285, 0.232, 0.345))
		d = smin(d, ell(p, create(0, 0.36, -0.34), create(0.11, 0.07, 0.15)), 0.17) -- 치켜든 꼬리
		d = smin(d, ell(p, create(0, 0.545, 0.14), create(0.205, 0.2, 0.2)), 0.075)
		d = smin(d, ell(q, create(0.262, 0.265, -0.07), create(0.062, 0.115, 0.19)), 0.03) -- 날개
		d = smin(d, ell(q, create(0.262, 0.33, -0.23), create(0.045, 0.05, 0.085)), 0.05)
		return smax(d, 0.012 - p.y, 0.05)
	end
	local y1, y2, ch = C("#ffd21f"), C("#ffb300"), C("#ff8f5a")
	k:sdf(f, create(-0.36, -0.04, -0.52), create(0.36, 0.80, 0.40), 0.029, function(p, n)
		local c = y1:Lerp(y2, clamp(0.55 - n.y * 0.5, 0, 1) * 0.5)
		return c:Lerp(ch, 0.5 * exp(-((abs(p.x) - 0.135) ^ 2 + (p.y - 0.50) ^ 2) / 0.0016) * (if p.z > 0.2 then 1 else 0))
	end)
	local o1, o2 = C("#ff7a14"), C("#e85a00")
	k:sdf(function(p) -- 부리: 위아래 두 쪽
		local a = ell(p, create(0, 0.545 + 0.5 * max(0, p.z - 0.36) ^ 1.2, 0.335), create(0.092, 0.030, 0.100))
		return smin(a, ell(p, create(0, 0.503, 0.318), create(0.072, 0.022, 0.075)), 0.012)
	end, create(-0.13, 0.44, 0.2), create(0.13, 0.66, 0.47), 0.014, function(p, n) return if p.y < 0.520 then o2 else o1:Lerp(o2, clamp(-n.y, 0, 1)) end)
	for s = -1, 1, 2 do eye(k, 0.092 * s, 0.60, 0.315, 0.030, 1.35, create(0.35 * s, 0.1, 1)) end
end
-- ── 선인장 화분 ──
function M.cactus(k)
	k:pen("mat")
	local pot, dark = C("#d8683a"), C("#a8431e")
	k:lathe(K.soft({ { 0.001, 0 }, { 0.15, 0 }, { 0.168, 0.02 }, { 0.20, 0.19 }, { 0.205, 0.20 } }, 3), 28, pot)
	k:lathe({ { 0.204, 0.195, 0.2, -1 }, { 0.232, 0.2, 0.5, -0.8 }, { 0.242, 0.215, 1, 0 }, { 0.244, 0.265, 1, 0 }, { 0.236, 0.282, 0.6, 0.8 }, { 0.218, 0.286, 0, 1 }, { 0.205, 0.278, -0.7, 0.7 }, { 0.2, 0.245, -1, 0 } }, 32, C("#e57a48"))
	k:lathe({ { 0.202, 0.25, 0, 1 }, { 0.1, 0.262, 0.1, 1 }, { 0.001, 0.266, 0, 1 } }, 20, C("#5a3722"))
	local R = Random.new(4)
	for _ = 1, 9 do
		local a, r = R:NextNumber() * 2 * pi, 0.13 + 0.05 * R:NextNumber()
		k:at(P(cos(a) * r, 0.262, sin(a) * r), function() k:egg(create(0.018, 0.013, 0.016), 7, if R:NextNumber() > 0.5 then "#efe6d6" else "#b9a990") end)
	end
	k:at(P(0, 0.12, 0), function() -- 화분에 두른 하늘빛 줄
		k:lathe({ { 0.186, -0.022, 1, 0 }, { 0.1925, 0.022, 1, 0 } }, 28, C("#fff0dc"))
	end)
	k:pen("foam")
	local g1, g2 = C("#2fa35a"), C("#136b3c")
	-- 골이 진 기둥: 가운데 선을 따라 잡아 늘인 별 모양
	local function rib(pts, r0, n, seg)
		local at, len = K.curve(pts, 8)
		local J = floor(len / 0.032) + 6
		local u = create(1, 0, 0.01)
		local X = {}
		for j = 0, J do
			local s = len * j / J
			local p, t = at(s)
			if abs(dot(u, t)) > 0.95 then u = create(0, 0, 1) end
			u = norm(u - t * dot(u, t))
			local e = min(1, (len - s) / (r0 * 0.95))
			local b = min(1, s / (r0 * 0.5) + 0.62)
			X[j] = { p, u, cross(t, u), r0 * sqrt(max(0, 1 - (1 - e) ^ 2)) * min(1, b) * (1 + 0.06 * sin(s * 9)), t, (1 - e) }
		end
		k:grid(seg, J, function(i, j)
			local x = X[j]
			local a = i / seg * 2 * pi
			local w = 0.5 + 0.5 * cos(a * n)
			local q = x[4] * (0.84 + 0.16 * w ^ 0.7)
			local d = x[2] * cos(a) + x[3] * sin(a)
			local side = (x[2] * -sin(a) + x[3] * cos(a)) * (sin(a * n) * 0.55)
			return x[1] + d * q, norm(d + side + x[5] * (x[6] * 1.5)), g2:Lerp(g1, 0.15 + 0.85 * w)
		end)
		-- 가시: 능선을 따라 난 흰 별
		local T0 = {}
		for j = 2, J - 2, 2 do
			for m = 0, n - 1 do
				local a = m / n * 2 * pi
				local x = X[j]
				local d = x[2] * cos(a) + x[3] * sin(a)
				table.insert(T0, { x[1] + d * (x[4] + 0.001), d, x[5] })
			end
		end
		return T0
	end
	local S = rib({ create(0, 0.24, 0), create(0.006, 0.5, 0), create(0, 0.78, 0), create(-0.01, 1.04, 0) }, 0.148, 9, 72)
	local S2 = rib({ create(0.10, 0.52, 0.0), create(0.235, 0.535, 0.01), create(0.285, 0.62, 0.01), create(0.285, 0.83, 0.0) }, 0.072, 7, 42)
	local S3 = rib({ create(-0.10, 0.62, 0.0), create(-0.215, 0.635, 0.01), create(-0.262, 0.71, 0.01), create(-0.262, 0.87, 0.0) }, 0.066, 7, 42)
	local W1 = C("#fffbe6")
	for _, L in { S, S2, S3 } do
		for _, q in L do
			local p, d, t = q[1], q[2], q[3]
			local sd = cross(d, t)
			for _, v in { { 0.5, 0.25 }, { -0.5, 0.25 }, { 0, 0.55 } } do
				local e = norm(d + sd * v[1] + t * v[2])
				local w = norm(cross(e, d + create(0.01, 0.02, 0.03))) * 0.0028
				local b = k.b
				local i1, i2, i3 = k:v(p - w, d, W1), k:v(p + w, d, W1), k:v(p + e * 0.03, d, W1)
				b:tri(i1, i2, i3) b:tri(i1, i3, i2)
			end
		end
	end
	-- 꽃
	k:at(P(0.0, 1.035, 0.01) * A(0.2, 0, 0.12), function()
		for i = 0, 7 do
			k:at(A(0, i / 8 * 2 * pi, 0) * P(0, 0.012, 0.052) * A(-0.55, 0, 0), function() k:egg(create(0.030, 0.011, 0.055), 10, function(d) return C("#ff5fa2"):Lerp(C("#ffd0e4"), clamp(-d.z * 0.5 + 0.4, 0, 1)) end) end)
		end
		k:at(P(0, 0.028, 0), function() k:egg(create(0.026, 0.018, 0.026), 10, "#ffd02e") end)
	end)
end
-- 눌러 늘인 판: 윤곽(반시계)과 둥근 모서리
local function slab(k, out, h, r, col, top)
	col = C(col)
	local N = #out
	local cx, cy = 0, 0
	for _, q in out do cx += q[1] / N cy += q[2] / N end
	local nn = {}
	for i = 1, N do
		local a, b = out[(i - 2) % N + 1], out[i % N + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local l = sqrt(dx * dx + dy * dy)
		nn[i] = { dy / l, -dx / l }
	end
	local R = {}
	for _, e in { { -h / 2, 0, -1 }, { -h / 2, 0.5, -0.87 }, { -h / 2, 1, 0 }, { h / 2, 1, 0 }, { h / 2, 0.5, 0.87 }, { h / 2, 0, 1 } } do table.insert(R, e) end
	k:grid(N, #R - 1, function(i, j)
		local q, n, e = out[i % N + 1], nn[i % N + 1], R[j + 1]
		local ny = e[3]
		local ins = r * (1 - sqrt(max(0, 1 - ny * ny)))
		local y = e[1] - (if e[1] < 0 then -1 else 1) * r + ny * r
		return create(q[1] - n[1] * ins, y, q[2] - n[2] * ins), norm(create(n[1] * sqrt(max(0, 1 - ny * ny)), ny, n[2] * sqrt(max(0, 1 - ny * ny)))), col
	end)
	for s = -1, 1, 2 do
		if s > 0 and top == false then continue end
		local tc = if s > 0 and top then C(top) else col
		local b = k.b
		local m = k:v(create(cx, h / 2 * s, cy), create(0, s, 0), tc)
		local I = {}
		for i = 1, N do I[i] = k:v(create(out[i][1] - nn[i][1] * r, h / 2 * s, out[i][2] - nn[i][2] * r), create(0, s, 0), tc) end
		for i = 1, N do
			local z = i % N + 1
			if s > 0 then b:tri(m, I[z], I[i]) else b:tri(m, I[i], I[z]) end
		end
	end
end
local function spline(pts, n) -- 닫힌 매끈한 윤곽
	local o, N = {}, #pts
	for i = 1, N do
		local a, b, c, d = pts[(i - 2) % N + 1], pts[i], pts[i % N + 1], pts[(i + 1) % N + 1]
		for j = 0, n - 1 do
			local t = j / n
			local function q(e) return 0.5 * (2 * b[e] + (c[e] - a[e]) * t + (2 * a[e] - 5 * b[e] + 4 * c[e] - d[e]) * t * t + (3 * b[e] - a[e] - 3 * c[e] + d[e]) * t * t * t) end
			table.insert(o, { q(1), q(2) })
		end
	end
	return o
end
-- ── 그랜드 피아노 ──
function M.piano(k)
	local BLK, GOLD = C("#c4172c"), C("#ffc845") -- 새빨간 옻칠
	k:pen("vinyl")
	local out = spline({ { 0.44, 0.27 }, { 0.44, 0.10 }, { 0.43, -0.06 }, { 0.32, -0.16 }, { 0.16, -0.23 }, { 0.05, -0.36 }, { -0.14, -0.43 }, { -0.33, -0.40 }, { -0.43, -0.28 }, { -0.44, -0.05 }, { -0.44, 0.15 }, { -0.44, 0.27 }, { -0.2, 0.275 }, { 0.2, 0.275 } }, 4)
	local ccw = {}
	for i = #out, 1, -1 do table.insert(ccw, out[i]) end
	out = ccw
	k:at(P(0, 0.40, 0), function() slab(k, out, 0.15, 0.022, BLK, "#e0a458") end)
	-- 안쪽 철판과 현
	local inn = {}
	for i, q in out do inn[i] = { q[1] * 0.88 - 0.004, q[2] * 0.86 - 0.02 } end
	k:pen("gold")
	k:at(P(0, 0.472, 0), function() slab(k, inn, 0.012, 0.004, "#e9ad3a") end)
	k:pen("metal")
	for i = 0, 10 do
		local x = -0.33 + i * 0.055
		local z1 = 0.13
		local z0 = if x < -0.1 then -0.30 elseif x < 0.1 then -0.30 + (x + 0.1) * 0.6 else -0.17 + (x - 0.1) * 0.5
		k:tub({ create(x, 0.484, z1), create(x * 0.94, 0.484, z0) }, 0.0028, 4, "#f4f0e2")
	end
	-- 뚜껑: 왼쪽 모서리를 축으로 열려 있다
	k:pen("vinyl")
	local lid = {}
	for i, q in out do lid[i] = { (q[1] + 0.44) * 1.0, min(q[2], 0.12) } end
	k:at(P(-0.44, 0.485, 0) * A(0, 0, 0.80), function() slab(k, lid, 0.022, 0.009, BLK) end)
	k:tub({ create(0.29, 0.48, 0.02), create(0.02, 0.945, 0.0) }, 0.009, 6, "#3a1014")
	-- 건반
	k:at(P(0, 0.375, 0.335), function() k:box(0.88, 0.085, 0.15, 0.018, BLK) end)
	for s = -1, 1, 2 do k:at(P(0.425 * s, 0.425, 0.325), function() k:box(0.055, 0.10, 0.17, 0.02, BLK) end) end
	k:pen("mat")
	for i = 0, 13 do k:at(P(-0.364 + i * 0.056, 0.424, 0.345), function() k:box(0.052, 0.022, 0.118, 0.005, "#fffaf0") end) end
	for i = 0, 12 do if i % 7 ~= 2 and i % 7 ~= 6 then k:at(P(-0.336 + i * 0.056, 0.445, 0.322), function() k:box(0.028, 0.026, 0.072, 0.006, "#1b1418") end) end end
	k:pen("vinyl")
	k:at(P(0, 0.475, 0.255), function() k:box(0.84, 0.05, 0.03, 0.01, BLK) end)
	k:at(P(0, 0.565, 0.215) * A(-0.28, 0, 0), function() k:box(0.36, 0.15, 0.014, 0.006, BLK) end)
	k:pen("mat")
	for s = -1, 1, 2 do k:at(P(0.075 * s, 0.57, 0.232) * A(-0.28, -0.1 * s, 0), function()
		k:box(0.14, 0.13, 0.005, 0.002, "#fffdf4")
		for j = 0, 3 do k:at(P(0, 0.04 - j * 0.026, 0.0035), function() k:box(0.11, 0.004, 0.002, 0.001, "#4a4450") end) end
	end) end
	-- 다리와 페달
	for _, q in { { -0.35, 0.22 }, { 0.35, 0.22 }, { -0.16, -0.30 } } do
		k:pen("vinyl")
		k:at(P(q[1], 0, q[2]), function() k:lathe(K.soft({ { 0.026, 0.045 }, { 0.036, 0.06 }, { 0.028, 0.10 }, { 0.040, 0.20 }, { 0.056, 0.285 }, { 0.058, 0.33 } }, 3), 14, BLK) end)
		k:pen("gold")
		k:at(P(q[1], 0.028, q[2]) * A(0, 0, pi / 2), function() k:lathe({ { 0.001, -0.014, 0, -1 }, { 0.026, -0.014, 0.3, -1 }, { 0.029, -0.008, 1, 0 }, { 0.029, 0.008, 1, 0 }, { 0.026, 0.014, 0.3, 1 }, { 0.001, 0.014, 0, 1 } }, 14, GOLD) end)
	end
	k:pen("vinyl")
	k:at(P(0, 0.19, 0.16), function() k:box(0.022, 0.28, 0.022, 0.006, BLK) end)
	k:at(P(0, 0.07, 0.16), function() k:box(0.15, 0.045, 0.05, 0.012, BLK) end)
	k:pen("gold")
	for i = -1, 1 do k:at(P(i * 0.042, 0.055, 0.21), function() k:box(0.024, 0.012, 0.07, 0.005, GOLD) end) end
end
-- ── 눈사람 ──
function M.snowman(k)
	k:pen("foam")
	local w, sh = C("#ffffff"), C("#c9dcf2")
	local function f(p)
		local d = ell(p, create(0, 0.27, 0), create(0.325, 0.285, 0.325))
		d = smin(d, ell(p, create(0, 0.70, 0.01), create(0.235, 0.215, 0.235)), 0.04)
		d += 0.006 * math.noise(p.x * 9, p.y * 9, p.z * 9)
		return smax(d, 0.008 - p.y, 0.04)
	end
	k:sdf(f, create(-0.38, -0.05, -0.38), create(0.38, 0.97, 0.38), 0.032, function(p, n) return w:Lerp(sh, clamp(0.45 - n.y * 0.6, 0, 1) * 0.8) end)
	-- 당근 코
	k:tub({ create(0, 0.69, 0.20), create(0.003, 0.69, 0.30), create(0.008, 0.682, 0.375), create(0.012, 0.672, 0.43) }, { 0.042, 0.034, 0.018, 0.005 }, 12, function(i, a) return C("#ff8a1f"):Lerp(C("#d85f00"), 0.5 + 0.5 * sin(i * 2.4 + a)) end, { dome = 1 })
	-- 숯 눈·입·단추
	k:pen("vinyl")
	for s = -1, 1, 2 do local z = onto(f, 0.085 * s, 0.765) eye(k, 0.085 * s, 0.765, z, 0.030, 1.2, create(0.3 * s, 0.25, 1)) end
	k:pen("mat")
	for i = -2, 2 do
		local x, y = i * 0.042, 0.598 + 0.012 * i * i
		k:at(P(x, y, onto(f, x, y)), function() k:egg(create(0.0145, 0.0135, 0.010), 7, "#231c22") end)
	end
	for i, y in { 0.40, 0.30, 0.19 } do k:at(P(0, y, onto(f, 0, y)), function() k:egg(create(0.025, 0.025, 0.014), 9, "#231c22") end) end
	-- 목도리
	k:pen("foam")
	local R1, R2 = C("#e5232f"), C("#ffffff")
	k:at(P(0, 0.505, 0.005), function()
		k:grid(64, 8, function(i, j)
			local a, t = i / 64 * 2 * pi, j / 8 * 2 * pi
			local r = 0.215 + 0.052 * cos(t)
			local y = 0.046 * sin(t) + 0.008 * sin(a * 2)
			return create(cos(a) * r, y, sin(a) * r), create(cos(a) * cos(t), sin(t), sin(a) * cos(t)), if i % 8 >= 6 then R2 else R1
		end)
	end)
	k:at(P(0.115, 0.40, 0.285) * A(-0.10, 0.25, 0.10), function()
		k:box(0.095, 0.21, 0.034, 0.014, R1)
		k:at(P(0, -0.06, 0), function() k:box(0.0975, 0.03, 0.0365, 0.014, R2) end)
		for i = -2, 2 do k:at(P(i * 0.019, -0.118, 0), function() k:box(0.013, 0.05, 0.022, 0.005, R1) end) end
	end)
	-- 높은 모자
	k:at(P(-0.03, 0.872, 0) * A(-0.06, 0, 0.14), function()
		local B, L = C("#2b2633"), C("#e5232f")
		k:lathe({ { 0.001, -0.012, 0, -1 }, { 0.235, -0.006, 0, -1 }, { 0.247, 0.004, 1, 0 }, { 0.235, 0.016, 0, 1 }, { 0.152, 0.014, 0.3, 1 }, { 0.147, 0.03, 1, 0.1 }, { 0.152, 0.20, 1, 0 }, { 0.157, 0.215, 1, 0.3 }, { 0.145, 0.228, 0.2, 1 }, { 0.001, 0.232, 0, 1 } }, 32, B)
		k:lathe({ { 0.1525, 0.022, 1, 0 }, { 0.1555, 0.068, 1, 0 } }, 32, L)
	end)
	-- 나뭇가지 팔
	k:pen("mat")
	for s = -1, 1, 2 do
		local br = "#6b4428"
		k:tub({ create(0.27 * s, 0.36, 0.03), create(0.36 * s, 0.43, 0.05), create(0.43 * s, 0.53, 0.06) }, { 0.016, 0.014, 0.010 }, 7, br)
		k:tub({ create(0.385 * s, 0.465, 0.055), create(0.445 * s, 0.475, 0.07) }, { 0.010, 0.006 }, 6, br)
		k:tub({ create(0.41 * s, 0.50, 0.058), create(0.40 * s, 0.565, 0.065) }, { 0.009, 0.005 }, 6, br)
	end
end
-- ── 문어 ──
function M.octopus(k)
	k:pen("vinyl")
	local c1, c2, c3 = C("#ff5a5f"), C("#c9264a"), C("#ffc2b0")
	local L = {}
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * 2 * pi
		local s = if i % 2 == 0 then 1 else -1
		local ca, sa = cos(a), sin(a)
		local function pt(r, y, t) return create(ca * r - sa * t * s, y, sa * r + ca * t * s) end
		L[i + 1] = { pt(0.14, 0.17, 0), pt(0.25, 0.115, 0.0), pt(0.335, 0.062, 0.03), pt(0.395, 0.075, 0.09), pt(0.375, 0.135, 0.135) }
	end
	local R = { 0.095, 0.078, 0.06, 0.045, 0.03 }
	local function f(p)
		local d = ell(p, create(0, 0.49, -0.02), create(0.285, 0.29, 0.28))
		d = smin(d, ell(p, create(0, 0.24, 0), create(0.20, 0.13, 0.20)), 0.12)
		if p.y < 0.30 then
			local i = floor((atan2(p.z, p.x) / (2 * pi) % 1) * 8)
			local e = 9
			for m = -1, 1 do
				local q = L[(i + m) % 8 + 1]
				for j = 1, 4 do e = min(e, cone(p, q[j], q[j + 1], R[j], R[j + 1])) end
			end
			d = smin(d, e, 0.055)
		end
		return d
	end
	k:sdf(f, create(-0.48, -0.03, -0.48), create(0.48, 0.82, 0.48), 0.033, function(p, n)
		local c = c1:Lerp(c2, clamp(0.35 - n.y * 0.55, 0, 1) * 0.75)
		local r = sqrt(p.x * p.x + p.z * p.z)
		c = c:Lerp(c3, 0.5 * sst(0.25, 0.42, r) * sst(0.2, 0.1, p.y))
		if p.y > 0.5 then -- 정수리의 옅은 점무늬
			local v = math.noise(p.x * 9 + 3, p.y * 9, p.z * 9)
			c = c:Lerp(c3, 0.55 * sst(0.25, 0.38, v))
		end
		return c:Lerp(C("#ff9a9a"), 0.55 * exp(-((abs(p.x) - 0.185) ^ 2 + (p.y - 0.40) ^ 2) / 0.0022) * (if p.z > 0.1 then 1 else 0))
	end)
	-- 빨판
	for _, q in L do
		for j, t in { 0.5, 1.4, 2.3, 3.2 } do
			local i = floor(t)
			local p = q[i + 1]:Lerp(q[i + 2], t - i)
			local r = R[i + 1] + (R[i + 2] - R[i + 1]) * (t - i)
			local o = norm(create(p.x, 0, p.z))
			k:at(P(p.x + o.x * r * 0.86, p.y - r * 0.42, p.z + o.z * r * 0.86), function() k:egg(create(r * 0.3, r * 0.3, r * 0.3), 8, c3) end)
		end
	end
	for s = -1, 1, 2 do local z = onto(f, 0.105 * s, 0.47) eye(k, 0.105 * s, 0.47, z - 0.004, 0.044, 1.3, create(0.3 * s, 0, 1)) end
	-- 쭉 내민 입
	k:at(P(0, 0.375, onto(f, 0, 0.375) + 0.004), function()
		k:at(A(pi / 2, 0, 0), function() k:lathe({ { 0.036, -0.02 }, { 0.040, 0.015 }, { 0.036, 0.032, 0.6, 0.8 }, { 0.026, 0.034, -0.3, 1 }, { 0.020, 0.018, -1, 0.3 } }, 16, C("#ff7a72")) k:lathe({ { 0.021, 0.018, 0, 1 }, { 0.001, 0.016, 0, 1 } }, 12, C("#5a1020")) end)
	end)
end
-- ── 로켓 ──
function M.rocket(k)
	k:pen("vinyl")
	local WH, RD, NV = C("#fbf8f2"), C("#e8262f"), C("#27407a")
	local prof = K.soft({ { 0.105, 0.20 }, { 0.165, 0.30 }, { 0.198, 0.48 }, { 0.196, 0.68 }, { 0.168, 0.86 }, { 0.118, 1.00 }, { 0.055, 1.12 }, { 0.012, 1.18 } }, 4)
	local function rad(y)
		for i = 2, #prof do if prof[i][2] >= y then local a, b = prof[i - 1], prof[i] return a[1] + (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) end end
		return 0
	end
	-- 색 띠: 흰 몸, 남색 띠, 빨간 코
	local rows = {}
	local cuts = { { 0.20, 0.30, RD }, { 0.30, 0.40, WH }, { 0.40, 0.425, NV }, { 0.425, 0.86, WH }, { 0.86, 1.18, RD } }
	for _, q in cuts do
		local n = math.ceil((q[2] - q[1]) / 0.045)
		for i = 0, n do
			local y = q[1] + (q[2] - q[1]) * i / n
			local e = 0.004
			local dr = (rad(min(1.179, y + e)) - rad(max(0.2, y - e))) / (2 * e)
			local l = sqrt(1 + dr * dr)
			table.insert(rows, { max(0.001, rad(y)), y, 1 / l, -dr / l, 1, q[3] })
		end
	end
	k:lathe(rows, 32, WH)
	k:at(P(0, 1.185, 0), function() k:ball(0.02, 10, C("#ffd02e")) end)
	-- 분사구
	k:pen("metal")
	k:lathe({ { 0.085, 0.215, 0, -1 }, { 0.095, 0.20, 1, 0 }, { 0.10, 0.17, 1, -0.2 }, { 0.135, 0.10, 1, -0.3 }, { 0.14, 0.095, 0, -1 }, { 0.12, 0.10, -1, -0.3 }, { 0.085, 0.16, -1, -0.4 }, { 0.001, 0.17, 0, -1 } }, 24, C("#8d95a5"))
	-- 창
	for _, q in { { 0.70, 0.066 }, { 0.53, 0.040 } } do
		local y, r = q[1], q[2]
		k:at(P(0, y, rad(y) - 0.008) * A(pi / 2 - 0.06, 0, 0), function()
			k:pen("gold")
			k:lathe({ { r * 1.32, -0.02 }, { r * 1.34, 0.012, 1, 0.2 }, { r * 1.22, 0.024, 0.2, 1 }, { r * 1.05, 0.022, -0.6, 0.8 }, { r * 1.0, 0.008, -1, 0.2 } }, 26, C("#ffc43d"))
			k:pen("vinyl")
			k:lathe({ { r * 1.02, 0.008, 0.5, 0.9, 1, C("#1d6fb8") }, { r * 0.6, 0.02, 0.3, 1, 1, C("#4fb4ee") }, { 0.001, 0.025, 0, 1, 1, C("#9be2ff") } }, 24, C("#4fb4ee"))
			k:at(P(-r * 0.3, 0.025, -r * 0.35) * A(0, 0.7, 0), function() k:egg(create(r * 0.30, 0.004, r * 0.11), 10, "#ffffff") end)
		end)
	end
	-- 날개 넷
	for i = 0, 3 do
		k:at(A(0, (i + 0.5) * pi / 2, 0), function()
			k:sdf(function(p)
				local y, z = p.y, p.z
				-- 바깥으로 휘어 내려오는 지느러미
				local a = create(0, 0.44, 0.13)
				local d1 = cone(create(0, y, z), a, create(0, 0.23, 0.235), 0.05, 0.062)
				local d2 = cone(create(0, y, z), create(0, 0.23, 0.235), create(0, 0.05, 0.285), 0.062, 0.042)
				local d3 = cone(create(0, y, z), create(0, 0.28, 0.12), create(0, 0.19, 0.2), 0.05, 0.06)
				local d = smin(smin(d1, d2, 0.05), d3, 0.06)
				local w = create(max(d + 0.016, 0), max(abs(p.x) - 0.022 + 0.016, 0), 0)
				return min(max(d, abs(p.x) - 0.022), 0) + mag(w) - 0.016
			end, create(-0.05, -0.02, 0.05), create(0.05, 0.53, 0.36), 0.0165, RD)
		end)
	end
	-- 리벳
	k:pen("metal")
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		for _, y in { 0.345, 0.822 } do local r = rad(y) k:at(P(cos(a) * r, y, sin(a) * r), function() k:ball(0.0075, 6, C("#b8bfcc")) end) end
	end
end
-- ── 통기타 ──
function M.guitar(k)
	local WOOD, TOP, DK = C("#b5532a"), C("#f2b25c"), C("#4a2316")
	k:at(P(0, 0, 0), function()
		-- 몸통 윤곽(x, y): 판을 세워 앞이 +z
		local half = { { 0, 0.02 }, { 0.15, 0.03 }, { 0.245, 0.095 }, { 0.268, 0.20 }, { 0.225, 0.305 }, { 0.172, 0.375 }, { 0.178, 0.445 }, { 0.198, 0.53 }, { 0.165, 0.61 }, { 0.08, 0.645 }, { 0, 0.642 } }
		local pts = {}
		for i = 1, #half do table.insert(pts, { half[i][1], half[i][2] }) end
		for i = #half - 1, 2, -1 do table.insert(pts, { -half[i][1], half[i][2] }) end
		local out = spline(pts, 4)
		k:pen("vinyl")
		k:at(A(pi / 2, 0, 0) , function()
			-- slab 은 (x, z) 평면: z → -y 로 눕혀 있으니 윤곽을 뒤집어 준다
			local o = {}
			for i, q in out do o[#out - i + 1] = { q[1], -q[2] } end
			k:at(P(0, 0, 0), function() slab(k, o, 0.135, 0.016, WOOD, "#f2b25c") end)
		end)
	end)
	local z = 0.0675
	k:pen("mat")
	local function plate(x, y, r, c, dz, seg)
		k:at(P(x, y, z + dz) * A(pi / 2, 0, 0), function() k:lathe({ { r, 0, 0.2, 1 }, { 0.001, 0.0005, 0, 1 } }, seg or 28, C(c)) end)
	end
	plate(0, 0.40, 0.082, "#7a3418", 0.0016) plate(0, 0.40, 0.076, "#ffe2a8", 0.0026) plate(0, 0.40, 0.070, "#7a3418", 0.0036) plate(0, 0.40, 0.061, "#1d0f0c", 0.0046)
	-- 픽가드와 브리지
	local pg = {}
	for i, q in spline({ { 0.03, 0.335 }, { 0.075, 0.30 }, { 0.135, 0.265 }, { 0.16, 0.33 }, { 0.12, 0.40 }, { 0.088, 0.43 }, { 0.078, 0.36 } }, 3) do pg[i] = q end
	k:at(P(0, 0, z + 0.002) * A(pi / 2, 0, 0), function() local o = {} for i, q in pg do o[#pg - i + 1] = { q[1], -q[2] } end slab(k, o, 0.004, 0.001, "#c8202c") end)
	k:at(P(0, 0.165, z + 0.011), function() k:box(0.155, 0.034, 0.022, 0.008, DK) end)
	k:at(P(0, 0.172, z + 0.024), function() k:box(0.10, 0.007, 0.010, 0.002, "#fff6e0") end)
	-- 목과 머리
	k:at(P(0, 0.79, 0.052), function() k:box(0.058, 0.72, 0.036, 0.014, C("#8d4322")) end)
	k:at(P(0, 0.775, 0.073), function() k:box(0.060, 0.72, 0.014, 0.004, DK) end)
	for i = 0, 13 do local y = 1.118 - 0.60 * (1 - 0.5 ^ (i / 9)) * 1.0 k:at(P(0, y, 0.0805), function() k:box(0.058, 0.005, 0.005, 0.002, "#d9d5c8") end) end
	for _, y in { 1.005, 0.94, 0.88, 0.79 } do k:at(P(0, y, 0.0805) * A(pi / 2, 0, 0), function() k:lathe({ { 0.0085, 0, 0.2, 1 }, { 0.001, 0.001, 0, 1 } }, 10, C("#fff6e0")) end) end
	k:at(P(0, 1.222, 0.045) * A(-0.14, 0, 0), function()
		k:box(0.096, 0.185, 0.034, 0.010, C("#8d4322"))
		k:pen("gold")
		for s = -1, 1, 2 do for j = -1, 1 do
			k:at(P(0.064 * s, j * 0.056, -0.004), function() k:egg(create(0.021, 0.016, 0.011), 9, "#fff1cf") end)
			k:at(P(0.028 * s, j * 0.056, 0.022) * A(pi / 2, 0, 0), function() k:lathe({ { 0.0075, -0.006 }, { 0.0075, 0.010, 1, 0.3 }, { 0.001, 0.012, 0, 1 } }, 8, C("#f0c04a")) end)
		end end
	end)
	k:pen("metal")
	for i = 0, 5 do
		local x = -0.0225 + i * 0.009
		k:tub({ create(x * 1.5, 0.172, z + 0.029), create(x * 1.1, 0.62, 0.090), create(x, 1.135, 0.086), create(x * 1.1 + (if i < 3 then -0.006 else 0.006), 1.17 + abs(i - 2.5) * 0.022, 0.078) }, 0.0019, 4, "#fff3d0", { cap = false })
	end
end
-- ── 텔레비전 ──
function M.tv(k)
	k:pen("vinyl")
	local BODY, D = C("#ff7f2a"), C("#3a2b33")
	k:at(P(0, 0.40, 0), function()
		k:box(0.86, 0.60, 0.52, 0.075, BODY)
		k:at(P(0, 0, 0.245), function() k:box(0.79, 0.53, 0.06, 0.028, C("#fff0d8")) end)
		k:at(P(-0.09, 0, 0.268), function() k:box(0.56, 0.45, 0.05, 0.022, D) end)
		-- 불룩한 화면: 색 막대
		local bars = { "#f4f4ee", "#ffe234", "#35d9e8", "#37d65a", "#f04bd0", "#ff3b3b", "#2f55ff" }
		k:pen("lamp")
		local hw, hh = 0.245, 0.192
		local function scr(u, v) -- 네 귀가 둥근 화면
			local r = 0.3
			local x, y = u, v
			local ex, ey = abs(u) - (1 - r), abs(v) - (1 - r)
			if ex > 0 and ey > 0 then local l = sqrt(ex * ex + ey * ey) local q = max(ex, ey) / l x, y = math.sign(u) * (1 - r + ex * q), math.sign(v) * (1 - r + ey * q) end
			local z = 0.2955 + 0.022 * (1 - x * x) * (1 - y * y)
			return create(-0.09 + x * hw, y * hh, z)
		end
		for b = 1, 7 do
			for part = 0, 1 do
				local c = if part == 1 then C(bars[b]) else C(({ "#2f55ff", "#15151c", "#f04bd0", "#15151c", "#35d9e8", "#15151c", "#f4f4ee" })[b])
				local v0, v1 = if part == 1 then -0.45 else -1, if part == 1 then 1 else -0.45
				c = Color3.new(c.R * 0.80, c.G * 0.80, c.B * 0.80)
				k:grid(3, if part == 1 then 8 else 4, function(i, j)
					local u = -1 + 2 * (b - 1 + i / 3) / 7
					local v = v0 + (v1 - v0) * j / (if part == 1 then 8 else 4)
					return scr(u, v), create(u * 0.2, v * 0.2, 1), c
				end)
			end
		end
		k:pen("vinyl")
		k:grid(8, 3, function(i, j) -- 유리에 비친 창
			local u, v = -0.78 + 0.34 * i / 8 + 0.10 * j / 3, 0.52 + 0.24 * j / 3
			return scr(u, v) + create(0, 0, 0.004), create(0, 0.1, 1), C("#ffffff")
		end)
		-- 손잡이 둘과 스피커
		for i, y in { 0.165, 0.045 } do
			k:at(P(0.292, y, 0.278) * A(pi / 2, 0, 0), function()
				k:lathe({ { 0.046, -0.01 }, { 0.046, 0.022, 1, 0.3 }, { 0.038, 0.032, 0.3, 1 }, { 0.001, 0.034, 0, 1 } }, 20, if i == 1 then C("#e8262f") else C("#2aa7a0"))
				k:at(P(0, 0.036, 0) * A(0, 0.6 * i, 0), function() k:box(0.012, 0.014, 0.066, 0.004, "#fff6e6") end)
			end)
		end
		for j = 0, 4 do k:at(P(0.292, -0.075 - j * 0.032, 0.278), function() k:box(0.105, 0.014, 0.012, 0.005, D) end) end
	end)
	for sx = -1, 1, 2 do for sz = -1, 1, 2 do k:tub({ create(0.33 * sx, 0.12, 0.17 * sz), create(0.39 * sx, 0.012, 0.215 * sz) }, { 0.030, 0.018 }, 10, "#8a4a2a", { dome = 0.6 }) end end
	-- 더듬이
	k:at(P(0, 0.70, -0.05), function() k:egg(create(0.075, 0.045, 0.06), 16, D) end)
	k:pen("metal")
	for s = -1, 1, 2 do
		k:tub({ create(0.02 * s, 0.73, -0.05), create(0.20 * s, 1.02, -0.06) }, 0.0075, 7, "#dfe3ea")
		k:pen("vinyl") k:at(P(0.203 * s, 1.027, -0.06), function() k:ball(0.024, 12, C("#e8262f")) end) k:pen("metal")
	end
end
-- ── 수박 ──
function M.melon(k)
	k:pen("vinyl")
	local A1, A2, L1, L2 = C("#4cb848"), C("#2f9a3a"), C("#0e4a25"), C("#0a3a1e")
	local r = create(0.395, 0.375, 0.395)
	k:at(P(0, 0.372, 0), function()
		-- 줄무늬: 세로 열 줄, 가장자리가 들쭉날쭉. 경계를 메시 선에 맞춰 또렷하게 가른다
		local NS, NV = 10, 40
		local function edge(s, v, side)
			local w = 0.17 + 0.075 * math.noise(s * 3.1, v * 11, side * 5) * 2 + 0.05 * math.noise(s * 7.7, v * 27, side * 9) * 2
			w *= sst(0.02, 0.22, v) * sst(0.02, 0.18, 1 - v) * 0.9 + 0.1
			return (s + side * w) / NS * 2 * pi
		end
		local function at(a, v)
			local t = -pi / 2 + pi * v
			local d = create(cos(a) * cos(t), sin(t), sin(a) * cos(t))
			local dent = 1 - 0.05 * exp(-((1 - v) / 0.035) ^ 2) - 0.03 * exp(-(v / 0.04) ^ 2)
			return d * r * dent, norm(d / r)
		end
		for s = 0, NS - 1 do
			k:grid(4, NV, function(i, j)
				local v = j / NV
				local a0, a1 = edge(s, v, -1), edge(s, v, 1)
				local p, n = at(a0 + (a1 - a0) * i / 4, v)
				return p, n, L1:Lerp(L2, clamp(0.5 - n.y * 0.5, 0, 1))
			end)
			k:grid(5, NV, function(i, j)
				local v = j / NV
				local a0, a1 = edge(s, v, 1), edge((s + 1) % NS, v, -1) + (if s == NS - 1 then 2 * pi else 0)
				local p, n = at(a0 + (a1 - a0) * i / 5, v)
				local m = math.noise(p.x * 14, p.y * 5, p.z * 14)
				return p, n, A1:Lerp(A2, clamp(0.35 - n.y * 0.4 + m * 0.7, 0, 1))
			end)
		end
	end)
	k:pen("mat")
	k:tub({ create(0, 0.725, 0), create(0.01, 0.775, 0.005), create(0.045, 0.815, 0.02), create(0.085, 0.80, 0.045), create(0.085, 0.765, 0.065), create(0.055, 0.765, 0.07) }, { 0.027, 0.016, 0.013, 0.011, 0.009, 0.006 }, 8, function(i) return C("#6f8f3a"):Lerp(C("#9fb35a"), i / 6) end, { dome = 0.8 })
end
-- ── 양은 주전자 ──
function M.teapot(k)
	local G1, G2 = C("#ffc933"), C("#e39a10")
	k:pen("gold")
	local rows = K.soft({ { 0.001, 0.004 }, { 0.19, 0.004 }, { 0.245, 0.02 }, { 0.292, 0.09 }, { 0.308, 0.18 }, { 0.288, 0.275 }, { 0.225, 0.345 }, { 0.165, 0.372 } }, 4)
	for _, q in rows do q[6] = G2:Lerp(G1, sst(0, 0.3, q[2])) end
	-- 여기저기 찌그러진 자국
	local R = Random.new(8)
	local dent = {}
	for i = 1, 7 do local a = R:NextNumber() * 2 * pi dent[i] = { create(cos(a), (R:NextNumber() - 0.3) * 0.7, sin(a)), 0.012 + 0.010 * R:NextNumber(), 0.03 + 0.05 * R:NextNumber() } end
	local pts, seg = {}, 48
	local function shape(i, j)
		local q, a = rows[j + 1], i / seg * 2 * pi
		local p = create(cos(a) * q[1], q[2], sin(a) * q[1])
		local d = norm(create(p.x, (p.y - 0.18) * 1.2, p.z))
		local dd = 0
		for _, e in dent do dd += e[2] * exp(-(1 - dot(d, norm(e[1]))) / e[3]) end
		return p - d * dd
	end
	for j = 0, #rows - 1 do pts[j] = {} for i = 0, seg do pts[j][i] = shape(i % seg, j) end end
	k:grid(seg, #rows - 1, function(i, j)
		local u = pts[j][(i + 1) % seg] - pts[j][(i - 1) % seg]
		local w = pts[min(#rows - 1, j + 1)][i] - pts[max(0, j - 1)][i]
		local n = cross(w, u)
		n = if mag(n) < 1e-9 then create(0, -1, 0) else norm(n)
		return pts[j][i], n, rows[j + 1][6]
	end)
	-- 뚜껑
	k:at(P(0, 0.372, 0), function()
		k:lathe({ { 0.178, -0.006, 0.6, -0.8 }, { 0.186, 0.003, 1, 0 }, { 0.178, 0.012, 0.3, 1 }, { 0.15, 0.022, 0.35, 0.94 }, { 0.09, 0.043, 0.3, 0.95 }, { 0.035, 0.053, 0.1, 1 }, { 0.001, 0.055, 0, 1 } }, 36, G1)
		k:pen("mat")
		k:at(P(0, 0.052, 0), function() k:lathe(K.soft({ { 0.016, 0 }, { 0.016, 0.014 }, { 0.036, 0.030 }, { 0.036, 0.046 }, { 0.018, 0.058 }, { 0.001, 0.06 } }, 3), 16, C("#2a2026")) end)
	end)
	-- 주둥이
	k:pen("gold")
	k:tub({ create(0.24, 0.15, 0), create(0.315, 0.185, 0), create(0.375, 0.255, 0), create(0.415, 0.33, 0), create(0.455, 0.365, 0) }, { 0.082, 0.062, 0.045, 0.036, 0.034 }, 16, function(i) return G2:Lerp(G1, 0.3 + i * 0.14) end, { cap = false })
	k:at(P(0.456, 0.366, 0) * A(0, 0, -0.75), function() k:lathe({ { 0.034, -0.004, 1, 0 }, { 0.038, 0.002, 0.7, 0.7 }, { 0.031, 0.004, -0.6, 0.7 }, { 0.026, -0.012, -1, 0.3 } }, 16, G1) k:lathe({ { 0.028, -0.010, 0, 1 }, { 0.001, -0.012, 0, 1 } }, 12, C("#5a3a08")) end)
	-- 들손: 철사 아치와 검은 손잡이
	local H = {}
	for i = 0, 14 do local a = pi * i / 14 H[i + 1] = create(cos(a) * 0.235, 0.325 + sin(a) * 0.30, 0) end
	k:pen("metal")
	k:tub(H, 0.0105, 8, "#c9ccd6")
	k:pen("mat")
	local G = {}
	for i = 0, 8 do local a = pi * (0.30 + 0.40 * i / 8) G[i + 1] = create(cos(a) * 0.235, 0.325 + sin(a) * 0.30, 0) end
	k:tub(G, { 0.020, 0.024, 0.0255, 0.0265, 0.027, 0.0265, 0.0255, 0.024, 0.020 }, 12, "#2a2026", { dome = 0.5 })
	k:pen("gold")
	for s = -1, 1, 2 do k:at(P(0.235 * s, 0.325, 0), function() k:egg(create(0.028, 0.032, 0.022), 10, G1) end) end
end
-- ── 곰 인형 ──
function M.bear(k)
	k:pen("foam")
	local F, F2, B = C("#b8713a"), C("#8f5126"), C("#f3d3a2")
	local function body(p)
		local q = create(abs(p.x), p.y, p.z)
		local d = ell(p, create(0, 0.255, -0.01), create(0.215, 0.235, 0.185))
		d = smin(d, ell(p, create(0, 0.625, 0.015), create(0.235, 0.205, 0.205)), 0.05)
		d = smin(d, ell(q, create(0.185, 0.795, -0.005), create(0.078, 0.080, 0.048)), 0.02)
		d = smin(d, cone(q, create(0.17, 0.39, 0.02), create(0.295, 0.215, 0.09), 0.068, 0.070), 0.03)
		d = smin(d, cone(q, create(0.11, 0.095, 0.03), create(0.165, 0.085, 0.215), 0.088, 0.086), 0.035)
		return d + 0.0045 * math.noise(p.x * 24, p.y * 24, p.z * 24)
	end
	k:sdf(body, create(-0.41, -0.03, -0.24), create(0.41, 0.91, 0.34), 0.0285, function(p, n)
		local m = math.noise(p.x * 30, p.y * 30, p.z * 30) * 0.35
		return F:Lerp(F2, clamp(0.38 - n.y * 0.45 + m, 0, 1))
	end)
	-- 배·주둥이·귓속·발바닥: 크림색 천
	local function patch(c, r) k:at(P(c.x, c.y, c.z), function() k:egg(r, 16, function(d, p) return B:Lerp(C("#d9a86a"), clamp(0.3 - d.y * 0.5, 0, 1) * 0.6) end) end) end
	patch(create(0, 0.245, 0.055), create(0.145, 0.160, 0.130))
	patch(create(0, 0.575, 0.165), create(0.098, 0.074, 0.078))
	for s = -1, 1, 2 do
		patch(create(0.185 * s, 0.795, 0.026), create(0.050, 0.052, 0.026))
		patch(create(0.170 * s, 0.085, 0.272), create(0.054, 0.056, 0.032))
		eye(k, 0.088 * s, 0.655, 0.196, 0.027, 1.2, create(0.35 * s, 0.1, 1))
	end
	k:pen("vinyl")
	k:at(P(0, 0.610, 0.236), function() k:egg(create(0.034, 0.024, 0.018), 12, "#2a1710") end)
	k:pen("mat")
	k:tub({ create(0, 0.59, 0.241), create(0, 0.556, 0.242) }, 0.0042, 5, "#2a1710")
	for s = -1, 1, 2 do k:tub({ create(0, 0.556, 0.242), create(0.022 * s, 0.543, 0.238), create(0.043 * s, 0.553, 0.229) }, 0.0042, 5, "#2a1710") end
	k:tub({ create(0, 0.395, 0.178), create(0.003, 0.30, 0.188), create(0, 0.20, 0.186), create(0, 0.11, 0.168) }, 0.0035, 5, "#a06a3c")
	-- 리본
	k:pen("vinyl")
	local RD = C("#e5232f")
	k:at(P(0, 0.452, 0.178) * A(-0.2, 0, 0), function()
		for s = -1, 1, 2 do k:at(P(0.066 * s, 0.004, 0.004) * A(0, 0.25 * s, 0.14 * s), function() k:egg(create(0.062, 0.046, 0.026), 14, RD, function(d) return 1 - 0.35 * max(0, -d.x * s) end) end)
			k:tub({ create(0.008 * s, -0.012, 0.004), create(0.040 * s, -0.070, 0.012) }, { 0.014, 0.022 }, 8, RD) end
		k:at(P(0, 0, 0.014), function() k:egg(create(0.024, 0.027, 0.020), 10, C("#ff5a5f")) end)
	end)
	k:grid(40, 6, function(i, j)
		local a, t = i / 40 * 2 * pi, j / 6 * 2 * pi
		local r = create(0.168 + 0.016 * cos(t), 0, 0.158 + 0.016 * cos(t))
		return create(cos(a) * r.x, 0.455 + 0.019 * sin(t), sin(a) * r.z), create(cos(a) * cos(t), sin(t), sin(a) * cos(t)), RD
	end)
end
-- ── 장독 ──
function M.jar(k)
	k:pen("vinyl")
	local B1, B2, B3 = C("#7a3a20"), C("#4f2010"), C("#a65a30")
	local prof = K.soft({ { 0.001, 0.004 }, { 0.17, 0.004 }, { 0.195, 0.02 }, { 0.29, 0.17 }, { 0.372, 0.36 }, { 0.392, 0.48 }, { 0.36, 0.615 }, { 0.275, 0.70 }, { 0.245, 0.722 } }, 5)
	local function rad(y) for i = 2, #prof do if prof[i][2] >= y then local a, b = prof[i - 1], prof[i] return a[1] + (b[1] - a[1]) * (y - a[2]) / max(1e-6, b[2] - a[2]) end end return 0.25 end
	for _, q in prof do
		local y = q[2]
		-- 잿물이 흘러 어두운 아랫도리, 어깨의 밝은 빛
		q[6] = B1:Lerp(B2, sst(0.30, 0.02, y) * 0.8):Lerp(B3, 0.55 * exp(-((y - 0.55) / 0.09) ^ 2))
		q[1] = q[1] + 0.0022 * sin(y * 95) -- 물레 자국
	end
	k:lathe(prof, 48, B1)
	k:lathe({ { 0.246, 0.715, 1, 0 }, { 0.262, 0.728, 1, -0.4 }, { 0.272, 0.745, 1, 0.2 }, { 0.262, 0.760, 0.3, 1 }, { 0.235, 0.762, 0, 1 } }, 40, B1)
	-- 어깨의 두 줄 띠와 손가락으로 훑은 물결
	for _, y in { 0.505, 0.625 } do
		local r = rad(y)
		k:grid(56, 6, function(i, j) local a, t = i / 56 * 2 * pi, j / 6 * 2 * pi local q = r + 0.010 * cos(t) return create(cos(a) * q, y + 0.009 * sin(t), sin(a) * q), create(cos(a) * cos(t), sin(t), sin(a) * cos(t)), B2 end)
	end
	k:grid(120, 3, function(i, j)
		local a = i / 120 * 2 * pi
		local y = 0.565 + 0.026 * sin(a * 9) + (j / 3 - 0.5) * 0.020
		local r = rad(y) + (if j == 0 or j == 3 then 0.0006 else 0.0034)
		return create(cos(a) * r, y, sin(a) * r), norm(create(cos(a), 0.4 + (j - 1.5) * 0.25, sin(a))), C("#e0a064")
	end)
	-- 뚜껑: 넓적한 소래기
	k:lathe(K.soft({ { 0.255, 0.755 }, { 0.300, 0.752 }, { 0.325, 0.768 }, { 0.318, 0.788 }, { 0.255, 0.812 }, { 0.15, 0.838 }, { 0.07, 0.846 } }, 3), 44, C("#6a2f18"))
	k:lathe({ { 0.072, 0.843, 1, 0.2 }, { 0.072, 0.868, 1, 0 }, { 0.062, 0.878, 0.3, 1 }, { 0.050, 0.872, -0.6, 0.8 }, { 0.046, 0.858, 0, 1 }, { 0.001, 0.858, 0, 1 } }, 24, B2)
	-- 소원 종이: 거꾸로 붙인 버선 대신 금줄과 빨간 고추
	k:pen("mat")
	k:grid(64, 6, function(i, j)
		local a, t = i / 64 * 2 * pi, j / 6 * 2 * pi
		local y = 0.668 + 0.012 * cos(a * 2 + 1)
		local q = rad(y) + 0.012 + 0.013 * (cos(t) + 0.25 * cos(t + a * 32))
		return create(cos(a) * q, y + 0.014 * sin(t), sin(a) * q), create(cos(a) * cos(t), sin(t), sin(a) * cos(t)), C("#e6cf92"):Lerp(C("#b8975a"), 0.5 + 0.5 * sin(a * 32 + t))
	end)
	for i = -2, 2 do
		local a = pi / 2 + i * 0.30
		local y = 0.64
		local r = rad(0.62) + 0.030
		local p = create(cos(a) * r, y, sin(a) * r)
		if i % 2 == 0 then
			k:pen("vinyl")
			local o = create(cos(a), 0, sin(a))
			k:tub({ p, p + create(0, -0.035, 0) + o * 0.008, p + create(0.006, -0.085, 0) + o * 0.012, p + create(0.018, -0.118, 0) + o * 0.014 }, { 0.012, 0.0165, 0.012, 0.003 }, 8, "#e0202a", { dome = 1 })
			k:tub({ p + create(0, 0.022, 0), p + create(0, 0.002, 0) }, { 0.005, 0.011 }, 7, "#3f8f3a")
		else
			k:pen("mat")
			k:at(P(p.x, p.y - 0.045, p.z) * A(0, pi / 2 - a, 0), function() k:box(0.040, 0.095, 0.004, 0.0015, "#fffdf2") end)
		end
	end
end
-- ── 아이스크림 ──
function M.icecream(k)
	k:pen("mat")
	local W1, W2 = C("#f0b265"), C("#b8702c")
	-- 와플 콘: 비스듬한 격자 골
	local H = 0.56
	k:grid(66, 36, function(i, j)
		local a, v = i / 66 * 2 * pi, j / 36
		local y = 0.005 + H * v
		local g1, g2 = fr(a / (2 * pi) * 11 + v * 3.2), fr(a / (2 * pi) * 11 - v * 3.2)
		local e = max(sst(0.30, 0.44, abs(g1 - 0.5)), sst(0.30, 0.44, abs(g2 - 0.5)))
		local r = 0.018 + 0.185 * v + 0.0075 * e
		return create(cos(a) * r, y, sin(a) * r), norm(create(cos(a), -0.32, sin(a)) + create(-sin(a) * (g1 - 0.5) * (1 - e) * 0.8, 0, cos(a) * (g1 - 0.5) * (1 - e) * 0.8)), W2:Lerp(W1, 0.25 + 0.75 * e)
	end)
	k:at(P(0, 0.01, 0), function() k:egg(create(0.026, 0.02, 0.026), 10, W2) end)
	k:lathe({ { 0.196, 0.545, 0.6, -0.8 }, { 0.222, 0.555, 1, 0 }, { 0.224, 0.590, 1, 0.1 }, { 0.214, 0.602, 0.1, 1 }, { 0.15, 0.598, 0, 1 } }, 36, W1)
	-- 두 덩이
	k:pen("foam")
	local function scoop(y, r, c1, c2, seed, drip)
		c1, c2 = C(c1), C(c2)
		k:sdf(function(p)
			local d = ell(p, create(0, y, 0), create(r, r * 0.9, r))
			local a = atan2(p.z, p.x)
			local w = r * (1.07 + 0.05 * sin(a * 7 + seed) + 0.04 * sin(a * 4 + seed * 2))
			d = smin(d, ell(p, create(0, y - r * 0.52, 0), create(w, r * 0.24, w)), 0.05)
			for _, q in drip do d = smin(d, cone(p, create(cos(q[1]) * r * 1.03, y - r * 0.5, sin(q[1]) * r * 1.03), create(cos(q[1]) * r * 1.0, y - r * 0.5 - q[2], sin(q[1]) * r * 1.0), 0.028, 0.030), 0.035) end
			return d + 0.0045 * math.noise(p.x * 17 + seed, p.y * 17, p.z * 17)
		end, create(-0.30, y - r - 0.16, -0.30), create(0.30, y + r + 0.04, 0.30), 0.0275, function(p, n) return c1:Lerp(c2, clamp(0.4 - n.y * 0.55 + 0.5 * math.noise(p.x * 13 + seed, p.y * 13, p.z * 13), 0, 1)) end)
	end
	scoop(0.705, 0.212, "#ff9ec2", "#ec6a9b", 1, { { 0.7, 0.10 }, { 2.3, 0.055 }, { 3.9, 0.11 }, { 5.3, 0.06 } })
	scoop(0.955, 0.178, "#fff3d6", "#f1d49a", 5, { { 1.5, 0.05 }, { 4.4, 0.06 } })
	-- 알록달록 가루, 체리, 막대 과자
	local R = Random.new(3)
	local CS = { "#ff3b4e", "#2f8cff", "#37c95a", "#ffd02e", "#9a4dff" }
	k:pen("vinyl")
	for i = 1, 26 do
		local a, t = R:NextNumber() * 2 * pi, 0.35 + R:NextNumber() * 1.0
		local d = create(cos(a) * cos(t), sin(t), sin(a) * cos(t))
		local p = create(0, 0.955, 0) + d * create(0.178, 0.160, 0.178) * 1.01
		local x = norm(cross(d, create(R:NextNumber() - 0.5, R:NextNumber() - 0.5, R:NextNumber() - 0.5)))
		k:tub({ p - x * 0.015, p + x * 0.015 }, 0.0058, 6, CS[i % 5 + 1], { dome = 0.8 })
	end
	k:at(P(0, 1.150, 0), function() k:egg(create(0.050, 0.047, 0.050), 16, "#d8102e") end)
	k:tub({ create(0, 1.19, 0), create(0.012, 1.225, 0.004), create(0.040, 1.262, 0.008) }, 0.0045, 6, "#4f7a2a")
	k:pen("mat")
	k:at(P(-0.135, 1.07, -0.045) * A(-0.1, 0, 0.38), function()
		k:lathe({ { 0.001, -0.18, 0, -1 }, { 0.024, -0.18, 1, -0.4 }, { 0.024, 0.16, 1, 0.2 }, { 0.018, 0.165, 0, 1 }, { 0.001, 0.165, 0, 1 } }, 14, C("#d99a4e"))
		for i = 0, 6 do k:at(P(0, -0.14 + i * 0.045, 0) * A(0.35, 0, 0.35), function() k:lathe({ { 0.0245, -0.005, 1, 0 }, { 0.0265, 0, 1, 0 }, { 0.0245, 0.005, 1, 0 } }, 14, C("#8a4a1c")) end) end
	end)
end
-- ── 깡통 로봇 ──
function M.robot(k)
	k:pen("vinyl")
	local T1, T2, RD, YL, DK = C("#37b6c9"), C("#1f8296"), C("#e8362f"), C("#ffc93d"), C("#263140")
	-- 발·다리
	for s = -1, 1, 2 do
		k:at(P(0.105 * s, 0.045, 0.025), function() k:box(0.150, 0.090, 0.225, 0.034, RD) end)
		k:pen("metal")
		k:at(P(0.105 * s, 0.13, 0), function() k:lathe({ { 0.042, -0.05 }, { 0.050, -0.035 }, { 0.042, -0.02 }, { 0.050, -0.005 }, { 0.042, 0.01 }, { 0.050, 0.025 }, { 0.042, 0.04 } }, 14, C("#aab4c2")) end)
		k:pen("vinyl")
	end
	-- 몸통
	k:at(P(0, 0.345, 0), function()
		k:box(0.430, 0.375, 0.300, 0.050, T1)
		k:at(P(0, 0.055, 0.146), function() k:box(0.310, 0.170, 0.030, 0.014, C("#fff2d8")) end)
		-- 계기
		k:at(P(-0.072, 0.055, 0.162) * A(pi / 2, 0, 0), function()
			k:lathe({ { 0.064, -0.004, 1, 0 }, { 0.064, 0.007, 1, 0.3 }, { 0.054, 0.010, 0, 1 } }, 24, DK)
			k:lathe({ { 0.055, 0.008, 0, 1 }, { 0.001, 0.0085, 0, 1 } }, 24, C("#ffffff"))
		end)
		for i = -2, 2 do local a = i * 0.5 k:at(P(-0.072 + sin(a) * 0.041, 0.055 + cos(a) * 0.041, 0.1725) * A(0, 0, -a), function() k:box(0.006, 0.014, 0.003, 0.001, if i == 2 then RD else DK) end) end
		k:at(P(-0.072, 0.055, 0.174) * A(0, 0, -0.62) * P(0, 0.016, 0), function() k:box(0.007, 0.044, 0.004, 0.0015, RD) end)
		k:pen("lamp")
		for i, c in { "#ff5148", "#ffd23a", "#4fe07a" } do k:at(P(0.035 + (i - 1) * 0.045, 0.092, 0.163), function() k:egg(create(0.0155, 0.0155, 0.010), 12, c) end) end
		k:pen("vinyl")
		for i = 0, 2 do k:at(P(0.080, 0.045 - i * 0.022, 0.163), function() k:box(0.118, 0.009, 0.007, 0.003, DK) end) end
		k:at(P(0, -0.105, 0.150), function() k:box(0.380, 0.040, 0.014, 0.006, YL) end)
		k:pen("metal")
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do k:at(P(0.182 * sx, 0.150 * sy, 0.149), function() k:egg(create(0.0125, 0.0125, 0.008), 9, "#dfe6ee") end) end end
		-- 등의 태엽
		k:at(P(0, 0.02, -0.15), function()
			k:tub({ create(0, 0, 0.01), create(0, 0, -0.075) }, 0.014, 9, "#ffc93d")
			for s = -1, 1, 2 do k:at(P(0.040 * s, 0, -0.085), function()
				k:grid(22, 8, function(i, j) local a, t = i / 22 * 2 * pi, j / 8 * 2 * pi local r = 0.032 + 0.0115 * cos(t) return create(cos(a) * r, sin(a) * r, 0.0115 * sin(t)), create(cos(a) * cos(t), sin(a) * cos(t), sin(t)), YL end)
			end) end
		end)
	end)
	-- 주름관 팔과 집게
	for s = -1, 1, 2 do
		k:pen("metal")
		local pts, rr = {}, {}
		local at, len = K.curve({ create(0.205 * s, 0.455, 0), create(0.285 * s, 0.445, 0.01), create(0.318 * s, 0.36, 0.035), create(0.300 * s, 0.27, 0.085) }, 8)
		for i = 0, 26 do pts[i + 1] = at(len * i / 26) rr[i + 1] = if i % 2 == 0 then 0.030 else 0.038 end
		k:tub(pts, rr, 12, "#aab4c2")
		k:pen("vinyl")
		k:at(P(0.298 * s, 0.245, 0.098) * A(0.5, 0, 0), function()
			k:lathe({ { 0.038, 0.03 }, { 0.046, 0.01 }, { 0.046, -0.02 }, { 0.036, -0.03 }, { 0.001, -0.032, 0, -1 } }, 16, RD)
			for e = -1, 1, 2 do k:tub({ create(0.024 * e, -0.022, 0), create(0.048 * e, -0.055, 0), create(0.040 * e, -0.088, 0), create(0.014 * e, -0.100, 0) }, { 0.015, 0.016, 0.014, 0.009 }, 8, YL, { dome = 0.8 }) end
		end)
	end
	-- 목·머리
	k:pen("metal")
	k:at(P(0, 0.548, 0), function() k:lathe({ { 0.075, -0.02 }, { 0.088, -0.008 }, { 0.075, 0.004 }, { 0.088, 0.016 }, { 0.075, 0.028 } }, 20, C("#aab4c2")) end)
	k:pen("vinyl")
	k:at(P(0, 0.715, 0.005), function()
		k:box(0.400, 0.290, 0.290, 0.060, T1)
		k:at(P(0, 0.022, 0.140), function() k:box(0.330, 0.145, 0.030, 0.014, DK) end)
		k:pen("lamp")
		for s = -1, 1, 2 do k:at(P(0.080 * s, 0.022, 0.157), function() k:egg(create(0.044, 0.050, 0.014), 18, "#d8fff2") end) end
		k:pen("vinyl")
		for s = -1, 1, 2 do k:at(P(0.080 * s, 0.018, 0.170), function() k:egg(create(0.020, 0.027, 0.007), 12, "#143038") end) end
		for i = -2, 2 do k:at(P(i * 0.034, -0.088, 0.146), function() k:box(0.026, 0.036, 0.016, 0.006, "#f4f8fa") end) end
		for s = -1, 1, 2 do k:at(P(0.205 * s, 0.01, 0) * A(0, 0, -pi / 2 * s), function() k:lathe({ { 0.058, -0.012 }, { 0.058, 0.012, 1, 0.3 }, { 0.040, 0.024, 0.5, 1 }, { 0.026, 0.045, 0.8, 0.4 }, { 0.001, 0.050, 0, 1 } }, 18, RD) end) end
		k:pen("metal")
		k:tub({ create(0, 0.14, 0), create(0, 0.235, 0) }, 0.0085, 8, "#dfe6ee")
		k:pen("lamp")
		k:at(P(0, 0.255, 0), function() k:ball(0.030, 14, C("#ff4a3d")) end)
	end)
end

-- 미리 뽑아 둔 여섯 모형
local function old(k, id)
	local D, F = Model.get(id), T.FIT[id]
	assert(D, id)
	k:pen(if id == "glass" then "glass" elseif id == "giraffe" or id == "sloth" then "foam" else "vinyl")
	local b = k.b
	local L = {}
	for i = 1, D.nv do
		local c = Model.color(D.c[i])
		if id == "glass" then c = c:Lerp(Color3.fromHex("#7fc6cf"), 0.4) end
		L[i] = k:v((D.p[i] - F.at) * F.k, D.n[i], c)
	end
	for _, t in D.t do b:tri(L[t.x], L[t.y], L[t.z]) end
end
function T.build(id)
	local k = K.new()
	if M[id] then M[id](k) else old(k, id) end
	return k
end
T.NEW = M
return T
