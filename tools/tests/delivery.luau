-- 자동 배달원이 단어 조합마다 끝까지 배달하는지 본다.
-- emu run tools/tests/delivery.luau <사람수 1,2> <시도> map=hill diff=2 noun= adj= adv=
local Game = require("../../src/shared/sim/Game")
local Bot = require("../../src/shared/sim/Bot")
local Words = require("../../src/shared/sim/Words")
local o = { map = "hill", diff = "2" }
for i = 3, #args do
	local k, v = string.match(args[i], "^(%w+)=(.*)$")
	if k then o[k] = v end
end
local tries = tonumber(args[2] or "4")
local t0 = host.now()
local ticks = 0
for _, ps in string.split(args[1] or "1,2", ",") do
	local players = tonumber(ps)
	local first = 0
	local okC, n, kinds, fails, hpSum, tSum = 0, 0, {}, {}, 0, 0
	local each = tonumber(o.each or "1")
	for i, c in Words.all() do
		if (i * 7 + players) % each ~= 0 then continue end
		if (o.noun and c.noun.id ~= o.noun) or (o.adj and c.adj.id ~= o.adj) or (o.adv and c.adv.id ~= o.adv) then continue end
		n += 1
		local done, why = false, {}
		for try = 1, tries do
			local g = Game.new({ players = players, map = o.map, diff = tonumber(o.diff), seed = try })
			g.forced = c
			g:startRound()
			local bots = {}
			-- 원본 시험(test-delivery.mjs)과 같은 버릇
			local hard = tonumber(o.diff) > 2
			local spd = if hard then { 1, 0.9, 1, 0.8, 1, 0.68 } else { 1, 0.8, 0.65, 0.9, 0.55, 0.72 }
			for i = 1, players do bots[i] = Bot.new(g, i, { front = try % 2 + 1, speed = spd[(try - 1) % 6 + 1], lag = if hard then ((try - 1) * 1.3) % 4 else 0, dash = hard or try % 2 == 0 }) end
			while g.phase ~= "receipt" and g.time < 240 do
				local inp = {}
				for i, b in bots do inp[i] = b:think() end
				g:step(inp)
				ticks += 1
				g:drain()
			end
			local r = g.result
			if r and r.ok then
				done = true
				if try == 1 then first += 1 end
				hpSum += r.hp
				tSum += r.time
				break
			end
			local k = (if r then r.kind else "time") .. ":" .. Game.new({ map = o.map }).lv.sections[g.stat.section]
			table.insert(why, string.format("%s@%.0f", k, g.cargoS))
			kinds[k] = (kinds[k] or 0) + 1
		end
		if done then okC += 1 else table.insert(fails, c.name .. " " .. table.concat(why, ",")) end
		if o.v then print(c.name, done, table.concat(why, " ")) end
	end
	print(string.format("%s diff%s %dP: %d/%d 배달, 첫 시도 %d (평균 hp %.0f, %.0f초)", o.map, o.diff, players, okC, n, first, hpSum / math.max(okC, 1), tSum / math.max(okC, 1)))
	local s = {}
	for k, v in kinds do table.insert(s, k .. "×" .. v) end
	print("  중간 실패", table.concat(s, " "))
	for _, f in fails do print("  X " .. f) end
end
print(string.format("%.1fs, %.0fk틱, %.2fms/틱", host.now() - t0, ticks / 1000, (host.now() - t0) * 1000 / ticks))
