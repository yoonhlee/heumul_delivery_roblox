--!nonstrict
--!native
--!optimize 2
-- 흐물이 한 명 = 살아 있는 메시 하나. 몸 · 장갑 낀 팔 · 얼굴 · 등번호 조끼 · 반짝임이 한 덩어리다.
-- 뼈(Pose)를 따라 꼭짓점을 옮기고, 보는 쪽에 맞춰 젤리 속빛을 다시 칠한다.
local AssetService, Lighting = game:GetService("AssetService"), game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Body, Sdf = require(Shared.JellyBody), require(Shared.Sdf)
local W = require(script.Parent.Parent.view.W)
local create, dot, cross, mag, norm = vector.create, vector.dot, vector.cross, vector.magnitude, vector.normalize
local abs, min, max, clamp, sin, cos, floor, sqrt, atan2, pi = math.abs, math.min, math.max, math.clamp, math.sin, math.cos, math.floor, math.sqrt, math.atan2, math.pi
local UP, zero, one = create(0, 1, 0), vector.zero, vector.one
local Goo = {}
Goo.__index = Goo
local function unit(v, d)
	local l = mag(v)
	return if l > 1e-6 then v / l else d or UP
end
local REST = Body.REST
local sdf = Body.sdf
local function rgb(c) return create(c.R, c.G, c.B) end
local function hex(h) return Color3.fromHex(h) end
local function sst(a, b, x)
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
-- 세밀한 정도: 1 = 나, 2 = 남들
local LOD = {
	{ cell = 0.056, arm = 13, ring = 10, glove = 0.036, bub = 9, cut = 0.02 },
	{ cell = 0.070, arm = 9, ring = 7, glove = 0.052, bub = 0, cut = 0.06 },
}
local function wl(p) return Body.weights(p) end
-- ── 얼굴: 꼭짓점마다 표정 다섯 벌의 자리 ── 1 뜬 눈 2 감은 눈 3 질끈 4 놀람 5 함박웃음
local function onFace(x, y, lift)
	local p = create(x, y, 0.6)
	for _ = 1, 40 do
		local d = sdf(p)
		if d < 0.0004 then break end
		p -= create(0, 0, d * 0.8)
	end
	return p + norm(create(p.x, (p.y - 1.26) * 1.1, p.z)) * ((lift or 0.004) + 0.003)
