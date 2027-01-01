--!nonstrict
--!native
--!optimize 2
-- 나무와 풀. 줄기에서 가지가 갈라지고, 잎은 한 장 한 장 진짜 면이다.
local Mesh = require(script.Parent.Mesh)
local create, dot, cross, norm, mag = vector.create, vector.dot, vector.cross, vector.normalize, vector.magnitude
local sin, cos, clamp, max, min, floor = math.sin, math.cos, math.clamp, math.max, math.min, math.floor
local F = {}
local function rng(s)
	local r = Random.new(s)
	return function(a: number?, b: number?) return if a then a + (b - a) * r:NextNumber() else r:NextNumber() end
end
local function rgb(r, g, b) return Color3.new(clamp(r, 0, 1), clamp(g, 0, 1), clamp(b, 0, 1)) end
local function shade(c, k, h) return rgb(c[1] * k * (1 + (h or 0)), c[2] * k, c[3] * k * (1 - (h or 0))) end

local KIND = {
	cherry = {
		trunk = 1.55, lean = 0.36, r = 0.19, bark = { 0.52, 0.41, 0.38 }, core = { 0.90, 0.60, 0.70 }, leaf = { 1.0, 0.76, 0.84 }, leaf2 = { 1.0, 0.90, 0.93 }, len = 0.16, wid = 0.075, dens = 27, droop = 0, round = true,
		blobs = function(R)
			local o = { { 0, 4.15, 0, 1.5, 1.0, 1.5 } }
			for i = 0, 7 do
				local a, q = i / 8 * 6.28 + R(0, 0.5), 1.4 + R() * 0.65
				table.insert(o, { cos(a) * q, 3.05 + R() * 1.05, sin(a) * q, 0.92 + R() * 0.34, 0.62 + R() * 0.2, 0.92 + R() * 0.34 })
			end
			return o
		end,
	},
	broad = {
		trunk = 2.1, lean = 0.2, r = 0.21, bark = { 0.60, 0.50, 0.40 }, core = { 0.20, 0.35, 0.12 }, leaf = { 0.36, 0.56, 0.19 }, leaf2 = { 0.55, 0.70, 0.25 }, len = 0.30, wid = 0.092, dens = 19, droop = 0.25,
		blobs = function(R)
			local o = { { 0, 5.15, 0, 1.4, 1.15, 1.4 } }
			for i = 0, 8 do
				local a, q = i / 9 * 6.28 + R(0, 0.5), 1.05 + R() * 0.75
				table.insert(o, { cos(a) * q, 3.35 + (i % 3) * 0.62 + R() * 0.5, sin(a) * q, 0.82 + R() * 0.38, 0.66 + R() * 0.26, 0.82 + R() * 0.38 })
			end
			return o
		end,
	},
	pine = { flat = true, trunk = 6.2, lean = 0.75, r = 0.17, bark = { 0.66, 0.42, 0.29 }, core = { 0.11, 0.24, 0.13 }, leaf = { 0.19, 0.38, 0.18 }, leaf2 = { 0.34, 0.53, 0.23 }, len = 0.31, wid = 0.017, dens = 34 },
}
local PADS = { { 0, 0.25, 6.6, 6.8, 0.75, 0.95 }, { 0.7, 1.0, 6.2, 6.5, 0.65, 0.85 }, { 0.8, 1.15, 5.95, 6.25, 0.65, 0.9 }, { 1.25, 1.65, 5.45, 5.75, 0.7, 0.95 }, { 1.3, 1.7, 5.2, 5.5, 0.65, 0.95 }, { 1.7, 2.1, 4.75, 5.0, 0.75, 1.0 }, { 1.5, 1.95, 4.4, 4.65, 0.6, 0.85 }, { 1.9, 2.35, 3.95, 4.2, 0.65, 0.9 }, { 1.5, 1.9, 3.45, 3.65, 0.45, 0.6 } }

local function bez(a, b, c, t) local u = 1 - t return a * (u * u) + b * (2 * u * t) + c * (t * t) end

