--!nonstrict
--!native
--!optimize 2
-- 공기놀이터 만들기 도구: 빵빵한 비닐 튜브, 무늬를 오려 붙인 매트, 택배 상자. 단위는 미터.
-- 무늬는 그림이 아니라 면을 잘라 색을 입힌 것이라 코앞에서도 경계가 또렷하다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mesh, Sdf = require(Shared.Mesh), require(Shared.Sdf)
local create, norm, cross, dot, mag = vector.create, vector.normalize, vector.cross, vector.dot, vector.magnitude
local sin, cos, pi, floor, max, min, abs, sqrt, exp = math.sin, math.cos, math.pi, math.floor, math.max, math.min, math.abs, math.sqrt, math.exp
local TAU = pi * 2
local K = {}
K.__index = K
local HEX = {}
local function C(h) -- 색 한 번만 풀기
	if typeof(h) == "Color3" then return h end
	local c = HEX[h]
	if not c then
		c = Color3.fromHex(h)
		HEX[h] = c
	end
	return c
end
K.C = C
local function shade(c, m) return if m == 1 then c else Color3.new(min(1, c.R * m), min(1, c.G * m), min(1, c.B * m)) end
K.shade = shade

function K.new() return setmetatable({ s = {}, cf = CFrame.identity, st = {} }, K) end
function K:pen(slot)
	local b = self.s[slot]
	if not b then
		b = Mesh.new()
		self.s[slot] = b
	end
	self.b = b
	return b
end
function K:at(cf, f)
	local old = self.cf
	self.cf = old * cf
	f(self)
	self.cf = old