end
local faces = {}
local function face(style)
	if faces[style] then return faces[style] end
	local F = { p = {}, t = {}, c = {} }
	local INK, WH, DARK, PINK = hex("#1c0f14"), Color3.new(1, 1, 1), hex("#3a0e18"), hex("#ff6f7d")
	local function add(c, ...) table.insert(F.p, { ... }) table.insert(F.c, c) return #F.p end
	local hide = onFace(0, 1.24, -0.12)
	local N = 12
	for _, s in { 1, -1 } do
		local cx, cy = 0.122 * s, 1.24
		local function fan(rx, ry, ox, oy, lift, c, small)
			local function at(k, a, b) return onFace(cx + ox * k + a, cy + oy * k + b, lift) end
			local m = add(c, at(1, 0, 0), if small then hide else at(0, 0, 0), hide, at(1.25, 0, 0), hide)
			local R = {}
			for i = 0, N - 1 do
				local a = i / N * 2 * pi
				local x, y = cos(a) * rx, sin(a) * ry
				R[i + 1] = add(c, at(1, x, y), if small then hide else onFace(cx + x * 1.15, cy + sin(a) * 0.007, lift), hide, at(1.25, x * 1.28, y * 1.28), hide)
			end
			for i = 1, N do table.insert(F.t, { m, R[i], R[i % N + 1] }) end
		end
		fan(0.049, 0.070, 0, 0, 0.004, INK)
		fan(0.0155, 0.0185, -0.013, 0.027, 0.013, WH, true)
		fan(0.008, 0.009, 0.015, -0.026, 0.013, WH, true)
		-- 획 둘: 질끈 > <, 웃음 ^ ^
		for k = 1, -1, -2 do
			local Q = {}
			local function strip(a, b, w)
				local d = norm(b - a)
				local n = create(-d.y, d.x, 0) * w
				return { a - d * w * 0.5 - n, b + d * w * 0.5 - n, b + d * w * 0.5 + n, a - d * w * 0.5 + n }
			end
			local A = strip(create(cx + 0.045 * s, cy + 0.038 * k, 0), create(cx - 0.034 * s, cy, 0), 0.0125)
			local B = strip(create(cx + 0.046 * k * s, cy - 0.022, 0), create(cx, cy + 0.026, 0), 0.0135)
			for i = 1, 4 do Q[i] = add(INK, hide, hide, onFace(A[i].x, A[i].y, 0.006), hide, onFace(B[i].x, B[i].y, 0.006)) end
			for _, t in { { 1, 2, 3 }, { 1, 3, 4 }, { 1, 3, 2 }, { 1, 4, 3 } } do table.insert(F.t, { Q[t[1]], Q[t[2]], Q[t[3]] }) end
		end
		-- 눈썹: 굳은 결심(2) · 멍한 얼굴(5)
		if style == 2 or style == 5 then
			local a, b = create(cx - 0.040 * s, cy + (if style == 2 then 0.082 else 0.100), 0), create(cx + 0.040 * s, cy + (if style == 2 then 0.108 else 0.092), 0)
			local d = norm(b - a)
			local n = create(-d.y, d.x, 0) * 0.0098
			local Q = {}
			for i, v in { a - n, b - n, b + n, a + n } do
				local q = onFace(v.x, v.y, 0.006)
				Q[i] = add(INK, q, q, hide, onFace(v.x, v.y + 0.03, 0.006), hide)
			end
			for _, t in { { 1, 2, 3 }, { 1, 3, 4 }, { 1, 3, 2 }, { 1, 4, 3 } } do table.insert(F.t, { Q[t[1]], Q[t[2]], Q[t[3]] }) end
		end
	end
	-- 입: 위아래 두 줄 사이를 채운 띠. 선도 되고 벌린 입도 된다
	local M = 14
	local MY = 1.150
	local function curve(f, w)
		return function(u)
			local y, k = f(u), w * sqrt(max(0, 1 - (abs(u) ^ 3) * 0.75))
			return y + k, y - k
		end
	end
	local function bowl(h, top) return function(u) return MY + top, MY + top - h * sqrt(max(0, 1 - u * u)) end end
	local function oval(r) return function(u) local k = r * sqrt(max(0, 1 - u * u)) return 1.138 + k, 1.138 - k end end
	local smile, frown = curve(function(u) return MY - 0.002 + 0.024 * u * u end, 0.0100), curve(function(u) return MY - 0.004 - 0.020 * u * u end, 0.0095)
	local S = ({
		[0] = { smile, 0.050 }, { bowl(0.050, 0.016), 0.046, true }, { curve(function() return MY + 0.002 end, 0.0085), 0.030 }, { curve(function(u) return MY - 0.004 + 0.026 * (abs(abs(u) - 0.5) * 2) ^ 2 end, 0.0085), 0.048 },
		{ smile, 0.046, "tongue" }, { oval(0.016), 0.014 },
	})[style] or { smile, 0.050 }
	local up, lo = {}, {}
	local function row(f, hw, u, lift) local a, b = f(u) return onFace(u * hw, a, lift), onFace(u * hw, b, lift) end
	for i = 0, M do
		local u = i / M * 2 - 1
		local a1, b1 = row(S[1], S[2], u, 0.004)
		local a3, b3 = row(frown, 0.038, u, 0.004)
		local a4, b4 = row(oval(0.042), 0.030, u, 0.004)
		local a5, b5 = row(bowl(0.078, 0.022), 0.060, u, 0.004)
		local c = if S[3] == true then DARK else INK
		up[i], lo[i] = add(c, a1, a1, a3, a4, a5), add(c, b1, b1, b3, b4, b5)
	end
	for i = 0, M - 1 do table.insert(F.t, { lo[i], lo[i + 1], up[i + 1] }) table.insert(F.t, { lo[i], up[i + 1], up[i] }) end
	-- 혀
	local function tongue(x, y, rx, ry, lift) return function(a) return onFace(x + cos(a) * rx, y + sin(a) * ry * (if sin(a) > 0 then 0.55 else 1), lift) end end
	local T1 = if S[3] == true then tongue(0, 1.137, 0.027, 0.016, 0.010) elseif S[3] == "tongue" then tongue(0.012, 1.140, 0.017, 0.026, 0.010) else nil
	local T5 = tongue(0, 1.122, 0.036, 0.022, 0.010)
	local R = {}
	for i = 0, 9 do
		local a = i / 10 * 2 * pi
		local q = if T1 then T1(a) else hide
		R[i + 1] = add(PINK, q, q, hide, hide, T5(a))
	end
	for i = 2, 9 do table.insert(F.t, { R[1], R[i], R[i + 1] }) end
	faces[style] = F
	return F
end
-- ── 장갑: 손가락을 모은 벙어리장갑, 엄지가 따로 ──
local gloves = {}
local function glove(cell)
	if gloves[cell] then return gloves[cell] end
	local ell, cone, smin = Sdf.ell, Sdf.cone, Sdf.smin
	local m = Sdf.mesh(function(p)
		local d = ell(p, create(0, 0.055, 0), create(0.108, 0.138, 0.074))
		d = smin(d, ell(p, create(0.004, 0.11, -0.004), create(0.100, 0.094, 0.064)), 0.05)
		d = smin(d, cone(p, create(0.055, -0.005, 0), create(0.146, 0.062, -0.01), 0.052, 0.045), 0.045)
		return smin(d, cone(p, create(0, -0.01, 0), create(0, -0.15, 0), 0.078, 0.052), 0.06)
	end, create(-0.18, -0.22, -0.14), create(0.24, 0.27, 0.13), cell)
	gloves[cell] = m
	return m
