--!nonstrict
--!native
-- 판 하나를 처음부터 끝까지: 입력 → 물리(고정 60Hz) → 그림·소리·글자
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Game, Sync, Bot = require(Shared.sim.Game), require(Shared.sim.Sync), require(Shared.sim.Bot)
local Net = RS:WaitForChild("Net")
local Input, Cam = require(script.Parent.Input), require(script.Parent.Cam)
local HUD, Receipt = require(script.Parent.ui.HUD), require(script.Parent.ui.Receipt)
local UI = require(script.Parent.ui.UI)
local W = require(script.Parent.view.W)
local Cargo, Jelly, Hazards = require(script.Parent.view.Cargo), require(script.Parent.view.Jelly), require(script.Parent.view.Hazards)
local Audio = require(script.Parent.Audio)
local Pause = require(script.Parent.ui.Pause)
local Peek = require(script.Parent.view.Peek)
local Fx = require(script.Parent.view.Fx)
local Shop = require(script.Parent.view.Shop)
local Life = require(script.Parent.view.Life)
local Look, Weather = require(script.Parent.Look), require(script.Parent.Weather)
local clamp, exp, min, max = math.clamp, math.exp, math.min, math.max
local DT = Game.DT
local WX = { snow = "snow", neon = "rain", canyon = "dust" }
local HPUP = { giraffe = 2.4, cake = 2.35, sloth = 2.35, fridge = 2.55, fish = 1.6, glass = 2.45 }
local TALL = { giraffe = 2.6, sloth = 0.3, fridge = 0.3, glass = 0.2, cake = 0, fish = 0 }

local Play = { on = false }
local S -- 지금 판
local hud, rcp
local camera = workspace.CurrentCamera
Play.home = nil -- 광장으로 돌아가는 일은 밖에서 정한다
Play.pickMap = nil

local rest -- 쉬는 화면
local function again(kind)
	if not S or S.g.phase ~= "receipt" or not rcp.ready then return end
	if S.duo then
		Net.Ev:FireServer("vote", { kind = kind })
		rcp.note.Text = "친구를 기다리는 중…"
		return
	end
	rcp:hide()
	S.g:startRound(kind == "same")
	Net.Ev:FireServer("round")
end

local function onReceipt(k, i)
	if k == "print" then Audio.play("print", { g = 0.4, r = 0.95 + math.random() * 0.1 }) return S == nil end
	if k == "seal" then
		Audio.play("seal", { g = 0.95 })
		if S then S.cam:shake(0.25) end
	elseif k == "new" or k == "same" then
		again(k)
	elseif k == "map" then
		if Play.pickMap then Play.pickMap(S.info) end
	elseif k == "home" then
		Play.quit()
	end
	return false
end

function Play.vote(q)
	if not S or not S.duo then return end
	if q.i ~= S.info.me then
		local n = S.info.who[q.i].name
		rcp.note.Text = `{n}: ` .. (if q.kind == "new" then "새 물건 뽑자!" elseif q.kind == "same" then "같은 물건 다시!" else "동네 바꾸자!")
	end
end

