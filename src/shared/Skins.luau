--!strict
-- 젤리 맛(스킨). 로비 젤리 가게에서 고른다.
export type Skin = { id: string, name: string, color: string, inner: string, price: number, alpha: number?, glow: boolean?, line: string }
local LIST: { Skin } = {
	{ id = "strawberry", name = "딸기", color = "#ff3f35", inner = "#ffb0a0", price = 0, line = "기본에 충실한 맛" },
	{ id = "soda", name = "소다", color = "#1f93ff", inner = "#a8dcff", price = 0, line = "둘째 배달원의 맛" },
	{ id = "melon", name = "메론", color = "#4fc95a", inner = "#d3f7b8", price = 60, line = "바나나 우유의 친구" },
	{ id = "lemon", name = "레몬", color = "#ffc81f", inner = "#fff2b0", price = 60, line = "시지만 다정하다" },
	{ id = "grape", name = "포도", color = "#9a4dff", inner = "#e2c6ff", price = 120, line = "씨는 없다" },
	{ id = "peach", name = "복숭아", color = "#ff8fb0", inner = "#ffe0e6", price = 120, line = "멍이 잘 든다" },
	{ id = "orange", name = "귤", color = "#ff8a1f", inner = "#ffd9a0", price = 200, line = "겨울 이불 속 필수품" },
	{ id = "mint", name = "민트초코", color = "#5fe0c4", inner = "#5a3a2c", price = 200, line = "의견이 갈린다" },
	{ id = "milk", name = "우유", color = "#f6f1e6", inner = "#ffffff", price = 350, line = "소금 간은 안 했다" },
	{ id = "cola", name = "콜라", color = "#5b2a1c", inner = "#c98a5a", price = 350, line = "김은 진작 빠졌다" },
	{ id = "night", name = "흑임자", color = "#34313c", inner = "#8c86a0", price = 600, line = "의외로 고소하다" },
	{ id = "gold", name = "황금", color = "#f2b52a", inner = "#fff3c0", price = 1500, glow = true, line = "떨어뜨리면 본인이 더 비싸다" },
}
local byId: { [string]: Skin } = {}
for _, s in LIST do byId[s.id] = s end
return { LIST = LIST, byId = byId }
