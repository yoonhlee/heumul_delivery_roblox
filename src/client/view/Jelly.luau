--!nonstrict
local Skins = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Skins)
local W = require(script.Parent.W)
local Jelly = {}
Jelly.__index = Jelly
function Jelly.new(skin, parent)
	local s = Skins.byId[skin] or Skins.LIST[1]
	local self = setmetatable({ m = Instance.new("Model") }, Jelly)
	self.body = W.part(self.m, Vector3.new(3.2, 4.4, 3), s.color, "SmoothPlastic", { shape = "Ball", refl = 0.05 })
	self.body.Shape = Enum.PartType.Ball
	self.body.Size = Vector3.one * 3.6
	self.eyes = { W.part(self.m, Vector3.one * 0.5, "#201010", nil, { shape = "Ball" }), W.part(self.m, Vector3.one * 0.5, "#201010", nil, { shape = "Ball" }) }
	self.hands = { W.part(self.m, Vector3.one * 1.2, s.color, nil, { shape = "Ball" }), W.part(self.m, Vector3.one * 1.2, s.color, nil, { shape = "Ball" }) }
	self.m.Parent = parent
	return self
end
function Jelly:render(p, a, dt, g)
	local pos = W.lerp(p.body, a)
	self.at = pos
	local cf = CFrame.new(W.pos(pos)) * CFrame.Angles(0, p.yaw, 0)
	W.move(self.body, cf)
	for i, e in self.eyes do W.move(e, cf * CFrame.new(if i == 1 then 0.6 else -0.6, 0.5, 1.6)) end
	for i, h in self.hands do
		if p.grips then W.move(h, CFrame.new(W.pos(p.grips[i].world))) else W.move(h, cf * CFrame.new(if i == 1 then 2 else -2, -0.4, 0.3)) end
	end
end
function Jelly:destroy() self.m:Destroy() end
return Jelly
