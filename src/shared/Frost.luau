--!nonstrict
--!native
--!optimize 2
-- 겨울 것들: 지붕에 얹힌 두툼한 눈, 고드름, 눈 쌓인 가문비나무, 눈 앉은 바위
local Shared = script.Parent
local Mesh, Noise = require(Shared.Mesh), require(Shared.Noise)
local create, dot, cross, norm, mag = vector.create, vector.dot, vector.cross, vector.normalize, vector.magnitude
local sin, cos, clamp, max, min, abs, sqrt = math.sin, math.cos, math.clamp, math.max, math.min, math.abs, math.sqrt
local fbm, vn = Noise.fbm, Noise.vn
local F = {}
local function rgb(r, g, b, k) k = k or 1 return Color3.new(clamp(r * k, 0, 1), clamp(g * k, 0, 1), clamp(b * k, 0, 1)) end
local UP = create(0, 1, 0)

-- 세 모서리 a, b, d 로 정한 네모 위에 두께 t 로 쌓인 눈을 m 에 붙인다
function F.slab(m, a, b, d, t, step, seed, up, r, wob)
	local U, W = b - a, d - a
	local lu, lv = mag(U), mag(W)
	r = min(r, lu / 2.05, lv / 2.05)
	local function tick(l)
		local n = max(2, math.round((l - 2 * r) / step))
		local o = { 0, 0.05 * r, 0.22 * r, 0.52 * r }
		for i = 0, n do table.insert(o, r * 0.9 + (l - 1.8 * r) * i / n) end
		for _, k in { 0.52, 0.22, 0.05, 0 } do table.insert(o, l - k * r) end
		return o
	end
	local function e(x, l) local k = 1 - min(1, min(x, l - x) / r) return sqrt(max(0, 1 - k * k)) end
	local us, vs, P, base = tick(lu), tick(lv), {}, #m.p
	local X, Y = #us, #vs
	for j, v in vs do
		for i, u in us do
			local eu, ev = (vn(v * 1.7 + seed, 3.1 + seed) - 0.5) * 2 * wob, (vn(u * 1.7 + seed, 9.7 + seed) - 0.5) * 2 * wob
			local k1, k2 = u / lu * 2 - 1, v / lv * 2 - 1
			k1, k2 = abs(k1) ^ 6 * (if k1 < 0 then -1 else 1), abs(k2) ^ 6 * (if k2 < 0 then -1 else 1)
			local h = t * (0.80 + 0.84 * (fbm(u * 0.9 + seed * 7.1, v * 0.9 + seed * 3.3, 3) - 0.5)) * e(u, lu) * e(v, lv)
			P[(j - 1) * X + i] = a + U * ((u + eu * k1) / lu) + W * ((v + ev * k2) / lv) + up * h
		end
	end
	local s = if dot(cross(U, W), up) < 0 then -1 else 1
	for j = 1, Y do
		for i = 1, X do
			local p = P[(j - 1) * X + i]
			local n = cross(P[(j - 1) * X + min(X, i + 1)] - P[(j - 1) * X + max(1, i - 1)], P[(min(Y, j + 1) - 1) * X + i] - P[(max(1, j - 1) - 1) * X + i]) * s
			n = if mag(n) < 1e-9 then up else norm(n)
			local q = 0.90 + 0.10 * clamp(dot(n, up), 0, 1) + 0.05 * (vn(p.x * 3 + p.y, p.z * 3) - 0.5)
			m:v(p, n, rgb(0.925, 0.945, 0.975, q))
		end
	end
	for j = 1, Y - 1 do
		for i = 1, X - 1 do
			local q = base + (j - 1) * X + i
			if s > 0 then m:tri(q, q + 1, q + X) m:tri(q + 1, q + X + 1, q + X) else m:tri(q, q + X, q + 1) m:tri(q + 1, q + X, q + X + 1) end
		end
	end
end
-- 처마 끝에서 자란 고드름
function F.icicles(m, a, b, s, seed)
	local R = Random.new(seed)
	local d = b - a
	local L = mag(d)
	local x = 0.1 + R:NextNumber() * 0.2
	while x < L - 0.05 do
		local big = R:NextNumber() < 0.2
		local l = (if big then R:NextNumber(0.38, 0.83) else R:NextNumber(0.08, 0.32)) * s
		local r = 0.014 + l * 0.044
		local p = a + d * (x / L) + create(0, 0.03, 0)
		local PT, RR, w = {}, {}, R:NextNumber(0, 6)
		for i = 0, 4 do
			local u = i / 4
			PT[i + 1] = p - UP * (l * u)
			RR[i + 1] = max(0.001, r * (1 - u) ^ 0.8 * (1 + 0.13 * sin(u * 17 + w)))
		end
		m:tube(PT, RR, 5, function(i) return rgb(0.80 + i * 0.03, 0.91 + i * 0.015, 0.97) end, { cap = false })
		x += 0.05 + R:NextNumber() * (if big then 0.24 else 0.17)
	end
