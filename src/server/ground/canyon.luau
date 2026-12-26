--!nonstrict
--!native
--!optimize 2
-- 붉은 협곡의 땅: 강이 층층이 깎아 낸 골짜기. 높이 함수는 원본과 같고, 벼랑은 지층마다 잘라 내밀고 칠한다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Map, Noise, Mesh = require(Shared.sim.maps.Canyon), require(Shared.Noise), require(Shared.Mesh)
local L = Map.L
local h2, vn, fbm, ridged, mulberry = Noise.h2, Noise.vn, Noise.fbm, Noise.ridged, Noise.mulberry
local max, min, abs, sqrt, floor, clamp, sin, cos, exp = math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp, math.sin, math.cos, math.exp
local create, norm = vector.create, vector.normalize
local Z = L.slab.z
local function sm(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function mix(a, b, k) return a + (b - a) * k end
local function outside(x, z, x0, x1, z0, z1)
	local dx, dz = max(x0 - x, 0, x - x1), max(z0 - z, 0, z - z1)
	return if dx > 0 and dz > 0 then sqrt(dx * dx + dz * dz) else dx + dz
end
local function inside(x, z, x0, x1, z0, z1) return min(x - x0, x1 - x, z - z0, z1 - z) end
local function prof(P, d)
	if d <= P[1][1] then return P[1][2] end
	for i = 2, #P do
		if d < P[i][1] then return mix(P[i - 1][2], P[i][2], (d - P[i - 1][1]) / (P[i][1] - P[i - 1][1])) end
	end
	return P[#P][2]
end
local function river(x) return -47 + 4 * sin(x * 0.07 + 0.5) - 46 * sm(70, 190, x) * sin((x - 70) * 0.012) + 40 * sm(-40, -170, x) end
-- 원본의 sm 은 a > b 여도 된다
local NORTH = { { 0, -1.8 }, { 4.6, -1.7 }, { 7, 0.7 }, { 10.5, 1.9 }, { 11.6, 7.6 }, { 17, 10.4 }, { 18.2, 19 }, { 24, 22 }, { 25.6, 34 }, { 33, 37.4 }, { 34.6, 45 }, { 70, 49 }, { 240, 58 } }
local SOUTH = { { 0, -1.8 }, { 4.6, -1.7 }, { 7, 0.6 }, { 9.6, 1.6 }, { 10.6, 5.2 }, { 14, 6.8 }, { 22.6, 8.3 }, { 25.5, 9.2 }, { 26.8, 15.5 }, { 31, 18 }, { 32.4, 27 }, { 39, 30 }, { 40.6, 37.5 }, { 80, 41 }, { 240, 52 } }
local SLOT = { { 0, -1.6 }, { 3.6, -1.3 }, { 4.9, 0.5 }, { 5.9, 4.6 }, { 7.2, 6.0 }, { 7.8, 9 }, { 9.4, 10.4 }, { 10.2, 17.5 }, { 14.5, 19.5 }, { 15.4, 28 }, { 22, 31 }, { 23, 60 } }
local GULLY = { { 0, 11.8 }, { 0.5, 6.4 }, { 2.6, 5.0 }, { 3.2, 2.6 }, { 6, 1.7 }, { 30, 1.5 } }
local DUNE, YARD = L.hill, L.yard
local function duneY(x) return mix(9.4, 12.2, clamp((x - DUNE.x0) / (DUNE.x1 - DUNE.x0), 0, 1)) end
local function ledgeY(z) return mix(L.ledge.y0, L.ledge.y1, clamp((z - L.ledge.z0) / (L.ledge.z1 - L.ledge.z0), 0, 1)) end
local function SW(x) return -19.7 + 0.95 * sin(x * 0.46 + 0.8) + 0.5 * sin(x * 1.13 + 2.2) - 0.5 * sm(50, 62, x) end
-- 다져진 바닥들: x0 x1 z0 z1 높이 턱 다져진정도
local FLOORS = {
	{ -5, 4.6, -5.55, -0.1, function() return 12 end, 0.6, 1 },
	{ -2.12, 4.6, -22.5, -5.5, function(_, z) return ledgeY(z) end, 30, 1 },
	{ -2.62, 4.62, -29.62, -22.4, function() return 9.4 end, 30, 1 },
	{ 21.66, 36.5, Z - 2.9, Z + 2.9, function() return 9.37 end, 0.9, 0.7 },
	{ DUNE.x0, DUNE.x1 + 0.1, DUNE.z0 - 0.35, DUNE.z1 + 0.35, function(x) return duneY(x) - 0.03 end, 0.35, 0 },
	{ YARD.x0, 67, YARD.z0 - 0.4, YARD.z1 + 0.4, function() return 12.2 end, 0.35, 1 },
}
local function H(x, z)
	local d = z - river(x)
	local near = min(outside(x, z, -3, 62, Z - 4.6, Z + 4.6), outside(x, z, -4, 3, -28, 2))
	local nk = sm(0.5, 9, near)
	local w1 = (ridged(x * 0.041 + 3.1, z * 0.041 + 1.7, 4) - 0.42) * 11 + (fbm(x * 0.13 + 7, z * 0.13, 4) - 0.5) * 6
	local w2 = (fbm(x * 0.33, z * 0.33 + 5, 3) - 0.5) * 2.0
	local h = if d < 0 then prof(NORTH, -d + (w1 + w2) * sm(6, 13, -d)) else prof(SOUTH, d + (w1 * nk + w2 * (0.3 + 0.7 * nk)) * sm(6, 13, d))
	-- 다리 아래 옆골짜기: 강물이 들어온다
	if d > 0 then
		local gx = abs(x - 13 - 1.2 * sin(z * 0.16)) + (w1 * 0.35 * nk + w2 * 0.45)
		h = min(h, prof(SLOT, gx) + max(0, z + 12) * 1.1)
		-- 벼랑길 왼쪽은 넓게 파인 골
		local e0 = inside(x, z, -27, -2.14, -60, -5.5)
		local e = if e0 > 0 then max(e0 * 0.55, e0 + w1 * 0.30 * nk + w2 * 0.25) else 0
		if e > 0 then h = min(h, prof(GULLY, e)) end
	end
	-- 창고가 선 너른 턱
	h = mix(11.82 + w2 * 0.12, h, sm(0.2, 5, outside(x, z, -24, 3.6, -5.2, 26) + w2 * 0.6))
	if x > 2 and x < 15 and z > -24 and z < 3 then h = min(h, 19.6 + w2 + sm(6, 14, x) * 3) end
	if x > 2.2 and x < 5.6 and z > -22.65 and z < -5.3 then h = min(h, mix(9.2, 11.6, clamp((z + 22.4) / 16.9, 0, 1)) + 30 * sm(5.0, 5.6, x)) end
	if x > 2.2 and x < 6.6 and z > -24.5 and z < -20.2 then h = min(h, 9.0) end
	if x > 21.4 and x < 68 and z > -24 and z < -14 then h = min(h, duneY(x) + 0.15 + 0.32 * max(0, z + 22.2) + sm(1.2, 2.6, z - (SW(x) - 0.3)) * 26) end
	if x > 17 and x < 22.6 and z > -30.5 and z < -9.5 then h = min(h, 0.4 + 1.9 * sm(17.6, 20.8, x) + (fbm(x * 0.5, z * 0.5, 3) - 0.5) * 1.2 + 30 * sm(21.3, 22.3, x) + 14 * sm(-12, -9.5, z)) end
	-- 멀리는 탁자 모양 산
	local f = outside(x, z, -60, 120, -110, 40)
	if f > 0 then
		local m = fbm(x * 0.0052 + 4.3, z * 0.0052 + 9.1, 5)
		h += sm(0, 60, f) * (if abs(d) > 60 then 1 else sm(30, 60, abs(d))) * (sm(0.50, 0.525, m) * 26 + sm(0.565, 0.585, m) * 34 + sm(0.63, 0.65, m) * 30 + (m - 0.5) * 40)
	end
	h += (fbm(x * 0.6 + 9, z * 0.6, 3) - 0.5) * 0.35 * sm(0.4, 2.5, near) * (if h > 0.4 then 1 else 0.3)
	if x > -9 and x < 11 and z > -0.9 and z < 19 then h = min(h, 11.8 + 12 * sm(8.0, 9.6, x)) end
	local pk = 0
	for i, F in FLOORS do
		local e = outside(x, z, F[1], F[2], F[3], F[4])
		if e < 3 then
			local y, lip = F[5](x, z), F[6]
			if e == 0 then
				h = y
				pk = max(pk, F[7] * sm(-0.1, 0.5, inside(x, z, F[1], F[2], F[3], F[4])))
			elseif lip < 20 then
				local c = y - (if e < 0.12 then 0.02 else lip * (e - 0.1))
				if h < c then h = c elseif h > y and e < 0.5 then h = mix(y, h, sm(0, 0.5, e)) end
			end
		end
		if i == 3 and x > 2.4 and x < 5.4 and z > -22.6 and z < -20.8 then h = 9.4 end
	end
	return h, pk
end
local M = { H = H, L = L, C = { 28, 8, -30 } }

-- ── 지층 ──
local BEDS = {}
do
	local R, y = mulberry(41), -6
	while y < 70 do
		local hard = R() < 0.55
		local t = if hard then 0.55 + R() * 1.5 else 0.18 + R() * 0.55
		table.insert(BEDS, { y, t, if hard then 0.55 + R() * 0.45 else R() * 0.35 })
		y += t
	end
end
M.BEDS = BEDS
local TABLE = table.create(1601)
do
	local k = 1
	for i = 0, 1600 do
		local y = -6 + i * 0.05
		while k < #BEDS and BEDS[k + 1][1] <= y do k += 1 end
		TABLE[i + 1] = k
	end
end
local function bedAt(y)
	local k = TABLE[clamp(floor((y + 6) / 0.05), 0, 1599) + 1]
	if k < #BEDS and BEDS[k + 1][1] <= y then k += 1 end
	return k
end
local function tilt(s, seed) return (vn(s * 0.09 + seed, 3.3) - 0.5) * 0.7 end
local function relief(s, y, seed, soft)
	local yy = y + tilt(s, seed)
	local k = bedAt(yy)
	local q = BEDS[k]
	local y0, t, p = q[1], q[2], q[3]
	local e = min(yy - y0, y0 + t - yy)
	local J = 1.0 + 2.2 * h2(k - 1, 7)
	local u = s + 40 * h2(k - 1, 3) + (vn(s * 0.6, (k - 1) * 3.1) - 0.5) * 0.5
	local c = floor(u / J)
	local f = u - c * J
	local jd = min(f, J - f)
	local d = p * sm(0, 0.16, e) * 0.52 - 0.10 * (1 - sm(0, 0.07, e))
	if t > 0.5 then d += (h2(c + 91, k - 1) - 0.5) * 0.34 - 0.20 * (1 - sm(0, 0.13, jd)) end
	return d + (fbm(s * 0.34 + seed * 3.7, y * 0.05 + seed, 3) - 0.5) * 2.0 * (soft or 1) + (fbm(s * 0.9 + seed, y * 0.7, 3) - 0.5) * 0.36
end
M.relief = relief
local function lin(c) return if c <= 0.0031308 then max(0, c) * 12.92 else 1.055 * c ^ (1 / 2.4) - 0.055 end
local function rgb(r, g, b, k) return Color3.new(lin(clamp(r * k, 0, 1)), lin(clamp(g * k, 0, 1)), lin(clamp(b * k, 0, 1))) end
-- 층마다 정해진 색 (선형)
local BC = {}
do
	for k, q in BEDS do
		local Y = q[1] + q[2] / 2
		local a, b, c = h2(k, 11), h2(k, 23), h2(k, 37)
		local s = sm(0.15, 0.85, a)
		local r, g, l = mix(0.38, 0.62, s), mix(0.115, 0.228, s), mix(0.056, 0.098, s)
		if b > 0.70 then r, g, l = mix(r, 0.68, 0.6), mix(g, 0.33, 0.6), mix(l, 0.16, 0.6) end
		if c > 0.86 then r, g, l = mix(r, 0.74, 0.5), mix(g, 0.48, 0.5), mix(l, 0.29, 0.5) end
		if q[3] < 0.35 then r, g, l = r * 0.80, g * 0.74, l * 0.74 end -- 무른 층은 붉고 어둡다
		local function to(x, y, z, w) r, g, l = mix(r, x, w), mix(g, y, w), mix(l, z, w) end
		if Y < 5.6 then to(r * 0.68, g * 0.60, l * 0.62, 1 - sm(4.6, 5.6, Y)) end
		to(0.66, 0.36, 0.19, sm(13.9, 14.6, Y) * (1 - sm(16.2, 17, Y)) * 0.62)
		to(r * 0.78, g * 0.64, l * 0.62, sm(16.6, 17.0, Y) * (1 - sm(18.6, 20.2, Y)) * 0.7)
		to(0.70, 0.42, 0.25, sm(23.6, 24.6, Y) * 0.55)
		BC[k] = { r, g, l }
	end
end
-- 벼랑 한 점의 색. u: 벽을 따라간 거리, cv: 틈 그늘(1이 보통)
local function rock(u, y, w, n, cv, far)
	local B0 = BC[bedAt(w)]
	local r, g, b = B0[1], B0[2], B0[3]
	local f1, f2 = vn(u * 0.42, y * 2.0), vn(u * 1.9 + 3, y * 3.1)
	local k = (0.80 + 0.34 * f1) * (0.88 + 0.24 * f2)
	local st = 1 - abs(n.y)
	-- 검은 물자국이 세로로 흘러내린다
	local va = sm(0.55, 0.82, vn(u * 0.55, y * 0.06 + 4) * 0.62 + vn(u * 2.1 + 2, y * 0.12) * 0.38) * st * (if far then 0.6 else 0.72)
	r, g, b = mix(r, r * 0.38, va), mix(g, g * 0.36, va), mix(b, b * 0.42, va)
	if y < 1 then
		local wt = 1 - sm(0.2, 0.85, y + (f1 - 0.5) * 0.6)
		k *= 1 - 0.55 * wt
	end
	-- 턱 위에 앉은 모래
	local du = sm(0.55, 0.85, n.y + (f2 - 0.5) * 0.3) * 0.7
	r, g, b = mix(r * k, 0.60 * (0.8 + 0.35 * f2), du), mix(g * k, 0.29 * (0.8 + 0.35 * f2), du), mix(b * k, 0.145 * (0.8 + 0.35 * f2), du)
	return rgb(r, g * 0.95, b * 0.9, mix(0.20, 0.80, clamp(cv, 0, 1)))
end
M.rock = rock
-- 먼 벽: 큰 띠 몇 개와 세로 물자국만 보인다
local function rockFar(p, n, w, up)
	local y, u = p.y, p.x * 0.83 + p.z * 0.71
	local a, b = vn(w * 0.19 + 3, 2.5), vn(w * 0.071 + 9, 7.5)
	local s = sm(0.25, 0.75, a)
	local r, g, l = mix(0.36, 0.62, s), mix(0.115, 0.250, s), mix(0.060, 0.115, s)
	local c = sm(0.55, 0.75, b)
	r, g, l = mix(r, 0.68, c * 0.6), mix(g, 0.40, c * 0.6), mix(l, 0.23, c * 0.6)
	local st = 1 - abs(n.y)
	local va = sm(0.50, 0.80, vn(u * 0.11, y * 0.012 + 4)) * st * 0.55
	r, g, l = r * (1 - va * 0.55), g * (1 - va * 0.58), l * (1 - va * 0.5)
	local du = sm(0.45, 0.8, n.y)
	return rgb(mix(r, 0.62, du), mix(g, 0.36, du), mix(l, 0.20, du), 0.64 + 0.26 * vn(u * 0.05 + 7, y * 0.2) - (if up < 0 then 0.16 else 0))
end
local function U(p) return p.x * 0.83 + p.z * 0.71 end
-- 누운 땅의 색
local function dirt(x, y, z, n, pk)
	local lo, hi, f = fbm(x * 0.17, z * 0.17, 3), vn(x * 1.7, z * 1.7), vn(x * 5.3, z * 5.3)
	local k = 0.60 + 0.25 * hi + 0.09 * f
	local s = sm(0.30, 0.68, lo * 0.7 + hi * 0.3)
	local r, g, b = mix(0.46, 0.65, s), mix(0.200, 0.352, s), mix(0.094, 0.180, s)
	local gr = sm(0.50, 0.66, vn(x * 0.13 + 6, z * 0.13) + (lo - 0.5) * 0.4) * 0.55 * (1 - pk) * sm(0.78, 0.92, n.y)
	r, g, b = mix(r, 0.36, gr), mix(g, 0.285, gr), mix(b, 0.130, gr)
	local bch = 1 - sm(0.7, 2.6, y)
	r, g, b = mix(r, 0.66, bch * 0.8), mix(g, 0.45, bch * 0.8), mix(b, 0.285, bch * 0.8)
	local wet = 1 - sm(0.05, 0.28, y)
	r, g, b = mix(r, 0.22, wet * 0.8), mix(g, 0.13, wet * 0.8), mix(b, 0.08, wet * 0.8)
	if pk > 0 then
		r, g, b = mix(r, mix(0.60, 0.72, s), pk), mix(g, mix(0.255, 0.355, s), pk), mix(b, mix(0.118, 0.172, s), pk)
	end
	return rgb(r, g, b, k)
end
M.dirt = dirt

-- ── 손 닿는 절벽: 꺾은선을 따라 선 벽 ──
local function cliff(G, name, pts, top, bot, o)
	local seg, len = {}, 0
	for i = 1, #pts - 1 do
		local l = sqrt((pts[i + 1][1] - pts[i][1]) ^ 2 + (pts[i + 1][2] - pts[i][2]) ^ 2)
		seg[i] = { len, l }
		len += l
	end
	local n = math.ceil(len / (o.ds or 0.17))
	local seed, amp, bat, bias = o.seed or 0, o.amp or 1, o.bat or 0.10, o.bias or 0
	local function at(s)
		local i = #seg
		for k, v in seg do if s <= v[1] + v[2] then i = k break end end
		local v, a, b = seg[i], pts[i], pts[i + 1]
		local t = (s - v[1]) / v[2]
		return mix(a[1], b[1], t), mix(a[2], b[2], t), (b[2] - a[2]) / v[2], -(b[1] - a[1]) / v[2]
	end
	local S0, PX, PZ, NX, NZ, TT, BB, TL = {}, {}, {}, {}, {}, {}, {}, {}
	local y0, y1 = 1e9, -1e9
	for i = 0, n do
		local s = i / n * len
		local px, pz = at(s)
		local x, z = 0, 0
		for _, e in { -0.5, -0.25, 0, 0.25, 0.5 } do
			local _, _, a, b = at(clamp(s + e * (o.rnd or 1.2), 0, len))
			x += a
			z += b
		end
		local l = sqrt(x * x + z * z)
		if l == 0 then l = 1 end
		S0[i], PX[i], PZ[i], NX[i], NZ[i] = s, px, pz, x / l, z / l
		TT[i], BB[i], TL[i] = top(s, px, pz), bot(s, px, pz), tilt(s, seed)
		y0, y1 = min(y0, BB[i] + TL[i]), max(y1, TT[i] + TL[i])
	end
	-- 가로줄을 지층 경계에 맞춘다
	local Y = { y0 }
	for _, q in BEDS do
		local b, t = q[1], q[2]
		if b + t < y0 or b > y1 then continue end
		local e = min(1, t / 0.42)
		local Q, w = { 0.004, 0.07 * e, 0.19 * e }, t - 0.38 * e
		local k = max(1, math.round(w / (o.dy or 0.15)))
		for i = 1, k - 1 do table.insert(Q, 0.19 * e + w * i / k) end
		table.insert(Q, t - 0.19 * e) table.insert(Q, t - 0.07 * e) table.insert(Q, t - 0.004)
		for _, v in Q do if b + v > y0 + 0.01 and b + v < y1 - 0.01 then table.insert(Y, b + v) end end
	end
	table.insert(Y, y1)
	local m, W = #Y - 1, n + 1
	local P, D = table.create(W * (m + 1)), table.create(W * (m + 1))
	for j = 0, m do
		for i = 0, n do
			local s, t, b = S0[i], TT[i], BB[i]
			local y = clamp(Y[j + 1] - TL[i], b, t)
			local d = relief(s, y, seed) * amp
			if o.max then
				local q, m0 = d + bias, o.max - 0.25
				d = (if q > m0 then m0 + 0.25 * (1 - exp(-(q - m0) / 0.45)) else q) - bias
			end
			d = if o.up then d * sm(0, 0.4, y - b + 0.12) + bias else mix(0.04, d + bias, sm(0, o.lip or 0.5, t - y))
			d += bat * (if o.up then -(y - b) else t - y)
			for _, c in o.notch or {} do d -= c[3] * (1 - sm(c[2] * 0.45, c[2], abs(s - c[1] + (vn(y * 0.4, 7) - 0.5) * 0.3))) end
			D[j * W + i + 1], P[j * W + i + 1] = d, create(PX[i] + NX[i] * d, y, PZ[i] + NZ[i] * d)
		end
		G.breathe()
	end
	local g = Mesh.new()
	local function I(i, j) return clamp(j, 0, m) * W + clamp(i, 0, n) + 1 end
	for j = 0, m do
		for i = 0, n do
			local u, v = P[I(i + 1, j)] - P[I(i - 1, j)], P[I(i, j + 1)] - P[I(i, j - 1)]
			local q = create(NX[i], 0, NZ[i])
			local nn = vector.cross(u, v)
			local l = vector.magnitude(nn)
			nn = if l < 1e-6 then norm(q + create(0, 0.4, 0)) else nn / l
			if vector.dot(nn, q) < 0 then nn = -nn end
			local av = (D[I(i + 3, j)] + D[I(i - 3, j)] + D[I(i, j + 3)] + D[I(i, j - 3)] + D[I(i + 1, j + 1)] + D[I(i - 1, j - 1)]) / 6
			local k = I(i, j)
			local p = P[k]
			g:v(p, nn, rock(S0[i] + seed * 13, p.y, p.y + TL[i], nn, 0.82 + (D[k] - av) * 2.4))
		end
		G.breathe()
	end
	for j = 0, m - 1 do
		for i = 0, n - 1 do
			local a = j * W + i + 1
			local b, d = a + 1, a + W
			if P[a] ~= P[d] or P[b] ~= P[d + 1] then
				g:tri(a, d, b) g:tri(b, d, d + 1)
			end
		end
	end
	if o.cap then
		local base = {}
		for i = 0, n do
			local p, k = P[I(i, m)], S0[i] + seed * 13
			for j = 0, 2 do
				local y = if o.capY then mix(p.y + 0.15 * j, o.capY, j / 2) else p.y + 0.25 * j
				local nn = norm(create(NX[i] * 0.1, 1, NZ[i] * 0.1))
				base[i * 3 + j] = g:v(create(p.x - NX[i] * o.cap * j / 2, y, p.z - NZ[i] * o.cap * j / 2), nn, rock(k, y, y, nn, 1))
			end
		end
		for i = 0, n - 1 do
			for j = 0, 1 do
				local a, b, c, d = base[i * 3 + j], base[i * 3 + j + 1], base[i * 3 + j + 3], base[i * 3 + j + 4]
				g:tri(a, b, c) g:tri(c, b, d)
			end
		end
	end
	return G.place("canyon", name, g, Enum.Material.Sandstone)
end
-- 버섯바위: 무른 층은 가늘고 단단한 층은 갓처럼 넓다
local function hoodoo(g, x, y, z, r, h, seed, seg, step)
	local Y = {}
	-- 층 경계에 맞춘 가로줄
	for _, q in BEDS do
		for _, v in { 0.0, min(0.12, q[2] * 0.4), q[2] - min(0.12, q[2] * 0.4) } do
			local w = q[1] + v
			if w > y + 0.05 and w < y + h * 0.93 then table.insert(Y, w) end
		end
	end
	for i = 0, 5 do table.insert(Y, y + h * (0.93 + 0.07 * i / 5)) end
	for _, u in { 0.80, 0.815, 0.84 } do table.insert(Y, y + h * u) end
	table.insert(Y, y)
	table.sort(Y)
	if step then
		local q, last = {}, -1e9
		for i, v in Y do if v - last > step or i == #Y then table.insert(q, v) last = v end end
		Y = q
	end
	local m, W = #Y - 1, seg
	local sh, lx, lz = 0.85 + 0.5 * h2(seed, 5), (h2(seed, 1) - 0.5) * 0.10, (h2(seed, 2) - 0.5) * 0.10
	local P, D = {}, {}
	for j = 0, m do
		local yy = Y[j + 1]
		local u = (yy - y) / h
		local q0 = BEDS[bedAt(yy)]
		local e = min(yy - q0[1], q0[1] + q0[2] - yy)
		local q = r * (1.0 - 0.52 * u ^ 0.7) * (0.72 + 0.42 * q0[3] * sm(0, 0.25, e))
		q = mix(q, r * 0.74 * sh * (1 - 0.7 * sm(0.93, 1, u)), sm(0.80, 0.84, u)) * (1 + 0.45 * (1 - sm(0, 0.12, u)))
		for i = 0, seg - 1 do
			local a = i / seg * 6.2832
			local w = 1 + (fbm(cos(a) * 1.3 + seed * 3.1 + 9, sin(a) * 1.3 + yy * 0.25 + seed, 3) - 0.5) * 0.75
			D[j * W + i + 1] = q * w
			P[j * W + i + 1] = create(x + lx * u * h + cos(a) * q * w, yy, z + lz * u * h + sin(a) * q * w)
		end
	end
	local base = #g.p
	local function I(i, j) return clamp(j, 0, m) * W + i % seg + 1 end
	for j = 0, m do
		for i = 0, seg - 1 do
			local a = i / seg * 6.2832
			local out = create(cos(a), 0, sin(a))
			local nn = vector.cross(P[I(i + 1, j)] - P[I(i - 1, j)], P[I(i, j + 1)] - P[I(i, j - 1)])
			nn = norm(nn)
			if vector.dot(nn, out) < 0 then nn = -nn end
			local k = I(i, j)
			g:v(P[k], nn, rock(a * r * 0.8 + seed % 50, P[k].y, P[k].y, nn, 0.86 + (D[k] - (D[I(i, j + 2)] + D[I(i, j - 2)]) / 2) / r * 2.0))
		end
	end
	for j = 0, m - 1 do
		for i = 0, seg - 1 do
			local a, b, d, e = base + I(i, j), base + I(i + 1, j), base + I(i, j + 1), base + I(i + 1, j + 1)
			g:tri(a, d, b) g:tri(b, d, e)
		end
	end
	local t = g:v(create(x + lx * h, y + h + 0.05, z + lz * h), create(0, 1, 0), rock(seed, y + h, y + h, create(0, 1, 0), 1))
	for i = 0, seg - 1 do g:tri(base + I(i, m), t, base + I(i + 1, m)) end
end
M.hoodoo = hoodoo
local HOOD = { { 24.6, -16.2, 1.5, 9 }, { 27.4, -14.6, 2.1, 13 }, { 30.2, -15.8, 1.3, 7.5 }, { 41, -15.6, 1.7, 8 }, { 44, -14, 2.3, 13 }, { 47.6, -15.2, 1.5, 9 }, { 64, -18, 2.2, 13 }, { 68, -20.5, 1.6, 9 }, { 70, -34, 2.6, 15 }, { 66, -38, 1.7, 9 }, { 74, -29, 2.0, 11 }, { -9, -40, 1.6, 9 }, { -13, -37, 2.3, 13 }, { -17.5, -39.5, 1.5, 8 }, { -15, -31, 1.4, 6.5 }, { 25.5, -38.2, 1.1, 5.6 }, { 44.5, -39.4, 1.3, 7 }, { 48.5, -38.6, 0.9, 4.6 }, { 28, -64, 2.6, 17 }, { 33, -66, 2.0, 12 }, { 2, -62, 2.4, 15 }, { -3, -65, 1.8, 11 }, { 55, -66, 2.6, 16 }, { 60, -64, 1.8, 11 }, { -20, -60, 2.4, 14 }, { 14, -67, 1.9, 13 }, { 44, -68, 2.2, 14 }, { 80, -52, 3, 18 }, { 88, -46, 2.4, 13 }, { 84, -38, 2.0, 10 } }
local function hoodoos(G)
	local g = Mesh.new()
	for i, q in HOOD do
		local x, z, r, h = q[1], q[2], q[3], q[4]
		local y = 1e9
		for _, a in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } } do y = min(y, (H(x + a[1] * r * 1.1, z + a[2] * r * 1.1))) end
		y -= 0.5
		local d = min(outside(x, z, -3, 62, Z - 2, Z + 2), outside(x, z, -4, 3, -28, 2))
		hoodoo(g, x, y, z, r, h + ((H(x, z)) - 0.5 - y) * 0.7, math.round(x * 7 + z * 3), if d < 16 then 30 elseif d < 30 then 22 else 16, if d < 16 then 0.05 elseif d < 30 then 0.2 else 0.35)
		G.breathe()
		if #g.t > 13000 or i == #HOOD then
			if not G.place("canyon", "버섯바위" .. i, g, Enum.Material.Sandstone) then return false end
			g = Mesh.new()
		end
	end
	return true
