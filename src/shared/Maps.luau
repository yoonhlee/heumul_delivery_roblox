--!strict
-- 동네와 매운맛을 화면에 보여 줄 때 쓰는 말과 색
local MAPS = {
	{ id = "hill", name = "언덕 마을", shop = "언덕마을점", line = "바닷바람 부는 언덕길. 처음이라면 여기부터", accent = "#ff8f5e", sky = "#8fd3ff" },
	{ id = "snow", name = "눈꽃 산장", shop = "눈꽃산장점", line = "눈덩이가 굴러온다. 얼음은 미끄럽다", accent = "#7cc6ff", sky = "#dff1ff" },
	{ id = "neon", name = "네온 야시장", shop = "네온야시장점", line = "비 오는 밤거리. 간판이 흔들린다", accent = "#ff4fa8", sky = "#2a1f4d" },
	{ id = "canyon", name = "붉은 협곡", shop = "붉은협곡점", line = "발판이 무너지고 회오리가 분다", accent = "#e2683a", sky = "#ffd9a8" },
}
local DIFFS = {
	{ id = 1, name = "순한맛", chili = "🥛", color = "#7ccf6a", line = "떨어뜨려도 풍선이 한 번 건져 준다" },
	{ id = 2, name = "보통맛", chili = "🌶️", color = "#ffb02e", line = "딱 맛있게 매운 정도" },
	{ id = 3, name = "매운맛", chili = "🌶️🌶️", color = "#ff6a2b", line = "방해꾼이 늘고 물건이 잘 깨진다" },
	{ id = 4, name = "불맛", chili = "🌶️🌶️🌶️", color = "#e2231a", line = "눈물이 나도 책임지지 않는다" },
}
local byId = {}
for _, m in MAPS do byId[m.id] = m end
return { MAPS = MAPS, DIFFS = DIFFS, byId = byId }
