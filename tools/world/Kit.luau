--!nonstrict
-- 짓기 도구: 부품 하나하나를 짧게 쓰기 위한 모음
local K = {}
local CF, V3 = CFrame.new, Vector3.new
K.S = 4
function K.hex(c) return if typeof(c) == "Color3" then c else Color3.fromHex(c) end
function K.model(name: string, parent: Instance?)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
function K.folder(name: string, parent: Instance?)
	local m = Instance.new("Folder")
	m.Name = name
	m.Parent = parent
	return m
end
-- opts: shape, t(투명), refl, nocol, noshadow, name, class
function K.part(parent, cf, size, color, mat, o)
	o = o or {}
	local p = Instance.new(o.class or "Part")
	p.Name = o.name or "P"
	p.Anchored = true
	p.Size = V3(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	p.CFrame = cf
	p.Color = K.hex(color)
	p.Material = Enum.Material[mat or "SmoothPlastic"]
	if o.shape then p.Shape = Enum.PartType[o.shape] end
	if o.t then p.Transparency = o.t end
	if o.refl then p.Reflectance = o.refl end
	if o.nocol then p.CanCollide = false p.CanTouch = false p.CanQuery = false end
	if o.noshadow then p.CastShadow = false end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
return K
