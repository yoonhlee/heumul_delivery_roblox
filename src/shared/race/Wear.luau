--!strict
-- 컴퓨터 선수 스무 명의 차림: { 몸빛, 무늬빛, 무늬 번호 }
-- 무늬: 1 가로줄 · 2 물방울 · 3 반반 · 4 흰 배 · 5 어깨띠 · 6 얼룩 · 7 세로줄
local Skins = require("../Skins")
local Wear = {}
Wear.LIST = {
	{ "#ffb300", "#fff3cf", 1 }, { "#16b86a", "#ffe14d", 2 }, { "#8a4dff", "#ffffff", 5 }, { "#ff7a1a", "#7a2a00", 6 }, { "#00b3c7", "#ffffff", 4 },
	{ "#ff5fa8", "#fff0f6", 2 }, { "#c7d92a", "#2f6b1c", 1 }, { "#5a6cff", "#ffd23f", 3 }, { "#f4f1e6", "#262a33", 6 }, { "#b0672f", "#ffe3b8", 4 },
	{ "#efb48c", "#ffffff", 7 }, { "#2fd0a0", "#1b4d7a", 3 }, { "#e04bd8", "#ffe14d", 1 }, { "#7fc4ff", "#ffffff", 2 }, { "#3a4256", "#ff9a2e", 5 },
	{ "#ffd76b", "#d9480f", 7 }, { "#9be15d", "#ffffff", 5 }, { "#84305f", "#ffd9e6", 4 }, { "#a78bfa", "#3b1f7a", 2 }, { "#38bdf8", "#0b3b66", 1 },
} :: { { any } }
-- 명단의 한 사람 → 화면에서 쓸 차림. 사람은 가게에서 고른 젤리 맛 그대로 입는다
function Wear.of(e: any): any
	if e.human then
		local s = Skins.byId[e.skin] or Skins.LIST[1]
		return { hex = s.color, hex2 = s.inner, pat = 0, no = e.no, name = e.name, human = true, glow = s.glow, skin = s }
	end
	local q = Wear.LIST[(e.look - 1) % #Wear.LIST + 1]
	return { hex = q[1], hex2 = q[2], pat = q[3], no = e.no, name = e.name, face = e.look % 6 }
end
return Wear