-- 줄기 메시, 잎 메시를 따로 돌려준다 (재질이 다르다). lod: 1 가까이, 2 멀리
function F.tree(kind, seed, lod)
	local K = KIND[kind]
	local R = rng(seed)
	local W, L = Mesh.new(), Mesh.new()
	local far = lod == 2
	local la, bend = R() * 6.28, R(0.5, 1) * (if R() < 0.5 then 1 else -1)
	local function tp(t)
		local s = K.lean
		local p = create(cos(la) * s * sin(t * 2.4 * bend) * 0.8, K.trunk * t, sin(la) * s * sin(t * 2.4 * bend + 0.4 * t))
		if K.flat then p += create(0.2 * sin(t * 7.5 + la * 3), 0, 0.17 * sin(t * 6.1 + la * 5 + 1)) * math.sqrt(t) end
		return p
	end
	local blobs = {}
	if K.flat then
		local a0 = R() * 6.28
		for i, q in PADS do
			local a, d, r, y = a0 + i * 2.4 + R(0, 0.7), R(q[1], q[2]), R(q[5], q[6]), R(q[3], q[4])
			local c = tp(clamp((y - 0.3) / K.trunk, 0, 1))
			table.insert(blobs, { c.x + cos(a) * d, y, c.z + sin(a) * d, r, 0.20 + R() * 0.07, r * (0.75 + R() * 0.35) })
		end
	else
		blobs = K.blobs(R)
		local t = tp(1)
		for _, b in blobs do b[1] += t.x * 0.8 b[3] += t.z * 0.8 end
	end
	-- 줄기
	local bark = K.bark
	local function barkC(y, k)
		local up = if K.flat then clamp((y - 1.2) / 2.5, 0, 1) else 0
		if not K.flat then k *= 0.8 + 0.2 * clamp(y / 1.5, 0, 1) return rgb(bark[1] * k, bark[2] * k, bark[3] * k) end
		return rgb(bark[1] * (0.62 + 0.42 * up) * k, bark[2] * (0.78 + 0.1 * up) * k, bark[3] * (0.85 + 0.05 * up) * k)
	end
	local nT = if far then 4 elseif K.flat then 16 else 7
	local P, Q = {}, {}
	for i = 0, nT do
		local t = i / nT
		P[i + 1] = tp(t) - (if i == 0 then create(0, 0.45, 0) else vector.zero)
		Q[i + 1] = K.r * (1 - 0.62 * t) * (1 + 0.75 * math.exp(-t * K.trunk * 2.2))
	end
	W:tube(P, Q, if far then 5 else 9, function(i, a, p) return barkC(p.y, 0.92 + 0.12 * sin(a * 4 + i * 1.7)) end, { wob = if far then 0 else 0.1 })
	-- 뿌리목
	if not far then
		for i = 0, 4 do
			local a = i * 1.26 + R(0, 0.5)
			local d = create(cos(a), 0, sin(a))
			W:tube({ create(0, 0.34, 0) + d * K.r * 0.8, create(0, 0.08, 0) + d * K.r * 1.9, create(0, -0.18, 0) + d * K.r * 3.2 }, { K.r * 0.45, K.r * 0.34, K.r * 0.12 }, 5, barkC(0, 0.92), { cap = false })
		end
	end
	-- 가지
	local function limb(a, m, b, r0, r1, y)
		local n = if far then 2 else 5
		local BP, BR = {}, {}
		for k = 0, n do BP[k + 1] = bez(a, m, b, k / n) BR[k + 1] = r0 + (r1 - r0) * k / n end
		W:tube(BP, BR, if far then 3 elseif r0 > 0.07 then 7 else 5, barkC(y, 0.92), { cap = false })
	end
	local function twigs(a, m, b, B, r0, n)
		if far then return end
		for k = 1, n do
			local an = k * 1.4 + R(0, 0.8)
			local q0 = bez(a, m, b, R(0.55, 0.95))
			local q1 = b + create(cos(an) * B[4] * R(0.5, 0.85), (if K.flat then 0.02 else R(-0.1, 0.6)) * B[5], sin(an) * B[6] * R(0.5, 0.85))
			W:tube({ q0, (q0 + q1) * 0.5 + create(0, if K.flat then -0.03 else 0.08, 0), q1 }, { r0, r0 * 0.7, r0 * 0.3 }, 3, barkC(B[2], 0.88), { cap = false })
		end
	end
	if K.flat then
		for i, b in blobs do
			if i == 1 then continue end
			local e = create(b[1], b[2] - 0.08, b[3])
			local a = tp(clamp((b[2] - R(0.35, 0.75)) / K.trunk, 0.35, 0.98))
			local m = (a + e) * 0.5 + create(R(-0.15, 0.15), R(-0.1, 0.12), R(-0.15, 0.15))
			limb(a, m, e, 0.058, 0.02, b[2])
			twigs(a, m, e, b, 0.02, 4)
		end
	else -- 굵은 가지 서너 개가 뻗고, 저마다 둘로 갈라져 잎 덩어리로 들어간다
		local top = tp(1)
		local b1 = blobs[1]
		limb(top - create(0, 0.1, 0), top + create(0.18, 0.9, -0.12), create(b1[1], b1[2], b1[3]), K.r * 0.42, 0.03, b1[2])
		for i = 2, #blobs, 2 do
			local b, d = blobs[i], blobs[i + 1] or blobs[1]
			local eb, ed = create(b[1], b[2], b[3]), create(d[1], d[2], d[3])
			local a = tp(R(0.74, 0.97))
			local mid = (eb + ed) * 0.5
			local h = a + (mid - a) * 0.52 + create(R(-0.12, 0.12), R(-0.22, 0.02), R(-0.12, 0.12))
			local o = (mid - a) * create(1, 0, 1)
			limb(a, a + o * 0.18 + create(0, (h.y - a.y) * 0.62, 0), h, K.r * 0.46, K.r * 0.30, h.y)
			for _, q in { { eb, b }, { ed, d } } do
				local m = (h + q[1]) * 0.5 + create(R(-0.16, 0.16), R(0.02, 0.2), R(-0.16, 0.16))
				limb(h, m, q[1], K.r * 0.28, 0.02, q[1].y)
				twigs(h, m, q[1], q[2], 0.018, 3)
			end
		end
	end
	-- 잎 덩어리
	local lo, hi, cen = 99, -99, vector.zero
	for _, b in blobs do lo = min(lo, b[2] - b[5]) hi = max(hi, b[2] + b[5]) cen += create(b[1], b[2], b[3]) end
	cen /= #blobs
	local function inside(p, me)
		local q = 9
		for j, b in blobs do
			if j ~= me then q = min(q, mag((p - create(b[1], b[2], b[3])) / create(b[4], b[5], b[6]))) end
		end
		return q
	end
	for i, b in blobs do
		local c, r = create(b[1], b[2], b[3]), create(b[4], b[5], b[6])
		local ph = R() * 9
		local cs = if K.flat then 0.60 else 0.78
		L:blob(c - (if K.flat then create(0, 0.02, 0) else vector.zero), r * cs * (if K.flat then create(1, 0.7, 1) else vector.one), if far or K.flat then 1 else 2, function(n, p)
			local y = clamp((p.y - lo) / (hi - lo), 0, 1)
			return shade(K.core, (0.62 + 0.5 * clamp(n.y * 0.5 + 0.5, 0, 1)) * (0.75 + 0.35 * y))
		end, function(v) return 1 + 0.13 * sin(v.x * 5 + ph) * sin(v.y * 6 + ph * 2) + 0.09 * sin(v.z * 8 + ph * 3) * sin(v.x * 7 - ph) end)
		local area = if K.flat then r.x * r.z * 3.3 else (r.x * r.z + r.x * r.y + r.y * r.z) * 4.1
		local n = math.ceil(area * K.dens * (if far then 0.34 else 1))
		local big = if far then 1.8 else 1
		for k = 1, n do
			local y = if K.flat then 1 - 1.62 * ((k - 0.5) / n) else 1 - 1.86 * ((k - 0.5) / n)
			local a = k * 2.39996 + R(0, 0.5)
			local h = math.sqrt(max(0, 1 - y * y))
			local v = create(cos(a) * h, y, sin(a) * h)
			local p = c + v * r * (if K.flat then R(0.55, 0.98) else R(0.76, 1.0))
			local q = inside(p, i)
			if q < 0.86 then continue end
			local out = norm(v / r)
			local nn = norm(out * 0.7 + norm(p - cen) * 0.45 + create(0, 0.3, 0))
			local up
			if K.flat then up = norm(create(v.x * 1.0 + R(-0.6, 0.6), 0.55 + R() * 0.7, v.z * 1.0 + R(-0.6, 0.6)))
			else up = norm(out * 0.55 + create(R(-0.8, 0.8), R(-0.75, 0.6) - K.droop, R(-0.8, 0.8))) end
			local side = cross(up, out + create(R(-0.4, 0.4), R(-0.4, 0.4), R(-0.4, 0.4)))
			if mag(side) < 0.05 then continue end
			side = norm(side)
			local ao = (0.60 + 0.40 * clamp((q - 0.86) / 0.5, 0, 1)) * (0.70 + 0.34 * clamp(v.y * 0.6 + 0.5, 0, 1)) * (0.86 + 0.18 * clamp((p.y - lo) / (hi - lo), 0, 1))
			local br, hue = R(0.88, 1.12) * ao, R(-0.06, 0.06)
			local col = if R() < 0.36 then K.leaf2 else K.leaf
			local c1, c2 = shade(col, br * 0.80, hue), shade(col, br * 1.06, hue)
			local s = R(0.75, 1.25) * big
			if K.flat then -- 솔잎 뭉치: 바늘 같은 잎 여럿이 부채처럼
				local m = if far then 4 else 7
				for j = 1, m do
					local w = (j - (m + 1) / 2) / m
					local u2 = norm(up + side * w * 2.0 + out * R(-0.4, 0.5))
					local s2 = norm(cross(u2, out + create(R(-0.4, 0.4), 0.1, R(-0.4, 0.4)))) * (K.wid * s * (if far then 1.5 else 1))
					local e = p + u2 * (K.len * s * R(0.75, 1.15))
					local A, D, E = L:v(p - s2, nn, c1), L:v(p + s2, nn, c1), L:v(e, norm(nn + u2 * 0.4), c2)
					L:tri(A, D, E) L:tri(A, E, D)
				end
			elseif K.round then -- 꽃송이: 작은 꽃잎 다섯이 둥글게
				local f = norm(out + create(R(-0.55, 0.55), R(-0.35, 0.55), R(-0.55, 0.55)))
				local x = norm(cross(f, create(0.31, 1, 0.17)))
				local y2 = cross(f, x)
				local rr, a0 = K.len * s * (if far then 1.05 else 0.95), R() * 6.28
				local cc = L:v(p, nn, shade(K.leaf, br * 0.78, hue))
				local ring, m = {}, 5
				for j = 0, m - 1 do
					local an = a0 + j / m * 6.2832
					local q2 = rr * (if j % 2 == 0 then 1 else 0.9)
					local dr = x * cos(an) + y2 * sin(an)
					ring[j + 1] = L:v(p + dr * q2 + f * (0.35 * q2), norm(nn + dr * 0.35), c2)
				end
				for j = 1, m do L:tri(cc, ring[j], ring[j % m + 1]) end
			else
				local function one(q0, u2, w, k)
					local s2 = norm(cross(u2, w))
					local fn = cross(s2, u2)
					if dot(fn, out) < 0 then s2 = -s2 fn = -fn end
					local l, wd = K.len * s * k, K.wid * s * k
					local a, b2, m2, t2 = L:v(q0, nn, c1), nil, nil, nil
					b2 = L:v(q0 + u2 * l * 0.42 + s2 * wd + fn * 0.02, norm(nn + s2 * 0.4), c2)
					t2 = L:v(q0 + u2 * l - create(0, l * 0.12, 0), norm(nn + u2 * 0.25), c2)
					m2 = L:v(q0 + u2 * l * 0.42 - s2 * wd + fn * 0.02, norm(nn - s2 * 0.4), c1)
					L:tri(a, b2, t2) L:tri(a, t2, m2)
				end
				one(p, up, out, 1)
				if not far then
					for _, e in { -1, 1 } do
						local u2 = norm(up * 0.66 + side * e * 0.8 + out * 0.15)
						one(p + up * K.len * 0.16 * s, u2, out, 0.86)
					end
				end
			end
		end
	end
	return W, L
