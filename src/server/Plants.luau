--!nonstrict
-- 나무·덤불·풀·바위 심기. 메시 API 가 켜져 있으면 빚은 메시를, 꺼져 있으면 부품으로 만든 나무를 심는다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Flora, Mesh = require(Shared.Config), require(Shared.Flora), require(Shared.Mesh)
local M, V3, CF = Enum.Material, Vector3.new, CFrame.new
local Plants = { mesh = nil }
local S = 4
local cache = {}
local function forge(key, f)
	if cache[key] == nil then
		if Plants.mesh == false then return nil end
		local p, e = f():bake(key)
		if p then Plants.mesh = true else
			warn(if Plants.mesh then `메시 "{key}" 를 굽지 못했습니다:` else "메시 API 를 쓸 수 없어 부품으로 대신합니다:", e)
			if not Plants.mesh then Plants.mesh = false end
		end
		cache[key] = p or false
	end
	return cache[key] or nil
end
Plants.forge = forge
local function put(t, cf, s, par, color, mat, shadow)
	local p = t:Clone()
	p.Size = t.Size * s
	p.CFrame = cf * CF(t:GetAttribute("Off") * s)
	p:SetAttribute("Off", nil)
	p.Material = mat
	if color then p.Color = color end
	p.CastShadow = shadow ~= false
	p.Parent = par
	return p
end
local function part(par, shape, size, cf, c, mat)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Material = shape, size, cf, c, mat
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = par
	return p
end
-- 부품 나무: 줄기 막대와 겹겹이 쌓은 잎 공
local LEAF = { cherry = { "#f7b3c6", "#fbd3de", "#f0a0b8" }, broad = { "#5f8f35", "#7fa845", "#4d7a2b" }, pine = { "#33602f", "#437a3c", "#28502a" } }
local function simple(kind, cf, s, R, par)
	local C = LEAF[kind]
	local wood = Color3.fromHex(if kind == "pine" then "#8a5a3e" else "#7a6050")
	local B, C2 = Enum.PartType.Ball, Enum.PartType.Cylinder
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local h = if kind == "pine" then 6.4 elseif kind == "broad" then 3.4 else 2.7
	part(par, C2, V3(h, 0.34, 0.34) * S * s, cf * CF(0, h * S * s / 2 - 1, 0) * up, wood, M.Wood)
	if kind == "pine" then
		for i = 0, 6 do
			local a, y = i * 2.4 + R:NextNumber(), 6.7 - i * 0.5
			local d = if i == 0 then 0 else 0.7 + i * 0.2
			part(par, C2, V3(0.42, 2.0, 2.0) * S * s * R:NextNumber(0.8, 1.05), cf * CF(math.cos(a) * d * S * s, y * S * s, math.sin(a) * d * S * s) * up, Color3.fromHex(C[i % 3 + 1]), M.LeafyGrass)
		end
	else
		local y0 = if kind == "broad" then 4.2 else 3.5
		for i = 0, 8 do
			local a = i * 0.785 + R:NextNumber() * 0.4
			local d = if i == 8 then 0 else 1.25
			local y = if i == 8 then y0 + 1 else y0 + (i % 2) * 0.55 - 0.2
			part(par, B, V3(1, 1, 1) * S * s * R:NextNumber(1.7, 2.3), cf * CF(math.cos(a) * d * S * s, y * S * s, math.sin(a) * d * S * s), Color3.fromHex(C[i % 3 + 1]), M.LeafyGrass)
		end
	end
end
Plants.simple = simple

function Plants.tree(kind, cf, s, R, par, near)
	local v = R:NextInteger(1, if near then 3 else 2)
	local key = `{kind}{if near then "A" else "B"}{v}`
	local W, L
	if Plants.mesh ~= false then
		if cache[key .. "W"] == nil then
			local w, l = Flora.tree(kind, (if near then 30 else 60) + v * 7, if near then 1 else 2)
			W, L = forge(key .. "W", function() return w end), forge(key .. "L", function() return l end)
		else W, L = cache[key .. "W"], cache[key .. "L"] end
	end
	if not (W and L) then return simple(kind, cf, s, R, par) end
	local m = Instance.new("Model")
	m.Name = "Tree"
	put(W, cf, s, m, nil, M.Wood, near)
	local w = R:NextNumber()
	put(L, cf, s, m, if kind == "cherry" then Color3.new(1, 0.92 + w * 0.08, 0.95 + w * 0.05) else Color3.new(0.84 + w * 0.16, 0.9 + R:NextNumber() * 0.1, 0.82 + R:NextNumber() * 0.18), M.SmoothPlastic, true)
	m.Parent = par
end

