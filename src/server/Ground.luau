--!nonstrict
--!native
--!optimize 2
-- 땅 빚기: 동네의 높이 함수를 잘게 나눈 격자로 떠서 메시로 굳힌다. 가까운 땅은 동네 안에, 먼 산은 배경(그 동네에 있는 사람 눈에만 보인다)으로.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Mesh, Config = require(Shared.Mesh), require(Shared.Config)
local Plants = require(script.Parent.Plants)
local create, norm = vector.create, vector.normalize
local max, min, sqrt, exp, clamp = math.max, math.min, math.sqrt, math.exp, math.clamp
local S = 4
local Ground = {}

-- 가운데는 촘촘하게, 멀어질수록 성기게
function Ground.axis(core, far0, far1, k, cap)
	local o = {}
	for _, q in core do
		local n = max(1, math.round((q[2] - q[1]) / q[3]))
		for i = 0, n - 1 do table.insert(o, q[1] + (q[2] - q[1]) * i / n) end
	end
	local x, s = core[#core][2], core[#core][3]
	while x < far1 do
		table.insert(o, x)
		s = min(s + s * k, cap)
		x += s
	end
	local l = {}
	s = core[1][3] * (1 + k)
	x = o[1] - s
	while x > far0 do
		table.insert(l, x)
		s = min(s + s * k, cap)
		x -= s
	end
	local r = table.create(#l + #o)
	for i = #l, 1, -1 do table.insert(r, l[i]) end
	for _, v in o do table.insert(r, v) end
	return r
end
-- 먼 곳을 가운데로 당긴다. 보이는 각도는 그대로라 똑같이 멀어 보인다
function Ground.warp(c, r0, r1)
	return function(x, y, z)
		local dx, dz = x - c[1], z - c[3]
		local r = sqrt(dx * dx + dz * dz)
		if r <= r0 then return create(x, y, z) end
		local k = (r0 + r1 * (1 - exp((r0 - r) / r1))) / r
		return create(c[1] + dx * k, c[2] + (y - c[2]) * k, c[3] + dz * k)
	end
end
local function folder(par, n)
	local f = par:FindFirstChild(n)
	if not f then
		f = Instance.new("Folder")
		f.Name = n
		f.Parent = par
	end
	return f
end
Ground.folder = folder
local clock = os.clock
local t0 = clock()
local function breathe() if clock() - t0 > 0.03 then task.wait() t0 = clock() end end
Ground.breathe = breathe
-- 메시 하나를 제자리에. 삼각형이 한도(2만)를 넘으면 나눠 놓는다. 실패하면 false
local LIMIT = 19000
function Ground.place(id, name, m, mat, o)
	if #m.t == 0 then return true end
	if #m.t > LIMIT then
		local n = math.ceil(#m.t / LIMIT)
		local lo, hi = m:bounds()
		local d = hi - lo
		local ax = if d.x > d.z then create(1, 0, 0) else create(0, 0, 1)
		local key = table.create(#m.t)
		for i, t in m.t do key[t] = vector.dot(m.p[t[1]], ax) end
		table.sort(m.t, function(a, b) return key[a] < key[b] end)
		for k = 1, n do
			local q, map = Mesh.new(), {}
			for i = math.floor((k - 1) * #m.t / n) + 1, math.floor(k * #m.t / n) do
				local t, r = m.t[i], {}
				for j = 1, 3 do
					local v = t[j]
					if not map[v] then map[v] = q:v(m.p[v], m.n[v], m.c[v]) end
					r[j] = map[v]
				end
				table.insert(q.t, r)
			end
			if not Ground.place(id, name .. "_" .. k, q, mat, o) then return false end
		end
		return true
	end
	o = o or {}
	local p, e = m:bake(name)
	if not p then
		warn("땅 메시를 굽지 못했습니다:", id, name, e)
		return false
	end
	local O = Config.ORIGIN[id]
	p.CFrame = CFrame.new(Vector3.new(O.x, O.y, O.z) + p:GetAttribute("Off"))
	p:SetAttribute("Off", nil)
	p.Material = mat
	p.CastShadow = o.shadow ~= false
	p.Transparency, p.Reflectance = o.t or 0, o.refl or 0
	p.Parent = if o.far then folder(folder(RS, "Backdrop"), id) else folder(workspace.World[id], o.grp or "Ground")
	return true
end

-- 가까운 벼랑: 길게 늘어진 삼각형을 잘게 쪼개고 돌결만큼 밀고 당긴다. 모든 셈이 자리에만 달려 있어 옆 조각과 이가 맞는다.
-- r: len 가장 긴 변, d(p)→튀어나온 정도, col(p, n)→색
function Ground.rough(m, r)
	local P, N, C, T = m.p, m.n, m.c, m.t
	local rim = {} -- 눈과 맞닿은 가장자리는 덜 움직인다
	do
		local E = {}
		for _, t in T do
			for k = 1, 3 do
				local a, b = t[k], t[k % 3 + 1]
				local key = min(a, b) * 1048576 + max(a, b)
				E[key] = (E[key] or 0) + 1
			end
		end
		for key, c in E do if c == 1 then rim[key // 1048576], rim[key % 1048576] = true, true end end
	end
	for _ = 1, r.pass or 3 do
		local mid, out, any = {}, {}, false
		local function half(a, b)
			if vector.magnitude(P[a] - P[b]) <= r.len then return nil end
			local key = min(a, b) * 1048576 + max(a, b)
			if not mid[key] then
				any = true
				mid[key] = m:v((P[a] + P[b]) * 0.5, norm(N[a] + N[b]), C[a])
				if rim[a] and rim[b] then rim[mid[key]] = rim[a] end
			end
			return mid[key]
		end
		for _, t in T do
			local a, b, c = t[1], t[2], t[3]
			local x, y, z = half(a, b), half(b, c), half(c, a)
			local n = (if x then 1 else 0) + (if y then 1 else 0) + (if z then 1 else 0)
			if n == 0 then table.insert(out, t)
			elseif n == 3 then
				table.insert(out, { a, x, z }) table.insert(out, { x, b, y }) table.insert(out, { z, y, c }) table.insert(out, { x, y, z })
			else
				-- 돌려서 첫 변이 갈라진 꼴로 맞춘다
				if n == 1 then
					if y then a, b, c, x = b, c, a, y elseif z then a, b, c, x = c, a, b, z end
					table.insert(out, { a, x, c }) table.insert(out, { x, b, c })
				else
					if not x then a, b, c, x, y = b, c, a, y, z elseif not y then a, b, c, x, y = c, a, b, z, x end
					table.insert(out, { x, b, y }) table.insert(out, { a, x, y }) table.insert(out, { a, y, c })
				end
			end
		end
		m.t, T = out, out
		breathe()
		if not any or #T > 60000 then break end
	end
	local e = 0.07
	local Q, F = table.create(#P), table.create(#P)
	for i, p in P do
		local n = N[i]
		local k = if rim[i] then 0.0 else 1
		local d = r.d(p, n)
		local g = create((r.d(p + create(e, 0, 0), n) - d) / e, (r.d(p + create(0, e, 0), n) - d) / e, (r.d(p + create(0, 0, e), n) - d) / e)
		g -= n * vector.dot(g, n)
		local nn = norm(n - g * k)
		Q[i], F[i] = p + n * (d * k), nn
		C[i] = r.col(p, nn, d)
		if i % 400 == 0 then breathe() end
	end
	m.p, m.n = Q, F
	return m
end
-- 층진 벼랑: 삼각형을 지층 높이마다 가로로 자른 뒤 층마다 다르게 내밀고 칠한다. 그래서 층의 경계가 또렷하다.
-- r: w(p)→지층 높이, levels(오름차순), d(p,n)→튀어나온 정도, col(p,n,d)→색
function Ground.slice(m, r)
	local P, N, C, T = m.p, m.n, m.c, m.t
	local Lv, W = r.levels, table.create(#P)
	for i, p in P do W[i] = r.w(p) end
	local rim = {}
	do
		local E = {}
		for _, t in T do
			for k = 1, 3 do
				local a, b = t[k], t[k % 3 + 1]
				local key = min(a, b) * 1048576 + max(a, b)
				E[key] = (E[key] or 0) + 1
			end
		end
		for key, c in E do if c == 1 then rim[key // 1048576], rim[key % 1048576] = true, true end end
	end
	local nL, L0, L1 = #Lv, Lv[1], Lv[#Lv]
	-- w 보다 높은 첫 층 번호
	local function above(w)
		if w < L0 then return 1 end
		if w >= L1 then return nL + 1 end
		local a, b = 1, nL
		while b - a > 1 do
			local c = (a + b) // 2
			if Lv[c] > w then b = c else a = c end
		end
		return b
	end
	local out, seen = {}, {}
	local EPS = 0.012
	local function mid(a, b, l)
		if a > b then a, b = b, a end
		local key = a * 1048576 + b
		local q = seen[key]
		if not q then
			q = {}
			seen[key] = q
		end
		if not q[l] then
			local t = (Lv[l] - W[a]) / (W[b] - W[a])
			local v = m:v(P[a] + (P[b] - P[a]) * t, norm(N[a] + (N[b] - N[a]) * t), C[a])
			W[v] = Lv[l]
			if rim[a] and rim[b] then rim[v] = true end
			q[l] = v
		end
		return q[l]
	end
	local function cut(a, b, c)
		while true do
			-- a 가 가장 낮은 점이 되게 돌린다
			if W[b] < W[a] and W[b] <= W[c] then a, b, c = b, c, a elseif W[c] < W[a] and W[c] < W[b] then a, b, c = c, a, b end
			local l = above(W[a] + EPS)
			if l > nL or Lv[l] >= max(W[b], W[c]) - EPS then
				table.insert(out, { a, b, c })
				return
			end
			local h = Lv[l]
			local ub, uc = W[b] > h + EPS, W[c] > h + EPS
			if ub and uc then
				local x, y = mid(a, b, l), mid(a, c, l)
				table.insert(out, { a, x, y })
				cut(x, b, c)
				a, b, c = x, c, y
			elseif ub then
				local x = mid(a, b, l)
				if W[c] > h - EPS then
					table.insert(out, { a, x, c })
					a, b, c = x, b, c
				else
					local y = mid(b, c, l)
					table.insert(out, { a, x, y }) table.insert(out, { a, y, c })
					a, b, c = x, b, y
				end
			else
				local x = mid(a, c, l)
				if W[b] > h - EPS then
					table.insert(out, { a, b, x })
					a, b, c = x, b, c
				else
					local y = mid(b, c, l)
					table.insert(out, { a, b, y }) table.insert(out, { a, y, x })
					a, b, c = x, y, c
				end
			end
		end
	end
	for i, t in T do
		cut(t[1], t[2], t[3])
		if i % 300 == 0 then breathe() end
	end
	-- 자리를 옮긴다
	local e = 0.05
	local nP = #P
	local Q, F, D = table.create(nP), table.create(nP), table.create(nP, 0)
	for i = 1, nP do
		local p, n = P[i], N[i]
		if rim[i] and not (r.open and r.open(p)) then
			F[i], Q[i] = n, p
		else
			local d = r.d(p, n)
			local g = create(r.d(p + create(e, 0, 0), n) - d, r.d(p + create(0, e, 0), n) - d, r.d(p + create(0, 0, e), n) - d) / e
			local s2 = vector.magnitude(g)
			if s2 > 1.6 then g *= 1.6 / s2 end
			g -= n * vector.dot(g, n)
			F[i], Q[i], D[i] = norm(n - g), p + n * d, d
		end
		if i % 300 == 0 then breathe() end
	end
	-- 층마다 점을 따로 둔다: 경계에서 색이 딱 끊기고, 층의 위아래가 둥글게 말린다
	local o, id = Mesh.new(), {}
	local UP, puff = create(0, 1, 0), r.puff or 0.45
	for i, t in out do
		local lo = min(W[t[1]], W[t[2]], W[t[3]])
		local b = above(lo + EPS * 1.5)
		local w0, w1 = Lv[b - 1] or lo - 1, Lv[b] or lo + 1
		local k3 = {}
		for k = 1, 3 do
			local v = t[k]
			local key = v * 1024 + b
			local q = id[key]
			if not q then
				local up = if W[v] <= w0 + EPS then -1 elseif W[v] >= w1 - EPS then 1 else 0
				local n = F[v]
				local st = 1 - math.abs(n.y)
				n = norm(n + UP * (up * puff * st))
				q = o:v(Q[v], n, r.col(P[v], n, D[v], (w0 + w1) / 2, up))
				id[key] = q
			end
			k3[k] = q
		end
		o.t[i] = k3
		if i % 300 == 0 then breathe() end
	end
	return o
end
-- g: xs, zs, H(x,z)→높이,딸린 값들, shade(x,y,z,n,cav,딸린 값들)→(0보다 크면 가 재료, 가 색, 나 색), warp, matA, matB, far(거리), c(가운데)
function Ground.grid(id, g)
	local xs, zs = g.xs, g.zs
	local X, Z = #xs, #zs
	local n = X * Z
	local Y, E1, E2, E3 = table.create(n, 0), table.create(n, 0), table.create(n, 0), table.create(n, 0)
	for j = 1, Z do
		local z, q = zs[j], (j - 1) * X
		for i = 1, X do Y[q + i], E1[q + i], E2[q + i], E3[q + i] = g.H(xs[i], z) end
		breathe()
	end
	local K, CA, CB, N, P = table.create(n, 0), table.create(n), table.create(n), table.create(n), table.create(n)
	local warp = g.warp
	for j = 1, Z do
		local j0, j1 = max(1, j - 1), min(Z, j + 1)
		for i = 1, X do
			local q = (j - 1) * X + i
			local i0, i1 = max(1, i - 1), min(X, i + 1)
			local yl, yr, yu, yd = Y[(j - 1) * X + i0], Y[(j - 1) * X + i1], Y[(j0 - 1) * X + i], Y[(j1 - 1) * X + i]
			local nn = norm(create(-(yr - yl) / (xs[i1] - xs[i0]), 1, -(yd - yu) / (zs[j1] - zs[j0])))
			local y = Y[q]
			local w = (xs[i1] - xs[i0] + zs[j1] - zs[j0]) / 4
			local cav = (y - (yl + yr + yu + yd) / 4) / w -- 볼록하면 +, 오목하면 −
			N[q], P[q] = nn, warp(xs[i], y, zs[j])
			K[q], CA[q], CB[q] = g.shade(xs[i], y, zs[j], nn, cav, E1[q], E2[q], E3[q], w)
		end
		breathe()
	end
	-- 칸을 묶어 메시 여러 장으로
	local function cuts(v, cells)
		local o, a, x0 = { 1 }, 1, 0
		for i = 2, #v do
			local d = max(1, vector.magnitude(create(v[i], 0, 0) - create(v[a], 0, 0)))
			if i - a >= cells or d > 440 or (d > 60 and i - a >= cells * 0.66) then
				table.insert(o, i)
				a = i
			end
		end
		if o[#o] ~= #v then table.insert(o, #v) end
		return o
	end
	local cx, cz = cuts(xs, g.cells or 90), cuts(zs, g.cells or 90)
	local tier = {} -- 조각마다 얼마나 곱게 다듬을지
	if g.tier then
		for a = 1, #cx - 1 do
			tier[a] = {}
			for b = 1, #cz - 1 do tier[a][b] = g.tier(xs[cx[a]], xs[cx[a + 1]], zs[cz[b]], zs[cz[b + 1]]) end
		end
	end
	local ok = true
	for a = 1, #cx - 1 do
		for b = 1, #cz - 1 do
			local A, B, ia, ib = Mesh.new(), Mesh.new(), {}, {}
			local near = 1e9
			for j = cz[b], cz[b + 1] - 1 do
				for i = cx[a], cx[a + 1] - 1 do
					local q = (j - 1) * X + i
					local q1, q2, q3 = q + 1, q + X, q + X + 1
					near = min(near, sqrt((xs[i] - g.c[1]) ^ 2 + (zs[j] - g.c[3]) ^ 2))
					local function get(M, I, C, k)
						local r = I[k]
						if not r then
							r = M:v(P[k], N[k], C[k])
							I[k] = r
						end
						return r
					end
					-- 두 재료의 경계는 삼각형을 가로질러 자른다: 톱니가 생기지 않는다
					local function cross(M, I, C, u, v)
						local key = -(min(u, v) * 1048576 + max(u, v))
						local r = I[key]
						if not r then
							local a, b = min(u, v), max(u, v)
							local t = clamp(K[a] / (K[a] - K[b]), 0.02, 0.98)
							r = M:v(P[a] + (P[b] - P[a]) * t, norm(N[a] + (N[b] - N[a]) * t), C[a]:Lerp(C[b], t))
							I[key] = r
						end
						return r
					end
					local function tri(u, v, w)
						local a, b, c = K[u] > 0, K[v] > 0, K[w] > 0
						if a == b and b == c then
							local M, I, C = if a then A else B, if a then ia else ib, if a then CA else CB
							table.insert(M.t, { get(M, I, C, u), get(M, I, C, v), get(M, I, C, w) })
							return
						end
						if a == b then u, v, w = w, u, v elseif a == c then u, v, w = v, w, u end -- u 만 다른 편
						local o = K[u] > 0
						local M, I, C = if o then A else B, if o then ia else ib, if o then CA else CB
						table.insert(M.t, { get(M, I, C, u), cross(M, I, C, u, v), cross(M, I, C, u, w) })
						M, I, C = if o then B else A, if o then ib else ia, if o then CB else CA
						local p1, p2 = cross(M, I, C, u, v), cross(M, I, C, u, w)
						table.insert(M.t, { p1, get(M, I, C, v), get(M, I, C, w) })
						table.insert(M.t, { p1, get(M, I, C, w), p2 })
					end
					if math.abs(Y[q] - Y[q3]) > math.abs(Y[q1] - Y[q2]) then
						tri(q, q2, q1) tri(q1, q2, q3)
					else
						tri(q, q2, q3) tri(q, q3, q1)
					end
				end
			end
			breathe()
			local far = near > g.far
			local ro = if g.tier then g.roughs[tier[a][b]] elseif far then g.roughFar else g.rough
			if g.tier and ro then
				-- 이웃 조각과 곱기가 같은 변은 함께 움직여도 틈이 나지 않는다
				local t0, X0, X1, Z0, Z1 = tier[a][b], P[(cz[b] - 1) * X + cx[a]], P[(cz[b] - 1) * X + cx[a + 1]], P[(cz[b] - 1) * X + cx[a]], P[(cz[b + 1] - 1) * X + cx[a]]
				local w, e, u, d = a > 1 and tier[a - 1][b] == t0, a < #cx - 1 and tier[a + 1][b] == t0, b > 1 and tier[a][b - 1] == t0, b < #cz - 1 and tier[a][b + 1] == t0
				ro.open = if t0 > 2 then nil else function(p)
					local ok = false
					if p.x < X0.x + 1e-3 then if not w then return false end ok = true end
					if p.x > X1.x - 1e-3 then if not e then return false end ok = true end
					if p.z < Z0.z + 1e-3 then if not u then return false end ok = true end
					if p.z > Z1.z - 1e-3 then if not d then return false end ok = true end
					return ok
				end
			end
			if ro then B = (if ro.levels then Ground.slice else Ground.rough)(B, ro) end
			ok = Ground.place(id, `땅{a}_{b}`, A, g.matA, g.optA or { far = far }) and Ground.place(id, `벽{a}_{b}`, B, g.matB, g.optB or { far = far })
			if not ok then return false end
		end
	end
	return true
end
-- 메시를 쓸 수 있으면 땅을 빚고 true
function Ground.build(id)
	local src = script.Parent.ground:FindFirstChild(id)
	if not src or not workspace.World:FindFirstChild(id) then return false end
	if Plants.mesh == nil then Plants.forge("시험", function() local m = Mesh.new() m:blob(vector.zero, vector.one, 0, Color3.new(1, 1, 1)) return m end) end
	if not Plants.mesh then
		local q = require(src)
		if q.plain then q.plain() end
		return false
	end
	return require(src).build(Ground, Plants)
end
return Ground