end
-- 얇게 덮는 판: 모래 언덕, 모래 더미. y(x,z), col(x,z,y,n)
local function sheet(G, name, x0, x1, z0, z1, nx, nz, fy, col, mat)
	local g = Mesh.new()
	for j = 0, nz do
		for i = 0, nx do
			local x, z = mix(x0, x1, i / nx), mix(z0, z1, j / nz)
			local y = fy(x, z)
			local nn = norm(create(-(fy(x + 0.04, z) - y) / 0.04, 1, -(fy(x, z + 0.04) - y) / 0.04))
			g:v(create(x, y, z), nn, col(x, z, y, nn))
		end
		G.breathe()
	end
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			local a = j * (nx + 1) + i + 1
			local c = a + nx + 1
			g:tri(a, c, a + 1) g:tri(a + 1, c, c + 1)
		end
	end
	return G.place("canyon", name, g, mat or Enum.Material.Sand, { shadow = false })
end
local function ripple(x, z)
	local w = vn(x * 0.36, z * 0.36)
	return sin(x * 3.1 + z * 7.6 + w * 9.0 + sin(x * 0.7 + w * 4) * 1.3), sm(0.30, 0.55, vn(x * 0.31 + 9, z * 0.31) + 0.12)
end
local function sandCol(x, z, rp, rf)
	local lo, hi = fbm(x * 0.2, z * 0.2, 3), vn(x * 2.3, z * 2.3)
	local k = 0.25 + 0.5 * lo
	return rgb(mix(0.64, 0.80, k), mix(0.352, 0.500, k), mix(0.172, 0.262, k), (0.72 + 0.15 * hi) * (1 - 0.24 * (1 - rp) * rf))