function Plants.grow(id)
	local w = workspace.World:FindFirstChild(id)
	local src = script.Parent.plants:FindFirstChild(id)
	if not w or not src then return end
	local d, o, R = require(src), Config.ORIGIN[id], Random.new(41)
	local root = Instance.new("Folder")
	root.Name = "Plants"
	local near = d.near or {}
	local function isNear(x, z, r)
		for _, q in near do if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < r * r then return true end end
		return false
	end
	local function at(x, y, z, ry) return CF(o.x + x * S, o.y + y * S, o.z + z * S) * CFrame.Angles(0, ry, 0) end
	-- 메시 없이 복셀 땅으로 대신했을 때는 땅 높이가 조금 다르다. 실제 땅에 내려 앉히고, 허공이면 심지 않는다
	local ray = RaycastParams.new()
	ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
	local function down(cf)
		if Plants.mesh ~= false then return cf end
		local h = workspace:Raycast(cf.Position + V3(0, 24, 0), V3(0, -60, 0), ray)
		if not h or h.Material == M.Water then return nil end
		return cf + V3(0, h.Position.Y - cf.Position.Y, 0)
	end
	for i, t in d.trees or {} do
		local cf = down(at(t[2], t[3], t[4], R:NextNumber(0, 6.28)))
		if not cf then continue end
		Plants.tree(t[1], cf, t[5], R, root, isNear(t[2], t[4], 25))
		if i % 40 == 0 then task.wait() end
	end
	-- 집 사이를 메우는 숲 덩어리: 땅 높이는 그 자리에서 재고, 물가와 벼랑은 비운다
	for i, q in d.groves or {} do
		local from = at(q[1], 60, q[2], R:NextNumber(0, 6.28))
		local hit = workspace:Raycast(from.Position, V3(0, -80 * S, 0), ray)
		if hit and hit.Material ~= M.Water and hit.Normal.Y > 0.72 and hit.Position.Y > o.y + 1.3 * S then
			local v = R:NextInteger(1, 4)
			local t = forge("grove" .. v, function() return Flora.grove(v * 3) end)
			local cf = from + V3(0, hit.Position.Y - from.Position.Y, 0)
			if t then put(t, cf, q[3], root, Color3.new(0.82 + R:NextNumber() * 0.18, 0.88 + R:NextNumber() * 0.12, 0.80 + R:NextNumber() * 0.2), M.SmoothPlastic)
			else simple("broad", cf, q[3] * 0.8, R, root) end
		end
		if i % 30 == 0 then task.wait() end
	end
	for i, b in d.bushes or {} do
		local bush = b[5] < 0.42
		local near1 = isNear(b[1], b[3], if bush then 40 else 22)
		if not near1 and i % 2 == 0 then continue end
		local v = R:NextInteger(1, 2)
		local t = forge((if bush then "bush" else "grass") .. v .. (if d.dry then "d" else ""), function()
			if bush then return Flora.bush(v * 5, d.dry) end
			return if d.dry then Flora.grass(v * 3, { 0.42, 0.36, 0.18 }, { 0.80, 0.70, 0.40 }) else Flora.grass(v * 3)
		end)
		local cf = at(b[1], b[2] - 0.06, b[3], R:NextNumber(0, 6.28))
		if t then
			local k = R:NextNumber(0.86, 1)
			put(t, cf, b[4] * (if bush then 1.25 else 1.15), root, Color3.new(k, 0.9 + R:NextNumber() * 0.1, k * 0.95), M.SmoothPlastic, bush)
		elseif bush then
			cf = down(cf)
			if not cf then continue end
			part(root, Enum.PartType.Ball, V3(1, 1, 1) * b[4] * 4.6, cf * CF(0, b[4] * 0.9, 0), Color3.fromHex(if d.dry then "#9a8a4c" else "#5d8436"), M.LeafyGrass)
		end
		if i % 200 == 0 then task.wait() end
	end
	for i, q in d.rocks or {} do
		local x, y, z, c = q[1], q[2], q[3], Color3.fromHex(q[7])
		local v = R:NextInteger(1, 4)
		local t = forge("rock" .. v, function() return Flora.rock(v * 9, 2, { 1, 0.98, 0.95 }) end)
		local cf = at(x, y, z, R:NextNumber(0, 6.28))
		if t then
			local p = put(t, cf, 1, root, c, M.Rock, true)
			p.Size = V3(q[4], q[5], q[6]) * 2 * S
			p.CFrame = cf
		else
			cf = down(cf)
			if cf then part(root, Enum.PartType.Ball, V3(1, 1, 1) * math.min(q[4], q[5], q[6]) * 8, cf, c, M.Rock) end
		end
		if i % 60 == 0 then task.wait() end
	end
	root.Parent = w
end
return Plants