end

-- 멀리서 보는 나무 숲: 나무 서너 그루를 한 덩어리로. 집과 집 사이를 메운다
function F.grove(seed)
	local R = rng(seed)
	local L = Mesh.new()
	local K = KIND.broad
	local B = {}
	local n, a0 = 3 + seed % 2, R() * 6.28
	for i = 1, n do
		local a, q = a0 + i / n * 6.28 + R(-0.4, 0.4), R(0.9, 1.7)
		local x, z, h, r = cos(a) * q, sin(a) * q, R(2.3, 3.9), R(0.95, 1.35)
		L:tube({ create(x * 0.8, -0.9, z * 0.8), create(x * 0.9, h * 0.5, z * 0.9), create(x, h, z) }, { 0.17, 0.12, 0.08 }, 4, function(_, _, p) return rgb(0.40, 0.33, 0.27) end, { cap = false })
		table.insert(B, { create(x, h, z), create(r, r * R(0.8, 1.0), r) })
		local b = a + R(1.4, 2.4)
		table.insert(B, { create(x + cos(b) * r * 0.75, h - R(0.35, 0.8), z + sin(b) * r * 0.75), create(r, r * 0.8, r) * R(0.66, 0.85) })
	end
	for i, b in B do
		local c, r, ph = b[1], b[2], R() * 9
		local tone = R(0.86, 1.12)
		local hue = R(-0.10, 0.08)
		local function lit(p, v) -- 위는 햇빛, 아래와 덩어리 사이는 그늘
			local q = 9
			for j, o in B do if j ~= i then q = min(q, mag((p - o[1]) / o[2])) end end
			return (0.52 + 0.52 * clamp(v.y * 0.6 + 0.5, 0, 1)) * (0.62 + 0.38 * clamp((q - 0.8) / 0.6, 0, 1)) * (0.80 + 0.24 * clamp(p.y / 4, 0, 1)) * tone
		end
		L:blob(c, r * 0.9, 1, function(m, p) return shade(K.leaf, 0.82 * lit(p, m), hue) end, function(v) return 1 + 0.15 * sin(v.x * 5 + ph) * sin(v.y * 6 + ph * 2) + 0.10 * sin(v.z * 8 + ph * 3) end)
		local m = floor(26 * r.x)
		for k = 1, m do
			local y = 1 - 1.7 * ((k - 0.5) / m)
			local a, h = k * 2.39996 + R(0, 0.5), math.sqrt(max(0, 1 - y * y))
			local v = create(cos(a) * h, y, sin(a) * h)
			local p = c + v * r * R(0.86, 1.02)
			local hid = false
			for j, o in B do if j ~= i and mag((p - o[1]) / o[2]) < 0.9 then hid = true break end end
			if hid then continue end
			local nn = norm(v * 0.8 + create(0, 0.35, 0))
			local up = norm(v * 0.35 + create(R(-1, 1), R(-0.5, 0.7), R(-1, 1)))
			local side = norm(cross(up, v + create(0.13, 0.2, 0.07)))
			local br = R(0.9, 1.15) * lit(p, v)
			local col = if R() < 0.4 then K.leaf2 else K.leaf
			local s = R(0.34, 0.52)
			local c1, c2 = shade(col, br * 0.86, hue), shade(col, br * 1.06, hue)
			local A, D, E = L:v(p - side * s * 0.55 - up * s * 0.35, nn, c1), L:v(p + side * s * 0.55 - up * s * 0.35, nn, c1), L:v(p + up * s * 0.75 + v * 0.08, nn, c2)
			L:tri(A, D, E) L:tri(A, E, D)
		end
	end
	return L
