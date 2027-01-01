--!nonstrict
-- 배달 대회 한 번을 내 화면에서 굴린다: 소개 → 출발선 → 셋 둘 하나 → 달리기 → 마감 → 결과 → … → 배달왕
-- 모든 장면은 서버가 정한 시각(t0)에 맞춰 넘어가므로, 어느 기기에서나 같은 순간에 출발한다.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local Shared, Net = RS:WaitForChild("Shared"), RS:WaitForChild("Net")
local Config = require(Shared.Config)
local Show, Race, Words, Item, Wear, Courses = require(Shared.race.Show), require(Shared.race.Race), require(Shared.race.Words), require(Shared.race.Item), require(Shared.race.Wear), require(Shared.race.Courses)
local Cl = script.Parent.Parent
local UI, Input, Look, Audio = require(Cl.ui.UI), require(Cl.Input), require(Cl.Look), require(Cl.Audio)
local W, Fx, Curtain = require(Cl.view.W), require(Cl.view.Fx), require(Cl.ui.Curtain)
local Rig, Board, Pose, Link, Stage, Crowd, Goods, Burst = require(script.Parent.Rig), require(script.Parent.Board), require(script.Parent.Pose), require(script.Parent.Link), require(script.Parent.Stage), require(script.Parent.Crowd), require(script.Parent.Goods), require(script.Parent.Burst)
local DT = Race.DT
local create, mag, zero = vector.create, vector.magnitude, vector.zero
local me = Players.LocalPlayer
local T_GRID = Config.INTRO
local T_COUNT = T_GRID + Config.GRID
local T_GO = T_COUNT + Config.COUNT
local Game = { on = false, home = nil, again = nil, scene = "off", sum = { jump = 0, dive = 0, thr = 0 } }
local cur, nxt -- 지금 판, 준비하고 있는 판
local board, folder
local early = {}

local function now() return workspace:GetServerTimeNow() end
local function core(on)
	for _, t in { "PlayerList", "Backpack", "Health", "EmotesMenu" } do pcall(function() StarterGui:SetCoreGuiEnabled((Enum.CoreGuiType :: any)[t], on) end) end
end
function Game.start()
	if Game.on then return end
	Game.on = true
	folder = Instance.new("Model")
	folder.Name = "Race"
	folder.Parent = workspace
	W.O = Config.ORIGIN.hill
	board = Board.new(function(k)
		if k == "home" and Game.home then Game.home() elseif k == "again" and Game.again then Game.again() end
	end)
	Game.board = board
	Input.enable(true)
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	core(false)
end
function Game.stop()
	if not Game.on then return end
	Game.on, Game.scene = false, "off"
	if cur then cur:free() end
	if nxt and nxt.free then nxt:free() end
	cur, nxt = nil, nil
	table.clear(early)
	Fx.stop()
	Burst.stop()
	board:destroy()
	board = nil
	folder:Destroy()
	Input.enable(false)
	Input.showTouch(false)
	core(true)
	Crowd.clear()
	Goods.clear()
	W.O = Vector3.zero
end

-- ── 한 판 ──
local Set = {}
Set.__index = Set
function Set:free()
	self.dead = true
	if self.stage then self.stage:destroy() end
	if self.crowd then self.crowd:destroy() end
	if self.goods then self.goods:destroy() end
	if self.model then self.model:Destroy() end
end
local function build(info)
	local s = setmetatable({ info = info, t0 = info.t0, tag = info.tag }, Set)
	nxt = s
	local who = {}
	for i, e in info.runners do
		local mine = e.uid == me.UserId
		who[i] = { id = e.id, name = e.name, human = e.human, combo = Words.decode(e.combo), look = e.look, no = e.no, uid = e.uid, skin = e.skin, sim = mine }
		if mine then s.meIdx = i end
	end
	info.combos = who
	local course = Show.build(info)
	s.race = Race.new({ course = course, runners = who, quota = info.quota, seed = info.seed, final = info.final, auth = false, order = info.order })
	s.me = s.meIdx and s.race.runners[s.meIdx]
	s.frameN = 0
	s.link = Link.new(info, s.race, s.me)
	for _, q in early do if q.tag == info.tag then s.link:batch(q.list) end end
	table.clear(early)
	s.looks, s.poses = {}, {}
	for i, e in who do
		s.looks[i] = Wear.of(e)
		s.poses[i] = Pose.new(i)
	end
	s.model = Instance.new("Model")
	s.model.Name = "Round" .. info.round
	task.wait()
	if s.dead or not Game.on then return end
	s.stage = Stage.new(course, s.model)
	task.wait()
	s.goods = Goods.new(s.race, s.model)
	task.wait()
	s.crowd = Crowd.new(s.looks, s.model, s.meIdx)
	s.rig = Rig.new(course)
	s.ready = true