end
-- ── 무늬: 꼭짓점 자리 → 0 보다 크면 무늬 색 ──
local PAT = {
	function(p) return min((abs((p.y * 3.6 + 0.15) % 1 - 0.5) - 0.25) / 3.6, p.y - 0.25, 1.02 - p.y) end,
	false,
	function(p) return p.x end,
	function(p) return if p.z < 0 then -0.2 else (1 - sqrt((p.x / 0.22) ^ 2 + ((p.y - 0.68) / 0.29) ^ 2)) * 0.2 end,
	function(p) return 0.072 - abs(p.x * 0.75 + p.y - 0.84) end,
	function(p)
		local n = math.noise(p.x * 3.1 + 7.3, p.y * 2.7, p.z * 3.1) + 0.35 * math.noise(p.x * 6.3, p.y * 6.1 + 3, p.z * 6.3) - 0.07
		if p.z > 0.02 then n -= (1 - sst(0.16, 0.27, mag(create(p.x, p.y - 1.22, 0)))) end
		return n * 0.3
	end,
	function(p) return min((abs((atan2(p.x, p.z) * 1.9099) % 1 - 0.5) - 0.25) * 0.16, 1.0 - p.y) end,
}
-- ── 숫자: 둥근 획의 가운데 선 (0~0.6 × 0~1) ──
local DIG
do
	local function arc(cx, cy, rx, ry, a, b, n)
		local o = {}
		for i = 0, n do
			local t = math.rad(a + (b - a) * i / n)
			o[i + 1] = { cx + cos(t) * rx, cy + sin(t) * ry }
		end
		return o
	end
	local function join(...)
		local o = {}
		for _, l in { ... } do for _, p in l do table.insert(o, p) end end
		return o
	end
	DIG = {
		[0] = { arc(0.30, 0.50, 0.22, 0.42, 90, 450, 16) },
		{ { { 0.14, 0.74 }, { 0.34, 0.92 }, { 0.34, 0.08 } } },
		{ join(arc(0.30, 0.68, 0.21, 0.24, 165, -25, 8), { { 0.10, 0.08 }, { 0.53, 0.08 } }) },
		{ arc(0.28, 0.70, 0.20, 0.22, 150, -80, 7), arc(0.28, 0.30, 0.23, 0.22, 82, -150, 8) },
		{ { { 0.40, 0.08 }, { 0.40, 0.92 }, { 0.07, 0.34 }, { 0.56, 0.34 } } },
		{ join({ { 0.49, 0.92 }, { 0.14, 0.92 }, { 0.11, 0.53 } }, arc(0.29, 0.34, 0.23, 0.26, 105, -145, 9)) },
		{ join({ { 0.42, 0.93 }, { 0.17, 0.58 } }, arc(0.30, 0.33, 0.22, 0.25, 160, -200, 13)) },
		{ { { 0.08, 0.92 }, { 0.52, 0.92 }, { 0.24, 0.08 } } },
		{ arc(0.30, 0.71, 0.18, 0.21, 90, 450, 12), arc(0.30, 0.29, 0.22, 0.21, 90, 450, 13) },
		{ join(arc(0.30, 0.67, 0.22, 0.25, -20, 340, 13), { { 0.45, 0.45 }, { 0.20, 0.07 } }) },
	}
end

local cache = {}
local function base(q)
	if cache[q] then return cache[q] end
	local L = LOD[q]
	local m = Sdf.mesh(sdf, create(-0.54, -0.06, -0.46), create(0.54, 1.68, 0.48), L.cell)
	cache[q] = m
	return m
end
-- 몸에 착 붙는 천 조각의 한 점 (side: 1 가슴, -1 등)
local function onBody(x, y, side, lift)
	local p = create(x, y, 0.62 * side)
	for _ = 1, 40 do
		local d = sdf(p)
		if d < 0.0005 then break end
		p -= create(0, 0, d * 0.85 * side)
	end
	local e = 0.03 -- 넓게 재서 천이 팽팽하게 뜬다
	local n = norm(create(sdf(p + create(e, 0, 0)) - sdf(p - create(e, 0, 0)), sdf(p + create(0, e, 0)) - sdf(p - create(0, e, 0)), sdf(p + create(0, 0, e)) - sdf(p - create(0, 0, e))))
	return p + n * lift, n