end
local function sands(G)
	local x0, x1, z0, z1 = L.temple.x1 - 0.4, YARD.x0 + 1.2, DUNE.z0 - 0.4, DUNE.z1 + 0.4
	local ok = sheet(G, "모래언덕", x0, x1, z0, z1, 118, 74, function(x, z)
		local e = min(z - z0, z1 - z)
		local s, rf = ripple(x, z)
		return duneY(x) + 0.018 + (fbm(x * 0.4, z * 0.4, 3) - 0.5) * 0.05 * sm(0.4, 1.5, e) + 0.42 * (1 - sm(0, 1.2, e)) ^ 2 * (0.6 + 0.8 * vn(x * 0.7, if z > Z then 5 else 2)) - 0.10 * (1 - sm(x0, x0 + 0.8, x)) - 0.10 * sm(x1 - 0.8, x1, x) + 0.017 * s * rf * sm(0.2, 1, e)
	end, function(x, z)
		local s, rf = ripple(x, z)
		return sandCol(x, z, s * 0.5 + 0.5, rf)
	end)
	for i, f in L.ledge.falls do
		local function hy(x, z)
			local zz = z - f
			local r = sqrt(((x - 2.9) / 2.5) ^ 2 + (zz / 1.65) ^ 2 + 0.0256)
			local fan = exp(-zz * zz / 0.75) * sm(-2.3, -1.2, x)
			local e = min(1.7 - abs(zz), x + 2.02)
			return ledgeY(z) - 0.03 + 0.95 * max(0, 1 - r) ^ 2 + 0.045 * fan + (fbm(x * 1.3 + f, z * 1.3, 3) - 0.42) * 0.10 * sm(0, 0.8, e) - 0.03 * (1 - sm(0, 0.3, e))
		end
		ok = ok and sheet(G, "모래더미" .. i, -2.02, 3.8, f - 1.7, f + 1.7, 58, 34, hy, function(x, z, y, n)
			local k = sm(0.10, 0.75, clamp((y - ledgeY(z) + 0.012) / 0.12, 0, 1) + (vn(x * 2, z * 2) - 0.5) * 0.7)
			return dirt(x, y, z, n, 1):Lerp(sandCol(x, z, 1, 0), k)
		end)
	end
	-- 신전 바닥: 금 간 판돌
	local m = L.temple
	local function cell(x, z)
		x, z = x * 1.02, z * 1.02
		local ix, iz = floor(x), floor(z)
		local a, b, id = 9, 9, 0
		for i = ix - 1, ix + 1 do
			for j = iz - 1, iz + 1 do
				local px, pz = i + 0.12 + 0.76 * h2(i, j), j + 0.12 + 0.76 * h2(i + 57, j + 13)
				local d = sqrt((px - x) ^ 2 + (pz - z) ^ 2)
				if d < a then a, b, id = d, a, h2(i + 3, j + 5) elseif d < b then b = d end
			end
		end
		return (b - a) / 2, id
	end
	return ok and G.grid("canyon", {
		xs = G.axis({ { m.x0 - 0.02, m.x1 + 0.02, 0.115 } }, m.x0, m.x1, 0, 1), zs = G.axis({ { m.z0, m.z1, 0.115 } }, m.z0, m.z1, 0, 1), name = "판돌",
		H = function(x, z)
			local e, id = cell(x, z)
			return 9.402 + 0.012 * id - 0.05 * (1 - sm(0.0, 0.075, e)), e, id
		end,
		shade = function(x, _, z, _, _, e, id)
			local k = (0.60 + 0.30 * id) * (0.84 + 0.30 * fbm(x * 0.9, z * 0.9, 3)) * (1 - 0.3 * (1 - sm(0.03, 0.12, e)))
			local s = sm(0.45, 0.7, fbm(x * 0.4 + 3, z * 0.4, 3))
			return e - 0.030, rgb(mix(0.64, 0.72, s), mix(0.37, 0.44, s), mix(0.205, 0.235, s), k), rgb(0.30, 0.135, 0.065, 0.75 + 0.3 * vn(x * 3, z * 3))
		end,
		warp = function(x, y, z) return create(x, y, z) end, matA = Enum.Material.Sandstone, matB = Enum.Material.Sand, far = 1e6, c = M.C, cells = 70, optA = { shadow = false }, optB = { shadow = false },
	})
