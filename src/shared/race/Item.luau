--!strict
-- 이고 있는 물건이 달리기를 어떻게 바꾸는가. 저마다 다른 물건을 들고 겨루니, 좋은 점과 나쁜 점이 꼭 짝을 이룬다.
local Item = {}
Item.GRAV = 21
local LINE: { [string]: { string } } = { -- 한 줄 설명: 무엇이 달라지는지만
	heavy = { "조금 느리지만 부딪히면 밀어내요", "느리지만 부딪히면 불도저" },
	floaty = { "점프가 둥실 길어져요", "한 번 뛰면 한참 떠 있어요" },
	slippery = { "빨라요! 급하게 꺾으면 미끄러져요", "아주 빨라요! 살살 돌아야 해요" },
	fragile = { "가벼워서 빨라요. 떨어뜨리면 깨져요", "아주 빨라요! 떨어지면 산산조각" },
	flopping = { "빠르지만 가끔 옆으로 팔딱 떠밀어요", "빠르지만 쉴 새 없이 옆으로 밀쳐 내요" },
	bouncy = { "점프가 높고 착지하면 또 튀어요", "용수철처럼 튀어 올라요" },
}
export type Tune = { [string]: any }
local cache: { [string]: Tune } = {}
function Item.tune(c: any): Tune
	local key = c.adv.id .. c.adj.id .. c.noun.id
	if cache[key] then return cache[key] end
	local s, a = c.s, c.adj.id
	local o: Tune = { id = c.noun.id, adj = a, s = s, size = c.noun.size, speed = c.noun.speed, jump = 1, grav = 1, push = 1, slip = 0, fragile = 0, flop = 0, flopT = 9, bounce = 0, rest = 0.25, fric = 0.7, throwK = 1, mass = 6, tough = 1, line = LINE[a][if s > 1.2 then 2 else 1] }
	if a == "heavy" then
		o.speed *= 1 - 0.014 * s
		o.jump, o.push, o.throwK, o.mass, o.rest = 1 - 0.02 * s, 1 + 0.75 * s, 1 - 0.1 * s, 14, 0.05
		o.tough = 1 - 0.16 * s -- 무거우면 얻어맞아도 덜 날아간다
	elseif a == "floaty" then
		o.speed *= 0.995
		o.grav, o.jump, o.throwK, o.mass = 1 - 0.185 * s, 1 - 0.05 * s, 1.05, 3
	elseif a == "slippery" then
		o.speed *= 1 + 0.018 * s
		o.slip, o.fric = 0.45 + 0.42 * s, 0.02
	elseif a == "fragile" then
		o.speed *= 1 + 0.016 * s
		o.fragile = 0.4 + 0.45 * s
	elseif a == "flopping" then
		o.speed *= 1 + 0.012 * s
		o.flop, o.flopT = 1.5 + 1.15 * s, 3.5 - 0.62 * s
	elseif a == "bouncy" then
		o.bounce, o.jump, o.rest = 0.3 + 0.17 * s, 1 + 0.045 * s, 0.82
	end
	o.vJ, o.g = 7.15 * o.jump, Item.GRAV * o.grav
	cache[key] = o
	return o
end
-- 빈손: 조금 빠르지만, 버리고 달리는 게 이득일 만큼은 아니다
Item.BARE = { id = "none", adj = "none", s = 0, speed = 1.05, jump = 1, grav = 1, push = 1, slip = 0, fragile = 0, flop = 0, flopT = 9, bounce = 0, throwK = 1, mass = 0, tough = 1, vJ = 7.15, g = 21, line = "" } :: Tune
return Item
