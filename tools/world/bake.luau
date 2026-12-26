--!nonstrict
-- 짓기 스크립트(tools/world/*.luau)를 에뮬레이터 안에서 돌려 진짜 .rbxm 으로 굳힌다.
local S, T = emu.S, emu.T
local RS, W = game:GetService("ReplicatedStorage"), game:GetService("Workspace")
if not RS:FindFirstChild("Shared") then emu.addFile(emu.realm, RS, "src/shared", "Shared") end
local tools = RS:FindFirstChild("Tools") or emu.addFile(emu.realm, RS, "tools/world", "Tools")

local function num(t, v)
	if t == "int32" or t == "int" then return { "i", v } elseif t == "int64" then return { "l", v } elseif t == "double" then return { "d", v } end
	return { "f", v }
end
local function enc(o, k, v)
	local a = S(o).f.p[k]
	local t = string.gsub(string.gsub(a[1], "^Datatype%.", ""), "^Enum%.", "")
	local y = typeof(v)
	if y == "number" then return num(t, v)
	elseif y == "string" then return if t == "ContentId" or t == "Content" then { "cid", v } else { "s", v }
	elseif y == "boolean" then return { "b", v }
	elseif y == "EnumItem" then return { "e", v.Value }
	elseif y == "Vector3" then return { "v3", v.X, v.Y, v.Z }
	elseif y == "Vector2" then return { "v2", v.X, v.Y }
	elseif y == "Color3" then return { if k == "Color" and o:IsA("BasePart") then "u8" else "c3", v.R, v.G, v.B }
	elseif y == "CFrame" then return { "cf", v:GetComponents() }
	elseif y == "UDim" then return { "ud", v.Scale, v.Offset }
	elseif y == "UDim2" then return { "u2", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
	elseif y == "NumberRange" then return { "nr", v.Min, v.Max }
	elseif y == "NumberSequence" then
		local q = {}
		for _, p in v.Keypoints do table.insert(q, { p.Time, p.Value, p.Envelope }) end
		return { "ns", q }
	elseif y == "ColorSequence" then
		local q = {}
		for _, p in v.Keypoints do table.insert(q, { p.Time, p.Value.R, p.Value.G, p.Value.B }) end
		return { "cs", q }
	elseif y == "Font" then return { "font", v.Family, v.Weight.Name, v.Style.Name }
	end
	error(`굽기: {o.ClassName}.{k} 의 {y} 를 모른다`)
end
local count = 0
local function dump(o)
	local s = S(o)
	count += 1
	local p = {}
	for k, v in s.p do
		if k ~= "Parent" and k ~= "Name" and s.f.p[k] and v ~= nil and typeof(v) ~= "Instance" then p[k] = enc(o, k, v) end
	end
	if s.at and next(s.at) then
		local a = {}
		for k, v in s.at do
			local y = typeof(v)
			a[k] = if y == "number" then { "d", v } elseif y == "string" then { "s", v } elseif y == "boolean" then { "b", v } elseif y == "Vector3" then { "v3", v.X, v.Y, v.Z } elseif y == "Color3" then { "c3", v.R, v.G, v.B } else { "cf", v:GetComponents() }
		end
		p.Attributes = { "attrs", a }
	end
	if s.tags and next(s.tags) then
		local t = {}
		for k in s.tags do table.insert(t, k) end
		table.sort(t)
		p.Tags = { "tags", t }
	end
	local kids = {}
	for _, c in s.ch do table.insert(kids, dump(c)) end
	return { c = s.c, n = s.p.Name or o.Name, p = p, k = kids }
end
local out = {}
for _, n in args do
	local file, a = string.match(n, "^(%w+):?(%w*)$")
	local m = require(tools:FindFirstChild(file))
	local model = m(if a ~= "" then a else nil, host)
	count = 0
	local j = dump(model)
	host.save_model("src/world/" .. model.Name .. ".rbxm", { j })
	table.insert(out, model.Name .. " " .. count)
end
return out
