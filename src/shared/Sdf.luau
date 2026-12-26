--!nonstrict
--!native
--!optimize 2
-- 점토 빚기: 부드럽게 이어 붙인 거리 함수에서 매끈한 메시를 뽑는다 (surface nets)
local Mesh = require(script.Parent.Mesh)
local create, dot, cross, norm, mag = vector.create, vector.dot, vector.cross, vector.normalize, vector.magnitude
local min, max, abs, sqrt, ceil = math.min, math.max, math.abs, math.sqrt, math.ceil
local M = {}
function M.smin(a, b, k)
	if k <= 0 then return min(a, b) end
	local h = max(k - abs(a - b), 0) / k
	return min(a, b) - h * h * h * k / 6
end
function M.smax(a, b, k) return -M.smin(-a, -b, k) end
function M.ball(p, c, r) return mag(p - c) - r end
function M.ell(p, c, r)
	local q = (p - c) / r
	local k0, k1 = mag(q), mag(q / r)
	return if k1 < 1e-9 then -min(r.x, r.y, r.z) else k0 * (k0 - 1) / k1
end
function M.cone(p, a, b, r1, r2)
	local d, q = b - a, p - a
	local t = math.clamp(dot(q, d) / dot(d, d), 0, 1)
	return mag(q - d * t) - (r1 + (r2 - r1) * t)
end
function M.rbox(p, c, h, r)
	local q = vector.abs(p - c) - h + create(r, r, r)
	return mag(vector.max(q, vector.zero)) + min(max(q.x, q.y, q.z), 0) - r
end
local EDGES = {}
for a = 0, 7 do
	for _, k in { 1, 2, 4 } do
		if bit32.band(a, k) == 0 then table.insert(EDGES, { a, a + k }) end
	end
end
-- f(점) → 거리, lo~hi 상자, h 격자 크기, col(점, 법선) → 색
function M.mesh(f, lo, hi, h, col)
	local nx, ny, nz = ceil((hi.x - lo.x) / h) + 1, ceil((hi.y - lo.y) / h) + 1, ceil((hi.z - lo.z) / h) + 1
	local N = nx * ny * nz
	local V = table.create(N, 1e3)
	local B = 4
	for k = 0, nz - 1, B do
		for j = 0, ny - 1, B do
			for i = 0, nx - 1, B do
				local c = f(lo + create(i + B / 2, j + B / 2, k + B / 2) * h)
				local far = abs(c) > h * B * 1.2
				if far and c > 0 then continue end
				for c2 = k, min(nz, k + B) - 1 do
					for b = j, min(ny, j + B) - 1 do
						for a = i, min(nx, i + B) - 1 do
							V[(c2 * ny + b) * nx + a + 1] = if far then -1 else f(lo + create(a, b, c2) * h)
						end
					end
				end
			end
		end
	end
	local cell, P = table.create(N, 0), {}
	local v = table.create(8, 0)
	for k = 0, nz - 2 do
		for j = 0, ny - 2 do
			for i = 0, nx - 2 do
				local m = 0
				local id = (k * ny + j) * nx + i + 1
				for q = 0, 7 do
					local d = V[id + q % 2 + (q // 2 % 2) * nx + (q // 4) * nx * ny]
					v[q + 1] = d
					if d < 0 then m += 1 end
				end
				if m == 0 or m == 8 then continue end
				local s, n = vector.zero, 0
				for _, e in EDGES do
					local a, b = v[e[1] + 1], v[e[2] + 1]
					if (a < 0) == (b < 0) then continue end
					local t = a / (a - b)
					local pa = create(e[1] % 2, e[1] // 2 % 2, e[1] // 4)
					local pb = create(e[2] % 2, e[2] // 2 % 2, e[2] // 4)
					s += pa + (pb - pa) * t
					n += 1
				end
				P[#P + 1] = lo + (create(i, j, k) + s / n) * h
				cell[id] = #P
			end
		end
	end
	local out = Mesh.new()
	local e = h * 0.35
	local ex, ey, ez = create(e, 0, 0), create(0, e, 0), create(0, 0, e)
	for _, p in P do
		local g
		for _ = 1, 2 do
			g = create(f(p + ex) - f(p - ex), f(p + ey) - f(p - ey), f(p + ez) - f(p - ez))
			local l = mag(g)
			g = if l > 1e-9 then g / l else vector.yAxis or create(0, 1, 0)
			p -= g * math.clamp(f(p), -h, h) * 0.9
		end
		out:v(p, g, if col then col(p, g) else Color3.new(1, 1, 1))
	end
	local function quad(a, b, c, d, flip)
		if a == 0 or b == 0 or c == 0 or d == 0 then return end
		if flip then out:tri(a, c, b) out:tri(a, d, c) else out:tri(a, b, c) out:tri(a, c, d) end
	end
	local sx, sy, sz = 1, nx, nx * ny
	for k = 1, nz - 2 do
		for j = 1, ny - 2 do
			for i = 1, nx - 2 do
				local id = (k * ny + j) * nx + i + 1
				local a = V[id] < 0
				if a ~= (V[id + sx] < 0) then quad(cell[id - sy - sz], cell[id - sz], cell[id], cell[id - sy], not a) end
				if a ~= (V[id + sy] < 0) then quad(cell[id - sx - sz], cell[id - sx], cell[id], cell[id - sz], not a) end
				if a ~= (V[id + sz] < 0) then quad(cell[id - sx - sy], cell[id - sy], cell[id], cell[id - sx], not a) end
			end
		end
	end
	local s = 0
	for i = 1, min(#out.t, 1000) do
		local t = out.t[i]
		s += dot(cross(out.p[t[2]] - out.p[t[1]], out.p[t[3]] - out.p[t[1]]), out.n[t[1]])
	end
	if s < 0 then for _, t in out.t do t[2], t[3] = t[3], t[2] end end
	return out
end
return M