end
function Game.round(info)
	Game.start()
	if nxt and nxt.free and not nxt.ready then nxt:free() end
	task.spawn(build, info)
end
local function swap()
	local s = nxt
	nxt = nil
	if cur then cur:free() end
	cur = s
	Curtain.open()
	local spec = Courses[s.info.id]
	s.model.Parent = folder
	Look.set("race_" .. spec.sky)
	Fx.start({ g = { phase = "race" } }, folder)
	Burst.start(folder)
	board:resultOff()
	board:introOff(true)
	board:setup(s.race, s.looks, s.meIdx)
	s.shown, s.doneT, s.seen, s.slow, s.lost = nil, nil, false, 1, 0
	for i, r in s.race.runners do s.poses[i]:tick(r, DT, s:opt(r)) end
	Game.scene = "wait"
	board:exit(s.me == nil)
	Audio.scene("wait")
end

local OPT = {}
function Set:opt(r)
	local o = OPT
	o.dance = r.settled and (not r.stand or r.place ~= 1)
	o.cheer = r.cheer == true
	o.sad = self.race.phase == "over" and r.place == 0 and not r.stand
	o.clap = r.stand and r.place ~= 1 and r.idx % 3 ~= 0
	o.wave = false
	return o
end
function Set:name(r) return self.looks[r.idx].name end

