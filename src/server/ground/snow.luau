--!nonstrict
--!native
--!optimize 2
-- 눈꽃 산장의 땅: 길, 눈 둑, 얼음 비탈, 벼랑, 먼 산이 모두 이 높이 함수 하나에서 나온다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Map, Noise = require(Shared.sim.maps.Snow), require(Shared.Noise)
local L, terrainCut = Map.L, Map.terrainCut
local vn, fbm, ridged = Noise.vn, Noise.fbm, Noise.ridged
local max, min, abs, sqrt, floor, clamp = math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp
local Z = L.road.z
local function sm(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function mix(a, b, k) return a + (b - a) * k end
local function smax(a, b, k) local h = max(k - abs(a - b), 0) / k return max(a, b) + h * h * k * 0.25 end
local function outside(x, z, x0, x1, z0, z1)
	local dx, dz = max(x0 - x, 0, x - x1), max(z0 - z, 0, z - z1)
	return if dx > 0 and dz > 0 then sqrt(dx * dx + dz * dz) else dx + dz
end
local function inside(x, z, x0, x1, z0, z1) return min(x - x0, x1 - x, z - z0, z1 - z) end
local function lip(d) return if d <= 0 then 0 elseif d < 0.22 then 0.22 - sqrt(0.0484 - d * d) else 0.22 + (d - 0.22) * 5.5 end
local I = L.ice
local function iceY(z) return I.y0 + (I.y1 - I.y0) * (z - I.z0) / (I.z1 - I.z0) end
local FLOORS = {
	{ L.top.x0, L.top.x1, L.top.z0, -0.1, function() return 12 end, 0 },
	{ L.basin.x0, L.basin.x1, L.basin.z0, L.basin.z1, function() return 7.8 end, 0 },
	{ L.road.x0 - 0.1, L.road.x1, Z - L.road.hw, Z + L.road.hw, function(x) return mix(7.8, 8.6, clamp((x - 5.5) / 16, 0, 1)) end, 1 },
	{ L.ridge.x0, L.ridge.x1 + 0.2, Z - L.ridge.hw, Z + L.ridge.hw, function() return 8.6 end, 1 },
}
local banks = {}
for _, s in Map.solids() do
	if s.tag ~= "bank" and s.tag ~= "cushion" then continue end
	local c, h = s.c, s.h
	local b = { x0 = c.x - h.x, x1 = c.x + h.x, z0 = c.z - h.z, z1 = c.z + h.z, ty = c.y + h.y, tz = 0, k = 0, w = 0 }
	if s.a then -- 비탈을 따라 기운 둑
		local a = -s.a
		local ny, nz = math.cos(a), -math.sin(a)
		b.ty, b.tz, b.k = c.y + ny * h.y, c.z + nz * h.y, math.tan(a)
		b.z0, b.z1 = b.tz - h.z * math.cos(a), b.tz + h.z * math.cos(a)
	end
	b.w = min(h.x, (b.z1 - b.z0) / 2)
	table.insert(banks, b)
end
local function mountains(x, z)
	local d = outside(x, z, -50, 104, -86, 26)
	if d <= 0 then return 0 end
	local m, e = sm(20, 330, d), 0.55 + 0.6 * vn(x * 0.0021 + 5, z * 0.0021 + 2)
	local h = m * (ridged(x * 0.0046 + 3.1, z * 0.0046 + 8.3, 6) * 205 * e + 26)
	if z < -86 then h -= 10 * sm(0, 60, -86 - z) * (1 - sm(120, 260, -86 - z)) end
	return h
end
local function base(x, z, f) return terrainCut(x, z) + (fbm(x * 0.16, z * 0.16, 3) - 0.5) * 1.5 * sm(1.5, 9, f) + mountains(x, z) end
-- 높이, 다져진 정도, 골 방향, 바위가 드러나는 정도
local function H(x, z)
	local f = outside(x, z, -6, 72, -31, 1)
	local h = base(x, z, f)
	local chute = 9
	if x > 5 and x < 22 and z > Z + 2 and z < Z + 21 then for _, l in L.road.lanes do chute = min(chute, abs(x - l)) end end
	if f < 60 then -- 가파른 비탈은 바위 턱으로: 턱 위에는 눈이 앉고 턱 앞은 거의 서 있다
		local e = 0.6
		local gx, gz = base(x + e, z, f) - h, base(x, z + e, f) - h
		local k = sm(0.62, 1.15, sqrt(gx * gx + gz * gz) / e) * sm(1.0, 1.9, chute) * (1 - sm(35, 60, f))
		if k > 0 then
			local st = 1.25 + 0.7 * vn(x * 0.11 + 4, z * 0.11)
			local n = (fbm(x * 0.21 + 3, z * 0.21 + 8, 3) - 0.5) * 3.4 + (vn(x * 0.9, z * 0.9 + 5) - 0.5) * 0.35
			local t = (h + n) / st
			local fl = floor(t)
			local fr = t - fl
			local ht = (fl + 0.16 * fr + 0.84 * sm(0.50, 0.86, fr)) * st - n
			h += (ht - h) * k * 0.92 + (ridged(x * 0.33, z * 0.33, 3) - 0.5) * 0.55 * k
		end
	end
	h += (fbm(x * 0.55 + 9, z * 0.55, 3) - 0.5) * 0.30 * sm(0.2, 1.6, min(f + 1, chute - 0.7))
	local pk, dir, rk, nf = 0, 0, 1, outside(x, z, I.x0, I.x1, I.z0, I.z1)
	local di = nf
	for _, F in FLOORS do
		local d = outside(x, z, F[1], F[2], F[3], F[4])
		nf = min(nf, d)
		if d > 3 then continue end
		local fy = F[5](x)
		local y = fy - lip(d)
		if y > h then h = if d > 0 then y else fy elseif d == 0 then h = fy end
		if d < 1.6 then rk = max(rk * sm(0.4, 1.6, d), sm(0.5, 1.7, fy - h)) end
		if d < 0.1 then
			local k = sm(-0.05, 0.45, inside(x, z, F[1], F[2], F[3], F[4]) + 0.12)
			if k > pk then pk, dir = k, F[6] end
		end
	end
	if di < 2 then
		local y, e = iceY(clamp(z, I.z0, I.z1)), inside(x, z, I.x0, I.x1, I.z0, I.z1)
		local q = y - lip(di)
		if di == 0 then q = y - 0.10 + 0.115 * (1 - sm(0.02, 0.30 + 0.35 * vn(z * 1.3, if x > 0 then 3 else 8), min(x - I.x0 + (if z > -16.2 and z < -12.2 then 0.25 else 0), I.x1 - x))) + 0.10 * (1 - sm(0, 0.5, e)) * (if z < -20 or z > -6 then 1 else 0) end
		if di == 0 or q > h then h = q end
	end
	-- 둑: 길 쪽은 삽으로 깎은 듯 서 있고, 바깥쪽은 밀려난 눈이 완만하게 흘러내린다
	if f < 8 then
		local out = sm(0.05, 0.8, nf) * sm(1.35, 2.1, chute)
		local slope = mix(5.5, 0.95 + 0.5 * vn(x * 0.5 + 7, z * 0.5), out)
		for _, b in banks do
			local d = outside(x, z, b.x0, b.x1, b.z0, b.z1)
			if d > 0.5 + 2.5 * out then continue end
			local r = min(0.42, b.w * 0.98)
			local t = b.ty + (clamp(z, b.z0, b.z1) - b.tz) * b.k + 0.03 + (vn(x * 1.3 + 4, z * 1.3) - 0.5) * 0.20
			local y
			if d == 0 then
				local e = min(1, inside(x, z, b.x0, b.x1, b.z0, b.z1) / r)
				y = t - (1 - sqrt(1 - (1 - e) * (1 - e))) * r * 0.9
			else y = t - mix(r * 0.9, 0.16, out) - d * slope - (if out > 0 then out * 0.22 * min(1, d) * (fbm(x * 1.1, z * 1.1 + 3, 2) - 0.2) else 0) end
			h = smax(h, y, 0.22 + 0.25 * out)
			if d < 0.5 then rk = min(rk, sm(1.2, 2.4, t - h)) end
		end
	end
	return h, pk, dir, rk
end

local create = vector.create
local function lin(c) return if c <= 0.0031308 then c * 12.92 else 1.055 * c ^ (1 / 2.4) - 0.055 end
local function rgb(r, g, b, k) return Color3.new(lin(clamp(r * k, 0, 1)), lin(clamp(g * k, 0, 1)), lin(clamp(b * k, 0, 1))) end
local M = { H = H, L = L, iceY = iceY, C = { 30, 9, -22 } }
-- 눈과 바위의 색
local function shade(x, y, z, n, cav, pk, dir, rk, w)
	local lo, hi = fbm(x * 0.21 + 3, z * 0.21 + y * 0.1, 3), vn(x * 1.7 + y, z * 1.7 - y)
	local far = sm(70, 200, sqrt((x - 30) ^ 2 + (z + 22) ^ 2))
	local a = clamp(cav * 1.6, -0.5, 0.35)
	local k = sm(0.30, 0.68, lo * 0.6 + hi * 0.4)
	local sh = 1 + a * 0.32
	local snow = rgb(mix(0.77, 0.90, k), mix(0.81, 0.90, k), mix(0.87, 0.915, k), min(1.06, sh))
	-- 바위: 어두운 화강암, 골마다 갈라진 금
	local led = fbm(x * 0.33 + z * 0.2, y * 0.9 + 4, 3)
	local cr = ridged(x * 0.5 + 9, y * 0.35 + z * 0.5, 3)
	local v = clamp(0.42 + (lo - 0.5) * 1.3 + (led - 0.5) * 1.2, 0, 1)
	local d = (0.70 + 0.55 * hi) * (1 + a * 1.1) * (1 - 0.42 * sm(0.55, 0.8, cr)) * mix(1.25, 1.5, far)
	local warm = sm(0.54, 0.74, vn(x * 0.06, z * 0.06 + y * 0.05))
	local rock = rgb(mix(0.080, 0.215, v) * (1 + 0.20 * warm), mix(0.092, 0.235, v) * (1 + 0.03 * warm), mix(0.120, 0.285, v) * (1 - 0.15 * warm), d)
	local cover = mix(0.50, 0.62, far)
	local st = 1 - sm(cover + 0.16, cover + 0.30, n.y + (lo - 0.5) * 0.30 + (1 - rk) * 0.8)
	local nr = n.y - cover + (led - 0.5) * 0.55 + (lo - 0.5) * 0.8 + (hi - 0.5) * 0.2 + a * 0.25
	if far > 0 then
		-- 먼 산: 골마다 눈이 흘러내리고 능선엔 바위가 드러난다
		local gl = ridged(x * 0.017 + 7, z * 0.017, 3) - 0.45
		nr = mix(nr, n.y - cover - gl * 0.75 + (fbm(x * 0.045, z * 0.045 + y * 0.02, 3) - 0.5) * 1.1, far)
	end
	return nr - 0.065 + (1 - st) * 1.2, snow, rock
end
-- 벼랑의 돌결: 층층이 갈라진 화강암
local function relief(p, n)
	local x, y, z = p.x, p.y, p.z
	local b = fbm(x * 0.42 + y * 0.31, z * 0.42 - y * 0.27, 3) - 0.5
	local r = ridged(x * 0.36 + y * 0.52 + 3, z * 0.36 + y * 0.44, 3)
	local yy = y * 0.85 + (vn(x * 0.35 + 9, z * 0.35) - 0.5) * 2.4
	local led = yy - floor(yy)
	return b * 1.05 - 0.55 * sm(0.42, 0.85, r) + 0.26 * (sm(0, 0.16, led) - led)
end
local function rockCol(p, n, d)
	local x, y, z = p.x, p.y, p.z
	local lo, hi = fbm(x * 0.21 + 3, z * 0.21 + y * 0.17, 3), fbm(x * 1.5 + y * 1.1, z * 1.5 - y * 0.9, 2)
	local v = clamp(0.42 + (lo - 0.5) * 1.5, 0, 1)
	local k = (0.60 + 0.62 * hi) * clamp(1.02 + d * 0.75, 0.42, 1.35) * (0.86 + 0.22 * n.y)
	local warm = sm(0.50, 0.70, vn(x * 0.09, z * 0.09 + y * 0.12))
	return rgb(mix(0.085, 0.225, v) * (1 + 0.24 * warm), mix(0.096, 0.240, v) * (1 + 0.04 * warm), mix(0.120, 0.278, v) * (1 - 0.18 * warm), k)
end
-- 먼 산의 바위 얼굴: 골을 따라 눈줄기가 흘러내린다
local function reliefFar(p, n)
	local x, y, z = p.x, p.y, p.z
	return (fbm(x * 0.055 + y * 0.03, z * 0.055 - y * 0.02, 3) - 0.5) * 7 - 3.5 * sm(0.4, 0.85, ridged(x * 0.045 + 3, z * 0.045 + y * 0.02, 3))
end
local function farCol(p, n, d)
	local x, y, z = p.x, p.y, p.z
	local lo, hi = vn(x * 0.05 + y * 0.09, z * 0.05 - y * 0.07), vn(x * 0.21 + y * 0.12, z * 0.21 - y * 0.16)
	local k = (0.75 + 0.45 * hi) * clamp(1 + d * 0.09, 0.6, 1.3)
	local w = sm(0.52, 0.66, n.y * 0.55 + (vn(x * 0.13 + 5, z * 0.13 + y * 0.03) - 0.5) * 0.9 + (lo - 0.5) * 0.5 - d * 0.045 + 0.10)
	return rgb(mix(mix(0.15, 0.27, lo) * k, 0.86, w), mix(mix(0.165, 0.28, lo) * k, 0.88, w), mix(mix(0.20, 0.32, lo) * k, 0.91, w), 1)
end
-- 설상차가 다져 놓은 길: 결을 따라 난 잔골과 발자국
local function groomed(G, Mesh)
	local WHITE, BLUE = { 0.80, 0.85, 0.905 }, { 0.50, 0.61, 0.78 }
	for fi, F in FLOORS do
		local m = Mesh.new()
		local x0, x1, z0, z1, along = F[1], F[2], F[3], F[4], F[6] == 1
		if fi == 1 then z1 = 0.3 end
		if fi == 3 then x0 += 0.1 elseif fi == 4 then x1 = 40 end
		local a0, a1, b0, b1 = if along then z0 else x0, if along then z1 else x1, if along then x0 else z0, if along then x1 else z1
		local pitch = 0.17
		local nA, nB = math.round((a1 - a0) / pitch) * 2, math.round((b1 - b0) / 0.42)
		local id = {}
		for i = 0, nA do
			for j = 0, nB do
				local a, b = a0 + (a1 - a0) * i / nA, b0 + (b1 - b0) * j / nB
				local edge = min(a - a0, a1 - a, b - b0, b1 - b)
				local aa = a + (fbm(b * 0.35 + fi, a * 0.2, 2) - 0.5) * 0.24 * sm(0, 0.5, edge)
				local x, z = if along then b else aa, if along then aa else b
				local brk = sm(0.30, 0.55, fbm(x * 0.5 + 5, z * 0.5, 3) + (vn(x * 2.3, z * 2.3) - 0.5) * 0.2) * sm(0.05, 0.5, edge)
				local up = if i % 2 == 0 then 1 else 0
				local y = F[5](x) + 0.012 - (1 - up) * 0.045 * brk + (vn(x * 1.1, z * 1.1) - 0.5) * 0.03 - 0.07 * (1 - sm(-0.02, 0.07, edge))
				local k = (1 - up) * brk
				local s = 0.92 + 0.13 * vn(x * 0.7 + 3, z * 0.7)
				local s2 = if i % 4 < 2 then 0.06 else -0.06
				local nn = if along then create(0, 1, s2 * brk * 3) else create(s2 * brk * 3, 1, 0)
				id[i * (nB + 1) + j] = m:v(create(x, y, z), vector.normalize(nn), rgb(mix(WHITE[1], BLUE[1], k * 0.75), mix(WHITE[2], BLUE[2], k * 0.75), mix(WHITE[3], BLUE[3], k * 0.75), s))
			end
		end
		for i = 0, nA - 1 do
			for j = 0, nB - 1 do
				local p, q, r, t = id[i * (nB + 1) + j], id[i * (nB + 1) + j + 1], id[(i + 1) * (nB + 1) + j], id[(i + 1) * (nB + 1) + j + 1]
				if along then m:tri(p, r, q) m:tri(q, r, t) else m:tri(p, q, r) m:tri(q, t, r) end
			end
		end
		-- 발자국
		local R = Random.new(fi * 7)
		for _ = 1, math.floor((x1 - x0) * (z1 - z0) * 1.6) do
			local x, z, an = R:NextNumber(x0 + 0.4, x1 - 0.4), R:NextNumber(z0 + 0.4, z1 - 0.4), (if along then math.pi / 2 else 0) + R:NextNumber(-0.6, 0.6)
			local c, s, y = math.cos(an), math.sin(an), F[5](x) + 0.034
			local cc = m:v(create(x, y - 0.012, z), create(0, 1, 0), rgb(0.56, 0.66, 0.82, 1))
			local ring, r2 = {}, {}
			for k = 0, 9 do
				local t = k / 10 * 6.2832
				local u, v = math.cos(t), math.sin(t)
				local function at(f) return create(x + (u * 0.10 * c + v * 0.19 * s) * f, y, z + (-u * 0.10 * s + v * 0.19 * c) * f) end
				local o = create(u * c + v * s, 0, -u * s + v * c)
				ring[k + 1] = m:v(at(0.72), vector.normalize(create(-o.x * 0.9, 1, -o.z * 0.9)), rgb(0.60, 0.70, 0.85, 1))
				r2[k + 1] = m:v(at(1.1) - create(0, 0.02, 0), vector.normalize(create(o.x * 0.35, 1, o.z * 0.35)), rgb(0.82, 0.865, 0.915, 1))
			end
			for k = 1, 10 do
				local q = k % 10 + 1
				m:tri(cc, ring[k], ring[q])
				m:tri(ring[k], r2[k], r2[q]) m:tri(ring[k], r2[q], ring[q])
			end
		end
		G.breathe()
		if not G.place("snow", "다진길" .. fi, m, Enum.Material.Snow, { shadow = false }) then return false end
	end
	return true
end
-- 얼음 비탈: 속이 들여다보이는 푸른 얼음, 하얀 금
local function ice(G, Mesh)
	local m, n, k = Mesh.new(), 34, 90
	local a = math.atan2(I.y1 - I.y0, I.z1 - I.z0)
	local up = create(0, math.cos(a), -math.sin(a))
	local id = {}
	local function at(x, z, d) return create(x, iceY(z) + d, z) end
	for j = 0, k do
		for i = 0, n do
			local x, z = mix(I.x0, I.x1, i / n), mix(I.z0, I.z1, j / k)
			local e = min(x - I.x0, I.x1 - x) + (if z > -16.2 and z < -12.2 and x < 0 then 0.4 else 0)
			local milk, swp = sm(0.34, 0.68, fbm(x * 0.35, z * 0.35, 3)), vn(x * 3.1, z * 0.35)
			local fr = sm(0.50, 0.74, (1 - sm(0, 0.75, min(e, z - I.z0 + 0.1, I.z1 - z + 0.1))) * 1.02 + (fbm(x * 1.3, z * 0.8, 3) - 0.5) * 0.9 + 0.12 + (swp - 0.5) * 0.25)
			local s = 0.9 + 0.22 * vn(x * 2.3, z * 2.3)
			id[j * (n + 1) + i] = m:v(at(x, z, 0.012), up, rgb(mix(mix(0.075, 0.27, milk) * s, 0.80, fr), mix(mix(0.24, 0.47, milk) * s, 0.86, fr), mix(mix(0.30, 0.53, milk) * s, 0.90, fr), 1))
		end
	end
	for j = 0, k - 1 do
		for i = 0, n - 1 do
			local q = j * (n + 1) + i
			m:tri(id[q], id[q + n + 1], id[q + 1]) m:tri(id[q + 1], id[q + n + 1], id[q + n + 2])
		end
	end
	if not G.place("snow", "얼음", m, Enum.Material.Ice, { shadow = false, refl = 0.09 }) then return false end
	-- 금: 굵은 줄기에서 갈라져 나간다. 깊은 곳의 금은 넓고 흐리다
	local c, R = Mesh.new(), Random.new(5)
	local function seg(a1, b1, a2, b2, y, c1, c2)
		local p1, p2, p3, p4 = c:v(at(a1[1], a1[2], y), up, c1), c:v(at(b1[1], b1[2], y), up, c2), c:v(at(b2[1], b2[2], y), up, c2), c:v(at(a2[1], a2[2], y), up, c1)
		c:tri(p1, p2, p3) c:tri(p1, p3, p4) c:tri(p1, p3, p2) c:tri(p1, p4, p3)
	end
	local function line(x, z, an, len, w, d)
		local px, pz, pw, pa = x, z, 0.002, an
		local steps = math.ceil(len / 0.3)
		for i = 1, steps do
			local na = pa + R:NextNumber(-0.16, 0.16)
			if R:NextNumber() < 0.12 then na += R:NextNumber(-0.7, 0.7) end
			local qx, qz = px + math.cos(na) * 0.3, pz + math.sin(na) * 0.3
			if qx < I.x0 + 0.10 or qx > I.x1 - 0.10 or qz < I.z0 + 0.10 or qz > I.z1 - 0.10 then return end
			local ww = w * R:NextNumber(0.5, 1.4) * math.sin(math.min(1, i / steps + 0.08) * 2.9) + 0.003
			local s1, c1, s2, c2 = math.sin(pa), math.cos(pa), math.sin(na), math.cos(na)
			local wh, mk = rgb(0.86, 0.92, 0.94, 1), rgb(0.42, 0.62, 0.68, 1)
			seg({ px - s1 * -pw, pz + c1 * -pw }, { px - s1 * pw, pz + c1 * pw }, { qx - s2 * -ww, qz + c2 * -ww }, { qx - s2 * ww, qz + c2 * ww }, 0.022, wh, wh)
			if w > 0.012 then -- 금 아래로 비치는 뿌연 면
				local g1, g2 = pw * 5, ww * 5
				seg({ px + s1 * 0, pz }, { px - s1 * g1, pz + c1 * g1 }, { qx, qz }, { qx - s2 * g2, qz + c2 * g2 }, 0.017, mk, rgb(0.28, 0.50, 0.57, 1))
			end
			if d > 0 and R:NextNumber() < 0.16 then line(qx, qz, na + (if R:NextNumber() < 0.5 then 1 else -1) * R:NextNumber(0.6, 1.2), len * R:NextNumber(0.3, 0.6), w * 0.6, d - 1) end
			px, pz, pw, pa = qx, qz, ww, na
		end
	end
	for i = 1, 11 do line(if i % 2 == 0 then I.x0 + 0.12 else I.x1 - 0.12, mix(I.z0, I.z1, (i - 0.4) / 11.5), R:NextNumber(-0.55, 0.55) + (if i % 2 == 0 then 0 else math.pi), R:NextNumber(3, 5.5), R:NextNumber(0.014, 0.03), 2) end
	for i = 1, 16 do line(R:NextNumber(I.x0 + 0.5, I.x1 - 0.5), mix(I.z0, I.z1, (i - 0.5) / 16), R:NextNumber(0, 6.28), R:NextNumber(0.8, 2), R:NextNumber(0.006, 0.011), 1) end
	return G.place("snow", "금", c, Enum.Material.SmoothPlastic, { shadow = false })
end
function M.build(G)
	local Mesh = require(Shared.Mesh)
	M.warp = G.warp(M.C, 130, 300)
	local ok = G.grid("snow", {
		xs = G.axis({ { -8, 6.4, 0.24 }, { 6.4, 40.5, 0.38 }, { 40.5, 74, 0.7 } }, -560, 640, 0.065, 11),
		zs = G.axis({ { -29.4, -21.4, 0.22 }, { -21.4, 0.6, 0.36 } }, -660, 440, 0.065, 11),
		H = function(x, z)
			local h, pk, dir, rk = H(x, z)
			if pk > 0.3 or inside(x, z, I.x0, I.x1, I.z0, I.z1) > 0.15 then h -= 0.09 end -- 다진 길과 얼음은 따로 덮는다
			if x > -8 and x < 8 and z > 0 and z < 16.4 then h = min(h, 11.9) end
			return h, pk, dir, rk
		end,
		shade = shade, warp = M.warp, matA = Enum.Material.Snow, matB = Enum.Material.Rock, far = 125, c = M.C, rough = { len = 0.75, pass = 3, d = relief, col = rockCol }, roughFar = { len = 5, pass = 3, d = reliefFar, col = farCol },
	})
	return ok and groomed(G, Mesh) and ice(G, Mesh)
end
return M
