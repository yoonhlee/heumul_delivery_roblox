--!nonstrict
--!native
--!optimize 2
-- 흐물이 스무 명을 한 번에 그린다. 몸이 놓이는 자리는 모두 매 프레임 옮기고,
-- 살이 출렁이는 계산은 나 먼저, 그다음 가까운 선수부터 정해진 시간 안에서 돌아가며 한다.
local Cl = script.Parent.Parent
local W = require(Cl.view.W)
local Goo = require(script.Parent.Goo)
local Crown = require(script.Parent.Crown)
local create, mag, dot = vector.create, vector.magnitude, vector.dot
local min, max, clamp, sqrt, exp = math.min, math.max, math.clamp, math.sqrt, math.exp
local Crowd = {}
Crowd.__index = Crowd
Crowd.BUDGET, Crowd.MAX = 0.0036, 8 -- 한 프레임에 남들에게 쓰는 시간(초)과 사람 수
local FAR = CFrame.new(0, -500, 0)
local pool = {} -- 판이 바뀌어도 같은 차림이면 다시 쓴다
local broken = false
local function key(k, q) return table.concat({ k.hex, k.hex2 or "", k.pat, k.no or 0, k.face or 0, q }, "|") end
function Crowd.clear()
	for _, g in pool do g:destroy() end
	table.clear(pool)
end
-- 메시를 못 만드는 곳(설정을 안 켠 곳)에서 쓰는 공 몸
local function balls(k, model)
	local q = { body = {}, hand = {}, foot = {}, eye = {}, arm = { {}, {} }, all = {} }
	local function ball(d, c, m) local p = W.part(model, Vector3.one * d, c, m, { shape = "Ball" }) table.insert(q.all, p) return p end
	for j, d in { 2.85, 2.75, 2.7 } do q.body[j] = ball(d, if k.pat == 4 and j == 1 then k.hex2 else k.hex) end
	for j = 1, 2 do
		q.hand[j], q.foot[j], q.eye[j] = ball(0.95, k.hex), ball(1.1, k.hex), ball(0.42, "#1a1420")
		for n = 1, 6 do q.arm[j][n] = ball(0.72, k.hex) end
	end
	q.fade = function(t) if q.ft ~= t then q.ft = t for _, p in q.all do p.LocalTransparencyModifier = t end end end
	q.hide = function() if not q.hid then q.hid = true for _, p in q.all do W.move(p, FAR) end end end
	return q
end
local function drawBalls(q, P, al)
	q.hid = false
	local A, B = P.prev, P.cur
	local function at(n) return A.p[n] + (B.p[n] - A.p[n]) * al end
	local function put(p, v) W.move(p, CFrame.new(W.pos(v))) end
	put(q.body[1], at(1))
	put(q.body[2], at(2) + B.y[2] * 0.15)
	local h = at(3) + B.y[3] * 0.12
	put(q.body[3], h)
	for j = 1, 2 do
		put(q.foot[j], at(3 + j * 2) + create(0, 0.05, 0))
		local u, v = P.ap[j], P.ac[j]
		local a, b, c, d = u.a + (v.a - u.a) * al, u.b + (v.b - u.b) * al, u.c + (v.c - u.c) * al, u.d + (v.d - u.d) * al
		for n, p in q.arm[j] do
			local t = n / 7
			local s = 1 - t
			put(p, a * (s * s * s) + b * (3 * s * s * t) + c * (3 * s * t * t) + d * (t * t * t))
		end
		put(q.hand[j], d)
		put(q.eye[j], h + B.z[3] * 0.31 + B.x[3] * (if j == 1 then 0.11 else -0.11) + B.y[3] * 0.05)
	end
end
function Crowd.new(looks, model, me)
	local self = setmetatable({ r = {}, me = me, looks = looks, model = model, live = true, age = {} }, Crowd)
	local order = {}
	for i in looks do table.insert(order, i) self.age[i] = 99 end
	table.sort(order, function(a, b) return (if a == me then -1 else a) < (if b == me then -1 else b) end)
	task.spawn(function()
		local t0 = os.clock()
		Goo.pause = function()
			if os.clock() - t0 > 0.004 then task.wait() t0 = os.clock() end
		end
		for _, i in order do
			if not self.live then return end
			local k = looks[i]
			local id = key(k, if i == me then 1 else 2)
			local g = pool[id]
			if g then
				pool[id] = nil
				g.part.Parent = model
			elseif not broken then
				local ok, r = pcall(Goo.new, k, if i == me then 1 else 2, model)
				if ok then g = r else broken = true warn("[흐물 배달] 말랑한 몸을 못 만들어 간단한 몸으로 바꿨어요: " .. tostring(r)) end
			end
			if g then
				g.id = id
				if not self.live then pool[id] = g g.part.Parent = nil return end
				self.r[i] = { goo = g }
			else
				self.r[i] = { balls = balls(k, model) }
			end
			Goo.pause()
		end
		self.done = true
	end)
	return self
