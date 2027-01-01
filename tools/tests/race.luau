-- 컴퓨터 선수 스무 명을 여러 판 달리게 해서 막히는 곳과 물건의 유불리를 본다.
-- emu run tools/tests/race.luau course=wall,sway,bell tries=3 [combo=quite/heavy/fish 모두 같은 물건] [adv=quite] [v=1] [trace=3]
local R = "../../src/shared/race/"
local Show = require(R .. "Show")
local Race = require(R .. "Race")
local Words = require(R .. "Words")
local Rng = require(R .. "Rng")
local o = { course = "wall,sway,bell", tries = "3", seed = "1" }
for _, a in args do
	local k, v = string.match(a, "^(%w+)=(.*)$")
	if k then o[k] = v end
end
local ROUND = { wall = 1, sway = 2, bell = 3 }
local adjS, nounS = {}, {}
local function add(T, k, rank, pass, drops, falls)
	local q = T[k] or { n = 0, rank = 0, pass = 0, drop = 0, fall = 0 }
	T[k] = q
	q.n += 1 q.rank += rank q.pass += pass q.drop += drops q.fall += falls
end
for _, id in string.split(o.course, ",") do
	local t0, ticks, first, mid, last, falls, hits, steals, stuck, dur, n = host.now(), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	local segT = {}
	local whacks, holds = {}, {}
	for try = 1, tonumber(o.tries) do
		local seed = tonumber(o.seed) + try - 1
		local rd = ROUND[id]
		local rng = Rng(seed * 77 + rd)
		local combos = Show.combos(20, if o.adv then { o.adv } else Show.ROUNDS[rd].adv, rng)
		if o.combo then
			local q = string.split(o.combo, "/")
			for i = 1, 20 do combos[i] = Words.make(q[1], q[2], q[3]) end
		end
		local L = {}
		local sk = {}
		for i = 1, 20 do sk[i] = 0.22 + 0.76 * ((i - 0.5) / 20) ^ 0.85 end
		for i = 20, 2, -1 do local j = math.floor(rng() * i) + 1 sk[i], sk[j] = sk[j], sk[i] end
		for i = 1, 20 do L[i] = { name = "b" .. i, skill = sk[i] * 0.61 * tonumber(o.skill or "1"), spite = rng(), combo = combos[i] } end
		local course = Show.build({ id = id, course = seed })
		if o.v then print(id, "len", course.length, "bodies", #course.bodies) end
		local race = Race.new({ course = course, runners = L, quota = if o.all then 20 else ({ 12, 6, 1 })[rd], seed = seed, limit = 210 })
		race:setPhase("count")
		for _ = 1, 60 do race:step() end
		race:setPhase("go")
		local drops = table.create(20, 0)
		local enter, hold = {}, {}
		for i = 1, 20 do hold[i] = { s = 0, t = 0 } end
		while race.phase == "go" do
			race:step()
			ticks += 1
			for _, e in race:drain() do
				if e.t == "drop" then drops[e.p] += 1 end
				if e.t == "knock" then whacks[e.why] = (whacks[e.why] or 0) + 1 end
			end
			for i, r in race.runners do
				local k = r.L.i
				if (enter[i] or 0) < k then
					enter[i] = k
					local s = segT[k] or { 0, 0, course.segs[k].kind }
					segT[k] = s
					s[1] += race.runT s[2] += 1
				end
				if r.pos ~= r.pos then error("NaN " .. i) end
				-- 한자리에 5초 넘게 묶여 있으면 어디인지 적는다
				if r.state ~= "done" and not r.out then
					local h = hold[i]
					if math.abs(r.L.s - h.s) > 1.2 then
						if h.t > 5 then table.insert(holds, { h.t, string.format("%s z%.1f x%.1f y%.1f %.0f초(%d번, %s, seed=%d t=%.0f)", h.k, h.z, h.x, h.y, h.t, i, h.st, seed, race.runT) }) end
						h.s, h.t = r.L.s, 0
					else
						h.t += 1 / 60
						h.k, h.z, h.x, h.y, h.st = course.segs[k].kind, r.L.z, r.L.x, r.L.y, r.state .. (if r.grounded then "" else "·뜸") .. (if r.parcel then "" else "·빈손")
					end
				end
			end
			if o.trace and race.frame % tonumber(o.every or "30") == 0 and race.runT > tonumber(o.from or "0") and race.runT < tonumber(o.to or "999") then
				local r = race.runners[tonumber(o.trace)]
				print(string.format("%.1f %s seg%d z%.1f x%.1f y%.2f v%.1f g=%s %s", race.runT, r.state, r.L.i, r.L.z, r.L.x, r.L.y, vector.magnitude(r.v), tostring(r.grounded), if r.parcel then r.parcel.combo.adj.id else "-"))
			end
		end
		table.sort(race.runners, function(a, b) return (a.rank or 99) < (b.rank or 99) end)
		local D = race.done
		first += D[1].time mid += D[math.ceil(#D / 2)].time last += D[#D].time
		for rank, r in race.runners do
			falls += r.falls hits += r.hits steals += r.steals
			add(adjS, r.combo.adj.id, rank, if r.place > 0 then 1 else 0, drops[r.idx], r.falls)
			add(nounS, r.combo.noun.id, rank, if r.place > 0 then 1 else 0, drops[r.idx], r.falls)
			if r.place == 0 and r.best < course.length * 0.35 then stuck += 1 end
			if o.v then print(string.format("  %2d등 %-26s skill %.2f  s=%.0f  %s falls %d hits %d drops %d", rank, r.combo.name, r.info.skill, r.L.s, if r.place > 0 then string.format("%.1f초 %s", r.time, r.how) else "탈락", r.falls, r.hits, drops[r.idx])) end
		end
		n += 1
		dur += race.runT
	end
	print(string.format("%s: 첫 도착 %.1f  가운데 %.1f  마지막 %.1f  | 한 사람당 빠짐 %.2f 넘어짐 %.2f 가로챔 %.2f | 뒤처짐 %.1f명 | %.2f ms/틱", id, first / n, mid / n, last / n, falls / n / 20, hits / n / 20, steals / n / 20, stuck / n, (host.now() - t0) * 1000 / ticks))
	local s = {}
	for k, q in segT do s[k] = string.format("%s %.0f(%d)", q[3], q[1] / q[2], q[2] / n) end
	print("   구간에 닿은 때: " .. table.concat(s, " · "))
	local w = {}
	for k, c in whacks do table.insert(w, k .. " " .. string.format("%.1f", c / n)) end
	table.sort(w)
	table.sort(holds, function(a, b) return a[1] > b[1] end)
	for i = 1, math.min(#holds, 8) do print("   묶임: " .. holds[i][2]) end
	print("   넘어진 까닭(판마다): " .. table.concat(w, " · "))
end
for _, T in { adjS, nounS } do
	local L = {}
	for k, q in T do table.insert(L, string.format("%-9s 평균 %.1f등 통과 %2d%% 놓침 %.1f 빠짐 %.1f (%d)", k, q.rank / q.n, q.pass / q.n * 100, q.drop / q.n, q.fall / q.n, q.n)) end
	table.sort(L, function(a, b) return tonumber(string.match(a, "평균 ([%d.]+)")) < tonumber(string.match(b, "평균 ([%d.]+)")) end)
	print(table.concat(L, "\n"))
	print("")
end
