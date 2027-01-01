--!nonstrict
-- 지금 있는 곳의 빛과 하늘을 내 화면에만 건다
local Lighting, Terrain = game:GetService("Lighting"), workspace.Terrain
local Looks = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Looks)
local Look = { now = nil }
local function fx(c, par)
	local o = par:FindFirstChildOfClass(c)
	if not o then
		o = Instance.new(c)
		o.Parent = par
	end
	return o
end
-- 먼 산은 그 동네에 있는 동안만 내 화면에 세운다
local shown
local function backdrop(id)
	local all = game:GetService("ReplicatedStorage"):FindFirstChild("Backdrop")
	if shown then
		shown.Parent = all
		shown = nil
	end
	local f = all and all:FindFirstChild(if id == "lobby" then "Lobby" else "hill")
	if f then
		f.Parent = workspace
		shown = f
	end
end
local function put(o, t) for k, v in t do o[k] = v end end
function Look.set(id)
	if Look.now == id then return end
	Look.now = id
	backdrop(id)
	local q = Looks[id]
	put(Lighting, Looks.DAY)
	put(Lighting, q.light)
	put(fx("Atmosphere", Lighting), q.air)
	put(fx("ColorCorrectionEffect", Lighting), q.cc)
	put(fx("BloomEffect", Lighting), q.bloom)
	put(fx("SunRaysEffect", Lighting), q.rays)
	put(fx("Clouds", Terrain), q.clouds)
	local sky = fx("Sky", Lighting)
	sky.SunAngularSize, sky.MoonAngularSize, sky.StarCount = 12, 9, 0
	put(Terrain, q.water)
	if shown then
		for _, p in shown:GetChildren() do if p.Name == "Sea" then p.Color = q.sea end end
	end
	for m, c in q.ground do Terrain:SetMaterialColor(Enum.Material[m], c) end
end
return Look