-- 물리에서 일어난 일을 화면·소리로
local function event(e)
	local g = S.g
	Fx.event(e, S)
	Audio.event(e, S)
	S.shop:event(e, S)
	S.haz:event(e, S)
	local t = e.t
	local J = e.p and S.jelly[e.p]
	if J then
		if t == "jump" then J:squash(-3.2) elseif t == "land" then J:squash(clamp(e.v * 0.75, 0.8, 7)) elseif t == "heave" then J:squash(-2.6) elseif t == "release" and e.why == "slip" then J:recoil() elseif t == "playerFall" then J:gasp(2) elseif t == "late" then J:gasp(1.1) end
	end
	if t == "crack" then for _, j in S.jelly do j:gasp(0.8) end elseif t == "fail" then for _, j in S.jelly do j:gasp(2.5) end end
	if S.cv then S.cv:event(e) end
	if t == "ready" or t == "reveal" then
		if S.shards then S.shards:destroy() S.shards = nil end
	elseif t == "shatter" and S.cv then
		local v = e.pose and e.pose[1] and e.pose[1].v
		local eye = W.back(camera.CFrame.Position)
		S.shards = S.cv:shatter(S.m, if v then vector.create(v.x or v[1] or 0, v.y or v[2] or 0, v.z or v[3] or 0) else vector.zero, eye, function(p)
			g.phys:aim(p, 9)
			local d = g.phys:castDown(p, 9)
			return if d then p.y - d else nil
		end, function(k, p) Audio.play("shard", { g = 0.25 + 0.5 * k, pos = W.pos(p) }) end)
		S.cv:destroy()
		S.cv = nil
		S.cam:shake(1)
	end
	if t == "lever" and g.combo then Audio.prepare(g.combo) end
	if (t == "ready" or t == "reveal") and Play.unpick then Play.unpick() end -- 짝이 먼저 정했으면 고르던 창을 닫는다
	if t == "ready" then
		rcp:hide()
		hud:clearStamp()
		hud:setName(nil)
		S.nameC, S.grabbed, S.sent = nil, false, false
		S.cam.snap = true
	elseif t == "reveal" then
		rcp:hide()
		hud:clearStamp()
		hud:say("")
		local c = e.combo
		if g.again then S.cam.snap = true hud:setName(nil) end
		S.grabbed, S.sent = false, false -- "같은 물건 다시"는 ready 없이 여기서 시작한다
		local d = if c.rare then 0.62 else 0.06
		for i, w in { c.adv, c.adj, c.noun } do
			hud:after(d + (i - 1) * 0.23, function()
				hud:stampWord(i, w.ko, c.rare)
				S.cam:shake(0.3)
				Audio.play("stamp" .. (i - 1), { g = 0.95 })
			end)
		end
		hud:after(d + 0.52, function() Audio.announce(c) end)
		hud:after(1.7 + (if c.rare then 0.26 else 0), function()
			hud:stampOut()
			S.nameC = c
		end)
	elseif t == "grab" then
		if e.p == S.info.me then S.grabbed = true end
	elseif t == "crack" then
		S.cam:shake(clamp(e.dmg / 40, 0.15, 0.7))
	elseif t == "stomp" or t == "crossHit" or t == "swingHit" then
		S.cam:shake(0.25)
	elseif t == "fail" then
		hud:setHp(g.hp, false)
		if not S.duo then
			if e.kind == "fall" or e.kind == "ascend" then S.slow, S.slowT = 0.32, 1 elseif e.kind == "break" then S.slow, S.slowT = 0.45, 0.35 end
		end
	elseif t == "success" then
		hud:setHp(g.hp, false)
	elseif t == "receipt" then
		S.no += 1
		hud:setName(nil)
		S.nameC = nil
		local r = e.result
		if not S.duo and not S.sent then
			S.sent = true
			Net.Ev:FireServer("done", { ok = r.ok, hp = r.hp, time = r.time, kind = r.kind })
		end
		rcp:show(r, S.info, S.no, if Input.mode == "key" then { "스페이스", "F" } elseif Input.mode == "pad" then { pad = true } else {})
	elseif t == "leave" then
		local n = S.info.who[e.p]
		if n then hud:say(n.name .. "님이 나갔어요. 혼자 마저 배달해요") hud:after(4, function() hud:say("") end) end
		S.gone = e.p
	end
end

local function drain()
	for _, e in S.g:drain() do event(e) end
end

