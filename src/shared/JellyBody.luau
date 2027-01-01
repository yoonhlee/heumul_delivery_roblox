--!nonstrict
--!native
--!optimize 2
-- 흐물이의 몸: 젤리 배 모양 몸통, 짧고 믿음직한 다리, 고무줄 팔, 콩알 눈.
-- 뼈 1 골반 2 가슴 3 머리 4 왼다리 5 왼발 6 오른다리 7 오른발
local Sdf, Mesh = require(script.Parent.Sdf), require(script.Parent.Mesh)
local create, mag, norm, cross, dot = vector.create, vector.magnitude, vector.normalize, vector.cross, vector.dot
local abs, max, min, clamp, exp, sin, cos, pi = math.abs, math.max, math.min, math.clamp, math.exp, math.sin, math.cos, math.pi
local J = {}
J.REST = { create(0, 0.46, 0), create(0, 0.72, 0), create(0, 1.06, 0.01), create(0.15, 0.44, 0), create(0.155, 0.075, 0.03), create(-0.15, 0.44, 0), create(-0.155, 0.075, 0.03) }
local PARENT = { 0, 1, 2, 1, 4, 1, 6 }
J.SHOULDER = create(0.31, 0.93, 0.02)
J.ARM, J.NODES, J.RING, J.SEGS = 0.72, 9, 10, 18
local ell, cone, smin = Sdf.ell, Sdf.cone, Sdf.smin
local function trunk(p)
	local q = create(abs(p.x), p.y, p.z)
	local d = ell(p, create(0, 0.64, 0), create(0.335, 0.33, 0.30))
	d = smin(d, ell(p, create(0, 0.93, 0), create(0.29, 0.27, 0.265)), 0.16)
	d = smin(d, ell(p, create(0, 1.26, 0.02), create(0.325, 0.30, 0.305)), 0.17)
	d = smin(d, cone(q, create(0.15, 0.42, 0), create(0.158, 0.13, 0.01), 0.135, 0.105), 0.13)
	return smin(d, ell(q, create(0.165, 0.085, 0.05), create(0.125, 0.085, 0.165)), 0.07)
end
-- 경주하는 몸은 팔을 번쩍 들고 있어서 어깨 혹 없이 매끈하다
J.trunk = trunk
local function body(p) return smin(trunk(p), ell(create(abs(p.x), p.y, p.z), create(0.29, 0.93, 0.02), create(0.10, 0.11, 0.10)), 0.1) end
J.sdf = body
local function seg(p, a, b)
	local d = b - a
	return mag(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0, 1))
end
function J.weights(p)
	local L, R = if p.x > 0 then 0 else 0.5, if p.x < 0 then 0 else 0.5
	local hi = max(0, p.y - 0.32) * 1.4
	local d = {
		seg(p, create(0, 0.52, 0), create(0, 0.62, 0)) * 0.8, seg(p, create(0, 0.8, 0), create(0, 0.95, 0)) * 0.8, seg(p, create(0, 1.16, 0), create(0, 1.4, 0)) * 0.8,
		seg(p, create(0.15, 0.32, 0), create(0.155, 0.16, 0)) + L + hi, seg(p, create(0.16, 0.07, -0.05), create(0.16, 0.07, 0.14)) + L,
		seg(p, create(-0.15, 0.32, 0), create(-0.155, 0.16, 0)) + R + hi, seg(p, create(-0.16, 0.07, -0.05), create(-0.16, 0.07, 0.14)) + R,
	}
	local b = 1
	for i = 2, 7 do if d[i] < d[b] then b = i end end
	local c, s = {}, 0
	for i = 1, 7 do
		if i == b or PARENT[i] == b or PARENT[b] == i then
			local w = exp(-max(0, d[i] - d[b]) / 0.07)
			if w > 0.02 then table.insert(c, { i, w }) s += w end
		end
	end
	for _, q in c do q[2] /= s end
	return c
end
-- 얼굴 위의 점: 앞(z)에서 쏘아 표면을 찾는다
local function onFace(x, y, lift)
	local p = create(x, y, 0.6)
	for _ = 1, 40 do
		local d = body(p)
		if d < 0.0004 then break end
		p -= create(0, 0, d * 0.8)
	end
	return p + norm(create(p.x, (p.y - 1.26) * 1.1, p.z)) * ((lift or 0.004) + 0.003)
end
-- 팔 끝쪽은 주먹 같은 벙어리장갑. k번째 고리의 자리(0~1)와 굵기
function J.hand(k, hu, thick, press)
	local wrist = J.SEGS - 9
	if k <= wrist then
		local q = k / wrist
		return q * (1 - hu), (0.080 + 0.04 * (1 - q) ^ 5 + 0.012 * (1 - q)) * (thick or 1)
	end
	local an = (k - wrist) / 9 * pi
	local r = sin(an) * 0.112 * (1 + 0.24 * (press or 0))
	return 1 - hu + hu * (1 - cos(an)) / 2, max(r, if an < pi / 2 then 0.080 * (thick or 1) else 0.003)
