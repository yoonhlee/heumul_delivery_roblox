--!nonstrict
local W = require(script.Parent.W)
local Cargo = {}
Cargo.__index = Cargo
local COL = { giraffe = "#f2b53a", cake = "#ffe3ea", sloth = "#a98a68", fridge = "#cfe3ea", fish = "#5a9fd6", glass = "#cfeefc" }
function Cargo.new(cargo, parent)
	local self = setmetatable({ c = cargo, m = Instance.new("Model"), bits = {} }, Cargo)
	self.m.Name = "Cargo"
	for _, o in cargo.cols do
		local s = o.shape
		local size, shape, off = nil, nil, CFrame.new(s.c.x * 4, s.c.y * 4, s.c.z * 4)
		if s.k == "box" then size = Vector3.new(s.hi.x + s.r, s.hi.y + s.r, s.hi.z + s.r) * 8
		elseif s.k == "ball" then size, shape = Vector3.one * s.r * 8, "Ball"
		elseif s.k == "cyl" then
			size, shape = Vector3.new(s.half * 8, s.r * 8, s.r * 8), "Cylinder"
			off *= CFrame.Angles(0, 0, math.pi / 2)
		else
			size, shape = Vector3.new(vector.magnitude(s.ab) * 4 + s.r * 8, s.r * 8, s.r * 8), "Cylinder"
			off *= if math.abs(s.ab.y) > 0.01 then CFrame.Angles(0, 0, math.pi / 2) else CFrame.Angles(0, math.pi / 2, 0)
		end
		local p = W.part(self.m, size, COL[cargo.combo.noun.id], if cargo.combo.noun.id == "glass" then "Glass" else nil, { shape = shape, t = if cargo.combo.noun.id == "glass" then 0.5 else 0 })
		table.insert(self.bits, { p = p, o = o, off = off })
	end
	self.m.Parent = parent
	return self
end
function Cargo:render(a)
	local cfs = {}
	for _, q in self.c.parts do cfs[q] = W.cf(W.lerp(q, a)) end
	for _, b in self.bits do
		local cf = cfs[b.o.part]
		local d = b.o.door
		if d then
			cf = cf * CFrame.new(d.hinge.x * 4, d.hinge.y * 4, d.hinge.z * 4) * CFrame.Angles(0, d.a * d.side, 0) * CFrame.new(d.c.x * 4, d.c.y * 4, d.c.z * 4)
			W.move(b.p, cf)
		else
			W.move(b.p, cf * b.off)
		end
	end
	self.at = W.lerp(self.c.root, a)
end
function Cargo:destroy() self.m:Destroy() end
return Cargo