function Play.start(info)
	Play.stop()
	hud = hud or HUD.new()
	rcp = rcp or Receipt.new(onReceipt)
	hud.g.Enabled = true
	W.O = Config.ORIGIN[info.map]
	W.O = Vector3.new(W.O.x, W.O.y, W.O.z)
	local g = Game.new({ players = info.mode, map = info.map, diff = info.diff, seed = info.seed, streak = info.streak, best = info.best })
	local m = Instance.new("Folder")
	m.Name = "Match"
	m.Parent = workspace
	S = { info = info, g = g, duo = info.mode > 1, me = info.me, cam = Cam.new(), acc = 0, slow = 1, slowT = 0, t = 0, m = m, no = info.n or 0, hist = {}, out = {}, lead = 3, inbox = {}, first = info.first }
	g.follow = S.duo
	S.jelly = {}
	for i, w in info.who do S.jelly[i] = Jelly.new(w.skin, m, i) end
	S.haz = Hazards.new(g, m)
	S.shop = Shop.new(S, m)
	Fx.start(S, m)
	camera.CameraType = Enum.CameraType.Scriptable
	Input.enable(true)
	hud.onPause = Play.pause
	Input.pressed = function(k)
		if k == Enum.KeyCode.P or k == Enum.KeyCode.ButtonSelect then Play.pause() return elseif k == Enum.KeyCode.M then Audio.toggle() return end
		if g.phase == "receipt" and rcp.ready and not (Play.picking and Play.picking()) then
			if k == Enum.KeyCode.Space then again("new") elseif k == Enum.KeyCode.F then again("same") end
		end
	end
	Play.on = true
	for i = 1, 2 do
		hud.tags[i].Text = if info.who[i] then info.who[i].name else ""
		hud:place(hud.tags[i], 0, 0, false)
	end
	hud:setHp(100, false)
	Audio.scene(info.map)
	Look.set(info.map)
	Peek.start(info.map)
	Weather.set(WX[info.map])
	Life.start(info.map, m, g.lv.L)
	if not S.duo then
		g:startRound()
		Net.Ev:FireServer("round")
	end
	return S
end
function Play.stop()
	if not S then return end
	Play.on = false
	if rest then rest:show(false) end
	Input.enable(false)
	Input.showTouch(false)
	Peek.stop()
	Life.stop()
	Fx.stop()
	for _, j in S.jelly do j:destroy() end
	if S.cv then S.cv:destroy() end
	if S.shards then S.shards:destroy() end
	S.shop:destroy()
	S.m:Destroy()
	S = nil
	rcp:hide()
	hud:clearStamp()
	hud:setHp(100, false)
	hud:say("")
	hud:giving(0, true)
	hud.name.Position = UDim2.new(0.5, 0, 0, -90)
	for i = 1, 2 do hud.tags[i].Visible = false end
	hud.g.Enabled = false
	Look.set("lobby")
	Audio.scene("lobby")
	Weather.set(nil)
end
function Play.quit()
	if not S then return end
	Net.Ev:FireServer("leave")
	if Play.home then Play.home() end
end
function Play.giveup()
	if S and S.g.phase == "carry" and not S.duo then S.g:_fail("giveup") end
end
function Play.current() return S end
-- 쉬기
local function menu(k)
	if k == "open" then Audio.duck(true) Input.showTouch(false)
	elseif k == "close" then Audio.duck(false)
	elseif k == "sound" then rest:sound(Audio.toggle())
	elseif k == "giveup" then rest:show(false) Play.giveup()
	elseif k == "home" then rest:show(false) Play.quit() end
end
function Play.pause()
	if not S or S.g.phase == "receipt" then return end
	rest = rest or Pause.new(menu)
	rest:show(not rest.open, Input.mode, S.duo, S.g.phase == "carry" and not S.duo)
end
Play.resting = function() return rest and rest.open end
function Play.relay(e)
	if not S or not S.duo then return end
	if not S.ready2 then S.ready2 = true end
	S.g:apply(e)
end
function Play.snapshot(b)
	if S and S.duo and typeof(b) == "buffer" then table.insert(S.inbox, b) end
end

-- 화면 기준 입력을 세상 방향으로
local function mine()
	if rest and rest.open then return { x = 0, z = 0, jump = false, grab = S.g:byIdx(S.me) ~= nil and S.g:byIdx(S.me).grips ~= nil, giveup = false } end
	if S.bot then
		local q = S.bot:think()
		return { x = q.x, z = q.z, jump = q.jump, grab = q.grab, giveup = q.giveup or false }
	end
	local o = Input.read()
	local ph = S.g.phase
	local cut = ph == "ready" or ph == "spin" or ph == "reveal"
	local d = S.cam.view or S.cam.dir
	local fx, fz = if cut then 0 else d.x, if cut then -1 else d.z
	o.x, o.z = -fz * o.x - fx * o.z, fx * o.x - fz * o.z
	return o