end

-- 가문비나무 (키 1). lod 1 가까이, 2 중간
local NEEDLE, NEEDLE2, SNOW = { 0.150, 0.235, 0.185 }, { 0.255, 0.355, 0.265 }, { 0.945, 0.96, 0.985 }
local function c3(c, k) return rgb(c[1], c[2], c[3], k) end
local function mixc(a, b, t, k) return rgb(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, k) end
function F.spruce(seed, lod)
	local R = Random.new(seed)
	local m = Mesh.new()
	local near = lod == 1
	local function rr(a, b) return R:NextNumber(a, b) end
	m:tube({ create(0, -0.05, 0), create(0, 0.3, 0), create(0, 0.96, 0) }, { 0.022, 0.015, 0.002 }, if near then 6 else 3, rgb(0.30, 0.22, 0.17), { cap = false })
	-- 속이 비쳐 보이지 않게 어두운 심지
	m:tube({ create(0, 0.09, 0), create(0, 0.12, 0), create(0, 0.95, 0) }, { 0.02, 0.115, 0.004 }, if near then 7 else 5, function(i, a, p) return c3(NEEDLE, 0.55 + 0.3 * p.y) end, { cap = false })
	local W = if near then 15 else 10
	local a0 = rr(0, 6)
	for w = 0, W do
		local t = w / W
		local y = 0.10 + 0.86 * (1 - (1 - t) ^ 1.12)
		local L0 = 0.245 * (1.03 - y) ^ 0.86 + 0.012
		local n = if near then max(4, math.round(9 - t * 4)) else max(4, math.round(7 - t * 3))
		a0 += 2.4
		for i = 1, n do
			local an = a0 + (i + rr(-0.22, 0.22)) / n * 6.2832
			local L = L0 * rr(0.78, 1.12)
			local d = create(cos(an), 0, sin(an))
			local s = create(-d.z, 0, d.x)
			local o = create(0, y + rr(-0.012, 0.012) + L * 0.16, 0)
			local droop = rr(0.42, 0.62)
			local function ax(u) return o + d * (L * u) - UP * (L * (droop * u * u * 0.62 + 0.10 * u - 0.13 * max(0, u - 0.75))) end
			local br = rr(0.85, 1.12) * (0.72 + 0.4 * y)
			local wid = L * (if near then 0.36 else 0.46)
			-- 솔잎: 축에서 비스듬히 뻗은 잔가지 여러 갈래
			local K = if near then 6 else 3
			for k = 1, K do
				local u = 0.12 + 0.80 * (k - 0.5) / K
				local p, q = ax(u), ax(min(1, u + 0.95 / K))
				local ll = wid * sin(min(1, u * 1.15 + 0.22) * 2.9) + 0.006
				for _, e in { -1, 1 } do
					local tip = p + s * (e * ll) + d * (ll * 0.72) - UP * (ll * rr(0.34, 0.62))
					local nn = norm(UP * 0.8 + d * 0.5 + s * (e * 0.5))
					local c1, c2 = c3(NEEDLE, br * 0.8), c3(NEEDLE2, br * rr(0.85, 1.2))
					local A, B2, C = m:v(p, nn, c1), m:v(q, nn, c1), m:v(tip, nn, c2)
					local M2 = m:v((p + tip) * 0.5 - UP * (ll * 0.10) - d * (ll * 0.16), nn, c2)
					m:tri(A, B2, C) m:tri(A, C, B2) m:tri(A, C, M2) m:tri(A, M2, C)
				end
			end
			-- 끝순
			do
				local p, e = ax(0.86), ax(1.06)
				local c1, c2 = c3(NEEDLE, br), c3(NEEDLE2, br * 1.1)
				local w2 = wid * 0.30
				local nn = norm(UP + d)
				local A, B2, C = m:v(p - s * w2, nn, c1), m:v(p + s * w2, nn, c1), m:v(e, nn, c2)
				m:tri(A, B2, C) m:tri(A, C, B2)
			end
			-- 눈 뭉치: 가지 등을 따라 얹혀 있고 군데군데 끊겨 있다
			if rr(0, 1) < 0.93 then
				local u0, u1 = rr(0.10, 0.24), rr(0.74, 0.96)
				local H = if near then 5 else 3
				local pr
				for h = 0, H do
					local f = h / H
					local u = u0 + (u1 - u0) * f
					local ww = wid * (0.18 + 0.62 * sin(min(1, f * 0.9 + 0.14) * 3.0)) * rr(0.72, 1.12)
					local th = (0.018 + L * 0.085) * sin(clamp(f, 0.05, 0.95) * 3.14) ^ 0.6
					local p = ax(u)
					local dn = UP * (ww * 0.34)
					local l, c, r = p - s * ww - dn, p + UP * (th + 0.004), p + s * ww - dn
					local k = rr(0.95, 1.03)
					local V = { m:v(l + UP * 0.003, norm(UP * 0.55 - s), mixc(SNOW, { 0.70, 0.78, 0.92 }, 0.55, k)), m:v(c, norm(UP + d * (f * 0.7 - 0.1)), c3(SNOW, k)), m:v(r + UP * 0.003, norm(UP * 0.55 + s), mixc(SNOW, { 0.70, 0.78, 0.92 }, 0.55, k)) }
					if pr then
						m:tri(pr[1], V[1], V[2]) m:tri(pr[1], V[2], pr[2])
						m:tri(pr[2], V[2], V[3]) m:tri(pr[2], V[3], pr[3])
						m:tri(pr[1], V[2], V[1]) m:tri(pr[2], V[3], V[2])
					end
					pr = V
				end
			end
		end
	end
	m:blob(create(0, 0.965, 0), create(0.012, 0.03, 0.012), 0, c3(SNOW, 1))
	return m
