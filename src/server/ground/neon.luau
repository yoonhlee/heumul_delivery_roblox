--!nonstrict
--!native
--!optimize 2
-- 네온 야시장의 젖은 큰길: 아스팔트 사이사이 물웅덩이를 오려 낸다.
-- 길 아래에는 거꾸로 선 간판 불빛이 있고, 웅덩이는 더 맑아서 그 불빛이 또렷하게 비친다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Noise = require(Shared.Noise)
local fbm, vn = Noise.fbm, Noise.vn
local clamp = math.clamp
local M = {}
local create = vector.create
-- 0보다 크면 물이 고인 곳
local function pool(x, z)
	local q = fbm(x * 0.24 + 3, z * 0.36 + 7, 3) * 0.62 + fbm(x * 0.9, z * 1.1 + 5, 2) * 0.38
	return q - 0.525
end
M.pool = pool
local function sheet(G, name, x0, x1, z0, z1, y, step, base, o)
	local A = { xs = G.axis({ { x0, x1, step } }, x0, x1, 0, step), zs = G.axis({ { z0, z1, step } }, z0, z1, 0, step) }
	table.insert(A.xs, x1)
	table.insert(A.zs, z1)
	return G.grid("neon", {
		xs = A.xs, zs = A.zs, name = name,
		H = function(x, z) return y - 0.006 * vn(x * 1.7, z * 1.7), 0, 0, 0 end, -- 완전히 납작한 메시는 만들 수 없다
		shade = function(x, _, z)
			local k = if o.plain then fbm(x * 0.62 + 3, z * 0.62 + 7, 3) * 0.55 + fbm(x * 2.1, z * 2.1 + 5, 2) * 0.45 - 0.535 else pool(x, z)
			local n, f = fbm(x * 0.8, z * 0.8, 2), vn(x * 5.1, z * 5.1)
			local walk = if not o.plain and (z > -4.6 or z < -17.4) then 1 else 0
			-- 타이어가 지나는 자리는 반들반들하고 밝다
			local lane = 1 + 0.16 * math.max(0, math.cos((z + 7.1) * 2.0)) * (1 - walk)
			local g = (0.62 + 0.5 * n + 0.25 * f) * clamp(1 - k * 3, 0.6, 1.1) * lane
			local c = if walk == 1 then { 0.46, 0.45, 0.52 } else base
			return k, Color3.new(0.13, 0.115, 0.20), Color3.new(clamp(c[1] * g, 0, 1), clamp(c[2] * g, 0, 1), clamp(c[3] * g, 0, 1))
		end,
		warp = function(x, yy, z) return create(x, yy, z) end,
		matA = Enum.Material.SmoothPlastic, matB = Enum.Material.Asphalt, far = 1e6, c = { 0, y, 0 }, cells = 80,
		optA = { t = o.a, refl = 0.06, shadow = false, grp = "Wet" }, optB = { t = o.b, shadow = false, grp = "Wet" },
	})
