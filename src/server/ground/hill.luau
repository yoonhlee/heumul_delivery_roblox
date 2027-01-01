--!nonstrict
-- 대회장 앞바다: 수평선을 두르는 먼 섬과 산줄기
local M = {}
function M.build(G)
	local isle = require(script.Parent.Lobby).isle
	for i, q in {
		{ -690, 80, 230, 74, 3 }, { -470, 330, 190, 92, 8 }, { -610, -330, 110, 30, 12 }, { -760, -700, 210, 62, 27 },
		{ 740, 110, 240, 88, 5 }, { 560, 430, 220, 104, 21 }, { 640, -250, 120, 34, 17 }, { 800, -640, 220, 70, 31 },
		{ -120, -1050, 250, 66, 44 }, { 330, -980, 170, 44, 52 },
	} do
		if not isle(G, i, q[1], q[2], q[3], q[4], q[5], "hill") then return false end
	end
	return true
end
return M
