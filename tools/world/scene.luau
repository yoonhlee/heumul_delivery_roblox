--!nonstrict
-- build.mjs 가 적어 준 부품 목록을 진짜 부품으로 만든다
local S = 4
local V3, CF = Vector3.new, CFrame.new
local SHAPE = { [0] = "Block", "Cylinder", "Ball" }
local function val(k, v)
	if type(v) == "table" then
		if v.e then return (Enum :: any)[v.e][v.v] elseif v.u2 then return UDim2.new(unpack(v.u2)) elseif v.ud then return UDim.new(unpack(v.ud)) elseif v.v2 then return Vector2.new(unpack(v.v2)) elseif v.nr then return NumberRange.new(unpack(v.nr)) elseif v.font then return Font.new(v.font[1], Enum.FontWeight[v.font[2]]) elseif v.ns then
			local q = {}
			for _, p in v.ns do table.insert(q, NumberSequenceKeypoint.new(p[1], p[2])) end
			return NumberSequence.new(q)
		elseif v.cs then
			local q = {}
			for _, p in v.cs do table.insert(q, ColorSequenceKeypoint.new(p[1], Color3.fromHex(p[2]))) end
			return ColorSequence.new(q)
		end
		return V3(v[1], v[2], v[3]) * (if k == "Size" then S else 1)
	elseif type(v) == "string" and string.sub(v, 1, 1) == "#" then return Color3.fromHex(v) end
	return v
end
return function(name, host)
	local d = host.unjson(host.read(`build/scene_{name}.json`))
	local root = Instance.new("Model")
	root.Name = d.name
	local origin = V3(0, 0, 0)
	if d.name ~= "Lobby" then
		local o = require(game:GetService("ReplicatedStorage").Shared.Config).ORIGIN[d.name]
		origin = V3(o.x, o.y, o.z)
	end
	local G = {}
	local function grp(n)
		if not G[n] then
			local f = Instance.new("Folder")
			f.Name = n
			if string.match(n, "^Booth%d") then f:AddTag("DuoBooth") end
			f.Parent = root
			G[n] = f
		end
		return G[n]
	end
	local col = {}
	for i, c in d.cols do col[i] = Color3.fromHex(c) end
	for _, q in d.parts do
		local p = Instance.new(if q[1] == 3 then "WedgePart" else "Part")
		p.Anchored = true
		p.Name = "P"
		if q[1] ~= 3 and q[1] ~= 0 then p.Shape = Enum.PartType[SHAPE[q[1]]] end
		p.Size = V3(math.max(q[9] * S, 0.05), math.max(q[10] * S, 0.05), math.max(q[11] * S, 0.05))
		p.CFrame = CF(origin.X + q[2] * S, origin.Y + q[3] * S, origin.Z + q[4] * S, q[5], q[6], q[7], q[8])
		p.Color = col[q[12] + 1]
		p.Material = Enum.Material[d.mats[q[13] + 1]]
		if q[14] == 0 then p.CastShadow = false end
		if q[15] > 0 then p.Transparency = q[15] end
		if q[16] > 0 then p.Reflectance = q[16] end
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local solid = d.solid or string.sub(q[17], 1, 1) == "+"
		if not solid then p.CanCollide, p.CanTouch, p.CanQuery = false, false, false end
		p.Parent = grp(string.gsub(q[17], "^%+", ""))
	end
	local function make(n, par)
		local o = Instance.new(n.c)
		o.Name = n.n
		if o:IsA("BasePart") then
			o.Anchored = true
			if not (n.p and n.p.CanCollide) then o.CanCollide, o.CanTouch, o.CanQuery = false, false, false end
			o.TopSurface, o.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		end
		for k, v in n.p or {} do (o :: any)[k] = val(k, v) end
		if n.m then
			local m = n.m
			o.CFrame = CFrame.fromMatrix(origin + V3(m[13], m[14], m[15]) * S, V3(m[1], m[2], m[3]).Unit, V3(m[5], m[6], m[7]).Unit, V3(m[9], m[10], m[11]).Unit)
		end
		for k, v in n.a or {} do o:SetAttribute(k, if type(v) == "table" then V3(v[1], v[2], v[3]) else v) end
		for _, t in n.t or {} do o:AddTag(t) end
		for _, c in n.k or {} do make(c, o) end
		o.Parent = par
		return o
	end
	for _, n in d.nodes do make(n, if n.g == "" then root else grp(n.g)) end
	return root
end