end
local YIELD = function() end
Goo.pause = YIELD
-- look: { hex, hex2, pat, no, face, human, glow, skin }
function Goo.new(look, q, parent)
	local self = setmetatable({ look = look, q = q, t = 0 }, Goo)
	local L = LOD[q]
	local g = base(q)
	Goo.pause()
	local em = AssetService:CreateEditableMesh()
	local P, N, C = {}, {}, {} -- 번호들
	local seen = {}
	local function still(c) local k = c:ToHex() if not seen[k] then seen[k] = em:AddColor(c, 1) end return seen[k] end
	local cid, cb, cin, cvi = {}, {}, {}, {} -- 다시 칠할 색: 번호, 바탕, 속빛, 어느 꼭짓점의 것
	local function live(c, inn, vi)
		local n = #cid + 1
		cid[n] = em:AddColor(c, 1)
		cb[n], cin[n], cvi[n] = rgb(c), inn, vi
		return cid[n]
	end
	local nv = 0
	local function vert(p, n) nv += 1 P[nv], N[nv] = em:AddVertex(p * 4), em:AddNormal(n) return nv end
	local function tri(a, b, c, ca, cc, cd)
		local f = em:AddTriangle(P[a], P[b], P[c])
		em:SetFaceNormals(f, { N[a], N[b], N[c] })
		em:SetFaceColors(f, { ca, cc, cd })
	end
	-- 뼈 무게: 꼭짓점마다 {뼈, 무게, 뼈에서 잰 자리×무게, 법선×무게}
	local S0, IB, IW, IL, INn = {}, {}, {}, {}, {}
	local function bind(p, n, cut)
		local w = Body.weights(p)
		local s = 0
		for _, x in w do if x[2] > cut then s += x[2] end end
		S0[#S0 + 1] = #IB + 1
		for _, x in w do
			if x[2] > cut then
				local k = x[2] / s
				local i = #IB + 1
				IB[i], IW[i], IL[i], INn[i] = x[1], k, (p - REST[x[1]]) * k, n * k
			end
		end
	end
	local function pin(p, n, b) -- 뼈 하나에 박힌 점
		S0[#S0 + 1] = #IB + 1
		local i = #IB + 1
		IB[i], IW[i], IL[i], INn[i] = b, 1, p - REST[b], n
	end
	-- 색
	local c1 = hex(look.hex)
	local W1 = Color3.new(1, 1, 1)
	local function inner(c)
		local h, s, v = c:ToHSV()
		return Color3.fromHSV(h, s * 0.36, min(1, v * 0.55 + 0.45))
	end
	local s1 = if look.skin then look.skin else { color = look.hex, inner = inner(c1):ToHex() }
	local c2 = hex(look.hex2 or look.hex)
	local s2 = { color = look.hex2, inner = inner(c2):ToHex() }
	local A1, A2 = { Body.colors(s1), rgb(hex(s1.inner)) }, { Body.colors(s2), rgb(hex(s2.inner)) }
	-- 몸: 무늬가 있으면 경계를 따라 세모를 자른다
	local f = PAT[look.pat] or nil
	local D, K1, K2 = {}, {}, {}
	local nb = #g.p
	local GP, GN = table.move(g.p, 1, nb, 1, {}), table.move(g.n, 1, nb, 1, {})
	for i = 1, nb do vert(GP[i], GN[i]) bind(GP[i], GN[i], L.cut) D[i] = if f then f(GP[i]) else -1 end
	Goo.pause()
	local function col(i, two)
		local T = if two then K2 else K1
		if not T[i] then
			local A = if two then A2 else A1
			T[i] = live(A[1](GP[i], GN[i]), A[2], i)
		end
		return T[i]
	end
	local cutv = {}
	local function cutAt(a, b)
		if a > b then a, b = b, a end
		local k = a * 65536 + b
		if not cutv[k] then
			local lo, hi = 0, 1
			local sa = D[a] > 0
			for _ = 1, 7 do
				local m = (lo + hi) / 2
				if (f(GP[a] + (GP[b] - GP[a]) * m) > 0) == sa then lo = m else hi = m end
			end
			local t = clamp(lo, 0.04, 0.96)
			local p, n = GP[a] + (GP[b] - GP[a]) * t, norm(GN[a] + (GN[b] - GN[a]) * t)
			local i = vert(p, n)
			GP[i], GN[i], D[i] = p, n, 0
			bind(p, n, L.cut)
			cutv[k] = i
		end
		return cutv[k]
	end
	local function put(a, b, c, two) tri(a, b, c, col(a, two), col(b, two), col(c, two)) end
	for _, t in g.t do
		local a, b, c = t[1], t[2], t[3]
		local x, y, z = D[a] > 0, D[b] > 0, D[c] > 0
		if x == y and y == z then put(a, b, c, x) continue end
		if x == z then a, b, c = b, c, a elseif x == y then a, b, c = c, a, b end -- a 혼자 다른 쪽
		local two = D[a] > 0
		local p, r = cutAt(a, b), cutAt(a, c)
		put(a, p, r, two)
		put(p, b, c, not two)
		put(p, c, r, not two)
	end
	local nBody = nv
	Goo.pause()
	if look.pat == 2 then -- 물방울: 살갗에 붙인 동그라미
		local R, at = Random.new(5), {}
		for _ = 1, 900 do
			if #at >= 34 then break end
			local i = R:NextInteger(1, nb)
			local p, n = g.p[i], g.n[i]
			if p.y > 0.98 or p.y < 0.13 or n.y < -0.5 or (abs(p.x) < 0.25 and p.y > 0.5 and p.y < 0.98) then continue end
			local ok = true
			for _, z in at do if mag(z - p) < 0.155 then ok = false break end end
			if ok then table.insert(at, p) end
		end
		for k, p in at do
			local i0 = nv
			local e = 0.02
			local function grad(v) return norm(create(sdf(v + create(e, 0, 0)) - sdf(v - create(e, 0, 0)), sdf(v + create(0, e, 0)) - sdf(v - create(0, e, 0)), sdf(v + create(0, 0, e)) - sdf(v - create(0, 0, e)))) end
			local n = grad(p)
			local x = norm(cross(n, create(0.1, 0.2, 1)))
			local y = cross(n, x)
			local r = 0.044 + 0.014 * (k * 0.618 % 1)
			local CI = {}
			for j = 0, 10 do
				local v = p + (if j == 0 then zero else x * (cos(j / 10 * 2 * pi) * r) + y * (sin(j / 10 * 2 * pi) * r))
				for _ = 1, 4 do v -= grad(v) * sdf(v) end
				local m = grad(v)
				v += m * (if q == 1 then 0.005 else 0.011)
				local h = vert(v, m)
				bind(v, m, L.cut)
				CI[j] = live(A2[1](v, m), A2[2], h)
			end
			for j = 1, 10 do local z = j % 10 + 1 tri(i0 + 1, i0 + 1 + j, i0 + 1 + z, CI[0], CI[j], CI[z]) end
		end
	end
	-- 등번호 조끼: 가슴과 등에 댄 천 두 장
	local function fixed(p, n, b) local i = vert(p, n) if b then pin(p, n, b) else bind(p, n, 0.05) end return i end
	if look.no then
		local CL, INK = still(hex("#f4f1ea")), still(hex("#1b1d2c"))
		local HEM = still(c1:Lerp(Color3.new(0, 0, 0), 0.22))
		for side = -1, 1, 2 do
			local hx, hy, y0 = if side < 0 then 0.215 else 0.150, if side < 0 then 0.170 else 0.115, if side < 0 then 0.745 else 0.735
			local far = if q == 1 then 0 else 0.003
			local NX, NY = if side < 0 then (if q == 1 then 10 else 7) else (if q == 1 then 7 else 5), if side < 0 then (if q == 1 then 8 else 6) else (if q == 1 then 6 else 4)
			local r = 0.05
			-- 둥근 네모: 바깥 고리 둘(단) + 속
			local function out(u, v, inset)
				local X, Y = hx - inset, hy - inset
				local x, y = u * X, v * Y
				local ex, ey = abs(x) - (X - r), abs(y) - (Y - r)
				if ex > 0 and ey > 0 then
					local l = sqrt(ex * ex + ey * ey)
					local k = max(ex, ey) / l
					x, y = math.sign(x) * (X - r + ex * k), math.sign(y) * (Y - r + ey * k)
				end
				return x, y
			end
			local function at(u, v, inset, lift)
				local x, y = out(u, v, inset)
				local p, n = onBody(x, y0 + y, side, lift)
				return fixed(p, n)
			end
			local G = {}
			for j = 0, NY do
				G[j] = {}
				for i = 0, NX do G[j][i] = at(i / NX * 2 - 1, j / NY * 2 - 1, 0.016, 0.013 + far) end
			end
			local function quad(a, b, c, d, co)
				if side < 0 then a, b, c, d = d, c, b, a end
				tri(a, b, c, co, co, co) tri(a, c, d, co, co, co)
			end
			for j = 0, NY - 1 do for i = 0, NX - 1 do quad(G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i], CL) end end
			-- 테두리 단과 천 두께
			local E = {}
			for i = 0, NX - 1 do table.insert(E, { i, 0 }) end
			for j = 0, NY - 1 do table.insert(E, { NX, j }) end
			for i = NX, 1, -1 do table.insert(E, { i, NY }) end
			for j = NY, 1, -1 do table.insert(E, { 0, j }) end
			local R1, R2 = {}, {}
			for k, e in E do
				local u, v = e[1] / NX * 2 - 1, e[2] / NY * 2 - 1
				R1[k], R2[k] = at(u, v, 0, 0.011 + far), at(u, v, -0.004, -0.012)
			end
			for k, e in E do
				local m = k % #E + 1
				local a, b = G[e[2]][e[1]], G[E[m][2]][E[m][1]]
				quad(R1[k], R1[m], b, a, HEM)
				quad(R2[k], R2[m], R1[m], R1[k], HEM)
			end
			-- 숫자
			local s = tostring(look.no)
			local H = hy * 2 * 0.66
			local w, gap = H * 0.60, H * 0.10
			local x0 = -(#s * w + (#s - 1) * gap) / 2
			for k = 1, #s do
				for _, line in DIG[tonumber(string.sub(s, k, k))] do
					local pts = {}
					for i, p in line do pts[i] = create(x0 + (k - 1) * (w + gap) + p[1] / 0.6 * w, (p[2] - 0.5) * H, 0) end
					if s == "1" or (#s == 2 and string.sub(s, k, k) == "1") then for i in pts do pts[i] += create(w * 0.08, 0, 0) end end
					local hw = H * 0.085
					local closed = mag(pts[1] - pts[#pts]) < 1e-3
					-- 긴 획은 잘게 나눠 몸의 굴곡을 탄다
					local Q = { pts[1] }
					for i = 2, #pts do
						local n = math.ceil(mag(pts[i] - pts[i - 1]) / 0.05)
						for j = 1, n do table.insert(Q, pts[i - 1]:Lerp(pts[i], j / n)) end
					end
					local A, B = {}, {}
					local n = #Q
					for i = 1, n do
						local a = if i > 1 then Q[i] - Q[i - 1] elseif closed then Q[1] - Q[n - 1] else Q[2] - Q[1]
						local b = if i < n then Q[i + 1] - Q[i] elseif closed then Q[2] - Q[1] else Q[n] - Q[n - 1]
						a, b = norm(a), norm(b)
						local t = norm(a + b + create(1e-5, 0, 0))
						local miter = min(1.7, 1 / max(0.3, dot(t, a)))
						local o = create(-t.y, t.x, 0) * hw * miter
						local e = zero
						if not closed then if i == 1 then e = t * -hw * 0.55 elseif i == n then e = t * hw * 0.55 end end
						local m = if side < 0 then -1 else 1 -- 등은 뒤에서 읽는다
						local l, r2 = Q[i] + e + o, Q[i] + e - o
						local function pt(v) local p, nn = onBody(v.x * m, y0 + v.y, side, 0.0185 + far * 2) return fixed(p, nn) end
						A[i], B[i] = pt(l), pt(r2)
					end
					for i = 1, n - 1 do
						for _, z in { { B[i], B[i + 1], A[i + 1] }, { B[i], A[i + 1], A[i] } } do tri(z[1], z[2], z[3], INK, INK, INK) end
					end
				end
			end
			Goo.pause()
		end
	end
	local nSkin = nv -- 여기까지가 뼈를 따르는 점
	-- 얼굴
	local F = face(look.face or 0)
	local f0 = nv
	for i, p in F.p do vert(p[1], create(0, 0, 1)) end
	for _, t in F.t do tri(f0 + t[1], f0 + t[2], f0 + t[3], still(F.c[t[1]]), still(F.c[t[2]]), still(F.c[t[3]])) end
	-- 팔 대롱과 장갑
	local RING, SEG = L.ring, L.arm
	local arms = {}
	for a = 1, 2 do
		local two = look.pat == 3 and a == 1
		local cc, inn = if two then c2 else c1, if two then A2[2] else A1[2]
		local lit = hex(if two then s2.inner else s1.inner)
		local b0 = nv
		local CI = {}
		for k = 0, SEG do
			for r = 0, RING - 1 do
				local t = r / RING * 2 * pi
				local i = vert(create((if a == 1 then 0.4 else -0.4) + cos(t) * 0.1, 0.9 - k * 0.04, sin(t) * 0.1), create(cos(t), 0, sin(t)))
				CI[i] = live(cc:Lerp(lit, 0.05 + 0.12 * k / SEG), inn, i)
			end
		end
		for k = 0, SEG - 1 do
			for r = 0, RING - 1 do
				local z = (r + 1) % RING
				local v1, v2, v3, v4 = b0 + k * RING + r + 1, b0 + k * RING + z + 1, b0 + (k + 1) * RING + r + 1, b0 + (k + 1) * RING + z + 1
				tri(v1, v2, v4, CI[v1], CI[v2], CI[v4]) tri(v1, v4, v3, CI[v1], CI[v4], CI[v3])
			end
		end
		local gm = glove(L.glove)
		local h0 = nv
		local sx = if a == 1 then 1 else -1
		local GPp, GNn = {}, {}
		for i, p in gm.p do
			local n = gm.n[i]
			p, n = create(p.x * sx, p.y, p.z), create(n.x * sx, n.y, n.z)
			GPp[i], GNn[i] = p, n
			local v = vert(p + create(sx * 0.5, 0.5, 0), n)
			CI[v] = live(cc:Lerp(lit, 0.10 + 0.25 * sst(0.0, 0.2, p.y)), inn, v)
		end
		for _, t in gm.t do
			local x, y, z = h0 + t[1], h0 + t[2], h0 + t[3]
			if sx < 0 then y, z = z, y end
			tri(x, y, z, CI[x], CI[y], CI[z])
		end
		arms[a] = { v = b0, h = h0, p = GPp, n = GNn }
	end
	Goo.pause()
	-- 속기포
	local bub = {}
	local b0 = nv
	if L.bub > 0 then
		local R = Random.new(11)
		local cc = still(c1:Lerp(hex(s1.inner), 0.55))
		for _ = 1, 400 do
			if #bub >= L.bub then break end
			local i = R:NextInteger(1, nb)
			local p = g.p[i]
			if p.y < 0.22 or p.y > 1.42 or (p.y > 0.5 and p.y < 0.98 and abs(p.z) > 0.12) or (p.z > 0.05 and p.y > 0.98 and abs(p.x) < 0.27) then continue end
			local far = true
			for _, z in bub do if mag(g.p[z.i] - p) < 0.16 then far = false end end
			if not far then continue end
			table.insert(bub, { i = i, r = 0.011 + 0.017 * R:NextNumber() ^ 2, d = 0.25 + 0.5 * R:NextNumber() })
			local m = vert(p, g.n[i])
			for k = 1, 8 do vert(p + create(0.01 * cos(k), 0.01 * sin(k), 0), g.n[i]) end
			for k = 1, 8 do tri(m, m + k, m + k % 8 + 1, cc, cc, cc) end
		end
	end
	-- 반짝임: 머리와 배에 창문처럼 맺히는 빛. 가장자리는 살빛으로 스민다
	local g0 = nv
	local gc = {}
	for i = 1, 2 do
		for _ = 0, 24 do
			local v = vert(create(0, 0.6, 0.2), create(0, 0, 1))
			gc[#gc + 1] = em:AddColor(W1, 1)
		end
		for y = 0, 3 do
			for x = 0, 3 do
				local a = g0 + (i - 1) * 25 + y * 5 + x + 1
				local function cc(v) return gc[v - g0] end
				tri(a, a + 1, a + 6, cc(a), cc(a + 1), cc(a + 6)) tri(a, a + 6, a + 5, cc(a), cc(a + 6), cc(a + 5))
			end
		end
	end
	-- 메시의 크기가 늘 같도록 구석에 점 같은 세모 둘
	local nMove = nv
	for _, k in { 1, -1 } do
		local c = create(1.5, 1.5, 1.5) * k
		tri(vert(c, UP), vert(c - create(0.0005 * k, 0, 0), UP), vert(c - create(0, 0.0005 * k, 0), UP), still(c1), still(c1), still(c1))
	end
	Goo.pause()
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Name, part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = "Goo", true, false, false, false
	part.Color, part.Material, part.Reflectance = W1, Enum.Material.SmoothPlastic, if look.glow then 0.22 else 0.05
	part.CastShadow = true
	part.CFrame = CFrame.new(0, -500, 0)
	part.Parent = parent
	self.em, self.part = em, part
	S0[#S0 + 1] = #IB + 1
	local vid, nid = table.move(P, 1, nMove, 1, {}), table.move(N, 1, nMove, 1, {})
	self.k = {
		nBody = nBody, nSkin = nSkin, S0 = S0, IB = IB, IW = IW, IL = IL, IN = INn, face = F.p, f0 = f0, arms = arms, bub = bub, b0 = b0, g0 = g0, gc = gc, cid = cid, cb = cb, cin = cin, cvi = cvi, nMove = nMove,
		vid = vid, nid = nid, vp = table.create(nMove, zero), vn = table.create(nMove, UP), cn = table.create(#cid, W1), zone = GP,
	}
	self.verts = nv
	return self
end
-- ── 매 프레임: 뼈 → 꼭짓점 ──
local Px, Py, Pz, Po = {}, {}, {}, {}
local Nx, Ny, Nz = {}, {}, {}
for i = 1, 7 do Px[i], Py[i], Pz[i], Po[i], Nx[i], Ny[i], Nz[i] = UP, UP, UP, UP, UP, UP, UP end
local cosT, sinT = {}, {}
for _, L in LOD do
	cosT[L.ring], sinT[L.ring] = {}, {}
	for r = 0, L.ring - 1 do cosT[L.ring][r + 1], sinT[L.ring][r + 1] = cos(r / L.ring * 2 * pi), sin(r / L.ring * 2 * pi) end
end
-- 몸이 놓일 틀: 골반 위 0.35, 몸이 보는 쪽으로 돈다
function Goo.frame(P, al)
	local A, B = P.prev, P.cur
	local o = A.p[1] + (B.p[1] - A.p[1]) * al
	local d = (B.yaw or P.yaw) - P.pyaw
	d = (d + pi) % (2 * pi) - pi
	return o + create(0, 0.3, 0), P.pyaw + d * al
end
function Goo:place(P, al)
	local o, yaw = Goo.frame(P, al)
	W.move(self.part, CFrame.new(W.pos(o)) * CFrame.Angles(0, yaw, 0))
	return o, yaw
end
-- lazy: 이번에는 색을 새로 칠하지 않는다 (먼 선수)
function Goo:deform(P, al, eye, lazy)
	local K, L = self.k, LOD[self.q]
	local A, B = P.prev, P.cur
	local o, yaw = Goo.frame(P, al)
	local cs, sn = cos(yaw), sin(yaw)
	-- 세상 → 틀 (4배)
	local function loc(v) return create(v.x * cs - v.z * sn, v.y, v.x * sn + v.z * cs) end
	for i = 1, 7 do
		local x = A.x[i] + (B.x[i] - A.x[i]) * al
		local y = unit(A.y[i] + (B.y[i] - A.y[i]) * al, UP)
		local z = unit(cross(x, y), create(0, 0, 1))
		x = cross(y, z)
		x, y, z = loc(x), loc(y), loc(z)
		local s = A.s[i] + (B.s[i] - A.s[i]) * al
		Po[i] = loc(A.p[i] + (B.p[i] - A.p[i]) * al - o) * 4
		Px[i], Py[i], Pz[i] = x * (s.x * 4), y * (s.y * 4), z * (s.z * 4)
		Nx[i], Ny[i], Nz[i] = x / s.x, y / s.y, z / s.z
	end
	local vp, vn = K.vp, K.vn
	local S0, IB, IW, IL, INn = K.S0, K.IB, K.IW, K.IL, K.IN
	for i = 1, K.nSkin do
		local v, n = zero, zero
		for j = S0[i], S0[i + 1] - 1 do
			local b, l, m = IB[j], IL[j], INn[j]
			v += Po[b] * IW[j] + Px[b] * l.x + Py[b] * l.y + Pz[b] * l.z
			n += Nx[b] * m.x + Ny[b] * m.y + Nz[b] * m.z
		end
		vp[i], vn[i] = v, norm(n)
	end
	-- 얼굴
	local fc, fp = P.face, P.fp
	local bl, sq, gs = fp[1] + (fc[1] - fp[1]) * al, fp[2] + (fc[2] - fp[2]) * al, fp[3] + (fc[3] - fp[3]) * al
	local set = if sq > 0.5 then 3 elseif sq < -0.5 then 5 elseif gs > 0.5 then 4 elseif bl > 0.5 then 2 else 1
	local H, h0, hx, hy, hz = REST[3], Po[3], Px[3], Py[3], Pz[3]
	local fx, fy, fz = Nx[3], Ny[3], Nz[3]
	for i, q in K.face do
		local l = q[set] - H
		local j = K.f0 + i
		vp[j] = h0 + hx * l.x + hy * l.y + hz * l.z
		vn[j] = norm(fx * (l.x * 0.9) + fy * ((l.y - 0.18) * 0.7) + fz * 0.3)
	end
	-- 팔: 삼차 곡선을 따라가는 대롱
	local RING, SEG = L.ring, L.arm
	local CT, ST = cosT[RING], sinT[RING]
	local chest = Po[2] + Py[2] * 0.2
	for a = 1, 2 do
		local u, v = P.ap[a], P.ac[a]
		local p0, p1, p2, p3 = loc(u.a + (v.a - u.a) * al - o) * 4, loc(u.b + (v.b - u.b) * al - o) * 4, loc(u.c + (v.c - u.c) * al - o) * 4, loc(u.d + (v.d - u.d) * al - o) * 4
		p0 += unit(chest - p0, UP) * 0.5 -- 어깨 속에서 시작한다
		local nn, th, cv = loc(unit(u.n + (v.n - u.n) * al, UP)), u.th + (v.th - u.th) * al, u.cv + (v.cv - u.cv) * al
		local q = K.arms[a]
		local j = q.v
		for s = 0, SEG do
			local t = s / SEG
			local w = 1 - t
			local c = p0 * (w * w * w) + p1 * (3 * w * w * t) + p2 * (3 * w * t * t) + p3 * (t * t * t)
			local tan = unit((p1 - p0) * (w * w) + (p2 - p1) * (2 * w * t) + (p3 - p2) * (t * t), UP)
			local m = unit(cross(tan, nn), create(1, 0, 0))
			local b = cross(m, tan)
			local r = (0.078 + 0.024 * w ^ 3 + 0.014 * w) * th * 4
			if t > 0.72 then r = r * (1 - 0.42 * sst(0.72, 1, t)) * (if s == SEG then 0.1 else 1) end
			local k = (1 - sst(0.08, 0.34, t)) * 0.9 -- 어깨에서는 몸의 결을 따라 이음매를 감춘다
			for i = 1, RING do
				local n = m * CT[i] - b * ST[i]
				j += 1
				local p = c + n * r
				vp[j] = p
				vn[j] = if k > 0 then norm(n + (norm(p - chest) - n) * k) else n
			end
		end
		local f = unit(p3 - p2, UP)
		local z = unit(nn - f * dot(nn, f), create(0, 0, 1))
		local x = cross(f, z)
		local hp, hn = q.p, q.n
		j = q.h
		local x4, f4, z4 = x * 4, f * 4, z * 4
		for i = 1, #hp do
			local p, n = hp[i], hn[i]
			local py, pz = p.y, p.z
			if py > 0.03 then
				local h = py - 0.03
				local an = h * cv / 0.17
				pz -= h * an * 0.55
				py -= h * an * an * 0.17
			end
			vp[j + i] = p3 + x4 * p.x + f4 * (py + 0.02) + z4 * pz
			vn[j + i] = x * n.x + f * n.y + z * n.z
		end
	end
	self:shade(loc, loc(eye - o), lazy and self.shaded)
	self.shaded = true
	self.em:BatchSetValues(K.vid, vp)
	self.em:BatchSetValues(K.nid, vn)
end
-- 젤리답게: 얇은 가장자리는 맑고, 해 반대편 아랫배에는 속빛이 맺히고, 하늘 쪽은 뿌옇게 빛난다
function Goo:shade(loc, eye, lazy)
	local K = self.k
	local vp, vn = K.vp, K.vn
	local V = unit(eye, create(0, 0, 1))
	local sd = Lighting:GetSunDirection()
	local S = if sd.Y > 0.12 then create(sd.X, sd.Y, sd.Z) else create(-0.35, 0.8, 0.45)
	S = loc(unit(S + create(0, 0.25, 0)))
	local Hv = unit(unit(S + V) + V * 0.3)
	local G = unit(S - V * dot(S, V))
	local cb, cin, cvi, cn = K.cb, K.cin, K.cvi, K.cn
	local nBody, rest = K.nBody, K.zone
	local p1, w1, p2, w2 = zero, 0, zero, 0
	if lazy then -- 반짝임이 앉을 자리만 찾는다
		for i = 1, nBody do
			local h = dot(vn[i], Hv)
			if h > 0.86 then
				local q = (h - 0.86) * (h - 0.86)
				local y = rest[i].y
				if y > 1.2 then p1 += vp[i] * q w1 += q elseif y > 0.36 and y < 0.56 then p2 += vp[i] * q w2 += q end
			end
		end
	end
	for i = 1, if lazy then 0 else #cb do
		local vi = cvi[i]
		local n = vn[vi]
		local c, inn = cb[i], cin[i]
		local e = 1 - min(1, abs(dot(n, V)))
		c += (inn - c) * (0.14 + 0.50 * e * e * (0.3 + 0.7 * e))
		local g = -dot(n, G)
		if g > 0 then c += (inn - c) * (0.46 * g * g * min(1, e * 1.7)) end
		local h = dot(n, Hv)
		if h > 0.55 then
			local q = (h - 0.55) / 0.45
			c += ((inn + one * 1.6) * (1 / 2.6) - c) * (0.34 * q * q)
			if h > 0.86 and vi <= nBody then
				q = (h - 0.86) * (h - 0.86)
				local y = rest[vi].y
				if y > 1.2 then p1 += vp[vi] * q w1 += q elseif y > 0.36 and y < 0.56 then p2 += vp[vi] * q w2 += q end
			end
		end
		cn[i] = Color3.new(c.x, c.y, c.z)
	end
	if not lazy then self.em:BatchSetValues(K.cid, cn) end
	-- 속기포
	local j = K.b0
	for _, b in K.bub do
		local n = vn[b.i]
		local t = unit(cross(n, create(0.13, 1, 0.09)), create(1, 0, 0))
		local u = cross(n, t)
		local m = vp[b.i] + (V - n * dot(V, n)) * (-b.d * 0.44) + n * 0.018
		local r = b.r * 4 * clamp(dot(n, V) * 2.2 - 0.3, 0, 1)
		j += 1
		vp[j], vn[j] = m, n
		for k = 1, 8 do
			local a = k / 8 * 2 * pi
			j += 1
			vp[j], vn[j] = m + (t * cos(a) + u * sin(a)) * r, n
		end
	end
	-- 반짝임
	local x = unit(cross(UP, Hv), create(1, 0, 0))
	local y = cross(Hv, x)
	local GC = self.gcol
	if not GC then GC = table.create(50, Color3.new(1, 1, 1)) self.gcol = GC end
	j = K.g0
	local base, inn = cb[1], cin[1]
	local at = 0
	for i = 1, 2 do
		local w = if i == 1 then w1 else w2
		local on = w > 1e-6
		local p = if on then (if i == 1 then p1 else p2) / w + Hv * (if self.q == 1 then 0.06 else 0.085) else zero
		local hw, hh, R = if i == 1 then 0.34 else 0.19, if i == 1 then 0.235 else 0.13, if i == 1 then 1.28 else 1.3
		local soft = base + (inn - base) * 0.5
		for v = -2, 2 do
			for u = -2, 2 do
				j += 1
				at += 1
				if on then
					local a, b = u / 2, v / 2
					local l = max(abs(a), abs(b))
					if l > 0 then local f = l / sqrt(a * a + b * b) f = 0.45 + 0.55 * f a *= f b *= f end
					local X, Y = a * hw, b * hh
					local d = (X * X + Y * Y) / (2 * R)
					vp[j] = p + x * X + y * Y - Hv * d
					vn[j] = unit(x * X + y * Y + Hv * R)
					local t = if l > 0.9 then 0.15 elseif l > 0.4 then 0.82 else 0.96
					local c = soft + (one - soft) * t
					GC[at] = Color3.new(c.x, c.y, c.z)
				else
					vp[j] = Po[1]
				end
			end
		end
	end
	self.em:BatchSetValues(K.gc, GC)
end
function Goo:hide() if not self.hid then self.hid = true W.move(self.part, CFrame.new(0, -500, 0)) end end
function Goo:destroy() self.part:Destroy() self.em:Destroy() end
return Goo
