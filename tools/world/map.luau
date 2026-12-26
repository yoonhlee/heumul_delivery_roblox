--!nonstrict
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Config, Level = require(Shared.Config), require(Shared.sim.Level)
local K = require(script.Parent.Kit)
return function(id)
	local O = Config.ORIGIN[id]
	local m = K.model(id)
	local S = 4
	local lv = Level.of(id)
	K.part(m, CFrame.new(O + Vector3.new(0, 50, 0)), Vector3.new(4, 4, 4), "#ffffff", nil, { t = 1, nocol = true, name = "Focus" })
	local col = { floor = "#c9c1b2", stair = "#e8b7a0", ramp = "#d3cab9", wall = "#f0cdb0", curb = "#e8e2d4", slope = "#d6cbb8", house = "#f7d774", lintel = "#b56a46" }
	for _, s in lv.def.solids(1) do
		local cf = CFrame.new(O + Vector3.new(s.c.x, s.c.y, s.c.z) * S)
		if s.a then cf *= CFrame.fromAxisAngle(s.ax, s.a) end
		K.part(m, cf, Vector3.new(s.h.x, s.h.y, s.h.z) * 2 * S, col[s.tag] or "#bbbbbb", if s.tag == "floor" then "Slate" else "SmoothPlastic", { t = if s.tag == "wall" and s.c.z > -0.3 and s.c.z < 16 then 0.6 else 0 })
	end
	return m
end
