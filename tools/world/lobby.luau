--!nonstrict
local CS = game:GetService("CollectionService")
local K = require(script.Parent.Kit)
return function()
	local m = K.model("Lobby")
	K.part(m, CFrame.new(0, -0.5, 0), Vector3.new(220, 1, 220), "#d8c9a8", "Cobblestone")
	local s = Instance.new("SpawnLocation")
	s.Anchored, s.Size, s.CFrame, s.Duration = true, Vector3.new(14, 0.4, 14), CFrame.new(0, 0.1, 50), 0
	s.Parent = m
	local p = K.part(m, CFrame.new(-30, 5, -30), Vector3.new(10, 10, 4), "#ff4b3e", "ForceField", { nocol = true, t = 0.4, name = "SoloPortal" })
	CS:AddTag(p, "SoloPortal")
	for i = 1, 3 do
		local f = K.folder("Booth" .. i, m)
		for k = 1, 2 do K.part(f, CFrame.new(10 + i * 18 + (k - 1) * 7, 0.2, -30), Vector3.new(6, 0.4, 6), if k == 1 then "#ff4b3e" else "#1f9bff", "Neon", { name = "Pad" .. k }) end
		CS:AddTag(f, "DuoBooth")
	end
	return m
end