end
-- 덤불
function F.bush(seed, dry)
	local R = rng(seed)
	local L = Mesh.new()
	local core = if dry then { 0.38, 0.34, 0.19 } else { 0.18, 0.33, 0.12 }
	local c1, c2 = if dry then { 0.55, 0.50, 0.28 } else { 0.28, 0.48, 0.17 }, if dry then { 0.70, 0.62, 0.36 } else { 0.44, 0.62, 0.22 }
	local B = {}
	for i = 1, 4 do
		local a = i * 1.7 + R()
		local q = if i == 1 then 0 else R(0.22, 0.36)
		table.insert(B, { create(cos(a) * q, if i == 1 then 0.34 else R(0.16, 0.28), sin(a) * q), create(R(0.3, 0.42), R(0.28, 0.4), R(0.3, 0.42)) })
	end
	for _, b in B do
		L:blob(b[1], b[2] * 0.62, 1, function(n) return shade(core, 0.62 + 0.4 * clamp(n.y, 0, 1)) end)
		for k = 1, 30 do -- 속잎: 그늘진 큰 잎이 속을 채운다
			local y = 1 - 1.5 * ((k - 0.5) / 30)
			local a, h = k * 2.4 + 1 + R(0, 0.4), math.sqrt(max(0, 1 - y * y))
			local v = create(cos(a) * h, y, sin(a) * h)
			local up = norm(v * 0.5 + create(R(-0.8, 0.8), R(0, 0.7), R(-0.8, 0.8)))
			local br = R(0.8, 1.05) * (0.50 + 0.35 * clamp((b[1].y + v.y * 0.3) / 0.7, 0, 1))
			L:leaf(b[1] + v * b[2] * R(0.58, 0.72), up, norm(cross(up, v + create(0.13, 0.2, 0.07))), R(0.18, 0.25), R(0.06, 0.08), norm(v + create(0, 0.45, 0)), shade(c1, br * 0.8), shade(c1, br), 0.01)
		end
		for k = 1, 52 do
			local y = 1 - 1.35 * ((k - 0.5) / 52)
			local a, h = k * 2.4 + R(0, 0.5), math.sqrt(max(0, 1 - y * y))
			local v = create(cos(a) * h, y, sin(a) * h)
			local p = b[1] + v * b[2] * R(0.78, 0.98)
			local up = norm(v * 0.7 + create(R(-0.6, 0.6), R(-0.1, 0.8), R(-0.6, 0.6)))
			local side = norm(cross(up, v + create(0.13, 0.2, 0.07)))
			local br = R(0.85, 1.12) * (0.62 + 0.45 * clamp(p.y / 0.7, 0, 1))
			local c = if R() < 0.4 then c2 else c1
			L:leaf(p, up, side, R(0.14, 0.22), R(0.042, 0.062), norm(v + create(0, 0.45, 0)), shade(c, br * 0.8), shade(c, br * 1.08), 0.01)
		end
	end
	return L
