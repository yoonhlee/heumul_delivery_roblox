--!nonstrict
local W = require(script.Parent.W)
local H = {}
H.__index = H
function H.new(g, parent)
	local self = setmetatable({ g = g, m = Instance.new("Model"), list = {} }, H)
	for _, b in g.phys.moving do
		table.insert(self.list, { b = b, p = W.part(self.m, Vector3.new(b.h.x, b.h.y, b.h.z) * 8, "#d98b4a") })
	end
	self.m.Parent = parent
	return self
end
function H:render()
	for _, q in self.list do
		local b = q.b
		q.p.Transparency = if b.on == false then 1 else 0
		W.move(q.p, CFrame.fromMatrix(W.pos(b.c), W.vec(b.X) / 4, W.vec(b.Y) / 4, W.vec(b.Z) / 4))
	end
end
function H:destroy() self.m:Destroy() end
return H