-- ── 장면 ──
local function scene(k) Game.scene, Game.t = k, 0 end
local function intro(s)
	local i, c = s.info, Courses[s.info.id]
	scene("intro")
	s.rig:set("fly", { dur = T_GRID + 0.2, side = if i.round % 2 == 0 then -1 else 1, who = s.meIdx or 1 })
	board:hud(false)
	board:watching(nil)
	board:intro({ round = i.round, final = i.final, name = c.name, rule = c.rule, n = #i.runners, quota = i.quota, cap = "이번에 배달할 물건" })
	Audio.cue("whoosh")
	if s.me then
		local b = s.me.combo
		for k, w in { b.adv.ko, b.adj.ko, b.noun.ko } do
			board:after(1.6 + k * 0.34, function()
				board:word(k, w)
				Audio.cue("stamp", k)
			end)
		end
		board:after(3.3, function() board:line(Item.tune(b).line) end)
	end
end
local function grid(s)
	scene("grid")
	board:introOff()
	s.rig:set("grid")
	if s.me then Audio.announce(s.me.combo) end
end
local function count(s)
	scene("count")
	s.race:setPhase("count")
	Game.cn = 4
	s.spec = s.meIdx or s:leader()
	s.rig:set("race", { who = s.spec })
	board:hud(true)
end
local function go(s)
	scene("race")
	s.race:setPhase("go")
	board:shout("출발!", "go", 0.8)
	Audio.cue("go")
end
function Set:leader()
	local L = {}
	for _, r in self.race.runners do if r.place == 0 and not r.out then table.insert(L, r) end end
	table.sort(L, function(a, b) return if a.L.s ~= b.L.s then a.L.s > b.L.s else a.idx < b.idx end)
	return if L[1] then L[1].idx else 1
end
local function over(s)
	scene("over")
	local ok, final = s.me and s.me.place > 0, s.race.final
	local won = final and ok
	board:hint(nil)
	board:watching(nil)
	s.slow = if won then 0.35 else 0.5
	if not final then
		board:shout(if s.me and not ok then "마감! 탈락" else "마감!", if s.me and not ok then "bad" else "go", 1.7)
	else -- 누가 초인종을 눌렀는지는 모두가 본다
		local w = s.race.done[1]
		if w then s.rig:set("ring", { who = w.idx }) end
		board:hud(false)
		board:shout("딩동!", "go", 1.5, "top")
	end
	Audio.cue("over", if s.me then ok == true else nil)
end
local function kb(k)
	return if Input.mode == "touch" then nil elseif Input.mode == "pad" then (if k == "go" then "A" else "B") else (if k == "go" then "스페이스" else "L")
end
local function result(s, list)
	s.res = list
	board:hud(false)
	board:hint(nil)
	board:watching(nil)
	board:exit(false)
	local race, info = s.race, s.info
	local byId = {}
	for _, e in info.runners do byId[e.id] = e end
	local L, mine = {}, nil
	for i, q in list do
		local look = s.looks[q[2]]
		local m = q[2] == s.meIdx
		if m then mine = q end
		L[i] = { ok = q[3] > 0, rank = q[4], name = look.name, me = m, look = look, item = info.runners[q[2]] and info.combos[q[2]].combo.noun.ko }
	end
	-- 이제부터는 내 화면 혼자서 뒷이야기를 이어 간다
	for _, r in race.runners do
		r.snaps, r.cheer = nil, nil
		-- 결승에서는 진 선수들도 남아 곁에서 손뼉을 친다
		if r.place > 0 then r.sim, r.state = true, "done" elseif race.final and not r.out then r.sim = true else r.out = true end
	end
	if race.final then
		scene("crown")
		local w = race:ceremony()
		s.king = w
		s.crowd:ceremony(w and w.idx)
		for _, r in race.runners do
			if r.out then continue end
			s.poses[r.idx] = Pose.new(r.idx)
			for _ = 1, 30 do s.poses[r.idx]:tick(r, DT, s:opt(r)) end
		end
		s.rig:set("win", { who = w and w.idx or 1, a0 = 0.34 })
		s.stage:ceremony()
		s.goods:ceremony(w and w.combo)
		s.fw, s.fn = 0.2, 0
		local won = w and w.idx == s.meIdx
		board:crown({
			name = if w then w.name else "아무도 없음", sub = if won then `{info.size - 1}명을 제치고 끝까지 배달했어요` else "가장 먼저 초인종을 눌렀어요",
			mine = if mine and not won then `나 · {mine[4]}등` else nil,
			buttons = { { name = "again", text = "새 대회", main = true, key = kb("go") }, { name = "home", text = "로비로", key = kb("no") } },
		})
		Audio.cue("crown")
		return
	end
	scene("result")
	s.rig:set("goal")
	local n = race.quota
	local alive = mine and mine[3] > 0
	board:result({
		title = if s.me and not alive then "여기까지!" else `{n}명 통과!`, list = L,
		line = if alive then `*{mine[4]}등*으로 통과! 다음 판은 {n}명이 달려요` elseif mine then `{#list}명 가운데 *{mine[4]}등*` else `다음 판은 {n}명이 달려요`,
		buttons = if alive then {} else { { name = "again", text = "새 대회", main = true, key = kb("go") }, { name = "home", text = "로비로", key = kb("no") } },
	})
end

-- ── 일어난 일 ──
local function events(s)
	local race, me = s.race, s.me
	for _, e in race:drain() do
		s.link:mine(e)
		Burst.event(e, s)
		s.stage:event(e, race)
		s.crowd:event(e)
		Audio.race(e, s)
		local r = e.p and race.runners[e.p]
		local L = r and s.looks[r.idx]
		if e.t == "finish" then
			board:count(e.place)
			if r == me then
				board:shout(if race.final then "배달 성공!" else `{e.place}등 통과!`, "ok", 1.8, true)
				s.doneT = Game.t
			end
			board:say(if race.final then `{s:name(r)} 초인종!` else `{s:name(r)} {e.place}등`, L.hex, if r == me then "me" else nil)
			if race.quota - e.place == 3 and race.quota > 4 and me and me.place == 0 then board:say("서둘러요! 자리가 거의 찼어요", nil, "warn") end
		elseif e.t == "phase" and e.phase == "over" then
			over(s)
		elseif e.t == "steal" then
			if race.runners[e.from] == me then board:say(`{s:name(r)}에게 뺏겼어요!`, L.hex, "warn") elseif r == me then board:say("가로채기 성공!", s.looks[e.from].hex, "me") end
		elseif e.t == "dispense" and r == me and r.parcel then
			board:say(`새 물건: {r.parcel.combo.name}`, nil, "me")
		elseif e.t == "empty" and r == me then
			board:say("빈손은 통과 못 해요! 물건을 가져와요", nil, "warn")
		elseif e.t == "back" and e.p == s.rig.who and s.rig.mode == "race" then
			s.rig.snap = true
		end
	end
end

-- ── 구경 ──
local function follow(s)
	s.fT = 0
	local i = s:leader()
	local r = s.race.runners[i]
	if r.place == 0 and not r.out then
		s.spec = i
		s.rig:set("race", { who = i })
	else
		s.spec = nil
		s.rig:set("goal")
	end
end
local function watch(s, dt)
	local race, m = s.race, s.me
	if m then
		if m.place == 0 then return end
		if not s.seen then
			if s.doneT and Game.t - s.doneT > 2.4 then
				s.seen = true
				board:exit(true)
				follow(s)
			end
			return
		end
	end
	local d = Game.dir or 0
	Game.dir = nil
	-- 직접 고르지 않는 동안에는 앞서 달리는 사람 쪽으로 화면이 옮겨 간다
	s.shotT = (s.shotT or 0) + dt
	if d ~= 0 then s.handT = 12 else s.handT = math.max(0, (s.handT or 0) - dt) end
	local top = s:leader()
	s.topT = if top == s.topI then (s.topT or 0) + dt else 0
	s.topI = top
	if s.spec and s.spec ~= top and s.handT == 0 and s.shotT > 5 and s.topT > 1 and race.runners[top].state == "run" then
		s.spec = top
		s.rig:set("race", { who = top })
	end
	if s.spec ~= s.shotI then s.shotI, s.shotT = s.spec, 0 end
	if d ~= 0 then
		local L = {}
		for _, r in race.runners do if r.place == 0 and not r.out then table.insert(L, r.idx) end end
		if #L > 0 then
			local i = table.find(L, s.spec) or 1
			s.spec = L[(i - 1 + d) % #L + 1]
			s.rig:set("race", { who = s.spec })
		end
	end
	local r = s.spec and race.runners[s.spec]
	if not r or r.place > 0 or r.out then
		s.fT = (s.fT or 0) + dt
		if s.fT > 1.5 then follow(s) end
	else
		s.fT = 0
	end
	local names = if s.spec then s:name(race.runners[s.spec]) else "결승선"
	board:watching(names, if Input.mode == "touch" then "화면을 밀면 다른 선수" elseif Input.mode == "pad" then "왼쪽 스틱으로 다른 선수" else "[A] [D] 다른 선수")
end

-- ── 글자 ──
local NEAR = {}
local function hud(s, al, dt)
	local race, m, rig = s.race, s.me, s.rig
	board:progress(race)
	local live = Game.scene == "race"
	if m and live then
		local k = if m.place > 0 then m.place else m.rank or 1
		if k ~= s.rkW then s.rkW, s.rkT = k, race.t end
		if m.place > 0 or race.runT < 0.5 or race.t - (s.rkT or 0) > 0.4 then s.rkS = k end
		local q = s.rkS or k
		board:rank(q, m.place > 0 or q <= race.quota)
	end
	table.clear(NEAR)
	local eye, H = rig.eye, UI.view.Y
	if rig.mode == "ring" then
		for i = 1, 6 do board:tag(i, nil) end
		return board:arrow(nil)
	end
	local mx, my
	for _, r in race.runners do
		if r.out or r.state == "splash" or r.air > 0.9 then continue end
		local h = s.poses[r.idx]:headAt(al)
		local d = mag(h - eye)
		local own = r == m and rig.who == r.idx and rig.mode == "race"
		if (d > 20 or d < 6.2 or (s.poses[r.idx].fade or 0) > 0.2) and not own then continue end
		h += create(0, if r.parcel then Goods.tall(r.parcel.combo.noun.id) + 0.5 else 0.72, 0)
		local x, y, on = Rig.project(h)
		if not on then continue end
		if own then mx, my = x, y else table.insert(NEAR, { d, r.idx, x, y }) end
	end
	table.sort(NEAR, function(a, b) return a[1] < b[1] end)
	local n = 0
	for i, e in NEAR do
		if n >= 6 then break end
		local clear = true
		for j = 1, i - 1 do
			local q = NEAR[j]
			if q.on and math.abs(q[3] - e[3]) < 0.12 * H and math.abs(q[4] - e[4]) < 0.034 * H then clear = false break end
		end
		if not clear then continue end
		e.on = true
		n += 1
		board:tag(n, s.looks[e[2]].name, e[3], e[4], math.clamp((20 - e[1]) / 6, 0, 1), s.looks[e[2]].hex)
	end
	for i = n + 1, 6 do board:tag(i, nil) end
	if mx and Game.scene ~= "over" and m.place == 0 then board:arrow(mx, my) else board:arrow(nil) end
	-- 빈손이면 가장 가까운 상자나 떨어진 물건을 가리킨다
	s.bare = if m and not m.parcel then (s.bare or 0) + dt else 0
	if m and live and not m.parcel and m.place == 0 and m.state ~= "splash" and not m.out and s.bare > 0.9 then
		local best, what, bd = nil, nil, 1e9
		local function see(p, t, w)
			local d = mag(p - m.pos) * w
			if d < bd then best, what, bd = p, t, d end
		end
		for _, g in race.course.segs do
			for _, q in g.boxes or {} do see(g:toWorld(q[3], 2.3, g.L / 2), "새 물건", if g.i > m.L.i then 0.7 else 1) end
		end
		for _, p in race.parcels do if p.state == "loose" and p.pos.y > 0.5 and mag(p.pos - m.pos) < 12 then see(p.pos + create(0, 0.8, 0), "줍기", 0.8) end end
		if best then
			local x, y, on = Rig.project(best)
			local Wd = UI.view.X
			local u = H / 100
			if on and x > 9 * u and x < Wd - 9 * u and y > 12 * u and y < H - 5 * u then
				board:source(x, y, 0, what)
			else
				local yaw, d = rig.yaw, best - m.pos
				local f, r = d.x * math.sin(yaw) + d.z * math.cos(yaw), -d.x * math.cos(yaw) + d.z * math.sin(yaw)
				local l = math.max(math.sqrt(f * f + r * r), 1e-3)
				board:source(Wd / 2 + r / l * (Wd / 2 - 12 * u), H * 0.55 - f / l * H * 0.27, math.atan2(-r, -f), what)
			end
		else
			board:source(nil)
		end
	else
		board:source(nil)
	end
	-- 지금 할 수 있는 것 한 가지
	local S = Game.sum
	if not m or not live or m.place > 0 then return board:hint(nil) end
	if m.diving and not s._d then S.dive += 1 end
	if m.throwT > 0 and not s._t then S.thr += 1 end
	s._d, s._t = m.diving, m.throwT > 0
	local touch, pad = Input.mode == "touch", Input.mode == "pad"
	local J, F = if touch then "*점프*" elseif pad then "[A]" else "[스페이스]", if touch then "*던지기*" elseif pad then "[X]" else "[F]"
	local g = race.course.goal
	local left = g.s0 + (g.goal or 999) - m.L.s
	local h
	if s.bare > 0.9 and m.state == "run" and race.runT > 1 then
		h = if touch then "빈손! 물건을 줍거나 *뺏기*" else `빈손! 물건을 줍거나, 앞사람 곁에서 {F} 뺏기`
	elseif race.runT < 6 and S.dive < 2 then
		h = if touch then "*점프*를 공중에서 한 번 더 누르면 몸 날리기" else `{J} 점프 · 공중에서 한 번 더 누르면 몸 날리기`
	elseif left < 13 and left > 2 and S.thr < 3 then
		h = `{F} 결승선 너머로 물건을 던져도 통과!`
	end
	board:hint(h)
	Input.act(if m.parcel then "던지기" else "뺏기")
end

-- ── 매 화면 ──
local INP = {}
local function inputs(s)
	table.clear(INP)
	if not s.me or Game.scene ~= "race" and Game.scene ~= "over" and Game.scene ~= "count" then return INP end
	if Game.auto then -- 시험용: 내 선수도 컴퓨터가 달린다
		local I = s.I or { x = 0, z = 0, jump = false, act = false }
		s.I = I
		s.brain = s.brain or require(Shared.race.Brain).new(s.race, s.me, { skill = Game.auto, spite = 0.5 })
		s.race.brains[s.meIdx] = s.brain
		if s.me.state ~= "done" then s.brain:think(I, Game.scene ~= "count") end
		INP[s.meIdx] = I
		return INP
	end
	local o = Input.read()
	local y = s.rig.yaw
	local sn, cs = math.sin(y), math.cos(y)
	local rx, f = -o.x, -o.z
	INP[s.meIdx] = { x = cs * rx + sn * f, z = -sn * rx + cs * f, jump = o.jump, act = o.grab }
	return INP
end
function Game.frame(dt)
	dt = math.min(dt, 0.25)
	local t = now()
	if nxt and nxt.t0 and t >= nxt.t0 - Curtain.TIME then Curtain.close() end
	if nxt and nxt.ready and t >= nxt.t0 then swap() end
	board:update(dt)
	local s = cur
	if not s then
		if Game.wait then Game.wait(dt) end
		Audio.update(dt, nil, "wait")
		return
	end
	local T = t - s.t0
	Game.t = (Game.t or 0) + dt
	local race = s.race
	local k = Game.scene
	if k == "wait" then
		if T < T_GRID - 1 then intro(s) elseif T < T_COUNT then grid(s) else count(s) end
	elseif k == "intro" and T >= T_GRID then
		grid(s)
	elseif k == "grid" and T >= T_COUNT then
		count(s)
	elseif k == "count" then
		local n = 3 - math.floor((T - T_COUNT - 0.5) / 0.8)
		if T - T_COUNT > 0.5 and n < Game.cn and n > 0 then
			Game.cn = n
			board:shout(tostring(n), nil, 0.6)
			Audio.cue("count", n)
		end
		if T >= T_GO then go(s) end
	elseif k == "over" and Game.t > 0.7 then
		s.slow = math.min(1, s.slow + dt * 2)
	end
	-- 마감 뒤에는 시계가 잠깐 느려진다
	if Game.scene == "over" or Game.scene == "result" or Game.scene == "crown" then
		s.lost += dt * (1 - s.slow)
		T -= s.lost
	end
	local goal = math.floor(T / DT)
	if goal - s.frameN > 30 then s.frameN = goal - 4 end
	local n = 0
	local I = inputs(s)
	while s.frameN < goal and n < 6 do
		s.frameN += 1
		n += 1
		race.t = s.frameN * DT
		if Game.scene ~= "result" and Game.scene ~= "crown" then s.link:step() end
		race:step(I)
		for i, r in race.runners do if not r.out then s.poses[i]:tick(r, DT, s:opt(r)) end end
		s.goods:tick(race, s.poses, DT)
		s.crowd:tick(race, DT)
		events(s)
		if s.pend and Game.scene == "over" and Game.t > (if race.final then 2.7 else 1.5) then
			local q = s.pend
			s.pend = nil
			result(s, q)
		end
	end
	local al = math.clamp(T / DT - s.frameN, 0, 1)
	if Game.scene == "race" then watch(s, dt) end
	s.rig:update(dt, race, s.poses, al)
	s.stage:update(race, al, dt, s.rig, Game.scene == "race" and s.rig.who and W.pos(race.runners[s.rig.who].pos) or nil)
	s.crowd:render(race, s.poses, al, dt, s.rig)
	s.goods:render(race, s.poses, al, dt, s.rig)
	Burst.frame(s, al, dt)
	Fx.render(dt, dt, { g = { phase = "race" } })
	W.flush()
	if Game.scene == "race" or Game.scene == "count" or Game.scene == "over" then hud(s, al, dt) end
	Input.showTouch(Input.mode == "touch" and s.me ~= nil and s.me.place == 0 and (Game.scene == "race" or Game.scene == "count"))
	Audio.update(dt, s, Game.scene)
end
function Game.batch(tag, list)
	for _, s in { cur, nxt } do if s.tag == tag and s.link then return s.link:batch(list) end end
	table.insert(early, { tag = tag, list = list })
end
function Game.snapshot(b) if cur and cur.link then cur.link:snapshot(b) end if nxt and nxt.link then nxt.link:snapshot(b) end end
function Game.hit(tag, ...) if cur and cur.tag == tag then cur.link:hit(...) end end
function Game.put(tag, pos)
	if cur and cur.tag == tag and cur.me and type(pos) == "vector" then cur.me.pos, cur.me.v, cur.me.warp = pos, zero, true end
end
function Game.result(tag, list)
	if cur and cur.tag == tag then cur.pend = list end
end
function Game.key(code)
	local K = Enum.KeyCode
	local k = Game.scene
	if code == K.Left or code == K.A or code == K.DPadLeft then Game.dir = -1 elseif code == K.Right or code == K.D or code == K.DPadRight then Game.dir = 1 end
	local can = (k == "crown" and Game.t > 2.4) or (k == "result" and Game.t > 1.4 and cur and not (cur.me and cur.me.place > 0) and cur.me ~= nil)
	if can then
		if code == K.Space or code == K.Return or code == K.ButtonA then Game.again() elseif code == K.L or code == K.ButtonB then Game.home() end
	end
end
function Game.cur() return cur end
return Game
