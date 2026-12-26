--!nonstrict
-- 카메라와 흐물이 사이를 가로막는 담·지붕·벽을 살짝 비치게 한다.
local W = require(script.Parent.W)
local V3 = Vector3.new
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local CELL, SKIN = 16, 1.1 -- 스터드
local Peek = {}
-- 통째로 비쳐야 하는 것: 대문 지붕 (미터 상자: 낮은 끝, 높은 끝)
local ONE = { hill = { { vector.create(7.2, 10.2, -35), vector.create(10.8, 11.8, -28.2) } } }
local grids = {} -- 동네마다 한 번만 만든다

local function add(G, p: BasePart)
	if G.of[p] or not p:IsA("Part") and not p:IsA("WedgePart") and not p:IsA("MeshPart") then return end
	local s = p.Size
	local big, mid = max(s.X, s.Y, s.Z), s.X + s.Y + s.Z - max(s.X, s.Y, s.Z) - min(s.X, s.Y, s.Z)
	if p.Transparency > 0.85 then return end
	local m, one = W.back(p.Position), nil
	for _, b in G.one do
		if big < 32 and m.x > b[1].x and m.y > b[1].y and m.z > b[1].z and m.x < b[2].x and m.y < b[2].y and m.z < b[2].z then one = b end
	end
	if not one and (big < 2 or mid < 0.8 or big > 160) then return end
	local cf = p.CFrame
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local hx = (abs(r.X) * s.X + abs(u.X) * s.Y + abs(l.X) * s.Z) / 2 + SKIN
	local hz = (abs(r.Z) * s.X + abs(u.Z) * s.Y + abs(l.Z) * s.Z) / 2 + SKIN
	local q = { p = p, k = 0, cf = cf, h = s / 2 + V3(SKIN, SKIN, SKIN) * 0.7, one = one }
	G.of[p] = q
	if one then table.insert(one, q) end
	local c = cf.Position
	for x = floor((c.X - hx) / CELL), floor((c.X + hx) / CELL) do
		for z = floor((c.Z - hz) / CELL), floor((c.Z + hz) / CELL) do
			local key = x * 65536 + z
			local L = G.cells[key]
			if not L then
				L = {}
				G.cells[key] = L
			end
			table.insert(L, q)
		end
	end
end
local function grid(id)
	local G = grids[id]
	if G then return G end
	G = { cells = {}, of = setmetatable({}, { __mode = "k" }), one = ONE[id] or {} }
	grids[id] = G
	local root = workspace.World:FindFirstChild(id)
	if not root then return G end
	local ground = root:FindFirstChild("Ground")
	local function try(o) if o:IsA("BasePart") and not (ground and o:IsDescendantOf(ground)) then add(G, o) end end
	for _, o in root:GetDescendants() do try(o) end
	root.DescendantAdded:Connect(function(o) if o:IsA("BasePart") then task.defer(function() if o:IsDescendantOf(root) then try(o) end end) end end)
	return G
end
-- 선분이 상자를 지나는가 (상자 기준 좌표에서)
local function cross(q, a: Vector3, b: Vector3): boolean
	local o, e = q.cf:PointToObjectSpace(a), q.cf:PointToObjectSpace(b)
	local d, h = e - o, q.h
	local t0, t1 = 0, 1
	local ox, oy, oz, dx, dy, dz = o.X, o.Y, o.Z, d.X, d.Y, d.Z
	if abs(dx) < 1e-5 then if abs(ox) > h.X then return false end else
		local p, r = (-h.X - ox) / dx, (h.X - ox) / dx
		if p > r then p, r = r, p end
		t0, t1 = max(t0, p), min(t1, r)
		if t0 > t1 then return false end
	end
	if abs(dy) < 1e-5 then if abs(oy) > h.Y then return false end else
		local p, r = (-h.Y - oy) / dy, (h.Y - oy) / dy
		if p > r then p, r = r, p end
		t0, t1 = max(t0, p), min(t1, r)
		if t0 > t1 then return false end
	end
	if abs(dz) < 1e-5 then if abs(oz) > h.Z then return false end else
		local p, r = (-h.Z - oz) / dz, (h.Z - oz) / dz
		if p > r then p, r = r, p end
		t0, t1 = max(t0, p), min(t1, r)
		if t0 > t1 then return false end
	end
	return true
end
local cur, live, stamp = nil, {}, 0
function Peek.start(id) cur = grid(id) end
function Peek.stop()
	for q in live do q.p.LocalTransparencyModifier = 0 q.k = 0 end
	table.clear(live)
	cur = nil
end
-- eye: 카메라, list: 보여야 하는 곳들
function Peek.step(dt: number, eye: Vector3, list)
	if not cur then return end
	stamp += 1
	for _, t in list do
		local d = t - eye
		local len = d.Magnitude
		if len > 8 then
			local b = eye + d * ((len - 4.5) / len) -- 바로 곁에 있는 것은 그대로 둔다
			local n = max(1, math.ceil(len / 7))
			local seen
			for i = 0, n do
				local p = eye + (b - eye) * (i / n)
				local key = floor(p.X / CELL) * 65536 + floor(p.Z / CELL)
				if key ~= seen then
					seen = key
					for _, q in cur.cells[key] or {} do
						if q.stamp ~= stamp and q.p.Parent and cross(q, eye, b) then
							q.stamp = stamp
							q.hold = 0.28
							live[q] = true
							if q.one then
								for i = 3, #q.one do q.one[i].hold = 0.28 live[q.one[i]] = true end
							end
						end
					end
				end
			end
		end
	end
	for q in live do
		q.hold -= dt
		q.k += ((if q.hold > 0 then 1 else 0) - q.k) * (1 - math.exp(-dt * (if q.hold > 0 then 12 else 6)))
		if q.k < 0.01 and q.hold <= 0 then
			q.k = 0
			live[q] = nil
		end
		q.p.LocalTransparencyModifier = q.k * 0.87
	end
end
return Peek