end
-- 풀포기
function F.grass(seed, c1, c2)
	local R = rng(seed)
	local L = Mesh.new()
	c1, c2 = c1 or { 0.24, 0.38, 0.13 }, c2 or { 0.52, 0.66, 0.26 }
	for i = 1, 17 do
		local a, q = R() * 6.28, math.sqrt(R()) * 0.22
		local p = create(cos(a) * q, -0.03, sin(a) * q)
		local d = norm(create(cos(a) * R(0.1, 0.5) + R(-0.15, 0.15), 1, sin(a) * R(0.1, 0.5) + R(-0.15, 0.15)))
		local s = norm(cross(d, create(R(-1, 1), 0, R(-1, 1))))
		local len, w = R(0.32, 0.7), R(0.016, 0.026)
		local n = norm(create(d.x * 0.6, 1, d.z * 0.6))
		local tip = p + d * len + create(d.x, -0.12, d.z) * len * 0.35
		local br = R(0.85, 1.15)
		local A, B2 = L:v(p - s * w, n, shade(c1, br)), L:v(p + s * w, n, shade(c1, br))
		local m = p + d * len * 0.55
		local C, D = L:v(m - s * w * 0.8, n, shade(c2, br * 0.85)), L:v(m + s * w * 0.8, n, shade(c2, br * 0.85))
		local E = L:v(tip, n, shade(c2, br * 1.1))
		for _, t in { { A, B2, D }, { A, D, C }, { C, D, E } } do L:tri(t[1], t[2], t[3]) L:tri(t[1], t[3], t[2]) end
	end
	return L