end
function Crowd:event(e) end
function Crowd:tick(race, dt) end
-- 시상식: 우승자 머리 위로 왕관이 떨어진다
function Crowd:ceremony(i)
	if not i then return end
	self.king, self.kt = i, 0
	self.crown = Crown.make(self.model)
end
local pick = {}
function Crowd:render(race, poses, al, dt, rig)
	local cam = workspace.CurrentCamera
	local eye = W.back(cam.CFrame.Position)
	local lk = cam.CFrame.LookVector
	local look = create(lk.X, lk.Y, lk.Z)
	table.clear(pick)
	local t0 = os.clock()
	for i, r in race.runners do
		local q, P = self.r[i], poses[i]
		if not q then continue end
		if r.out or not P.cur then
			if q.goo then q.goo:hide() else q.balls.hide() end
			continue
		end
		local o = P.prev.p[1] + (P.cur.p[1] - P.prev.p[1]) * al
		-- 카메라에 바짝 붙었거나 내 앞을 가리는 몸은 비쳐 보이게. 머리에 인 물건도 함께 (Goods)
		local fade = 0
		if not (rig and rig.show) then
			if i == self.me then
				fade = clamp((1.5 - mag(o + create(0, 0.3, 0) - eye)) / 0.6, 0, 0.8)
			elseif rig and rig.fade and i ~= rig.who then
				fade = max(rig:fade(o + create(0, 0.3, 0)), if r.parcel then max(rig:fade(o + create(0, 1.55, 0)), rig:below(o + create(0, 0.3, 0))) else 0)
			end
		end
		P.fd = (P.fd or fade) + (fade - (P.fd or fade)) * min(1, dt * 14)
		fade = if P.fd < 0.03 then 0 elseif P.fd > 0.97 then 1 else math.floor(P.fd * 20 + 0.5) / 20
		P.fade = fade
		if q.balls then q.balls.fade(fade) drawBalls(q.balls, P, al) continue end
		local g = q.goo
		g.hid = false
		self.age[i] += 1
		local d = o + create(0, 0.3, 0) - eye
		local l = mag(d)
		local seen = l < 2.5 or dot(d, look) > l * 0.45
		if g.fade ~= fade then g.fade = fade g.part.LocalTransparencyModifier = fade end
		if i == self.me and seen then
			g:deform(P, al, eye)
			self.age[i] = 0
			g:place(P, al)
		elseif seen or self.age[i] > 50 then
			table.insert(pick, { i, self.age[i] * (1 + 10 / max(1, l)) * (if seen then 1 else 0.1), g, P })
		else
			g:place(P, al)
		end
	end
	table.sort(pick, function(a, b) return a[2] > b[2] end)
	local n = 0
	for _, x in pick do
		if n < 2 or (n < Crowd.MAX and os.clock() - t0 < Crowd.BUDGET) then
			local g = x[3]
			g.turn = (g.turn or x[1]) + 1
			g:deform(x[4], al, eye, g.turn % 3 ~= 0)
			self.age[x[1]] = 0
			n += 1
		end
		x[3]:place(x[4], al)
	end
	self.count = n
	if self.crown then
		self.kt += dt
		local P = poses[self.king]
		local A, B = P.prev, P.cur
		local y, squash, on = Crown.drop(self.kt)
		local h, ux, uy, uz = A.p[3] + (B.p[3] - A.p[3]) * al, B.x[3], B.y[3], B.z[3]
		Crown.put(self.crown, h + uy * (0.43 * B.s[3].y) + create(0, y, 0), ux, uy, uz, self.kt)
	end
end
function Crowd:destroy()
	self.live = false
	for _, q in self.r do
		if q.goo then
			q.goo.part.Parent = nil
			if pool[q.goo.id] then q.goo:destroy() else pool[q.goo.id] = q.goo end
		end
	end
	table.clear(self.r)
end
return Crowd