end

local EMPTY = { x = 0, z = 0, jump = false, grab = false, giveup = false }
local function tick()
	local g = S.g
	for _, p in g.players do W.keep(p.body) p.pyaw = p.yaw p.ptv, p.ptw = p.tiltV, p.tiltW end
	if g.cargo then for _, q in g.cargo.parts do W.keep(q) end end
	local q = mine()
	local inp = {}
	for _, p in g.players do inp[p.idx] = if p.idx == S.me then q else (p.net or EMPTY) end
	g:step(inp)
	for i, j in S.jelly do
		local p = g:byIdx(i)
		if p then j:tick(p, DT, g) end
	end
	S.haz:tick(DT, S)
	if S.cv and g.cargo == S.cv0 and g.cargo then S.cv:tick(DT) end
	if S.shards then S.shards:tick(DT) end
	if S.duo then
		Sync.record(g, S.hist)
		Sync.ease(g)
		table.insert(S.out, q)
		if #S.out > 8 then table.remove(S.out, 1) end
		if g.frame % 2 == 0 then Net.Fast:FireServer(Sync.packInput(g.frame, S.out)) end
	end
	drain()
end

local vs = Vector3.zero
local function project(p)
	local v, on = camera:WorldToScreenPoint(p)
	return v.X, v.Y, on and v.Z > 0
end

local function hints()
	local g = S.g
	local h = ""
	local n = Input.names()
	if S.gone and hud.said ~= "" then return end
	if S.first and g.phase == "ready" and g.phaseT > 1.2 then
		local p = g.players[g.puller]
		if p and p.idx == S.me then h = if p.nearLever then `{n.grab} 로 레버를 당겨요` else "오른쪽 레버로 가요" else h = "친구가 물건을 뽑을 차례예요" end
	elseif S.first and g.phase == "carry" and not S.grabbed and g.phaseT > 1.5 then
		h = `물건에 다가가 {n.grab} 를 꾹 눌러요`
	end
	hud:say(h)
	local all, any = true, false
	for _, p in g.players do
		if p.input.giveup then any = true else all = false end
	end
	hud:giving(if g.phase == "carry" then max(g.giveUp / 2, if any then 0.03 else 0) else 0, all)
end

