--!nonstrict
--!native
--!optimize 2
-- 땅과 물. (지형 한 칸 = 4스터드 = 1미터)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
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
			local y0, y1 = floor(lo) - 4, floor(max(hi, sea or -1e9)) + 2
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
					local floorY = min(y, H[q + nz + 2], H[q - nz - 2], H[q + 1], H[q - 1], H[q + nz + 3], H[q + nz + 1], H[q - nz - 1], H[q - nz - 3]) - 3.5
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
-- 그 너머 수평선까지: 물밑에 깐 바다 빛깔의 판. 지형의 물은 멀리까지 내려오지 않으므로, 물이 끊기는 자리부터는 이 판이 바다가 된다
local function horizon(id, hole, y)
	local o = Config.ORIGIN[id]
	local par = Ground.folder(game:GetService("ReplicatedStorage"):FindFirstChild("Backdrop"), id)
	local N, S = 4, 512
	local function plate(x0, x1, z0, z1)
		if x1 - x0 < 1 or z1 - z0 < 1 then return end
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Sea", true, false, false, false, false
		p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.fromHex("#4f86a0")
		p.Size = Vector3.new((x1 - x0) * 4, 4, (z1 - z0) * 4)
		p.CFrame = CFrame.new(o.x + (x0 + x1) * 2, o.y + y * 4 - 2, o.z + (z0 + z1) * 2)
		p.Parent = par
	end
	for i = -N, N - 1 do
		for k = -N, N - 1 do
			local x0, x1, z0, z1 = i * S, (i + 1) * S, k * S, (k + 1) * S
			local a, b, c, d = math.clamp(hole[1], x0, x1), math.clamp(hole[2], x0, x1), math.clamp(hole[3], z0, z1), math.clamp(hole[4], z0, z1)
			if b <= a or d <= c then plate(x0, x1, z0, z1) else
				plate(x0, x1, z0, c)
				plate(x0, x1, d, z1)
				plate(x0, a, c, d)
				plate(b, x1, c, d)
			end
		end
	end
end

-- 언덕 지형 높이 (길 바깥). 떨어진 것들이 닿는 바닥이자 화면 속 산비탈.
local function terrain(x, z)
	-- 큰 비탈: 바다(-z)로 내려가고 산(+z)으로 올라간다
	local h = 13.2 + z * 0.42
	if z > 18 then h += (z - 18) * 0.22 end
	h += 2.2 * sin(x * 0.055 + 0.6) + 1.2 * sin(x * 0.13 + z * 0.05 + 2.0)
	-- 서쪽 끝, 동쪽 끝은 조금 더 솟은 능선
	h += 9 * sm(55, 120, x) + 7 * (1 - sm(-110, -45, x))
	-- 현관 쪽 언덕
	h += 5.6 * exp(-((x - 52) ^ 2) / 300 - ((z + 27) ^ 2) / 260)
	-- 해안선 완만하게
	if h < 1.5 then h = 1.5 + (h - 1.5) * 0.55 end
	-- 흔들다리 아래 골짜기: 바닷물이 들어온다
	local cx, w = 28 + 2.2 * sin((z + 31) * 0.09), 5.4 + max(0, -(z + 34)) * 0.28 - max(0, z + 24) * 0.075
	if w > 0.5 then
		local t = 1 - sm(w * 0.55, w + 2.6, abs(x - cx))
		h = h * (1 - t) + min(h, -2.2 + max(0, z + 16) * 0.42) * t
	end
	return h
end

local function terrainCut(x, z)
	local h = terrain(x, z)
	local function p(x0, x1, z0, z1, y) -- 집과 길이 앉을 자리를 판판하게 누른다
		local dx, dz = max(x0 - x, 0, x - x1), max(z0 - z, 0, z - z1)
		local t = math.sqrt(dx * dx + dz * dz) / 1.4
		if t < 1 then h = min(h, (y - 0.5) * (1 - t) + h * t) end
	end
	p(-7, 7, 0, 15.6, 12)
	p(-5, 4.8, -5.5, 0, 12)
	for i = 0, 5 do p(-4.4, 4.6, -14.5 + i * 1.5, -13 + i * 1.5, 8.2 + i * 0.6) end
	p(-4.4, 4.8, -19, -14.5, 8.4)
	p(-2, 2, -33.6, -19, 7.2)
	p(1.6, 21, -34.6, -28.7, 7.2)
	p(35, 39, -34.6, -28.7, 7.2)
	for i = 0, 3 do p(39 + i * 2, 41 + i * 2, -34.2, -29.1, 7.2 + i * 0.55) end
	p(47, 57, -36, -27, 9.4)
	-- 서쪽 낭떠러지: 계단과 길목 왼쪽은 확 꺼져 있다
	if x < -4.3 and z > -22 and z < 1.5 then
		local d = -4.3 - x
		local t = sm(0, 0.6, d) * (1 - sm(9, 20, d)) * min(1, min(z + 22, 1.5 - z) / 3)
		local y = if z > -5.5 then 12 elseif z > -14.5 then 12 + (z + 5.5) * 0.4 else 8.4
		h = h * (1 - t) + min(h, y - 5.2) * t
	end
	return h
end

local BUILD = {}
function BUILD.hill(o)
	local cut = terrainCut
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
	horizon("hill", { -250, 300, -470, 91 }, -1.2)
	Ground.build("hill")
end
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
	horizon("Lobby", { -230, 230, -230, 230 }, -3.2)
	Ground.build("Lobby")
end

function Land.build()
	local ok, e = pcall(BUILD.hill, Config.ORIGIN.hill)
	if not ok then warn("땅 만들기 실패", e) end
end
return Land
