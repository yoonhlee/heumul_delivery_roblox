--!nonstrict
--!native
--!optimize 2
-- 땅과 물. 모양은 물리가 쓰는 높이 함수에서 그대로 가져온다. (지형 한 칸 = 4스터드 = 1미터)
local RS = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Maps = require(Shared.Config), Shared.sim.maps
local Ground = require(script.Parent.Ground)
local T = workspace.Terrain
local M = Enum.Material
local floor, max, min, abs, sin, exp, clamp, noise = math.floor, math.max, math.min, math.abs, math.sin, math.exp, math.clamp, math.noise
local Land = {}
local N = 32
local function sm(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function fbm(x, z, o)
	local s, a = 0, 0.5
	for i = 1, o do
		s += a * noise(x, z, i * 7.3)
		x, z, a = x * 2.03, z * 2.03, a * 0.5
	end
	return s
end
local function outside(x, z, r) return math.sqrt(max(r[1] - x, 0, x - r[2]) ^ 2 + max(r[3] - z, 0, z - r[4]) ^ 2) end

-- h(x,z) 높이(미터), pick(x,z,h,기울기) → 겉 재료, 속 재료. sea 가 있으면 그 높이까지 물
local function carve(o, r, h, pick, sea, breathe)
	local x0, x1, z0, z1 = r[1], r[2], r[3], r[4]
	local AIR = M.Air
	for cx = x0, x1 - 1, N do
		for cz = z0, z1 - 1, N do
			local nx, nz = min(N, x1 - cx), min(N, z1 - cz)
			local H, lo, hi = table.create((nx + 2) * (nz + 2)), 1e9, -1e9
			for i = 0, nx + 1 do
				for k = 0, nz + 1 do
					local y = h(cx + i - 0.5, cz + k - 0.5)
					H[i * (nz + 2) + k + 1] = y
					lo, hi = min(lo, y), max(hi, y)
				end
			end
			local y0, y1 = floor(lo) - 3, floor(max(hi, sea or -1e9)) + 2
			local ny = y1 - y0
			local SM, SO, LO = table.create(nx), table.create(nx), table.create(nx)
			for i = 1, nx do
				local a, b, c = table.create(ny), table.create(ny), table.create(ny)
				for j = 1, ny do a[j], b[j], c[j] = table.create(nz, AIR), table.create(nz, 0), table.create(nz, 0) end
				for k = 1, nz do
					local q = i * (nz + 2) + k + 1
					local y = H[q]
					local gx, gz = H[q + nz + 2] - H[q - nz - 2], H[q + 1] - H[q - 1]
					local sl = math.sqrt(gx * gx + gz * gz) * 0.5
					local top, body = pick(cx + i - 0.5, cz + k - 0.5, y, sl)
					local floorY = min(y, H[q + nz + 2], H[q - nz - 2], H[q + 1], H[q - 1]) - 2.5
					for j = 1, ny do
						local b0 = y0 + j - 1
						local s = clamp(y - b0, 0, 1)
						if s > 0.02 and b0 + 1 > floorY then
							a[j][k], b[j][k] = if y - b0 < 2 then top else body, s
						end
						if sea and s < 1 and b0 < sea then c[j][k] = clamp(sea - b0, 0, 1) end
					end
				end
				SM[i], SO[i], LO[i] = a, b, c
			end
			local p = Vector3.new(o.x + cx * 4, o.y + y0 * 4, o.z + cz * 4)
			T:WriteVoxelChannels(Region3.new(p, p + Vector3.new(nx * 4, ny * 4, nz * 4)), 4, { SolidMaterial = SM, SolidOccupancy = SO, LiquidOccupancy = LO })
		end
		if breathe then task.wait() end
	end
end
Land.carve = carve
-- 가장자리 너머의 넓은 바다: 큰 판으로
local function ocean(o, r, R, top, bed)
	local function slab(x0, x1, z0, z1)
		if x1 <= x0 or z1 <= z0 then return end
		for x = x0, x1 - 1, 128 do
			for z = z0, z1 - 1, 128 do
				local w, d = min(128, x1 - x), min(128, z1 - z)
				local c = Vector3.new(o.x + (x + w / 2) * 4, 0, o.z + (z + d / 2) * 4)
				T:FillBlock(CFrame.new(c + Vector3.new(0, o.y + bed * 4 - 4, 0)), Vector3.new(w * 4, 8, d * 4), M.Sand)
				T:FillBlock(CFrame.new(c + Vector3.new(0, o.y + (top + bed) * 2, 0)), Vector3.new(w * 4, (top - bed) * 4, d * 4), M.Water)
			end
		end
	end
	slab(R[1], R[2], R[3], r[3])
	slab(R[1], r[1], r[3], min(R[4], r[4]))
	slab(r[2], R[2], r[3], min(R[4], r[4]))
	slab(R[1], R[2], r[4], R[4])
end
Land.ocean = ocean

local BUILD = {}
function BUILD.hill(o)
	local cut = require(Maps.Hill).terrainCut
	local function h(x, z)
		local y = cut(x, z) + 0.2 * sin(x * 1.1 + z * 0.7) * sin(z * 0.9) + 0.45 * fbm(x * 0.11, z * 0.11, 2) * (1 - exp(-max(0, outside(x, z, { -8, 58, -36, 16 })) * 0.3)) - 0.12
		if y < 0 then y = max(y * 1.25, -6.5) end
		-- 먼 옆쪽은 바다로 내려앉는다
		local d = max(-96 - x, x - 150, 0)
		if d > 0 then y -= d * d * 0.02 end
		return max(y, -6.5)
	end
	carve(o, { -132, 188, -132, 92 }, h, function(x, z, y, sl)
		local n = fbm(x * 0.09, z * 0.09, 2)
		local gorge = x > 18 and x < 38 and z < -22 and z > -46
		if sl > 1.35 + n * 0.5 or (gorge and sl > 0.62) then return M.Rock, M.Rock end
		if y < 0.75 + n * 0.6 then return M.Sand, M.Sand end
		if y < 1.4 + n and sl > 0.5 then return M.Rock, M.Rock end
		if n > 0.24 then return M.LeafyGrass, M.Ground end
		if n < -0.33 and sl > 0.35 then return M.Ground, M.Ground end
		return M.Grass, M.Ground
	end, 0, true)
	ocean(o, { -132, 188, -132, 92 }, { -420, 480, -480, 92 }, 0, -7)
end
function BUILD.snow(o)
	local cut = require(Maps.Snow).terrainCut
	local core = { -6, 72, -31, 1 }
	local function h(x, z)
		local f = outside(x, z, core)
		local y = cut(x, z) + fbm(x * 0.13, z * 0.13, 3) * 1.7 * sm(1.5, 9, f)
		local m = outside(x, z, { -44, 98, -74, 24 })
		if m > 0 then y += sm(0, 60, m) * (10 + 26 * abs(fbm(x * 0.021 + 3, z * 0.021 + 8, 4) * 2)) * (if z < -74 then 0.45 else 1) end
		-- 가파른 곳은 바위 턱
		return max(y, -13) - 0.1
	end
	carve(o, { -76, 132, -112, 60 }, h, function(x, z, y, sl)
		local n = fbm(x * 0.17, z * 0.17, 2)
		if sl > 1.05 + n * 0.8 then return M.Rock, M.Rock end
		return M.Snow, if sl > 0.8 then M.Rock else M.Snow
	end, nil, true)
end
function BUILD.canyon(o)
	local cut = require(Maps.Canyon).terrainCut
	local function h(x, z)
		local y = cut(x, z)
		local m = outside(x, z, { -40, 84, -78, 26 })
		if m > 0 then
			local k = fbm(x * 0.03 + 1, z * 0.03 + 4, 3) * 2
			y += (sm(6, 12, m + k * 6) * 7 + sm(20, 26, m + k * 9) * 9) * (if abs(z + 47) < 12 then sm(5, 14, abs(z + 47)) else 1)
		end
		if y > 0.5 then y += fbm(x * 0.14, z * 0.14, 3) * 0.8 * (1 - exp(-outside(x, z, { -4, 58, -33, 16 }) * 0.3)) end
		return max(y - 0.1, -5)
	end
	carve(o, { -80, 128, -124, 64 }, h, function(x, z, y, sl)
		local n = fbm(x * 0.12, z * 0.12, 2)
		if sl > 0.85 + n * 0.4 then -- 절벽의 켜: 높이마다 다른 색
			local b = (y + n * 1.2 + fbm(x * 0.05, z * 0.05, 1) * 2) % 4.6
			local c = if b < 1.5 then M.Sandstone elseif b < 2.1 then M.Limestone elseif b < 3.7 then M.Rock else M.Ground
			return c, c
		end
		if y < 0.9 + n * 0.5 then return M.Sand, M.Sand end
		if y < 2.2 + n * 1.5 and n > 0 then return M.Grass, M.Ground end
		if n > 0.26 then return M.Sandstone, M.Sandstone end
		return M.Sand, M.Sandstone
	end, 0, true)
end
function BUILD.neon() end
-- 광장이 있는 섬 (tools/world/lobby.mjs 의 H 와 같은 식)
function Land.lobby()
	local function h(x, z)
		local zz, a, hd = if z < 0 then z * 0.72 else z, math.atan2(z, x), math.sqrt((x - 35) ^ 2 + (z + 13) ^ 2)
		local d = math.sqrt(x * x + zz * zz) - sin(3 * a + 1) * 1.8 - sin(5 * a + 4) * 1.2 - 11 * (1 - sm(4, 15, hd))
		local y = -0.5 + 0.55 * sm(21.5, 24, d) - 0.65 * sm(24, 30, d) - 2.0 * sm(30, 38, d) - 4.6 * sm(38, 50, d)
		y += 5.5 * sm(25, 37, -z) * (1 - sm(18, 36, abs(x))) * (1 - sm(34, 42, d)) + 3.0 * (1 - sm(3.5, 9, hd))
		local p, q = max(math.sqrt(x * x + z * z) - 20.6, 0), math.sqrt(max(abs(x) - 13.8, 0) ^ 2 + max(z + 16, -26 - z, 0) ^ 2)
		return y + (-0.5 - y) * (1 - sm(0, 1.2, min(p, q)))
	end
	Land.lobbyH = h
	carve(Config.ORIGIN.Lobby, { -64, 64, -80, 64 }, h, function(x, z, y, sl)
		local n = fbm(x * 0.13, z * 0.13, 2)
		if sl > 0.85 then return M.Rock, M.Rock end
		if y < -0.52 + n * 0.5 then return M.Sand, M.Sand end
		if n > 0.24 then return M.LeafyGrass, M.Ground end
		return M.Grass, M.Ground
	end, -2)
	ocean(Config.ORIGIN.Lobby, { -64, 64, -80, 64 }, { -480, 480, -480, 480 }, -2, -8)
	Ground.build("Lobby")
end

local WATER = {}
-- 협곡의 강: 빚은 땅의 높이가 물보다 낮은 칸에만 물을 채운다
function WATER.canyon(o)
	local G = require(script.Parent.ground.canyon)
	local x0, x1, z0, z1, N = -136, 184, -76, -6, 40
	for cx = x0, x1 - 1, N do
		for cz = z0, z1 - 1, N do
			local nx, nz = min(N, x1 - cx), min(N, z1 - cz)
			local mat, occ, any = table.create(nx), table.create(nx), false
			for i = 1, nx do
				mat[i], occ[i] = {}, {}
				for j = 1, 4 do mat[i][j], occ[i][j] = table.create(nz, M.Air), table.create(nz, 0) end
				local x = cx + i - 0.5
				local r = G.river(x)
				for k = 1, nz do
					local z = cz + k - 0.5
					if abs(z - r) > 16 and not (x > -2 and x < 26 and z > r) then continue end
					if G.H(x, z) < 0.7 then
						any = true
						for j = 1, 4 do mat[i][j][k], occ[i][j][k] = M.Water, 1 end
					end
				end
			end
			if any then
				local a = Vector3.new(o.x + cx * 4, o.y - 16, o.z + cz * 4)
				T:WriteVoxels(Region3.new(a, a + Vector3.new(nx, 4, nz) * 4), 4, mat, occ)
			end
			task.wait()
		end
	end
end
function Land.build()
	for id, f in BUILD do
		if workspace.World:FindFirstChild(id) then
			local ok, e = pcall(function()
				if not Ground.build(id) then f(Config.ORIGIN[id]) elseif WATER[id] then WATER[id](Config.ORIGIN[id]) end
			end)
			if not ok then warn("땅 만들기 실패", id, e) end
		end
	end
end
Land.BUILD = BUILD
return Land