function Play.frame(dt: number)
	if not S then return end
	dt = min(dt, 0.1)
	if rest and rest.open and not S.duo then Audio.update(dt, S) return end
	S.t += dt
	local g = S.g
	-- 서버 소식
	if #S.inbox > 0 then
		for _, b in S.inbox do
			local ok, s = pcall(Sync.read, b)
			if ok and s.frame > (S.lastSnap or 0) then
				S.lastSnap = s.frame
				for _, p in s.players do
					if p.idx == S.me then S.lead = p.lead end
				end
				if s.frame > g.frame + 20 or g.frame > s.frame + 150 then g.frame = s.frame + 6 end -- 크게 어긋나면 시계부터 맞춘다
				S.off = Sync.correct(g, s, S.hist, S.me)
			end
		end
		table.clear(S.inbox)
	end
	if S.slowT > 0 then S.slowT -= dt elseif S.slow < 1 then S.slow = min(1, S.slow + dt * 3.2) end
	local rate = S.slow
	if S.duo then rate = 1 + clamp((3 - S.lead) * 0.03, -0.12, 0.12) end
	S.acc = min(S.acc + dt * rate, 0.1)
	local cur = S
	while S == cur and S.acc >= DT do
		S.acc -= DT
		tick()
	end
	if S ~= cur then return end
	local a = S.acc / DT
	-- 그림
	if g.cargo ~= S.cv0 then
		if S.cv then S.cv:destroy() end
		S.cv0 = g.cargo
		S.cv = if g.cargo then Cargo.new(g.cargo, S.m) else nil
	end
	local sdt = dt * S.slow
	if S.cv then S.cv:render(a, sdt, g) S.last = S.cv.at end
	if S.shards then S.shards:render(a) end
	local act = {}
	for i, j in S.jelly do
		local p = g:byIdx(i)
		if p then
			j:render(p, a, sdt, g)
			if p.state ~= "gone" then table.insert(act, j.at) end
		elseif not j.dead then
			j.dead = true
			j:destroy()
		end
	end
	if #act == 0 then for _, j in S.jelly do if j.at then table.insert(act, j.at) end end end
	S.haz:render(a, sdt, g, S)
	S.shop:render(sdt, g)
	Fx.render(sdt, dt, S)
	Life.step(dt)
	W.flush()
	-- 카메라
	local v = camera.ViewportSize
	local mode = if g.phase == "ending" or g.phase == "receipt" then (if g.result and g.result.ok then "ok" elseif g.result then g.result.kind else nil) else nil
	local spinX, spinY = Input.spinX + (Input.rx or 0) * -2.6 * dt, Input.spinY
	Input.spinX, Input.spinY = 0, 0
	local P, A, roll, F = S.cam:update(dt, { phase = g.phase, players = act, cargo = if S.cv then S.cv.at else nil, last = S.last, tall = if g.combo then TALL[g.combo.noun.id] else 0, mode = mode, lv = g.lv, aspect = v.X / v.Y, tut = S.first and g.round <= 1, cine = S.cine, spinX = spinX, spinY = spinY, zoom = Input.zoom })
	Input.zoom = 0
	camera.FieldOfView = F
	camera.CFrame = CFrame.lookAt(W.pos(P), W.pos(A)) * CFrame.Angles(0, 0, roll)
	camera.Focus = CFrame.new(W.pos(A))
	Look.room((P.z + 2) / 7)
	Weather.step(camera.CFrame.Position, W.pos(vector.create(0, 0, 0)).Z)
	local show = {}
	if (g.phase == "carry" or g.phase == "ending" and mode ~= "ok") and P.z < 2 then
		for _, p in act do table.insert(show, W.pos(p)) end
		if S.cv then table.insert(show, W.pos(S.cv.at)) end
	end
	Peek.step(dt, W.pos(P), show)
	-- 글자
	hud:update(dt)
	local play = g.phase == "carry" and S.cv ~= nil
	hud:setHp(g.hp, play)
	if S.cv then
		local x, y = project(W.pos(S.cv.at + vector.create(0, HPUP[g.combo.noun.id] or 2, 0)))
		hud.hp.Position = UDim2.fromOffset(x, max(y, v.Y * 0.14))
		S.hpAt = { x, max(y, v.Y * 0.14) }
	end
	if S.nameC and P.z < 6.4 then
		hud:setName(S.nameC)
		S.nameC = nil
		hud:after(2.6, function() hud.nameScale.Scale = UI.k * 0.7 end)
		hud.nameScale.Scale = UI.k
	end
	local party = g.phase == "ending" and mode == "ok"
	for i = 1, 2 do
		local p, j = g:byIdx(i), S.jelly[i]
		local show = S.duo and p and p.state ~= "gone" and (g.phase == "carry" or g.phase == "ready" or party)
		if show and j and j.at then
			local x, y, on = project(W.pos(j.at + vector.create(0, 1.15, 0)))
			if S.hpAt and play and math.abs(x - S.hpAt[1]) < 80 * UI.k and y > S.hpAt[2] - 26 * UI.k and y - 24 * UI.k < S.hpAt[2] then y = S.hpAt[2] - 26 * UI.k end
			hud:place(hud.tags[i], x, y, on)
		else
			hud:place(hud.tags[i], 0, 0, false)
		end
	end
	hints()
	Input.showTouch(Input.mode == "touch" and not (rest and rest.open) and g.phase ~= "receipt" and g.phase ~= "ending")
	Audio.update(dt, S)
end
Play.reward = function(q) if rcp then rcp:reward(q) end end
Play.hud = function() return hud end
-- 시험용: 자동 배달원에게 맡긴다
function Play.auto(o) if S then S.bot = Bot.new(S.g, S.me, o or {}) end end
return Play
