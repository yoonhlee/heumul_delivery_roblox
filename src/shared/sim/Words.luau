--!strict
-- 7번 단어표. 명사 = 모양과 무게, 형용사 = 성질 하나, 부사 = 성질의 세기.
local W = {}

export type Combo = { adv: any, adj: any, noun: any, s: number, name: string, rare: boolean }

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
-- frag: 부딪혔을 때 금 가는 정도, tough: 이 속도(m/s)까지는 금이 안 감
W.NOUNS = {
	{ id = "giraffe", ko = "기린", mass = 42, frag = 1.0, tough = 2.3 },
	{ id = "cake", ko = "케이크", mass = 20, frag = 1.35, tough = 2.1 },
	{ id = "sloth", ko = "나무늘보", mass = 42, frag = 0.62, tough = 2.6 },
	{ id = "fridge", ko = "냉장고", mass = 84, frag = 0.5, tough = 2.6 },
	{ id = "fish", ko = "물고기", mass = 20, frag = 1.0, tough = 2.3 },
	{ id = "glass", ko = "유리잔", mass = 11, frag = 1.75, tough = 1.9 },
}
local MISMATCH: { [string]: { string } } = {
	floaty = { "fridge", "giraffe", "sloth" },
	heavy = { "cake", "glass", "fish" },
	fragile = { "fridge", "sloth" },
	flopping = { "fridge", "cake", "glass", "giraffe", "sloth" },
	bouncy = { "glass", "fridge" },
	slippery = { "sloth", "giraffe" },
}

function W.byId(list: { any }, id: string): any
	for _, w in list do
		if w.id == id then
			return w
		end
	end
	return nil
end

function W.make(advId: string, adjId: string, nounId: string): Combo?
	local adv, adj, noun = W.byId(W.ADVERBS, advId), W.byId(W.ADJECTIVES, adjId), W.byId(W.NOUNS, nounId)
	if not (adv and adj and noun) then
		return nil
	end
	return {
		adv = adv,
		adj = adj,
		noun = noun,
		s = adv.s,
		name = adv.ko .. " " .. adj.ko .. " " .. noun.ko,
		rare = adv.id == "crazy" and table.find(MISMATCH[adj.id], noun.id) ~= nil,
	}
end

function W.all(): { Combo }
	local out = {}
	for _, a in W.ADVERBS do
		for _, j in W.ADJECTIVES do
			for _, n in W.NOUNS do
				table.insert(out, W.make(a.id, j.id, n.id) :: Combo)
			end
		end
	end
	return out
end

-- 모든 단어 같은 확률. 직전 판의 명사와 형용사는 바로 다음 판에 안 나온다.
function W.draw(rand: () -> number, prev: Combo?): Combo
	local function pick(list: { any }, ban: string?): string
		local pool = {}
		for _, w in list do
			if w.id ~= ban then
				table.insert(pool, w.id)
			end
		end
		return pool[math.min(#pool, math.floor(rand() * #pool) + 1)]
	end
	return W.make(pick(W.ADVERBS), pick(W.ADJECTIVES, prev and prev.adj.id), pick(W.NOUNS, prev and prev.noun.id)) :: Combo
end

return W
