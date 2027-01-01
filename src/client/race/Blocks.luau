--!nonstrict
-- 부딪힘 모양 그대로의 부품. 메시를 쓸 수 없는 곳에서도 코스가 온전히 보이게 하는 바탕
local Cl = script.Parent.Parent
local W = require(Cl.view.W)
local Blocks = {}
local DOWN = CFrame.Angles(0, 0, math.pi / 2)
-- 모양 하나 → { 부품, 몸통에서 잰 자리 } 목록
function Blocks.shape(parent, s, color, mat, out, o)
	out = out or {}
	local function put(size, shape, cf)
		local p = W.part(parent, size, color, mat or "SmoothPlastic", { shape = shape, t = o and o.t })
		table.insert(out, { p, cf or CFrame.identity })
	end
	if s.k == 1 then put(Vector3.new(s.h.x, s.h.y, s.h.z) * 8)
	elseif s.k == 2 then put(Vector3.new(s.hh * 8, s.r * 8, s.r * 8), "Cylinder", DOWN)
	elseif s.k == 3 then
		put(Vector3.new(s.hh * 8, s.r * 8, s.r * 8), "Cylinder", DOWN)
		put(Vector3.one * s.r * 8, "Ball", CFrame.new(0, s.hh * 4, 0))
		put(Vector3.one * s.r * 8, "Ball", CFrame.new(0, -s.hh * 4, 0))
	else put(Vector3.one * s.r * 8, "Ball") end
	return out
end
return Blocks