end
-- 바위: 여러 평면으로 깎은 덩어리
function F.rock(seed, d, c)
	local R = rng(seed)
	local L = Mesh.new()
	c = c or { 0.80, 0.76, 0.70 }
	local P = {}
	for _ = 1, 13 do
		local z, a = R(-1, 1), R() * 6.283
		local k = math.sqrt(1 - z * z)
		table.insert(P, { create(cos(a) * k, z, sin(a) * k), R(0.62, 0.92) })
	end
	table.insert(P, { create(0, 1, 0.12), 0.72 })
	local ph = R() * 9
	L:blob(vector.zero, vector.one, d or 3, function(n, p) local k = 0.72 + 0.34 * clamp(n.y * 0.6 + 0.45, 0, 1) + 0.05 * sin(p.x * 9 + p.y * 7) return shade(c, k, 0.02 * sin(p.z * 6)) end, function(v)
		local s = 0.9 ^ 14
		for _, q in P do
			local e = dot(v, q[1]) / q[2]
			if e > 0 then s += e ^ 14 end
		end
		return s ^ (-1 / 14) * (1 + 0.035 * sin(v.x * 7 + ph) * sin(v.y * 8 + ph * 2) + 0.02 * sin(v.z * 15 + v.x * 11 + ph))
	end)
	return L
end
return F