end
-- 먼 나무 한 그루를 m 에 붙인다: 가지 층마다 삐죽삐죽한 짙은 치마 위에 끊어진 눈 치마가 걸린다
function F.far(m, p, h, R)
	local a0 = R:NextNumber(0, 6)
	local lean = create(R:NextNumber(-0.02, 0.02), 0, R:NextNumber(-0.02, 0.02)) * h
	local fat = R:NextNumber(0.82, 1.12)
	local n = 5
	local dk, dk2 = c3(NEEDLE, R:NextNumber(0.62, 0.86)), c3(NEEDLE2, R:NextNumber(0.62, 0.86))
	for i = 0, 4 do
		local y0 = 0.05 + i * 0.172
		local y1 = min(1, y0 + 0.34)
		local r = 0.225 * fat * (1.03 - y0) ^ 0.9
		local c = p + lean * y0
		local top = c + UP * (y1 * h)
		a0 += 1.1
		local pr
		local first
		for k = 0, n - 1 do
			local an = a0 + (k + R:NextNumber(-0.2, 0.2)) / n * 6.2832
			local d, d2 = create(cos(an), 0, sin(an)), create(cos(an + 0.63), 0, sin(an + 0.63))
			local q = r * R:NextNumber(0.86, 1.2)
			local tip = m:v(c + d * (q * h) + UP * ((y0 - 0.02) * h), norm(d + UP * 0.5), dk2)
			local dip = m:v(c + d2 * (r * 0.58 * h) + UP * ((y0 + 0.055) * h), norm(d2 + UP * 0.3), dk)
			local T = m:v(top, norm(d + UP), dk)
			if pr then m:tri(pr[3], pr[2], tip) m:tri(T, tip, dip) else first = tip m:tri(T, tip, dip) end
			pr = { tip, dip, T }
			-- 눈: 가지 하나를 덮는 세모. 드문드문 빠진다
			if R:NextNumber() < 0.74 then
				local s = create(-d.z, 0, d.x)
				local w = q * R:NextNumber(0.24, 0.40)
				local k1 = R:NextNumber(0.95, 1.02)
				local lift = UP * (0.012 * h)
				local A = m:v(c + d * (q * 0.10 * h) + UP * ((y1 - 0.055) * h) + lift, norm(UP + d), c3(SNOW, k1))
				local B = m:v(c + (d * (q * 0.70) - s * w) * h + UP * ((y0 + 0.052) * h) + lift, norm(UP + d * 0.8 - s * 0.6), mixc(SNOW, { 0.7, 0.78, 0.92 }, 0.4, k1))
				local C = m:v(c + d * (q * 0.86 * h) + UP * ((y0 + 0.022) * h) + lift, norm(UP + d), c3(SNOW, k1))
				local D = m:v(c + (d * (q * 0.70) + s * w) * h + UP * ((y0 + 0.052) * h) + lift, norm(UP + d * 0.8 + s * 0.6), mixc(SNOW, { 0.7, 0.78, 0.92 }, 0.4, k1))
				m:tri(A, C, B) m:tri(A, D, C)
			end
		end
		m:tri(pr[3], pr[2], first)
	end
