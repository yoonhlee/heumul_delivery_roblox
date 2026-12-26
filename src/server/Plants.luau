--!nonstrict
-- 나무·덤불·풀·바위 심기. 메시 API 가 켜져 있으면 빚은 메시를, 꺼져 있으면 부품으로 만든 나무를 심는다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Flora, Frost, Mesh = require(Shared.Config), require(Shared.Flora), require(Shared.Frost), require(Shared.Mesh)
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
	if d.spruces then Plants.winter(d, id, at, isNear, R, root) end
	if d.towers then Plants.city(d, id, R, root) end
	root.Parent = w
end
-- 눈꽃 산장: 가문비 숲, 지붕 눈, 고드름, 눈 앉은 바위
function Plants.winter(d, id, at, isNear, R, root)
	local v3 = vector.create
	local O = Config.ORIGIN[id]
	local origin = V3(O.x, O.y, O.z)
	local function whole(name, m, mat, o) -- 제자리에 바로 놓는 메시
		if Plants.mesh == false or #m.t == 0 then return nil end
		local p = m:bake(name)
		if not p then return nil end
		p.CFrame = CF(origin + p:GetAttribute("Off"))
		p.Material = mat
		p.Transparency, p.CastShadow = o and o.t or 0, not (o and o.t)
		p.Parent = o and o.par or root
		return p
	end
	-- 지붕과 난간에 얹힌 눈
	local pile = Mesh.new()
	for i, q in d.slabs do
		local a, b, c, up = v3(q[1], q[2], q[3]), v3(q[4], q[5], q[6]), v3(q[7], q[8], q[9]), v3(q[13], q[14], q[15])
		if Plants.mesh ~= false then
			Frost.slab(pile, a, b, c, q[10], math.max(q[11], 0.2) * (if q[10] > 0.3 then 1.5 else 1.2), q[12], up, q[16], q[17])
			if #pile.t > 9000 or i == #d.slabs then
				whole("눈", pile, M.Snow)
				pile = Mesh.new()
			end
		else
			local u, w = b - a, c - a
			local mid, n = (b + c) * 0.5 + up * q[10] * 0.35, vector.cross(w, u)
			local cf = CFrame.lookAt(origin + mid * S, origin + (mid + w) * S, n * (if vector.dot(n, up) < 0 then -1 else 1))
			part(root, Enum.PartType.Block, V3(vector.magnitude(u), q[10] * 0.8, vector.magnitude(w)) * S, cf, Color3.fromHex("#eef3fb"), M.Snow)
		end
		if i % 6 == 0 then task.wait() end
	end
	local ic = Mesh.new()
	for i, q in d.icicles do Frost.icicles(ic, v3(q[1], q[2], q[3]), v3(q[4], q[5], q[6]), q[7], i * 3) end
	whole("고드름", ic, M.Ice, { t = 0.22 })
	-- 바위
	for i, q in d.frocks do
		local big = math.max(q[4], q[5], q[6])
		local v = R:NextInteger(1, 4)
		local key = `눈바위{if big > 1 then "A" else "B"}{v}`
		local rk, sn
		if Plants.mesh ~= false then
			if cache[key] == nil then
				local a, b = Frost.rock(v * 13 + (if big > 1 then 5 else 0), if big > 1 then 4 else 3)
				rk, sn = forge(key, function() return a end), forge(key .. "s", function() return b end)
			else rk, sn = cache[key], cache[key .. "s"] end
		end
		local cf = at(q[1], q[2], q[3], R:NextNumber(0, 6.28))
		if rk and sn then
			for k, t in { rk, sn } do
				local sz = V3(q[4], q[5], q[6])
				local p = put(t, cf, 1, root, nil, if k == 1 then M.Rock else M.Snow, k == 1)
				p.Size = t.Size * sz
				p.CFrame = cf * CF(t:GetAttribute("Off") * sz)
			end
		else part(root, Enum.PartType.Ball, V3(1, 1, 1) * math.min(q[4], q[5], q[6]) * 8, cf, Color3.fromHex("#7b8191"), M.Rock) end
		if i % 60 == 0 then task.wait() end
	end
	-- 숲: 가까우면 가지마다 솔잎과 눈, 멀면 스무 그루씩 묶은 고깔
	local far, warp = {}, nil
	local ok, G = pcall(function() return require(script.Parent.ground[id]) end)
	if ok then warp = G.warp end
	for i, t in d.spruces do
		local x, y, z, h = t[1], t[2], t[3], t[4]
		local dist = math.sqrt((x - 30) ^ 2 + (z + 22) ^ 2)
		if dist < 105 or isNear(x, z, 55) then
			local nr = isNear(x, z, 24)
			local v = R:NextInteger(1, if nr then 4 else 3)
			local m = forge(`가문비{if nr then "A" else "B"}{v}`, function() return Frost.spruce(v * 11 + (if nr then 1 else 50), if nr then 1 else 2) end)
			local cf = at(x, y, z, R:NextNumber(0, 6.28))
			if m then
				local k = R:NextNumber(0.92, 1)
				put(m, cf, h, root, Color3.new(k, k, 1), M.SmoothPlastic, true)
			else
				for j = 0, 4 do -- 눈 쌓인 고깔 대신 겹친 원반
					local r = 0.24 * (1.05 - j * 0.2) * h * S
					part(root, Enum.PartType.Cylinder, V3(h * S * 0.1, r * 2, r * 2), cf * CF(0, (0.14 + j * 0.18) * h * S, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromHex(if j % 2 == 0 then "#e8eef8" else "#3d5a48"), if j % 2 == 0 then M.Snow else M.LeafyGrass)
				end
			end
		elseif Plants.mesh ~= false then
			local key = `{math.floor(x / 160)},{math.floor(z / 160)},{if dist > 150 then "f" else "n"}`
			far[key] = far[key] or {}
			table.insert(far[key], t)
		end
		if i % 60 == 0 then task.wait() end
	end
	local back = game:GetService("ReplicatedStorage"):FindFirstChild("Backdrop")
	for key, list in far do
		local m = Mesh.new()
		local isFar = string.sub(key, -1) == "f"
		for _, t in list do
			local p = v3(t[1], t[2], t[3])
			local h = t[4]
			if warp then
				local q, q2 = warp(t[1], t[2], t[3]), warp(t[1], t[2] + h, t[3])
				p, h = q, (q2.y - q.y)
			end
			if #m.t > 18500 then
				whole("숲", m, M.SmoothPlastic, { par = if isFar and back then back[id] else root })
				m = Mesh.new()
			end
			Frost.far(m, p, h * 1.08, R)
		end
		whole("숲", m, M.SmoothPlastic, { par = if isFar and back then back[id] else root })
		task.wait()
	end
	for i, t in d.tufts do
		local v = R:NextInteger(1, 2)
		local m = forge("마른풀" .. v, function() return Flora.grass(v * 3, { 0.42, 0.32, 0.17 }, { 0.80, 0.64, 0.36 }) end)
		if m then put(m, at(t[1], t[2], t[3], R:NextNumber(0, 6.28)), t[4] * 1.5, root, nil, M.SmoothPlastic, false) end
	end
end
-- 네온 야시장: 먼 고층 건물의 불 켜진 창. 색마다 메시 한 장
function Plants.city(d, id, R, root)
	local v3 = vector.create
	local O = Config.ORIGIN[id]
	local origin = V3(O.x, O.y, O.z)
	local TINT = { "#b87a3e", "#8296ac", "#a84470", "#6b431f" }
	local white = Color3.new(1, 1, 1)
	local bag = {}
	local function flush(i)
		local m = bag[i]
		bag[i] = nil
		local p = m and #m.t > 0 and m:bake("먼 창")
		if p then
			p.CFrame = CF(origin + p:GetAttribute("Off"))
			p.Material, p.Color, p.CastShadow = M.Neon, Color3.fromHex(TINT[i]), false
			p.Parent = root
		end
	end
	for n, t in d.towers do
		local x, y, z, w, h, dd = t[1], t[2], t[3], t[4], t[5], t[6]
		-- 길 쪽을 보는 두 면만
		local sx, sz = if x > 22 then -1 else 1, if z > -22 then -1 else 1
		local dist = math.sqrt((x - 22) ^ 2 + (z + 22) ^ 2)
		local cw, ch = if dist > 150 then 2.6 else 1.9, 3.3
		for _, f in { { v3(0, 0, sz), v3(1, 0, 0), w, dd }, { v3(sx, 0, 0), v3(0, 0, 1), dd, w } } do
			local nn, u, l, off = f[1], f[2], f[3], f[4]
			for j = 1, math.floor(h / ch) - 1 do
				local dark = R:NextNumber() < 0.35
				for i = 0, math.floor(l / cw) - 1 do
					if R:NextNumber() < (if dark then 0.08 else 0.30) then
						local c = v3(x, y - h / 2 + (j + 0.5) * ch, z) + nn * (off / 2 + 0.06) + u * ((i + 0.5) * cw - l / 2)
						local k = R:NextNumber()
						local q = if k < 0.42 then 1 elseif k < 0.62 then 2 elseif k < 0.68 then 3 else 4
						if Plants.mesh == false then
							if dist < 130 and R:NextNumber() < 0.1 then part(root, Enum.PartType.Block, V3(math.abs(u.x) * cw * 0.66 + 0.05, 1.7, math.abs(u.z) * cw * 0.66 + 0.05) * S, CF(origin + c * S), Color3.fromHex(TINT[q]), M.Neon) end
							continue
						end
						local m = bag[q]
						if not m then
							m = Mesh.new()
							bag[q] = m
						end
						local a, b = u * (cw * 0.33), v3(0, 0.85, 0)
						local v1, v2, v4, v5 = m:v(c - a - b, nn, white), m:v(c + a - b, nn, white), m:v(c + a + b, nn, white), m:v(c - a + b, nn, white)
						if vector.dot(vector.cross(a, b), nn) > 0 then m:tri(v1, v2, v4) m:tri(v1, v4, v5) else m:tri(v1, v4, v2) m:tri(v1, v5, v4) end
						if #m.t > 18000 then flush(q) end
					end
				end
			end
		end
		if n % 20 == 0 then task.wait() end
	end
	for i = 1, 4 do flush(i) end
end
return Plants
