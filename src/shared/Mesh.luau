--!nonstrict
--!native
--!optimize 2
-- 메시 빚기: 점·면·색을 모아 EditableMesh 로 굽는다. 단위는 미터(굽을 때 4배).
local AssetService = game:GetService("AssetService")
local create, dot, cross, norm, mag = vector.create, vector.dot, vector.cross, vector.normalize, vector.magnitude
local sin, cos, pi = math.sin, math.cos, math.pi
local B = {}
B.__index = B
local S = 4
function B.new() return setmetatable({ p = {}, n = {}, c = {}, t = {} }, B) end
function B:v(p, n, c)
	local i = #self.p + 1
	self.p[i], self.n[i], self.c[i] = p, n, c
	return i
end
function B:tri(a, b, c) table.insert(self.t, { a, b, c }) end
function B:quad(a, b, c, d) table.insert(self.t, { a, b, c }) table.insert(self.t, { a, c, d }) end
-- 양면 네모 (잎)
function B:leaf(p, up, side, len, wid, n, c, c2, fold)
	local tip, mid = p + up * len, p + up * (len * 0.45) + n * (fold or 0)
	local a = self:v(p, n, c)
	local l = self:v(mid - side * wid, norm(n - side * 0.45), c2 or c)
	local t = self:v(tip, norm(n + up * 0.3), c2 or c)
	local r = self:v(mid + side * wid, norm(n + side * 0.45), c2 or c)
	local T = self.t
	T[#T + 1] = { a, r, t } T[#T + 1] = { a, t, l } T[#T + 1] = { a, t, r } T[#T + 1] = { a, l, t }
end
-- 관: 점마다 굵기. col(점번호, 각) 또는 색 하나
function B:tube(P, R, seg, col, o)
	o = o or {}
	local N = #P
	local u = create(1, 0, 0.31)
	local rings = {}
	local fn = type(col) == "function"
	for i = 1, N do
		local t = norm(P[math.min(N, i + 1)] - P[math.max(1, i - 1)])
		u = u - t * dot(u, t)
		if mag(u) < 1e-3 then u = cross(t, create(0, 0, 1)) end
		u = norm(u)
		local w = cross(t, u)
		local ring = {}
		local r = if type(R) == "table" then R[i] else R
		for k = 0, seg - 1 do
			local a = k / seg * 2 * pi
			local n = u * cos(a) + w * sin(a)
			local q = r * (if o.wob then 1 + o.wob * sin(a * 3 + i * 0.7) else 1)
			ring[k + 1] = self:v(P[i] + n * q, n, if fn then col(i, a, P[i]) else col)
		end
		rings[i] = ring
	end
	for i = 1, N - 1 do
		local a, b = rings[i], rings[i + 1]
		for k = 1, seg do
			local m = k % seg + 1
			self:quad(a[k], a[m], b[m], b[k])
		end
	end
	if o.cap ~= false then
		for _, q in { { 1, -1 }, { N, 1 } } do
			local i, s = q[1], q[2]
			local t = norm(P[math.min(N, i + 1)] - P[math.max(1, i - 1)]) * s
			local r = if type(R) == "table" then R[i] else R
			if r > 0.004 then
				local c0 = if fn then col(i, 0, P[i]) else col
				local cc = self:v(P[i] + t * r * (o.dome or 0.25), t, c0)
				for k = 1, seg do
					local m = k % seg + 1
					if s > 0 then self:tri(rings[i][k], rings[i][m], cc) else self:tri(rings[i][m], rings[i][k], cc) end
				end
			end
		end
	end
	return rings
end
-- 구를 잘게 나눈 덩어리 (정이십면체)
local ICO = {}
local function ico(d)
	if ICO[d] then return ICO[d] end
	local V, F
	if d == 0 then
		local g = (1 + math.sqrt(5)) / 2
		V = {}
		for _, q in { { -1, g, 0 }, { 1, g, 0 }, { -1, -g, 0 }, { 1, -g, 0 }, { 0, -1, g }, { 0, 1, g }, { 0, -1, -g }, { 0, 1, -g }, { g, 0, -1 }, { g, 0, 1 }, { -g, 0, -1 }, { -g, 0, 1 } } do table.insert(V, norm(create(q[1], q[2], q[3]))) end
		F = { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 }, { 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } }
	else
		local q = ico(d - 1)
		V, F = table.clone(q.V), {}
		local E = {}
		local function m(a, b)
			local k = math.min(a, b) * 65536 + math.max(a, b)
			if not E[k] then
				table.insert(V, norm(V[a] + V[b]))
				E[k] = #V
			end
			return E[k]
		end
		for _, f in q.F do
			local a, b, c = m(f[1], f[2]), m(f[2], f[3]), m(f[3], f[1])
			table.insert(F, { f[1], a, c }) table.insert(F, { f[2], b, a }) table.insert(F, { f[3], c, b }) table.insert(F, { a, b, c })
		end
	end
	ICO[d] = { V = V, F = F }
	return ICO[d]