end
-- 눈 앉은 바위: 위를 보는 면은 눈, 옆은 어두운 화강암
function F.rock(seed, d)
	local R = Random.new(seed)
	local P = {}
	for _ = 1, 13 do
		local z, a = R:NextNumber(-1, 1), R:NextNumber(0, 6.283)
		local k = sqrt(1 - z * z)
		table.insert(P, { create(cos(a) * k, z, sin(a) * k), R:NextNumber(0.62, 0.92) })
	end
	table.insert(P, { create(0, 1, 0.12), 0.72 })
	local ph = R:NextNumber(0, 9)
	local q = Mesh.ico(d)
	local V, N = {}, table.create(#q.V, vector.zero)
	for i, v in q.V do
		local s = 0.9 ^ 14
		for _, w in P do
			local e = dot(v, w[1]) / w[2]
			if e > 0 then s += e ^ 14 end
		end
		V[i] = v * (s ^ (-1 / 14) * (1 + 0.035 * sin(v.x * 7 + ph) * sin(v.y * 8 + ph * 2) + 0.02 * sin(v.z * 15 + v.x * 11 + ph) + 0.05 * (fbm(v.x * 2.4 + ph, v.y * 3.1 + v.z * 2.4, 3) - 0.5)))
	end
	for _, t in q.F do
		local n = cross(V[t[2]] - V[t[1]], V[t[3]] - V[t[1]])
		for k = 1, 3 do N[t[k]] += n end
	end
	local rock, snow = Mesh.new(), Mesh.new()
	local ir, is, K = {}, {}, {}
	for i, v in V do
		N[i] = norm(N[i])
		K[i] = N[i].y - 0.60 + (fbm(v.x * 2 + ph, v.z * 2 - ph, 3) - 0.5) * 0.7 + (if v.y < -0.2 then -1 else 0)
	end
	local function rc(i) local v = V[i] local g = 0.62 + 0.5 * fbm(v.x * 2.7 + ph, v.y * 4 + v.z * 2, 3) + 0.14 * clamp(N[i].y, -1, 1) - 0.22 * (Noise.ridged(v.x * 1.6 + ph, v.y * 1.4 + v.z, 3) - 0.4) return rgb(0.40, 0.42, 0.475, g) end
	local function get(M, I, i, c)
		if not I[i] then I[i] = M:v(V[i] + (if M == snow then N[i] * 0.02 else vector.zero), N[i], c(i)) end
		return I[i]
	end
	local function sc(i) return rgb(0.93, 0.95, 0.98, 0.94 + 0.06 * N[i].y) end
	local function cut(M, I, u, v, c)
		local a, b = min(u, v), max(u, v)
		local key = -(a * 65536 + b)
		if not I[key] then
			local t = clamp(K[a] / (K[a] - K[b]), 0.03, 0.97)
			I[key] = M:v(V[a] + (V[b] - V[a]) * t, norm(N[a] + (N[b] - N[a]) * t), c(if K[a] > 0 == (M == snow) then a else b))
		end
		return I[key]
	end
	for _, t in q.F do
		local u, v, w = t[1], t[2], t[3]
		local a, b, c = K[u] > 0, K[v] > 0, K[w] > 0
		if a == b and b == c then
			local M, I, f = if a then snow else rock, if a then is else ir, if a then sc else rc
			M:tri(get(M, I, u, f), get(M, I, v, f), get(M, I, w, f))
			continue
		end
		if a == b then u, v, w = w, u, v elseif a == c then u, v, w = v, w, u end
		local o = K[u] > 0
		local M, I, f = if o then snow else rock, if o then is else ir, if o then sc else rc
		M:tri(get(M, I, u, f), cut(M, I, u, v, f), cut(M, I, u, w, f))
		M, I, f = if o then rock else snow, if o then ir else is, if o then rc else sc
		local p1 = cut(M, I, u, v, f)
		M:tri(p1, get(M, I, v, f), get(M, I, w, f)) M:tri(p1, get(M, I, w, f), cut(M, I, u, w, f))
	end
	return rock, snow
end
return F
