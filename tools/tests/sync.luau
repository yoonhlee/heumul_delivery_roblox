-- 서버 한 판 + 클라이언트 두 판을 지연·유실이 있는 줄로 이어 어긋남을 잰다.
-- emu run tools/tests/sync.luau <지연ms> <유실%> <동네> <난이도> [명사] [형용사] [부사]
local ROOT = "../../src/shared/sim/"
local Game, Bot, Words, Sync = require("../../src/shared/sim/Game"), require("../../src/shared/sim/Bot"), require("../../src/shared/sim/Words"), require("../../src/shared/sim/Sync")
if not typeof then typeof = type end
local lat, loss, map, diff = (tonumber(args[1]) or 60) / 1000, (tonumber(args[2]) or 2) / 100, args[3] or "hill", tonumber(args[4] or "2")
local combo = Words.make(args[7] or "quite", args[6] or "bouncy", args[5] or "fridge")
local seed = 11
local function rnd() seed = seed * 48271 % 2147483647 return seed / 2147483647 end
local pipe = {}
local now = 0
local function send(rel, f) if rel or rnd() >= loss then table.insert(pipe, { t = now + lat / 2 + rnd() * 0.012, f = f }) end end
local S = Game.new({ players = 2, map = map, diff = diff, seed = 3 })
S.forced = combo
local C = {}
local inbox, lead, latest = { {}, {} }, { 0, 0 }, { 0, 0 }
for i = 1, 2 do
	local g = Game.new({ players = 2, map = map, diff = diff, seed = 5 })
	C[i] = { g = g, hist = {}, acc = 0, lead = 3, bot = Bot.new(g, i, { front = 1, speed = 1, dash = true }), out = {}, off = {}, snaps = 0 }
	g.follow = true
end
S:startRound()
local function relay(e)
	local q = S:wire(e)
	if not q then return end
	for _, c in C do send(true, function()
		local z = table.clone(q)
		if q.result then z.result = table.clone(q.result) end
		c.g:apply(z)
	end) end
end
local serverIn = { { x = 0, z = 0 }, { x = 0, z = 0 } }
local maxOff, sumOff, nOff, big, bytes = 0, 0, 0, 0, 0
local acc = 0
while S.phase ~= "receipt" and now < 200 do
	now += 1 / 60
	table.sort(pipe, function(a, b) return a.t < b.t end)
	while pipe[1] and pipe[1].t <= now do table.remove(pipe, 1).f() end
	-- 서버
	for i = 1, 2 do
		local q = inbox[i][S.frame + 1]
		if q then serverIn[i] = q end
		inbox[i][S.frame + 1] = nil
	end
	S:step(serverIn)
	for _, e in S:drain() do relay(e) end
	if S.frame % 3 == 0 then
		local b = Sync.pack(S, { latest[1] - S.frame, latest[2] - S.frame })
		bytes = math.max(bytes, buffer.len(b))
		for i, c in C do
			send(false, function()
				local s = Sync.read(b)
				for _, p in s.players do if p.idx == i then c.lead = p.lead end end
				local o = Sync.correct(c.g, s, c.hist, i)
				if s.phase == "carry" and c.g.phase == "carry" then
					maxOff = math.max(maxOff, o)
					sumOff += o
					nOff += 1
					if o > 0.25 then big += 1 end
				end
			end)
		end
	end
	for i, c in C do
		local want = 3 - c.lead
		c.acc += 1 + math.clamp(want * 0.03, -0.12, 0.12)
		if want > 30 then c.acc += 12 end
		while c.acc >= 1 do
			c.acc -= 1
			local me = c.bot:think()
			local q = { x = me.x, z = me.z, jump = me.jump, grab = me.grab, giveup = false }
			local inp = {}
			for _, p in c.g.players do inp[p.idx] = if p.idx == i then q else (p.net or { x = 0, z = 0 }) end
			c.g:step(inp)
			c.g:drain()
			Sync.record(c.g, c.hist)
			Sync.ease(c.g)
			table.insert(c.out, q)
			if #c.out > 8 then table.remove(c.out, 1) end
			if c.g.frame % 2 == 0 then
				local b = Sync.packInput(c.g.frame, c.out)
				send(false, function()
					local f, l = Sync.readInput(b)
					for k, z in l do
						local fr = f - #l + k
						if fr > S.frame then inbox[i][fr] = z end
					end
					latest[i] = math.max(latest[i], f)
				end)
			end
		end
	end
end
print(string.format("%s 난이도%d 왕복 %dms 유실 %d%%: %s %.0f초 hp %.0f | 물건 어긋남 평균 %.3f 최대 %.2f m, 25cm 넘게 %d/%d | 소식 %d바이트 | 앞섬 %d,%d", map, diff, lat * 1000, loss * 100, S.result and S.result.state or "시간초과", S.runTime, S.hp, sumOff / math.max(1, nOff), maxOff, big, nOff, bytes, C[1].lead, C[2].lead))