end
B.ico = ico
-- r: vector 반지름, f(방향)→배율, col(방향, 점)→색
function B:blob(c, r, d, col, f, flat)
	local q = ico(d)
	local P = table.create(#q.V)
	for i, v in q.V do P[i] = c + v * r * (if f then f(v) else 1) end
	if flat then -- 면마다 각지게
		for _, t in q.F do
			local a, b, e = P[t[1]], P[t[2]], P[t[3]]
			local n = norm(cross(b - a, e - a))
			local k = if type(col) == "function" then col(n, (a + b + e) / 3) else col
			self:tri(self:v(a, n, k), self:v(b, n, k), self:v(e, n, k))
		end
		return
	end
	local N = table.create(#P, vector.zero)
	for _, t in q.F do
		local n = cross(P[t[2]] - P[t[1]], P[t[3]] - P[t[1]])
		for k = 1, 3 do N[t[k]] += n end
	end
	local base = #self.p
	for i, p in P do
		local n = norm(N[i])
		self:v(p, n, if type(col) == "function" then col(n, p) else col)
	end
	for _, t in q.F do self:tri(t[1] + base, t[2] + base, t[3] + base) end
end
function B:merge(o, cf)
	local base = #self.p
	for i, p in o.p do self:v(if cf then cf * p else p, if cf then cf:VectorToWorldSpace(o.n[i]) else o.n[i], o.c[i]) end
	for _, t in o.t do self:tri(t[1] + base, t[2] + base, t[3] + base) end
end
-- 매끈한 법선을 다시 구한다 (같은 점을 나눠 쓰는 면끼리)
function B:smooth()
	local N = table.create(#self.p, vector.zero)
	for _, t in self.t do
		local n = cross(self.p[t[2]] - self.p[t[1]], self.p[t[3]] - self.p[t[1]])
		for k = 1, 3 do N[t[k]] += n end
	end
	for i, n in N do self.n[i] = if mag(n) > 1e-12 then norm(n) else vector.one end
end
function B:bounds()
	local lo, hi = self.p[1], self.p[1]
	for _, p in self.p do lo, hi = vector.min(lo, p), vector.max(hi, p) end
	return lo, hi
end
-- EditableMesh 로. 같은 색은 한 번만 적는다
function B:editable(scale, opt)
	local m = AssetService:CreateEditableMesh(opt)
	scale = scale or S
	local V, N, C, seen = table.create(#self.p), table.create(#self.p), table.create(#self.p), {}
	for i, p in self.p do
		V[i] = m:AddVertex(p * scale)
		N[i] = m:AddNormal(self.n[i])
		local c = self.c[i]
		local k = math.floor(c.R * 255) * 65536 + math.floor(c.G * 255) * 256 + math.floor(c.B * 255)
		local id = seen[k]
		if not id then
			id = m:AddColor(c, 1)
			seen[k] = id
		end
		C[i] = id
	end
	for _, t in self.t do
		local a, b, c = t[1], t[2], t[3]
		local f = m:AddTriangle(V[a], V[b], V[c])
		m:SetFaceNormals(f, { N[a], N[b], N[c] })
		m:SetFaceColors(f, { C[a], C[b], C[c] })
	end
	return m, V, N, C
end
-- 복사해 쓸 수 있는 MeshPart 하나로 굳힌다 (서버). 메시 API 가 꺼져 있으면 nil
function B:bake(name)
	local ok, part = pcall(function()
		local m = self:editable()
		local res, content = AssetService:CreateDataModelContentAsync(Content.fromObject(m))
		assert(res == Enum.CreateContentResult.Success, tostring(res))
		local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
		m:Destroy()
		return p
	end)
	if not ok then return nil, part end
	local lo, hi = self:bounds()
	part.Name, part.Color = name, Color3.new(1, 1, 1)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part:SetAttribute("Off", (lo + hi) * (S / 2)) -- 원점에서 가운데까지
	return part
end
return B