end
local MIX = function(a, b, t) return a:Lerp(b, t) end

-- 몸통 메시: 한 번만 빚어 둔다 (모든 색이 같은 모양을 쓴다)
local cache
function J.geometry()
	if cache then return cache end
	local m = Sdf.mesh(body, create(-0.52, -0.06, -0.44), create(0.52, 1.66, 0.46), 0.052)
	local W = table.create(#m.p)
	for i, p in m.p do W[i] = J.weights(p) end
	cache = { m = m, w = W }
	return cache
end
local function colors(skin)
	local c, inn = Color3.fromHex(skin.color), Color3.fromHex(skin.inner)
	return function(p, n)
		-- 가장자리와 아래쪽은 진하고, 정수리와 배는 속빛이 비친다
		local t = clamp(0.10 + 0.30 * max(0, n.y) * clamp((p.y - 0.9) / 0.6, 0, 1) + 0.16 * exp(-((p.y - 0.66) / 0.2) ^ 2) * max(0, n.z), 0, 0.5)
		local cheek = exp(-((abs(p.x) - 0.2) ^ 2 + (p.y - 1.165) ^ 2) / 0.0028) * (if p.z > 0 then 1 else 0)
		local q = MIX(c, inn, t)
		q = MIX(q, Color3.new(q.R * 0.80, q.G * 0.76, q.B * 0.80), clamp((0.5 - p.y) / 0.5, 0, 1) * 0.7)
		return MIX(q, MIX(Color3.fromHex("#ff5d73"), inn, 0.25), cheek * 0.6)
	end
end
J.colors = colors
-- 얼굴 조각: 눈 두 개(뜬 모양/감은 모양/질끈), 반짝임, 입
local function face()
	local F = { p = {}, sets = {}, t = {}, c = {} }
	local INK, W = Color3.fromHex("#1c0f14"), Color3.new(1, 1, 1)
	local function add(open, close, squint, gasp, c)
		table.insert(F.p, { open, close, squint, gasp })
		table.insert(F.c, c)
		return #F.p
	end
	local n = 14
	for _, s in { 1, -1 } do
		local cx, cy = 0.122 * s, 1.24
		local function fan(rx, ry, ox, oy, lift, c, hideOnClose)
			local function pt(kx, ky, k) return onFace(cx + ox + kx * rx * k, cy + oy + ky * ry * k, lift) end
			local mid = onFace(cx + ox, cy + oy, lift + 0.008)
			local gone = onFace(cx, cy, -0.05)
			local a = add(mid, if hideOnClose then gone else mid, gone, onFace(cx + ox * 1.25, cy + oy * 1.25, lift + 0.008), c)
			local ring = {}
			for i = 0, n - 1 do
				local th = i / n * 2 * pi
				local kx, ky = cos(th), sin(th)
				ring[i + 1] = add(pt(kx, ky, 1), if hideOnClose then gone else onFace(cx + kx * rx * 1.15, cy + ky * 0.007, lift), gone, onFace(cx + ox * 1.25 + kx * rx * 1.28, cy + oy * 1.25 + ky * ry * 1.28, lift), c)
			end
			for i = 1, n do table.insert(F.t, { a, ring[i], ring[i % n + 1] }) end
		end
		fan(0.049, 0.070, 0, 0, 0.004, INK)
		fan(0.0155, 0.0185, -0.013, 0.027, 0.015, W, true)
		fan(0.008, 0.009, 0.015, -0.026, 0.015, W, true)
		-- 질끈 감은 눈: > <
		for _, k in { 1, -1 } do
			local gone = onFace(cx, cy, -0.05)
			local a, b = create(cx + 0.045 * s, cy + 0.038 * k, 0), create(cx - 0.034 * s, cy, 0)
			local d = norm(b - a)
			local sd = create(-d.y, d.x, 0) * 0.0125
			local q = {}
			for i, v in { a - d * 0.006 - sd, b + d * 0.008 - sd, b + d * 0.008 + sd, a - d * 0.006 + sd } do q[i] = add(gone, gone, onFace(v.x, v.y, 0.006), gone, INK) end
			local x = cross(d, sd).z
			if x > 0 then table.insert(F.t, { q[1], q[2], q[3] }) table.insert(F.t, { q[1], q[3], q[4] }) else table.insert(F.t, { q[1], q[3], q[2] }) table.insert(F.t, { q[1], q[4], q[3] }) end
		end
	end
	-- 입: 웃는 곡선 ↔ 놀란 동그라미
	local m = 10
	local up, lo = {}, {}
	for i = 0, m do
		local u = i / m * 2 - 1
		local w = 0.0105 * (1 - 0.55 * u * u)
		local y = 1.150 + 0.024 * u * u
		local th = pi * (1 - i / m)
		local gx, gy = cos(th) * 0.030, sin(th) * 0.040
		up[i] = add(onFace(u * 0.052, y + w, 0.004), onFace(u * 0.052, y + w, 0.004), onFace(u * 0.036, y - 0.004 + w, 0.004), onFace(gx, 1.135 + gy, 0.004), INK)
		lo[i] = add(onFace(u * 0.052, y - w, 0.004), onFace(u * 0.052, y - w, 0.004), onFace(u * 0.036, y - 0.004 - w, 0.004), onFace(gx, 1.135 - gy, 0.004), INK)
	end
	for i = 0, m - 1 do table.insert(F.t, { lo[i], lo[i + 1], up[i + 1] }) table.insert(F.t, { lo[i], up[i + 1], up[i] }) end
	return F
end
local fcache
function J.face() fcache = fcache or face() return fcache end

-- 멈춰 있는 흐물이 메시 (가게 진열·동상용): pose 에 팔 끝 위치
-- 멈춰 선 흐물이의 윤기: 표면에 붙인 얇은 조각. 바탕색에서 흰색으로 부드럽게 번진다
-- f 모양 식, c 가운데, n 빛나는 쪽, w h 크기, col 바탕색
function J.gloss(m, f, c, n, w, h, col, k)
	n = norm(n)
	local x = norm(cross(create(0, 1, 0), n))
	local y = cross(n, x)
	local N, base = 12, #m.p
	local WHITE = Color3.new(1, 1, 1)
	for i = 0, N do
		for j = 0, N do
			local a, b = i / N * 2 - 1, j / N * 2 - 1
			local p = c + n * (3 * (k or 1)) + x * (a * w) + y * (b * h)
			for _ = 1, 60 do
				local d = f(p)
				if d < 0.0006 * (k or 1) then break end
				p -= n * (d * 0.85)
			end
			local e = 0.01 * (k or 1)
			local g = norm(create(f(p + create(e, 0, 0)) - f(p - create(e, 0, 0)), f(p + create(0, e, 0)) - f(p - create(0, e, 0)), f(p + create(0, 0, e)) - f(p - create(0, 0, e))))
			local r = (a ^ 4 + b ^ 4) ^ 0.25
			local t = clamp((1 - r) / 0.42, 0, 1)
			m:v(p + g * 0.005 * (k or 1), g, col(p, g):Lerp(WHITE, t * t * (3 - 2 * t) * 0.94))
		end
	end
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local a = base + i * (N + 1) + j + 1
			m:quad(a, a + N + 1, a + N + 2, a + 1)
		end
	end
end
function J.statue(skin, o)
	o = o or {}
	local g = J.geometry()
	local col = colors(skin)
	local m = Mesh.new()
	for i, p in g.m.p do m:v(p, g.m.n[i], col(p, g.m.n[i])) end
	for _, t in g.m.t do m:tri(t[1], t[2], t[3]) end
	local c1, c2 = Color3.fromHex(skin.color), Color3.fromHex(skin.inner)
	for i, s in { 1, -1 } do
		local h = if o.hands then o.hands[i] else create(0.42 * s, 0.5, 0.1)
		local a = create(0.2 * s, 0.93, 0.02)
		local mid = (a + h) * 0.5 + (if o.bend then o.bend[i] else create(0.14 * s, 0.02, 0))
		local P, R = {}, {}
		for k = 0, J.SEGS do
			local t, r = J.hand(k, 0.27)
			local u = 1 - t
			P[k + 1] = a * (u * u) + mid * (2 * u * t) + h * (t * t)
			R[k + 1] = r
		end
		m:tube(P, R, 10, function(k) return c1:Lerp(c2, 0.06 + 0.012 * k) end)
	end
	J.gloss(m, body, create(0, 1.26, 0.02), create(-0.40, 0.72, 0.60), 0.092, 0.062, col)
	J.gloss(m, body, create(0, 0.66, 0), create(-0.42, 0.40, 0.82), 0.046, 0.032, col)
	local F = J.face()
	local base, k = #m.p, if o.squint then 3 elseif o.gasp then 4 else 1
	for i, q in F.p do m:v(q[k], norm(create(q[k].x * 1.4, (q[k].y - 1.26) * 1.2, q[k].z)), F.c[i]) end
	for _, t in F.t do
		local a, b, c = F.p[t[1]][k], F.p[t[2]][k], F.p[t[3]][k]
		if mag(cross(b - a, c - a)) > 1e-9 then m:tri(t[1] + base, t[2] + base, t[3] + base) end
	end
	return m
end
return J
