--!nonstrict
-- 시상대에 세우는 흐물이: 달릴 때와 똑같은 몸(무늬·등번호·표정)을 한 번만 빚어 세워 둔다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Runner = require(Shared.race.Runner)
local Goo, Pose = require(script.Parent.Goo), require(script.Parent.Pose)
local STAGE = { R = function() return 0.3 end } -- 경주 밖에서 쓰는 빈 무대
local Statue = {}
-- 돌려주는 것: 부품(Off = 발밑에서 부품까지), 물건이 놓일 자리(발밑 기준 미터), 지우는 함수
function Statue.new(look, held: string?, i: number, parent)
	local r = Runner.new(STAGE, i, { name = look.name })
	r:put(vector.zero, 0)
	r.groundY = 0
	local P = Pose.new(i)
	P.blinkT = 99
	for _ = 1, 50 do P:tick(r, 1 / 60, { held = held, cheer = held == nil }) end
	local g = Goo.new(look, 1, parent)
	g:deform(P, 1, vector.create(0, 1.6, 7))
	g.part:SetAttribute("Off", Vector3.new(0, 0, 0) + (Goo.frame(P, 1) :: any) * 4)
	return g.part, P:cargoAt(1), function() g:destroy() end
end
return Statue
