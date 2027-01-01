--!strict
-- 오늘의 물건 단어표. 명사 = 모양과 몸집, 형용사 = 성질 하나, 부사 = 성질의 세기.
-- 한 판에서는 아무도 같은 명사를 들지 않는다: 스무 명이면 스무 가지가 다 나온다.
local create = vector.create
local W = {}

export type Combo = { adv: any, adj: any, noun: any, s: number, name: string }

W.ADVERBS = {
	{ id = "slightly", ko = "살짝", s = 0.5 },
	{ id = "quite", ko = "꽤", s = 1.0 },
	{ id = "vigorously", ko = "힘차게", s = 1.5 },
	{ id = "very", ko = "엄청", s = 1.8 },
	{ id = "crazy", ko = "미친 듯이", s = 2.5 },
}
W.ADJECTIVES = {
	{ id = "fragile", ko = "깨지기 쉬운" },
	{ id = "slippery", ko = "미끄러운" },
	{ id = "flopping", ko = "팔딱거리는" },
	{ id = "floaty", ko = "둥둥 뜨는" },
	{ id = "heavy", ko = "무거운" },
	{ id = "bouncy", ko = "출렁이는" },
}
-- size: 바닥에 떨어졌을 때의 몸집(반크기, 미터) · speed: 이고 달릴 때의 빠르기
W.NOUNS = {
	{ id = "giraffe", ko = "기린", size = create(0.36, 0.34, 0.62), speed = 0.985 },
	{ id = "cake", ko = "케이크", size = create(0.5, 0.42, 0.5), speed = 1 },
	{ id = "sloth", ko = "나무늘보", size = create(0.42, 0.42, 0.42), speed = 0.985 },
	{ id = "fridge", ko = "냉장고", size = create(0.36, 0.5, 0.26), speed = 0.975 },
	{ id = "fish", ko = "물고기", size = create(0.3, 0.3, 0.6), speed = 1 },
	{ id = "glass", ko = "유리잔", size = create(0.3, 0.45, 0.3), speed = 1.005 },
	{ id = "duck", ko = "고무오리", size = create(0.36, 0.38, 0.46), speed = 1 },
	{ id = "cactus", ko = "선인장", size = create(0.34, 0.52, 0.3), speed = 1 },
	{ id = "piano", ko = "피아노", size = create(0.5, 0.42, 0.36), speed = 0.975 },
	{ id = "snowman", ko = "눈사람", size = create(0.36, 0.52, 0.36), speed = 0.99 },
	{ id = "octopus", ko = "문어", size = create(0.46, 0.42, 0.46), speed = 0.99 },
	{ id = "rocket", ko = "로켓", size = create(0.32, 0.6, 0.32), speed = 1.005 },
	{ id = "guitar", ko = "기타", size = create(0.34, 0.66, 0.16), speed = 1 },
	{ id = "tv", ko = "텔레비전", size = create(0.46, 0.42, 0.34), speed = 0.985 },
	{ id = "melon", ko = "수박", size = create(0.42, 0.4, 0.42), speed = 0.985 },
	{ id = "teapot", ko = "주전자", size = create(0.44, 0.36, 0.34), speed = 1 },
	{ id = "bear", ko = "곰인형", size = create(0.38, 0.46, 0.34), speed = 1 },
	{ id = "jar", ko = "장독", size = create(0.42, 0.46, 0.42), speed = 0.975 },
	{ id = "icecream", ko = "아이스크림", size = create(0.3, 0.6, 0.3), speed = 1.005 },
	{ id = "robot", ko = "로봇", size = create(0.38, 0.5, 0.28), speed = 0.985 },
}

function W.byId(list: { any }, id: string): any
	for _, w in list do
		if w.id == id then return w end
	end
	return nil
end
function W.index(list: { any }, id: string): number
	for i, w in list do
		if w.id == id then return i end
	end
	return 0
end
function W.make(advId: string, adjId: string, nounId: string): Combo?
	local adv, adj, noun = W.byId(W.ADVERBS, advId), W.byId(W.ADJECTIVES, adjId), W.byId(W.NOUNS, nounId)
	if not (adv and adj and noun) then return nil end
	return { adv = adv, adj = adj, noun = noun, s = adv.s, name = adv.ko .. " " .. adj.ko .. " " .. noun.ko }
end
-- 통신용 번호: 부사·형용사·명사를 수 하나로
function W.code(c: Combo): number
	return (W.index(W.ADVERBS, c.adv.id) - 1) + 8 * (W.index(W.ADJECTIVES, c.adj.id) - 1) + 64 * (W.index(W.NOUNS, c.noun.id) - 1)
end
function W.decode(n: number): Combo
	local a, b, c = W.ADVERBS[n % 8 + 1], W.ADJECTIVES[n // 8 % 8 + 1], W.NOUNS[n // 64 + 1]
	return W.make(a.id, b.id, c.id) :: Combo
end
return W