end
local function v(self, p, n, c) return self.b:v(self.cf * p, self.cf:VectorToWorldSpace(n), c) end
K.v = v
-- 격자 면. f(i, j) → 자리, 바깥 방향, 색. 앞뒤는 바깥 방향을 보고 스스로 맞춘다
function K:grid(nu, nv, f)
	local b = self.b
	local base = #b.p
	for j = 0, nv do
		for i = 0, nu do
			local p, n, c = f(i, j)
			v(self, p, n, c)
		end
	end
	local flip
	local P, N, T = b.p, b.n, b.t
	for j = 0, nv - 1 do
		for i = 0, nu - 1 do
			local a = base + j * (nu + 1) + i + 1
			local d = a + nu + 1
			if flip == nil then
				local q = cross(P[a + 1] - P[a], P[d + 1] - P[a]) + cross(P[d + 1] - P[a], P[d] - P[a])
				if mag(q) > 1e-7 then flip = dot(q, N[a] + N[a + 1] + N[d] + N[d + 1]) < 0 end
			end
		end
		if flip ~= nil then break end
	end
	for j = 0, nv - 1 do
		for i = 0, nu - 1 do
			local a = base + j * (nu + 1) + i + 1
			local d = a + nu + 1
			local q, w, e, r = a, a + 1, d + 1, d
			if flip then w, r = r, w end
			if mag(P[q] - P[w]) + mag(P[w] - P[e]) > 1e-5 and mag(P[q] - P[w]) > 1e-5 and mag(P[w] - P[e]) > 1e-5 then T[#T + 1] = { q, w, e } end
			if mag(P[q] - P[r]) > 1e-5 and mag(P[r] - P[e]) > 1e-5 then T[#T + 1] = { q, e, r } end
		end
	end
end

-- ── 돌림체 ── rows = { { r, y, nr, ny, m, c }, … } 아래에서 위로 (m 어둡기, c 색), cols = { { 각, 색, m }, … }
local function normals(R)
	for j, q in R do
		if q[3] then continue end
		local a, b = R[max(1, j - 1)], R[min(#R, j + 1)]
		local dr, dy = b[1] - a[1], b[2] - a[2]
		local l = sqrt(dr * dr + dy * dy)
		if l < 1e-6 then q[3], q[4] = 1, 0 else q[3], q[4] = dy / l, -dr / l end
	end
	return R
end
local function cols(seg, a, b, n) -- n 조각이 두 색으로 번갈아. 없으면 한 색
	local L = {}
	if not n then
		for i = 0, seg do L[i + 1] = { i / seg * TAU, a, 1 } end
		return L
	end
	local k = max(2, floor(seg / n + 0.5))
	for s = 0, n - 1 do
		local c, a0, w = if s % 2 == 0 then a else b, s / n * TAU, TAU / n
		table.insert(L, { a0, c, 0.72 })
		table.insert(L, { a0 + w * 0.07, c, 1 })
		for i = 1, k - 1 do table.insert(L, { a0 + w * i / k, c, 1 }) end
		table.insert(L, { a0 + w * 0.93, c, 1 })
		table.insert(L, { a0 + w, c, 0.72 })
	end
	return L
end
function K:turn(rows, L, pinch)
	normals(rows)
	local S, Co = table.create(#L), table.create(#L)
	for i, q in L do S[i], Co[i] = sin(q[1]), cos(q[1]) end
	self:grid(#L - 1, #rows - 1, function(i, j)
		local q, a = rows[j + 1], L[i + 1]
		local m = (q[5] or 1) * a[3]
		local r = q[1] * (if pinch and a[3] < 1 then 1 - pinch else 1)
		return create(Co[i + 1] * r, q[2], S[i + 1] * r), create(Co[i + 1] * q[3], q[4], S[i + 1] * q[3]), shade(q[6] or a[2], m)
	end)
end
function K:lathe(rows, seg, col, col2, n) self:turn(rows, cols(seg, C(col), col2 and C(col2), n), if n then 0.03 else nil) end
-- 드문드문 찍은 옆모습을 매끈하게 잇는다
function K.soft(p, n)
	n = n or 4
	local o, N = {}, #p
	local function c(a, b, d, e, t) return 0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t * t * t) end
	for i = 1, N - 1 do
		local A, B, D, E = p[max(1, i - 1)], p[i], p[i + 1], p[min(N, i + 2)]
		for k = 0, n - 1 do
			local t = k / n
			table.insert(o, { max(0.001, c(A[1], B[1], D[1], E[1], t)), c(A[2], B[2], D[2], E[2], t) })
		end
	end
	table.insert(o, { p[N][1], p[N][2] })
	return o
end
function K:ball(r, seg, col)
	local n = math.ceil(seg * 0.6)
	local R = {}
	for i = 0, n do
		local a = -pi / 2 + pi * i / n
		R[i + 1] = { max(1e-4, cos(a) * r), sin(a) * r, cos(a), sin(a) }
	end
	self:lathe(R, seg, col)
end
-- 달걀: 반지름이 축마다 다른 공. col(방향, 자리) 도 된다
function K:egg(r, seg, col, f)
	local n = math.ceil(seg * 0.6)
	local fn = type(col) == "function"
	if not fn then col = C(col) end
	self:grid(seg, n, function(i, j)
		local a, t = i / seg * TAU, -pi / 2 + pi * j / n
		local d = create(cos(a) * cos(t), sin(t), sin(a) * cos(t))
		local p = d * r * (if f then f(d) else 1)
		local m = norm(d / r)
		return p, m, if fn then col(d, p) else col
	end)
end
-- 거리 함수로 빚은 덩어리를 지금 자리에
function K:sdf(f, lo, hi, h, col)
	local m = Sdf.mesh(f, lo, hi, h)
	local fn = type(col) == "function"
	if not fn then col = C(col) end
	local base = #self.b.p
	for i, p in m.p do v(self, p, m.n[i], if fn then col(p, m.n[i]) else col) end
	local T = self.b.t
	for _, t in m.t do T[#T + 1] = { t[1] + base, t[2] + base, t[3] + base } end
end
-- 점마다 굵기가 다른 관
function K:tub(P, R, seg, col, o)
	local m = Mesh.new()
	m:tube(P, R, seg, if type(col) == "function" then col else C(col), o)
	self.b:merge(m, self.cf)
end
-- ── 통통한 튜브 (y축) ── 이음매마다 잘록하고 어둡다
local WR = 0
function K:cap(r, l, a, b, o)
	o = o or {}
	a, b = C(a), C(b or a)
	local S, seg, pin = o.seam or 1.15, o.seg or 14, o.pin or 0.075
	local n = max(1, floor((l - r * 0.6) / S + 0.5))
	local sg, R = l / n, {}
	local function col(k) return if k % 2 == 0 then a else b end
	for k = 0, 4 do
		local t = pi / 2 * k / 4
		table.insert(R, { max(1e-4, r * sin(t)), -l / 2 + r * 0.9 * (1 - cos(t)), sin(t), -cos(t), 1, col(0) })
	end
	local lo, hi = -l / 2 + r * 0.9 + 0.02, l / 2 - r * 0.9 - 0.02
	for k = 1, n - 1 do
		local z = -l / 2 + k * sg
		if z < lo or z > hi then continue end
		for i, d in { -0.2, -0.055, 0, 0, 0.055, 0.2 } do
			local q = z + d
			if q > lo and q < hi then
				local e = abs(d)
				local f = r * (1 - pin * exp(-(e / 0.055) ^ 1.2) - pin * 0.35 * exp(-e / 0.22))
				local s = if d < 0 or (d == 0 and i == 3) then -0.55 else 0.55
				table.insert(R, { f, q, if e == 0.055 then 0.86 elseif e == 0 then 0.9 else 1, if e == 0.055 then -s elseif e == 0 then 0 else 0, if e == 0 then 0.66 elseif e == 0.055 then 0.92 else 1, col(if i <= 3 then k - 1 else k) })
			end
		end
	end
	for k = 4, 0, -1 do
		local t = pi / 2 * k / 4
		table.insert(R, { max(1e-4, r * sin(t)), l / 2 - r * 0.9 * (1 - cos(t)), sin(t), cos(t), 1, col(n - 1) })
	end
	-- 이음매의 잔주름: 점마다 바깥 방향을 조금씩 흔든다
	local L = cols(seg, a)
	local S1, C1 = {}, {}
	for i, q in L do S1[i], C1[i] = sin(q[1]), cos(q[1]) end
	self:grid(seg, #R - 1, function(i, j)
		local q = R[j + 1]
		local w = if q[5] == 0.92 then (if i % 2 == 0 then 1.5 else 0.35) else 1
		local nr, ny = q[3], q[4] * w
		local k = 1 / sqrt(nr * nr + ny * ny)
		return create(C1[i + 1] * q[1], q[2], S1[i + 1] * q[1]), create(C1[i + 1] * nr * k, ny * k, S1[i + 1] * nr * k), shade(q[6], q[5])
	end)
end
local ALONG_X, ALONG_Z = CFrame.Angles(0, 0, -pi / 2), CFrame.Angles(pi / 2, 0, 0)
K.ALONG_X, K.ALONG_Z = ALONG_X, ALONG_Z
function K:capx(r, l, a, b, o) self:at(ALONG_X, function() self:cap(r, l, a, b, o) end) end
function K:capz(r, l, a, b, o) self:at(ALONG_Z, function() self:cap(r, l, a, b, o) end) end
-- 점들을 지나는 매끈한 곡선 → 고르게 읽는 함수(거리 → 자리, 방향), 길이
function K.curve(P, dense)
	dense = dense or 10
	local Q, N = {}, #P
	for i = 1, N - 1 do
		local a, b, c, d = P[max(1, i - 1)], P[i], P[i + 1], P[min(N, i + 2)]
		for k = 0, dense - 1 do
			local t = k / dense
			Q[#Q + 1] = (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5
		end
	end
	Q[#Q + 1] = P[N]
	local D = { 0 }
	for i = 2, #Q do D[i] = D[i - 1] + mag(Q[i] - Q[i - 1]) end
	local len, k = D[#D], 1
	return function(s)
		s = math.clamp(s, 0, len)
		if s < D[k] then k = 1 end
		while k < #Q - 1 and D[k + 1] < s do k += 1 end
		local t = (s - D[k]) / max(1e-6, D[k + 1] - D[k])
		return Q[k] + (Q[k + 1] - Q[k]) * t, norm(Q[min(#Q, k + 2)] - Q[max(1, k - 1)])
	end, len
end
-- 휘어진 튜브: 아치·틀·관
function K:hose(P, r, a, b, sg, seg, o)
	a, b, o = C(a), C(b or a), o or {}
	local at, len = K.curve(P, o.dense)
	local n = if sg then max(1, floor(len / sg + 0.5)) else 1
	sg = len / n
	local R = {}
	for k = 0, n - 1 do
		local c, z = if k % 2 == 0 then a else b, k * sg
		if sg and n > 1 then
			for _, q in { { 0, 0.08, 0.66 }, { 0.06, 0.03, 0.93 }, { 0.2, 0.006, 1 } } do table.insert(R, { z + q[1], r * (1 - q[2]), q[3], c }) end
			local m = max(1, floor((sg - 0.4) / (o.step or 0.5)))
			for i = 1, m - 1 do table.insert(R, { z + 0.2 + (sg - 0.4) * i / m, r, 1, c }) end
			for _, q in { { 0.2, 0.006, 1 }, { 0.06, 0.03, 0.93 }, { 0, 0.08, 0.66 } } do table.insert(R, { z + sg - q[1], r * (1 - q[2]), q[3], c }) end
		else
			local m = floor(len / (o.step or 0.5)) + 1
			for i = 0, m do table.insert(R, { len * i / m, r, 1, c }) end
		end
	end
	local _, t0 = at(0)
	local u = if abs(t0.y) < 0.9 then create(0, 1, 0) else create(0, 0, 1)
	local X = {}
	for i, q in R do
		local p, t = at(q[1])
		u = norm(u - t * dot(u, t))
		X[i] = { p, u, cross(t, u) }
	end
	self:grid(seg, #R - 1, function(i, j)
		local t, x, q = i / seg * TAU, X[j + 1], R[j + 1]
		local d = x[2] * cos(t) + x[3] * sin(t)
		return x[1] + d * q[2], d, shade(q[4], q[3])
	end)
	return at, len
end

-- ── 무늬 찍기 ── 볼록한 조각들을 오려 가며 색을 바꾼다
local Print = {}
Print.__index = Print
local function inside(poly, nx, ny, d) -- n·p ≤ d 인 쪽과 나머지로 가른다
	local A, B = {}, {}
	local N = #poly
	local px, py = poly[N][1], poly[N][2]
	local pd = px * nx + py * ny - d
	for i = 1, N do
		local x, y = poly[i][1], poly[i][2]
		local q = x * nx + y * ny - d
		if (q > 1e-6 and pd < -1e-6) or (q < -1e-6 and pd > 1e-6) then
			local t = pd / (pd - q)
			local m = { px + (x - px) * t, py + (y - py) * t }
			table.insert(A, m)
			table.insert(B, m)
		end
		if q <= 1e-6 then table.insert(A, poly[i]) end
		if q >= -1e-6 then table.insert(B, poly[i]) end
		px, py, pd = x, y, q
	end
	return A, B
end
local function area(p)
	local s = 0
	for i = 1, #p do
		local a, b = p[i], p[i % #p + 1]
		s += a[1] * b[2] - a[2] * b[1]
	end
	return s / 2
end
local function box(p)
	local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
	for _, q in p do x0, y0, x1, y1 = min(x0, q[1]), min(y0, q[2]), max(x1, q[1]), max(y1, q[2]) end
	return x0, y0, x1, y1
end
function Print.new(outline, color) -- outline: 볼록 다각형 {{x,z},…}
	if area(outline) < 0 then
		local r = {}
		for i = #outline, 1, -1 do table.insert(r, outline[i]) end
		outline = r
	end
	local o = { outline, C(color) }
	o[3], o[4], o[5], o[6] = box(outline)
	return setmetatable({ t = { o } }, Print)
end
-- col: 색, 또는 (지금 색) → 새 색
function Print:paint(shape, col)
	if area(shape) < 0 then
		local r = {}
		for i = #shape, 1, -1 do table.insert(r, shape[i]) end
		shape = r
	end
	local fn = type(col) == "function"
	if not fn then col = C(col) end
	local x0, y0, x1, y1 = box(shape)
	local E = {}
	for i = 1, #shape do
		local a, b = shape[i], shape[i % #shape + 1]
		local nx, ny = b[2] - a[2], a[1] - b[1]
		local l = sqrt(nx * nx + ny * ny)
		if l > 1e-7 then table.insert(E, { nx / l, ny / l, (a[1] * nx + a[2] * ny) / l }) end
	end
	local out = {}
	local function keep(p, c)
		if #p < 3 or abs(area(p)) < 1e-6 then return end
		local q = { p, c }
		q[3], q[4], q[5], q[6] = box(p)
		table.insert(out, q)
	end
	for _, q in self.t do
		if q[5] <= x0 or q[3] >= x1 or q[6] <= y0 or q[4] >= y1 then
			table.insert(out, q)
			continue
		end
		local rest, cut = q[1], {}
		for _, e in E do
			local a, b = inside(rest, e[1], e[2], e[3])
			if #b >= 3 then table.insert(cut, b) end
			rest = a
			if #rest < 3 or abs(area(rest)) < 1e-6 then
				rest = nil
				break
			end
		end
		if not rest then
			table.insert(out, q)
			continue
		end
		for _, b in cut do keep(b, q[2]) end
		keep(rest, if fn then col(q[2]) else col)
	end
	self.t = out
	return self
end
function Print:rect(x0, y0, x1, y1, col) return self:paint({ { x0, y0 }, { x1, y0 }, { x1, y1 }, { x0, y1 } }, col) end
function Print:disc(r, col, x, y, n)
	n = n or 48
	local p = {}
	for i = 1, n do p[i] = { (x or 0) + cos(i / n * TAU) * r, (y or 0) + sin(i / n * TAU) * r } end
	return self:paint(p, col)
end
-- 앞(+y)을 가리키는 꺾쇠: 꼭짓점 높이 y, 반폭 w, 굵기 d
function Print:chevron(y, w, d, col, x, dir)
	x, dir = x or 0, dir or 1
	local s = w * 0.62
	for e = -1, 1, 2 do
		local p = { { x, y * 1 }, { x + e * w, y - dir * s }, { x + e * w, y - dir * (s + d) }, { x, y - dir * d } }
		self:paint(p, col)
	end
	return self
end
K.Print = Print
-- 무늬를 한 면에 펴 바른다. f(x, y) → 자리. tone(x, y) 가 있으면 점마다 살짝 다른 때가 묻는다
function K:sheet(pr, f, n, tone)
	local b = self.b
	for _, q in pr.t do
		local I, c = {}, q[2]
		for i, p in q[1] do I[i] = v(self, f(p[1], p[2]), n, if tone then shade(c, tone(p[1], p[2])) else c) end
		local a, d, e = b.p[I[1]], b.p[I[2]], nil
		local flip
		for i = 2, #I - 1 do
			e = b.p[I[i + 1]]
			d = b.p[I[i]]
			if flip == nil then
				local w = dot(cross(d - a, e - a), b.n[I[1]])
				if abs(w) > 1e-9 then flip = w < 0 end
			end
			if flip then b:tri(I[1], I[i + 1], I[i]) else b:tri(I[1], I[i], I[i + 1]) end
		end
	end
end
-- 때와 그늘: 넓은 얼룩이 천천히 번진다
function K.dirt(seed, k)
	k = k or 0.07
	return function(x, y)
		return 1 - k * (0.5 + 0.5 * math.noise(x * 0.23 + seed, y * 0.23, seed * 0.7)) - k * 0.6 * max(0, math.noise(x * 0.9, y * 0.9, seed))
	end
end

-- ── 공기 매트 ── 위는 판판하고 옆은 튜브 두 줄. 둘레를 따라 이음매
local function outline(w, l, cr, step)
	local L, hw, hl = {}, w / 2, l / 2
	local len = 0
	local function push(x, z, nx, nz, m, corner)
		local q = L[#L]
		if q then len += sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) end
		table.insert(L, { x, z, nx, nz, m or 1, len, corner })
	end
	local function side(x0, z0, x1, z1, nx, nz)
		local d = sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local n = max(1, floor(d / step + 0.5))
		for i = 1, n - 1 do
			for _, e in { { -0.1, 1 }, { -0.03, 0.9 }, { 0, 0.66 }, { 0.03, 0.9 }, { 0.1, 1 } } do
				local t = (i / n * d + e[1]) / d
				push(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, nx, nz, e[2])
			end
		end
	end
	for q = 0, 3 do
		local sx, sz = if q == 0 or q == 3 then 1 else -1, if q < 2 then 1 else -1
		for k = 0, 4 do
			local t = (q + k / 4) * pi / 2
			push(sx * (hw - cr) + cos(t) * cr, sz * (hl - cr) + sin(t) * cr, cos(t), sin(t), 1, true)
		end
		if q == 0 then side(hw - cr, hl, -hw + cr, hl, 0, 1)
		elseif q == 1 then side(-hw, hl - cr, -hw, -hl + cr, -1, 0)
		elseif q == 2 then side(-hw + cr, -hl, hw - cr, -hl, 0, -1)
		else side(hw, -hl + cr, hw, hl - cr, 1, 0) end
	end
	local a = L[1]
	push(a[1], a[2], a[3], a[4])
	return L
end
local T1, T2 = { 90, 55, 20, -15, -62 }, { 62, 15, -20, -55, -90 }
-- top(Print) 이 윗면 무늬를 찍는다. 윗면 모양은 둘레에서 안으로 들인 다각형
function K:mat(w, h, l, deck, side, top, o)
	o = o or {}
	local r, ez, cr = h / 4, o.ez or 0.35, min(o.cr or 0.4, w / 3, l / 3)
	local L = outline(w, l, cr, o.step or 1.25)
	local R = {}
	for _, d in T1 do table.insert(R, { d, h / 2 - r }) end
	for _, d in T2 do table.insert(R, { d, -h / 2 + r }) end
	side = C(side)
	self:pen("vinyl")
	self:grid(#L - 1, #R - 1, function(i, j)
		local q, t = L[i + 1], R[j + 1]
		local c, s = cos(t[1] * pi / 180), sin(t[1] * pi / 180)
		local ins = r - r * c + (if q[5] < 0.7 then 0.022 else 0)
		local m = q[5] * (if abs(t[1]) == 62 then 0.66 else 1)
		return create(q[1] - q[3] * ins, t[2] + r * s, q[2] - q[4] * ins * ez), create(q[3] * c, s, q[4] * c), shade(side, m)
	end)
	local P, N = {}, #L
	for i = 1, N - 1 do
		local q = L[i]
		if q[7] then table.insert(P, { q[1] - q[3] * r, q[2] - q[4] * r * ez }) end
	end
	-- 곧은 변은 모서리 점만 있으면 된다
	self:pen("mat")
	local pr = Print.new(P, deck)
	if top then top(pr) end
	local up = create(0, 1, 0)
	self:sheet(pr, function(x, z) return create(x, h / 2, z) end, up, K.dirt(o.seed or w + l, o.dirt))
	local base = Print.new(P, deck) -- 무늬 이음새로 속이 비치지 않게 한 겹 더
	self:sheet(base, function(x, z) return create(x, h / 2 - 0.012, z) end, up)
	if not o.nobottom then
		self:pen("vinyl")
		self:sheet(Print.new(P, side), function(x, z) return create(x, -h / 2, z) end, create(0, -1, 0))
	end
end
function K:round(r, h, deck, side, side2, top, seg, o)
	o = o or {}
	seg = seg or 56
	local q, R = h / 4, {}
	for _, e in { { { -90, -55, -20, 20, 62 }, -h / 2 + q }, { { -62, -20, 20, 55, 90 }, h / 2 - q } } do
		for _, d in e[1] do
			local c, s = cos(d * pi / 180), sin(d * pi / 180)
			table.insert(R, { r - q + q * c, e[2] + q * s, c, s, if abs(d) == 62 then 0.66 else 1 })
		end
	end
	self:pen("vinyl")
	local n = max(6, floor(TAU * r / 1.35 / 2 + 0.5) * 2)
	self:turn(R, cols(max(seg, n * 3), C(side), C(side2 or side), n), 0.008)
	local P = {}
	for i = 1, seg do P[i] = { cos(i / seg * TAU) * (r - q), sin(i / seg * TAU) * (r - q) } end
	self:pen("mat")
	local pr = Print.new(P, deck)
	if top then top(pr) end
	local up = create(0, 1, 0)
	self:sheet(pr, function(x, z) return create(x, h / 2, z) end, up, K.dirt(r, o.dirt))
	self:sheet(Print.new(P, deck), function(x, z) return create(x, h / 2 - 0.012, z) end, up)
	self:pen("vinyl")
	self:sheet(Print.new(P, side), function(x, z) return create(x, -h / 2, z) end, create(0, -1, 0))
end
-- ── 모서리 둥근 상자 ──
local KS = { [true] = { -1, -0.62, 0 }, [false] = { -1, 0 } }
function K:box(w, h, l, r, col, tone)
	r = r or 0.05
	col = C(col)
	local I = { max(0, w / 2 - r), max(0, h / 2 - r), max(0, l / 2 - r) }
	local k0 = KS[r > 0.06]
	local function ticks(e)
		local a = {}
		for _, k in k0 do table.insert(a, { -I[e], k }) end
		for i = #k0, 1, -1 do table.insert(a, { I[e], -k0[i] }) end
		return a
	end
	for _, f in { { 1, 3, 2 }, { 2, 1, 3 }, { 3, 1, 2 } } do
		local U, V = ticks(f[2]), ticks(f[3])
		for sg = -1, 1, 2 do
			self:grid(#U - 1, #V - 1, function(i, j)
				local n, p = { 0, 0, 0 }, { 0, 0, 0 }
				n[f[1]], p[f[1]] = sg, sg * I[f[1]]
				n[f[2]], p[f[2]] = U[i + 1][2], U[i + 1][1]
				n[f[3]], p[f[3]] = V[j + 1][2], V[j + 1][1]
				local N = norm(create(n[1], n[2], n[3]))
				return create(p[1], p[2], p[3]) + N * r, N, if tone then shade(col, tone(p[2] / h + 0.5)) else col
			end)
		end
	end
end
-- ── 택배 상자 ── 골판지 결, 테이프, 송장. seed 마다 조금씩 다르다
local function fr(x) return x - floor(x) end
function K:parcel(w, h, l, seed, faces)
	self:pen("card")
	local h1, h2, h3 = fr(sin(seed * 12.9898) * 43758.5453), fr(sin(seed * 78.233 + 1.7) * 24634.6345), fr(sin(seed * 39.425 + 4.1) * 13758.1)
	local base = if h2 > 0.86 then Color3.fromRGB(222, 215, 202) else C("#a8713d"):Lerp(C("#c8935a"), h1)
	local tape = if h3 > 0.62 then C("#f2652f") elseif h3 > 0.3 then C("#9f7a49") else C("#3d82dc")
	tape = base:Lerp(tape, 0.92)
	local e = 0.045
	local function face(hw, hh, cf, kind, m)
		local p = Print.new({ { -hw, -hh }, { hw, -hh }, { hw, hh }, { -hw, hh } }, shade(base, 0.8 * m))
		p:rect(-hw + 0.012, -hh + 0.012, hw - 0.012, hh - 0.012, shade(base, 1.05 * m))
		p:rect(-hw + e, -hh + e, hw - e, hh - e, shade(base, m))
		if kind == "top" then
			p:rect(-hw, -0.004, hw, 0.004, shade(base, 0.6))
			p:rect(-hw, -0.042, hw, 0.042, tape)
			p:rect(-hw, -0.003, hw, 0.003, shade(tape, 0.88))
		elseif kind == "side" then
			p:rect(-0.042, hh - 0.16, 0.042, hh, shade(tape, 0.96))
			p:rect(-0.042, -hh, 0.042, -hh + 0.16, shade(tape, 0.96))
		elseif kind == "front" then
			local x, y = (h1 - 0.5) * 0.24, (h2 - 0.5) * 0.18
			p:rect(x - 0.16, y - 0.11, x + 0.16, y + 0.11, shade(base, 0.82))
			p:rect(x - 0.155, y - 0.105, x + 0.155, y + 0.105, "#e9e7df")
			p:rect(x - 0.155, y + 0.058, x + 0.155, y + 0.105, shade(tape, 0.95))
			local bx = x - 0.125
			while bx < x + 0.11 do
				local bw = 0.006 + 0.012 * fr(sin(bx * 917 + seed) * 91.7)
				p:rect(bx, y - 0.088, bx + bw, y - 0.03, "#1b1b1d")
				bx += bw + 0.007 + 0.008 * fr(sin(bx * 517 + seed) * 47.3)
			end
			for i = 0, 1 do p:rect(x - 0.135, y + 0.005 + i * 0.024, x + 0.02 + 0.1 * fr(sin(i * 3.7 + seed) * 57), y + 0.016 + i * 0.024, "#55555a") end
			if h3 < 0.55 and hw > 0.3 then
				local ink = shade(base, 0.42)
				for _, ax in { hw - 0.19, hw - 0.1 } do
					p:rect(ax - 0.012, -hh + 0.09, ax + 0.012, -hh + 0.17, ink)
					p:paint({ { ax - 0.034, -hh + 0.165 }, { ax + 0.034, -hh + 0.165 }, { ax, -hh + 0.205 } }, ink)
				end
			end
		end
		self:at(cf, function()
			self:sheet(p, function(x, y) return create(x, y, 0) end, create(0, 0, 1), function(x, y) return 0.97 + 0.05 * math.noise(x * 1.1, y * 0.4, seed) end)
		end)
	end
	local X, Y, Z = w / 2, h / 2, l / 2
	faces = faces or "xyz"
	local A = CFrame.Angles
	face(X, Y, CFrame.new(0, 0, Z), "front", 1)
	face(X, Y, CFrame.new(0, 0, -Z) * A(0, pi, 0), "front", 1)
	if faces:find("y") then
		face(X, Z, CFrame.new(0, Y, 0) * A(-pi / 2, 0, 0), "top", 1)
		face(X, Z, CFrame.new(0, -Y, 0) * A(pi / 2, 0, 0), "top", 0.9)
	end
	if faces:find("x") then
		face(Z, Y, CFrame.new(X, 0, 0) * A(0, pi / 2, 0), "side", 0.96)
		face(Z, Y, CFrame.new(-X, 0, 0) * A(0, -pi / 2, 0), "side", 0.96)
	end
end

-- ── 굽기 ── 재질마다 메시 하나(넘치면 여럿). 돌려주는 것: { { 부품, 원점에서 가운데까지 }, … }
K.LOOK = { vinyl = { "SmoothPlastic", 0.05 }, mat = { "SmoothPlastic", 0 }, card = { "SmoothPlastic", 0 }, metal = { "SmoothPlastic", 0.18 }, lamp = { "Neon", 0 }, foam = { "SmoothPlastic", 0 }, gold = { "SmoothPlastic", 0.22 }, glass = { "Glass", 0.16 } }
local MAXT, MAXV = 17000, 54000
function K:bake(name, pause)
	local out = {}
	for slot, b in self.s do
		if #b.t == 0 then continue end
		local L = { b }
		if #b.t > MAXT or #b.p > MAXV then -- 나눠 담기
			L = {}
			local i = 1
			while i <= #b.t do
				local q, map = Mesh.new(), {}
				while i <= #b.t and #q.t < MAXT and #q.p < MAXV - 3 do
					local t, n = b.t[i], {}
					for k = 1, 3 do
						local a = t[k]
						if not map[a] then map[a] = q:v(b.p[a], b.n[a], b.c[a]) end
						n[k] = map[a]
					end
					table.insert(q.t, n)
					i += 1
				end
				table.insert(L, q)
			end
		end
		for _, q in L do
			if pause then pause() end
			local p, err = q:bake(name .. "_" .. slot)
			if not p then return nil, err end
			p.Material, p.Reflectance = Enum.Material[K.LOOK[slot][1]], K.LOOK[slot][2]
			table.insert(out, { p, CFrame.new(p:GetAttribute("Off")) })
		end
	end
	return out
end
return K