end
-- 거꾸로 선 간판 불빛: 물결에 흔들린 듯 위아래로 길게 번진다. 색마다 메시 한 장
local function smears(G)
	local Mesh = require(Shared.Mesh)
	local Config = require(Shared.Config)
	local O = Config.ORIGIN.neon
	local bag = {}
	for i, q in require(script.Parent.Parent.plants.neon).smears do
		local c, U, W, col, g = create(q[1], q[2], q[3]), create(q[4], q[5], q[6]), create(q[7], q[8], q[9]), q[10], q[11]
		local flat = q[12] ~= nil -- 바닥에 누운 것 (네 모서리 안으로 자른다)
		local m = bag[col]
		if not m then
			m = Mesh.new()
			bag[col] = m
		end
		local h = vector.magnitude(W) * 2
		local X, Y = 6, math.clamp(math.ceil(h / 0.16), 8, 40)
		U, W = U * 1.5, W * 1.5
		local un = vector.normalize(U)
		local nn = if flat then create(0, 1, 0) else create(0, 0, 1)
		local id = {}
		for j = 0, Y do
			local v = j / Y * 2 - 1
			local s0 = v * h / 2
			-- 물결: 높이마다 옆으로 밀린다
			local dx = ((vn(s0 * 3.1, i * 7.3) - 0.5) * 0.34 + (vn(s0 * 9.3, i * 3.1) - 0.5) * 0.16) * (if flat then 0.6 else 1)
			local cut = 0.55 + 0.75 * vn(s0 * 5.7 + 9, i * 1.7)
			for k = 0, X do
				local u = k / X * 2 - 1
				local a = math.exp(-v * v * 3.4) * math.exp(-(u * 1.35) ^ 4 * 0.9) * math.min(1, g * 1.5) * cut
				if k == 0 or k == X or j == 0 or j == Y then a = 0 end
				a = clamp(a, 0, 1)
				local p = c + U * u + W * v + un * dx
				if flat then p = create(clamp(p.x, q[12] + 0.05, q[13] - 0.05), p.y + 0.0012 * (i % 40) + 0.03 * a, clamp(p.z, q[14] + 0.05, q[15] - 0.05)) else p = create(p.x, math.min(11.9, p.y), p.z + 0.02 + 0.0007 * i) end
				id[j * (X + 1) + k] = m:v(p, nn, Color3.new(a, a, a))
			end
		end
		local back = vector.dot(vector.cross(U, W), nn) < 0
		for j = 0, Y - 1 do
			for k = 0, X - 1 do
				local a = j * (X + 1) + k
				local a1, a2, a3 = id[a + 1], id[a + X + 2], id[a + X + 1]
				if back then a1, a3 = a3, a1 end
				m:tri(id[a], a1, a2)
				m:tri(id[a], a2, a3)
			end
		end
		if #m.t > 17000 then
			bag[col .. "+"] = m -- 가득 찬 장은 따로 둔다
			bag[col] = nil
		end
	end
	for col, m in bag do
		local p = m:bake("비친빛")
		if not p then return false end
		p.CFrame = CFrame.new(Vector3.new(O.x, O.y, O.z) + p:GetAttribute("Off"))
		p:SetAttribute("Off", nil)
		p.Material, p.Color, p.CastShadow = Enum.Material.Neon, Color3.fromHex(string.sub(col, 1, 6)), false
		p.Parent = workspace.World.neon.Road
		G.breathe()
	end
	return true
end
function M.build(G)
	local ok = sheet(G, "길", -34, 34, -18.35, 0.4, 12, 0.42, { 0.27, 0.262, 0.315 }, { a = 0.6, b = 0.16 })
	local town = workspace.World.neon:FindFirstChild("Floor")
	if ok and town then town:Destroy() end
	local strips = workspace.World.neon:FindFirstChild("Smear")
	if ok and smears(G) and strips then strips:Destroy() end
	-- 시장·모퉁이·육교: 돌바닥을 살짝 낮추고 그 위에 젖은 면을 편다
	local deck = workspace.World.neon:FindFirstChild("Deck")
	if ok and deck then
		for _, p in deck:GetChildren() do
			if p.Position.Y + p.Size.Y / 2 > 47.9 then
				p.CFrame -= Vector3.new(0, 1.3, 0)
				p.Size -= Vector3.new(0, 2.6, 0)
				p.Color = Color3.fromRGB(14, 12, 22)
				p.Material = Enum.Material.SmoothPlastic
			end
		end
		for i, q in require(script.Parent.Parent.plants.neon).sheets do
			sheet(G, "바닥" .. i, q[1], q[2], q[3], q[4], 12, 0.2, { 0.42, 0.40, 0.46 }, { a = 0.5, b = 0.22, plain = true })
			for _, e in { { (q[1] + q[2]) / 2, q[3] + 0.04, q[2] - q[1], 0.08 }, { (q[1] + q[2]) / 2, q[4] - 0.04, q[2] - q[1], 0.08 }, { q[1] + 0.04, (q[3] + q[4]) / 2, 0.08, q[4] - q[3] }, { q[2] - 0.04, (q[3] + q[4]) / 2, 0.08, q[4] - q[3] } } do
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
				p.Size = Vector3.new(e[3], 0.68, e[4]) * 4
				p.CFrame = CFrame.new(Vector3.new(-3200, 0, 0) + Vector3.new(e[1], 11.655, e[2]) * 4)
				p.Color, p.Material = Color3.fromHex("#4a4a55"), Enum.Material.Concrete
				p.Parent = deck
			end
		end
	end
	return ok
end
return M
