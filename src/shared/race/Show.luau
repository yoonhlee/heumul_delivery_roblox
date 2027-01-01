--!nonstrict
-- 배달 대회 한 번: 세 판을 달린다. 스무 명이면 20 → 12 → 6 → 1. 판마다 모두가 서로 다른 물건을 새로 뽑는다.
local Rng = require("./Rng")
local Words = require("./Words")
local Course = require("./Course")
local COURSES = require("./Courses")
local floor = math.floor

local Show = {}
Show.__index = Show
Show.ROUNDS = {
	{ id = "wall", q = 0.6, adv = { "slightly", "quite" } },
	{ id = "sway", q = 0.3, adv = { "quite", "vigorously" } },
	{ id = "bell", q = 0, adv = { "quite", "vigorously", "very" } },
}
Show.NAMES = { "달려라두부", "1등아니면안가", "느긋한감자", "배고픈너구리", "새벽배송왕", "넘어져도웃음", "물만두두개", "초코우유", "번개보다느림", "구름빵집", "오늘은칼퇴", "삐약삐약", "문앞에두세요", "택배는사랑", "떡볶이국물", "하늘다람쥐", "귤까먹는중", "슬리퍼질주", "말랑콩떡", "고양이집사", "비오는날파전", "양말한짝", "졸린수달", "김밥꽁다리", "부재중입니다", "호떡뒤집기" }
local function shuffle(L, R)
	for i = #L, 2, -1 do
		local j = floor(R() * i) + 1
		L[i], L[j] = L[j], L[i]
	end
	return L
end
-- 서로 다른 물건 n개: 명사는 한 바퀴 다 돌기 전에는 겹치지 않고, 형용사는 고르게 섞인다
function Show.combos(n, advs, R)
	local nouns, adjs, out = {}, {}, {}
	for i = 1, n do
		if #nouns == 0 then nouns = shuffle(table.clone(Words.NOUNS), R) end
		if #adjs == 0 then adjs = shuffle(table.clone(Words.ADJECTIVES), R) end
		out[i] = Words.make(advs[floor(R() * #advs) + 1], table.remove(adjs).id, table.remove(nouns).id)
	end
	return out
end
-- n명이 겨룰 때 판마다 몇 명이 통과하나
function Show.quota(n, round)
	if round >= 3 then return 1 end
	return math.max(round == 1 and math.min(n, 3) or math.min(n, 2), math.ceil(n * Show.ROUNDS[round].q - 0.01))
end

-- o: { seed, humans = { { name, … } }, size }
function Show.new(o)
	local R = Rng(bit32.bxor(o.seed, 0x5bd1e995))
	local self = setmetatable({ seed = o.seed, R = R, round = 0, n = o.size }, Show)
	local nm, no, lk = shuffle(table.clone(Show.NAMES), R), {}, {}
	for i = 1, 98 do no[i] = i end
	for i = 1, 20 do lk[i] = i end
	shuffle(no, R)
	shuffle(lk, R)
	self.roster = {}
	local bots = {}
	for i = 1, o.size do
		local h = o.humans[i]
		local e = { id = i, human = h ~= nil, name = if h then h.name else nm[i], look = lk[i], no = no[i], out = false, places = {}, src = h, spite = R() }
		if h then for k, v in h do if e[k] == nil then e[k] = v end end else table.insert(bots, e) end
		self.roster[i] = e
	end
	-- 실력: 느긋한 사람부터 선수까지 고르게
	local sk = {}
	for i in bots do sk[i] = 0.22 + 0.76 * ((i - 0.5) / #bots) ^ 0.85 end
	shuffle(sk, R)
	for i, e in bots do e.skill = sk[i] end
	return self
end
function Show:alive()
	local L = {}
	for _, e in self.roster do if not e.out then table.insert(L, e) end end
	return L
end
-- 다음 판에 필요한 것 (통신으로도 보낼 수 있는 맨 표)
function Show:next()
	self.round += 1
	local q, L = Show.ROUNDS[self.round], self:alive()
	local combos = Show.combos(#L, q.adv, self.R)
	local out = {}
	for i, e in L do
		e.combo = combos[i]
		out[i] = { id = e.id, name = e.name, human = e.human, skill = (e.skill or 0.8) * (if self.round == 1 then 0.62 else 0.6), spite = e.spite, combo = combos[i], look = e.look, no = e.no, uid = e.uid, skin = e.skin }
	end
	return { id = q.id, round = self.round, quota = math.min(Show.quota(self.n, self.round), #L), final = self.round == #Show.ROUNDS, seed = (self.seed * 3 + self.round * 101 + 1) % 4294967296, course = (self.seed + self.round * 7919) % 4294967296, runners = out }
end
function Show.build(q) return Course.new(COURSES[q.id], q.course) end
function Show:finish(race)
	local L = table.clone(race.runners)
	table.sort(L, function(a, b)
		local p, q = if a.place > 0 then a.place else 99, if b.place > 0 then b.place else 99
		if p ~= q then return p < q end
		return if a.L.s ~= b.L.s then a.L.s > b.L.s else a.idx < b.idx
	end)
	local res = {}
	for i, r in L do
		local e = self.roster[r.info.id]
		table.insert(e.places, i)
		if r.place == 0 then e.out, e.rank = true, i elseif self.round == #Show.ROUNDS then e.rank = 1 end
		res[i] = { id = e.id, idx = r.idx, place = r.place, rank = i, time = r.time }
	end
	return res
end
return Show