end
-- ── 선인장과 야자수 ──
local function spine(P, k) -- 캣멀-롬 곡선
	local n = #P
	local f = k * (n - 1)
	local i = min(floor(f), n - 2)
	local t = f - i
	local a, b, c, d = P[max(1, i)], P[i + 1], P[i + 2], P[min(n, i + 3)]
	return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5
end
local function ribbed(g, pts, r, ribs, near, R)
	local len = 0
	for i = 1, #pts - 1 do len += vector.magnitude(pts[i + 1] - pts[i]) end
	local m, per = max(5, math.ceil(len / (if near then 0.27 else 0.5))), if near then 3 else 2
	local seg = ribs * per
	local u, base = create(1, 0, 0.31), #g.p
	local tint = 0.9 + 0.2 * R()
	for j = 0, m do
		local k = j / m
		k = if k > 0.7 then 0.7 + 0.3 * (1 - max(0, 1 - (k - 0.7) / 0.3) ^ 1.7) else k -- 꼭대기 쪽은 촘촘하게
		local p, t = spine(pts, k), norm(spine(pts, min(1, k + 0.01)) - spine(pts, max(0, k - 0.01)))
		u = norm(u - t * vector.dot(u, t))
		local w = vector.cross(t, u)
		local dome = sqrt(max(0, 1 - (1 - clamp((1 - k) * len / (r * 1.1), 0, 1)) ^ 2))
		local q0 = r * dome * (0.88 + 0.16 * sin(k * 2.6 + 0.2))
		for i = 0, seg - 1 do
			local a = i / seg * 6.2832
			local kk = (0.5 + 0.5 * cos(a * ribs)) ^ 0.7
			local da = -sin(a * ribs) * 0.55
			local ca, sa = cos(a - da * 0.5), sin(a - da * 0.5)
			local spot = if near and kk > 0.9 and (j + i // per) % 2 == 0 then 0.45 else 0
			local dry = (1 - sm(0, 0.6, k * len)) * 0.6
			local cr, cg, cb = mix(mix(0.050, 0.205, kk), 0.34, dry), mix(mix(0.115, 0.330, kk), 0.31, dry), mix(mix(0.044, 0.118, kk), 0.15, dry)
			g:v(p + (u * cos(a) + w * sin(a)) * (q0 * (0.80 + 0.22 * kk)), norm(u * ca + w * sa + t * (1.2 * (1 - dome))), rgb(mix(cr, 0.80, spot), mix(cg, 0.74, spot), mix(cb, 0.54, spot), tint))
		end
	end
	for j = 0, m - 1 do
		for i = 0, seg - 1 do
			local a, b = base + j * seg + i + 1, base + j * seg + (i + 1) % seg + 1
			g:tri(a, b, a + seg) g:tri(b, b + seg, a + seg)
		end
	end
end
local function saguaro(g, x, y, z, h, near, R)
	local r = 0.15 + h * 0.045
	ribbed(g, { create(x, y - 0.2, z), create(x + 0.02, y + h * 0.5, z), create(x + (R() - 0.5) * 0.1, y + h, z) }, r, 11, near, R)
	local a = R() * 6.28
	for _ = 1, if h < 1.6 then 0 else 1 + floor(R() * 2.6) do
		a += 1.8 + R() * 1.6
		local y0, l, up, dx, dz = y + h * (0.32 + R() * 0.22), r * 2.2 + 0.18 + R() * 0.15, h * (0.22 + R() * 0.28), cos(a), sin(a)
		ribbed(g, { create(x + dx * r * 0.6, y0, z + dz * r * 0.6), create(x + dx * l * 0.75, y0 + 0.02, z + dz * l * 0.75), create(x + dx * l, y0 + 0.24, z + dz * l), create(x + dx * l * 1.02, y0 + up * 0.6 + 0.2, z + dz * l * 1.02), create(x + dx * l * 1.02, y0 + up + 0.25, z + dz * l * 1.02) }, r * 0.68, 9, near, R)
	end
end
local FLOWER = { { 0.80, 0.055, 0.25 }, { 0.86, 0.19, 0.39 }, { 0.88, 0.53, 0.045 } }
local function barrel(g, x, y, z, r, near, R)
	ribbed(g, { create(x, y - 0.06, z), create(x, y + r * 0.9, z), create(x, y + r * 1.75, z) }, r, 13, near, R)
	for i = 0, 5 do
		local a, q, c = i * 1.05, r * 0.28, FLOWER[i % 3 + 1]
		g:blob(create(x + cos(a) * q, y + r * 1.72, z + sin(a) * q), create(0.05, 0.045, 0.05), 0, rgb(c[1], c[2], c[3], 1))
	end
end
local function prickly(g, x, y, z, s, R)
	local pad
	function pad(p, ry, t, k, d)
		local up = norm(create(sin(t) * cos(ry), cos(t), -sin(t) * sin(ry)))
		local nn = norm(vector.cross(create(cos(ry), 0, -sin(ry)), up))
		local side = vector.cross(up, nn)
		local ce, tone = p + up * (k * 0.52), 0.85 + 0.35 * R()
		local n, lv = 14, {}
		for _, e in { -1, 1 } do
			local ring, r2 = {}, {}
			for i = 0, n - 1 do
				local a = i / n * 6.2832
				local w = 0.40 + 0.06 * sin(a)
				local o = side * (cos(a) * w * k) + up * (sin(a) * 0.52 * k)
				ring[i] = g:v(ce + o, norm(norm(o) * 0.8 + nn * e * 0.5), rgb(0.27, 0.36, 0.13, tone))
				r2[i] = g:v(ce + o * 0.6 + nn * (e * k * 0.10), norm(norm(o) * 0.35 + nn * e), rgb(0.155, 0.285, 0.10, tone * (if i % 2 == 0 then 1.25 else 0.9)))
			end
			local c = g:v(ce + nn * (e * k * 0.13), nn * e, rgb(0.14, 0.26, 0.09, tone))
			for i = 0, n - 1 do
				local q = (i + 1) % n
				local function f(a, b, c0) if e > 0 then g:tri(a, b, c0) else g:tri(a, c0, b) end end
				f(c, r2[i], r2[q]) f(r2[i], ring[i], ring[q]) f(r2[i], ring[q], r2[q])
			end
			lv[e] = ring
		end
		if d == 0 or R() < 0.4 then
			for i = 0, 2 do
				local a = 0.9 + i * 0.6
				local c = if R() < 0.6 then { 0.60, 0.02, 0.10 } else { 0.88, 0.48, 0.04 }
				g:blob(ce + side * (cos(a) * k * 0.44) + up * (sin(a) * k * 0.56), create(0.036, 0.055, 0.036), 1, rgb(c[1], c[2], c[3], 1))
			end
		end
		if d > 0 then
			for i = 0, if R() < 0.4 then 2 else 1 do
				local e = (i - 0.7) * 0.75 + (R() - 0.5) * 0.3
				pad(p + up * (k * 0.94 * cos(e)) + side * (sin(e) * k * 0.45), ry + (R() - 0.5) * 1.1, t * 0.5 + e * 0.75, k * (0.78 + R() * 0.14), d - 1)
			end
		end
	end
	for _ = 1, 3 do pad(create(x + (R() - 0.5) * s * 0.7, y - 0.04, z + (R() - 0.5) * s * 0.7), R() * 3.1, (R() - 0.5) * 0.7, s * (0.42 + R() * 0.14), 2) end
end
local function palm(w, f, x, y, z, h, R)
	local a0, b = R() * 6.28, 0.10 + R() * 0.10
	local P, Q = {}, {}
	for i = 0, 48 do
		local u = i / 48
		P[i + 1] = create(x + cos(a0) * b * h * u * u, y - 0.2 + (h + 0.2) * u, z + sin(a0) * b * h * u * u)
		Q[i + 1] = (0.17 - 0.06 * u + (if i < 4 then 0.06 * (1 - i / 4) else 0)) * (if i % 2 == 1 then 0.90 else 1.08)
	end
	w:tube(P, Q, 9, function(i) return if i % 2 == 0 then rgb(0.17, 0.085, 0.040, 1) else rgb(0.30, 0.165, 0.080, 1) end)
	local t = P[49]
	w:blob(t + create(0, 0.1, 0), create(0.18, 0.36, 0.18), 1, rgb(0.20, 0.145, 0.045, 1))
	for i = 0, 6 do
		local a = i * 0.9 + 0.3
		w:blob(t + create(cos(a) * 0.20, -0.12, sin(a) * 0.20), create(0.085, 0.10, 0.085), 1, rgb(0.48, 0.17, 0.025, 1))
	end
	for i = 0, 16 do
		local a, ring = i * 2.39996, i / 17
		local el, l, dx, dz = 1.15 - 1.5 * ring, 1.55 + R() * 0.45 + 0.25 * (1 - abs(ring - 0.5)), cos(a), sin(a)
		local V = {}
		for k = 0, 9 do
			local u = k / 9
			local o = l * (u * cos(el) + 0.18 * u * u)
			V[k + 1] = create(t.x + dx * o, t.y + 0.22 + l * (sin(el) * u - (0.62 + 0.35 * ring) * u * u), t.z + dz * o)
		end
		w:tube(V, 0.016, 3, rgb(0.25, 0.25, 0.045, 1), { cap = false })
		local c = if ring > 0.82 then { 0.30, 0.20, 0.045 } else ({ { 0.095, 0.165, 0.036 }, { 0.130, 0.215, 0.048 }, { 0.075, 0.140, 0.032 } })[i % 3 + 1]
		local sd = create(-dz, 0, dx)
		for k = 0, 25 do
			local u = 0.10 + 0.88 * k / 26
			local q = u * 9
			local j = min(8, floor(q))
			local p, tan = V[j + 1] + (V[j + 2] - V[j + 1]) * (q - j), norm(V[j + 2] - V[j + 1])
			local len = 0.52 * sin(min(1, u * 1.25 + 0.12) * 3.05) + 0.10
			for _, s in { -1, 1 } do
				local d = norm(sd * (s * 0.8) + tan * 0.62 + create(0, -0.20 - 0.28 * R(), 0))
				local k2 = 0.8 + R() * 0.45
				local nn = norm(create(0, 1, 0) + d * 0.25)
				f:leaf(p, d, tan, len, 0.030, nn, rgb(c[1], c[2], c[3], k2 * 0.85), rgb(c[1], c[2], c[3], k2 * 1.15), 0.03)
			end
		end
	end
end
local function plants(G)
	local d = require(script.Parent.Parent.plants.canyon)
	local R = mulberry(77)
	local near, far = Mesh.new(), Mesh.new()
	for i, q in d.cacti do
		local k, x, y, z, s = q[1], q[2], q[3], q[4], q[5]
		local e = min(outside(x, z, -3, 58, Z - 2, Z + 2), outside(x, z, -4, 3, -28, 2))
		local nr = e < 10
		local g = if nr then near else far
		if k == "saguaro" then saguaro(g, x, y, z, s, nr, R) elseif k == "barrel" then barrel(g, x, y, z, s, nr, R) else prickly(g, x, y, z, s, R) end
		if #near.t > 13000 or i == #d.cacti then
			if not G.place("canyon", "선인장" .. i, near, Enum.Material.SmoothPlastic) then return false end
			near = Mesh.new()
		end
		G.breathe()
	end
	if not G.place("canyon", "먼선인장", far, Enum.Material.SmoothPlastic) then return false end
	for i, q in d.palms do
		local w, f = Mesh.new(), Mesh.new()
		palm(w, f, q[1], q[2], q[3], q[4], R)
		if not G.place("canyon", "야자줄기" .. i, w, Enum.Material.Wood) or not G.place("canyon", "야자잎" .. i, f, Enum.Material.SmoothPlastic) then return false end
	end
	return true
end
function M.build(G)
	M.warp = G.warp(M.C, 150, 320)
	-- 가까운 벼랑은 층마다, 중간은 굵은 층만, 먼 벽은 큰 띠만 자른다
	local near, mid, far = {}, {}, {}
	local y = -6
	for _, q in BEDS do
		if q[2] < 0.45 then table.insert(near, q[1] + q[2] / 2) else
			table.insert(near, q[1] + 0.02)
			if q[2] > 1.1 then table.insert(near, q[1] + 0.2) end
		end
		if q[1] >= y then
			table.insert(mid, q[1])
			y = q[1] + 1.5 + 2.0 * h2(floor(q[1] * 10), 9)
		end
	end
	y = 72
	for _ = 1, 40 do
		table.insert(mid, y)
		y += 5
	end
	y = -6
	for i = 1, 60 do
		table.insert(far, y)
		y += 4 + 7 * h2(i, 77)
	end
	local function w(p) return p.y + tilt(U(p), 0) end
	local function reach(x, z) return min(outside(x, z, -3, 62, Z - 4.6, Z + 4.6), outside(x, z, -4, 3, -28, 2)) end
	local function amp(p) return 0.35 + 0.65 * sm(1, 7, reach(p.x, p.z)) end
	local function d1(p, n) return (relief(U(p), p.y, 0, 0.6) - 0.15) * amp(p) * sm(0.1, 0.5, 1 - n.y) end
	local function d2(p, n)
		local u, y = U(p), p.y
		return ((fbm(u * 0.34, y * 0.05, 3) - 0.5) * 1.6 + (h2(bedAt(w(p) + 0.3), 3) - 0.5) * 0.5) * sm(0.1, 0.5, 1 - n.y)
	end
	local ok = G.grid("canyon", {
		xs = G.axis({ { -34, -16, 1.0 }, { -16, -3, 0.72 }, { -3, 5, 0.3 }, { 5, 21.4, 0.5 }, { 21.4, 60, 0.6 }, { 60, 104, 1.2 } }, -760, 860, 0.09, 27),
		zs = G.axis({ { -86, -62, 1.2 }, { -62, -40, 0.85 }, { -40, -32, 0.6 }, { -32, -21, 0.34 }, { -21, 1, 0.6 } }, -760, 600, 0.09, 27),
		H = H,
		shade = function(x, y, z, n, cav, pk)
			local lo, hi = vn(x * 0.33, z * 0.33), vn(x * 1.5, z * 1.5)
			local p = create(x, y, z)
			local ap = sm(1.6, 0.6, outside(x, z, 17.5, 22.5, -29, -24)) * sm(8.2, 9, y) -- 신전 앞 턱은 흙으로 덮는다
			return n.y + (hi - 0.5) * 0.16 + (lo - 0.5) * 0.22 - 0.69 + pk + ap * 0.6, dirt(x, y, z, n, pk), rock(U(p), y, w(p), n, 0.9 + clamp(cav, -0.4, 0.2), true)
		end,
		warp = M.warp, matA = Enum.Material.Sand, matB = Enum.Material.Sandstone, far = 140, c = M.C, cells = 44,
		tier = function(x0, x1, z0, z1)
			local cx, cz = clamp(20, x0, x1), clamp(-27, z0, z1)
			local e = min(max(0, x0 - 62, -3 - x1), 1e9)
			e = sqrt(e * e + max(0, z0 + 22, -31 - z1) ^ 2)
			if x1 > -3 and x0 < 3 then e = min(e, max(0, z0 - 2, -28 - z1)) end
			return if e < 2.5 then 1 elseif e < 75 and sqrt((cx - 28) ^ 2 + (cz + 30) ^ 2) < 120 then 2 else 3
		end,
		roughs = {
			{ levels = near, w = w, d = d1, puff = 0.3, col = function(p, n, q, wm, up) return rock(U(p), p.y, wm, n, 0.90 + q * 0.4 - (if up < 0 then 0.22 else 0)) end },
			{ levels = mid, w = w, d = d2, col = function(p, n, q, wm, up) return rock(U(p), p.y, wm + 0.2, n, 0.94 + q * 0.12 - (if up < 0 then 0.26 else 0), true) end },
			{ levels = far, w = w, d = function() return 0 end, puff = 0.3, col = function(p, n, _, wm, up) return rockFar(p, n, wm, up) end },
		},
	})
	if not ok then return false end
	ok = cliff(G, "벼랑1", { { 5.6, -5.5 }, { 4.1, -5.6 }, { 3.0, -6.0 }, { 2.45, -6.9 }, { 2.32, -8.2 }, { 2.32, -20.3 }, { 2.6, -21.5 }, { 3.4, -22.4 }, { 4.6, -22.75 }, { 5.9, -22.5 }, { 6.9, -21.2 }, { 7.6, -9 } },
		function(s) return 19.8 + 1.1 * sin(s * 0.42) + 0.9 * sin(s * 1.13 + 2) end,
		function(s, x, z) return if s < 26 then mix(ledgeY(z) - 0.1, 9.3, sm(4.5, 5.0, if s > 14 then x else 0)) else mix(9.3, 3, sm(26, 27.5, s)) end,
		{ up = true, bat = 0.09, max = 0.02, bias = -0.62, seed = 1, rnd = 0.9, notch = { { 6.45, 1.0, 0.55 }, { 14.45, 1.0, 0.55 } }, dy = 0.26, ds = 0.22, cap = 2.5, capY = 20.6 })
	ok = ok and cliff(G, "벼랑2", { { -5.3, 0.6 }, { -5.3, -5.6 }, { -2.16, -5.6 }, { -2.16, -22.4 }, { -2.66, -22.4 }, { -2.66, -29.66 }, { 4.66, -29.66 }, { 4.66, -22.3 } },
		function(s) return (if s < 9.34 then 12 elseif s < 26.14 then ledgeY(-5.6 - (s - 9.34)) else 9.4) - 0.015 end, function() return 0.6 end,
		{ bat = 0.055, bias = 0.10, seed = 2, rnd = 0.7, lip = 0.55, dy = 0.4, ds = 0.32 })
	ok = ok and cliff(G, "벼랑3", { { 19.4, -10.5 }, { 20.5, -14 }, { 20.2, -17.5 }, { 21.1, -20.2 }, { 21.6, -22.6 }, { 21.6, -29.55 }, { 36.2, -29.55 }, { 36.4, -31.1 }, { 66, -31.2 } },
		function(s) return if s < 34 then 9.36 else mix(9.36, 12.16, clamp((s - 36) / 16, 0, 1)) end, function(s) return mix(-0.4, 3.2, sm(20, 27, s)) end,
		{ bat = 0.10, bias = 0.08, seed = 3, rnd = 1.0, lip = 0.5, dy = 0.45, ds = 0.38 })
	local q = { { 21.2, -9 }, { 20.9, -14.6 }, { 21.7, -18.3 } }
	for x = 23, 66.9, 1.5 do table.insert(q, { x, SW(x) }) end
	ok = ok and cliff(G, "벼랑4", q, function(s) return 18.4 + 1.6 * sin(s * 0.21) + 1.1 * sin(s * 0.57 + 1) + 5 * sm(30, 52, s) end, function(s) return if s < 10 then mix(4, 9.0, sm(6, 10, s)) else 9.0 + 3.0 * sm(24, 42, s) end,
		{ up = true, bat = 0.085, bias = -0.35, seed = 6, rnd = 1.4, dy = 0.34, ds = 0.32, amp = 1.15, cap = 3.6 })
	if not (ok and hoodoos(G) and sands(G) and plants(G)) then return false end
	-- 멀리 흐르는 강물 (가까운 물은 지형 물)
	local g = Mesh.new()
	local R0, last2 = 150, nil
	for _, s in { -1, 1 } do
		last2 = nil
		for i = 0, 60 do
			local x = M.C[1] + s * (R0 - 14 + i * 9)
			local z = river(x)
			local a, b = M.warp(x, 0, z - 7), M.warp(x, 0, z + 7)
			local up = create(0, 1, 0)
			local cc = rgb(0.06, 0.24, 0.23, 1)
			local v1, v2 = g:v(a, up, cc), g:v(b, up, cc)
			if last2 then
				if s > 0 then g:tri(last2[1], last2[2], v1) g:tri(v1, last2[2], v2) else g:tri(last2[1], v1, last2[2]) g:tri(v1, v2, last2[2]) end
			end
			last2 = { v1, v2 }
		end
	end
	return G.place("canyon", "먼강", g, Enum.Material.SmoothPlastic, { far = true, refl = 0.15, shadow = false })
end
M.river = river
-- 메시를 못 쓰는 게임: 밟는 곳마다 물리와 똑같은 판을 깔고, 벼랑길 옆은 사암 벽으로 막는다
function M.plain()
	local Def = require(Shared.sim.maps.Canyon)
	local o = require(Shared.Config).ORIGIN.canyon
	local par = Instance.new("Folder")
	par.Name, par.Parent = "Ground", workspace.World.canyon
	local MAT = { floor = { "#c49470", "Sandstone" }, sand = { "#d9a06a", "Sand" }, cliff = { "#a96f50", "Sandstone" } }
	for i, b in Def.solids() do
		local m = MAT[b.tag]
		if not m or b.c.z > -0.2 then continue end
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Size = Vector3.new(b.h.x, b.h.y, b.h.z) * 8
		p.CFrame = CFrame.new(o.x + b.c.x * 4, o.y + b.c.y * 4 - 0.03, o.z + b.c.z * 4) * (if b.ax then CFrame.fromAxisAngle(Vector3.new(b.ax.x, b.ax.y, b.ax.z), b.a) else CFrame.new())
		p.Color, p.Material, p.Parent = Color3.fromHex(m[1]), Enum.Material[m[2]], par
	end
end
return M
