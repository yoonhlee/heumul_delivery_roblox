--!nonstrict
--!native
-- 경주에서 튀는 것들: 먼지·별·물기둥·색종이·불꽃, 그리고 내 발밑의 노란 고리
local Cl = script.Parent.Parent
local W, Fx, Audio = require(Cl.view.W), require(Cl.view.Fx), require(Cl.Audio)
local create, mag, cos, sin, pi = vector.create, vector.magnitude, math.cos, math.sin, math.pi
local hex, rnd, clamp = Color3.fromHex, math.random, math.clamp
local Burst = {}
local root, ring, dot, rockets
local function at(p, y) return create(p.x, p.y + (y or 0), p.z) end

function Burst.stop()
	if root then root:Destroy() end
	root, ring, dot, rockets = nil, nil, nil, nil
end
function Burst.start(par)
	Burst.stop()
	root = Instance.new("Model")
	root.Name = "Marks"
	root.Parent = par
	-- 발밑 고리: 여덟 토막이 천천히 돈다
	ring = {}
	for i = 1, 8 do
		local o = W.part(root, Vector3.new(0.5, 0.05, 1.62), "#14121e", "SmoothPlastic", { noshadow = true, t = 1 })
		local c = W.part(root, Vector3.new(0.34, 0.07, 1.42), "#ffc91f", "Neon", { noshadow = true, t = 1 })
		ring[i] = { o, c }
	end
	dot = W.part(root, Vector3.new(0.07, 0.9, 0.9), "#ffc91f", "Neon", { shape = "Cylinder", noshadow = true, t = 1 })
	rockets = {}
	Burst.a, Burst.y, Burst.h, Burst.n = 0, nil, 0, Vector3.yAxis
end

local function pow(p, k) -- 만화 같은 '퍽' 별
	for i = 0, 6 do
		local a = i / 7 * 6.28 + rnd() * 0.5
		Fx.bit(p, create(cos(a) * 3.6 * k, sin(a) * 3.1 * k + 0.8, sin(a * 2.3) * 2 * k), Vector3.new(0.5, 0.5, 0.5) * k, "#ffe27a", { g = 0, drag = 4.5, life = 0.34, w = 6, mat = "Neon" })
	end
	Fx.burst("spark", p, 5, "#fff0a8", 1.1 * k)
end
function Burst.event(e, s)
	if not root then return end
	local P, rig = s.poses[e.p], s.rig
	local p = e.pos
	local mine = rig.mode == "race" and rig.who == e.p
	local d = if p and rig.eye then mag(p - rig.eye) else 0
	local far = p == nil or d > 50
	local t = e.t
	if t == "step" then
		if not far and d < 25 and e.v > 3 and rnd() < 0.3 then Fx.burst("dust", at(p, -0.88), 1, "#f4efe4", 0.42) end
	elseif t == "jump" then P:squash(-3)
	elseif t == "dive" then
		P:squash(-2.2)
		if not far then Fx.burst("dust", at(p, -0.6), 4, "#ffffff", 0.7) end
	elseif t == "land" then
		P:squash(clamp(e.v * 0.62, 0.6, 6.5))
		if e.v > 4 and not far then Fx.burst("dust", at(p, -0.88), 5, "#f6eee0", clamp(e.v / 8, 0.5, 1.2)) end
		if mine and e.v > 9 then rig:shake(0.18) end
	elseif t == "boing" then
		P:squash(4.5)
		if not far then Fx.burst("dust", at(p, -0.88), 5, "#ffffff", 0.9) end
	elseif t == "knock" then
		P:squash(4)
		P.shock = 0.5
		if not far then
			Fx.burst("spark", at(p, 0.2), 9, "#ffdd66")
			Fx.burst("drops", p, 8, hex(s.looks[e.p].hex):Lerp(Color3.new(1, 1, 1), 0.35), 1.1)
		end
		if mine then rig:shake(0.5) end
	elseif t == "whack" then if not far then pow(p, 1) end
	elseif t == "flat" then
		P.shock = 0.6
		if not far then
			Fx.burst("dust", at(p, -0.85), 14, "#fff7e6", 1.6)
			pow(p, 1.3)
		end
		if mine then rig:shake(0.8) end
	elseif t == "unflat" then P:squash(-5)
	elseif t == "bump" then
		P:squash(2.4)
		if not far then pow(p, 0.6) end
		if mine then rig:shake(0.25) end
	elseif t == "tackle" or t == "beaned" then if not far then pow(p, 0.9) end
	elseif t == "bonk" then
		P:squash(3.5)
		P.shock = 0.4
		if not far then
			pow(p, 0.7)
			Fx.burst("dust", p, 5, "#d8b88c", 1)
		end
		if mine then rig:shake(0.35) end
	elseif t == "crash" then
		if not far then
			Fx.burst("dust", p, 14, "#dbb885", 1.8)
			for _ = 1, 14 do
				local a = rnd() * 6.28
				Fx.bit(at(p, rnd() * 1.6), create(cos(a) * 3, 2 + rnd() * 3, sin(a) * 3), Vector3.new(0.5, 0.06, 0.36), "#c7945c", { g = 6, drag = 1.2, life = 1.2, w = 9 })
			end
		end
		if mine then rig:shake(0.3) end
	elseif t == "splash" then
		if d < 95 then Fx.splash(create(p.x, 0, p.z), 0.6) end
		if mine then rig:shake(0.3) end
	elseif t == "dip" then if not far then Fx.splash(create(p.x, 0, p.z), 0.3) end
	elseif t == "back" then if not far then Fx.burst("spark", p, 14, "#b3e6ff") end
	elseif t == "dispense" or t == "regive" then
		if not far then Fx.burst("spark", at(p, 1), 10, "#ffe680") end
		P:squash(-2)
	elseif t == "steal" then
		if not far then Fx.burst("spark", at(p, 1), 12, "#ffa0d0") end
		s.poses[e.from].shock = 0.8
		P:squash(-2)
	elseif t == "finish" then if d < 90 then Fx.confetti(at(p, 1.2), p.y - 0.9) end
	elseif t == "gone" then
		if e.why == "break" and not far then
			Fx.chips(p, 20, 1.3)
			Fx.burst("dust", p, 10, "#ffffff", 1.1)
		end
	elseif t == "crack" then if not far then Fx.chips(p, 5, 0.9) end
	elseif t == "thud" then if not far and e.v > 4 then Fx.burst("dust", at(p, -0.2), 4, "#efe6d6", 0.7) end end
end

local acc = 0
function Burst.frame(s, al, dt)
	if not root then return end
	local race, rig = s.race, s.rig
	acc += dt
	if acc > 0.04 then
		acc = 0
		for _, r in race.runners do
			if r.out or mag(r.pos - rig.eye) > 42 then continue end
			if r.slideK > 0.5 and r.grounded and r.state == "run" then -- 물미끄럼틀의 물보라
				local k, c, n = if rnd() < 0.5 then 1 else -1, cos(r.yaw), sin(r.yaw)
				Fx.bit(create(r.pos.x + c * k * 0.24, r.pos.y - 0.86, r.pos.z - n * k * 0.24), create(r.vel.x * 0.55 + c * k * (0.8 + rnd()), r.vel.y * 0.5 + 1.4 + rnd() * 1.6, r.vel.z * 0.55 - n * k * (0.8 + rnd())), Vector3.one * (0.2 + rnd() * 0.3), "#eefaff", { g = 11, life = 0.5, ball = true, t = 0.15 })
			elseif r.state == "down" and r.stateT > 0.3 and r.grounded and rnd() < 0.25 then
				local a = rnd() * 6.28
				Fx.burst("spark", create(r.pos.x + cos(a) * 0.3, r.pos.y + 0.55, r.pos.z + sin(a) * 0.3), 1, "#ffdd66", 0.5)
			end
		end
	end
	-- 불꽃놀이
	for i = #rockets, 1, -1 do
		local q = rockets[i]
		q.t += dt
		if q.t < q.up then
			local u = q.t / q.up
			local p = create(q.p.x + sin(q.t * 9) * 0.15, q.p.y + q.h * (1 - (1 - u) ^ 2), q.p.z)
			Fx.bit(p, create(0, -1.5, 0), Vector3.one * 0.9, "#ffcf87", { g = 0, drag = 1, life = 0.3, mat = "Neon", ball = true })
		else
			table.remove(rockets, i)
			local c = create(q.p.x, q.p.y + q.h, q.p.z)
			for j = 1, 46 do
				local y = if q.ring then 0.1 else 1 - 2 * (j - 0.5) / 46
				local a, r = j * 2.39996, math.sqrt(1 - y * y)
				local k = q.r * (if q.ring then 1 else 0.86 + 0.14 * rnd())
				Fx.bit(c, create(cos(a) * r * k, y * k, sin(a) * r * k), Vector3.one * 1.7, if j % 3 == 0 then q.b else q.a, { g = 2.4, drag = 1.25, life = 1.4 + rnd() * 0.5, w = 2, mat = "Neon", ball = true })
			end
		end
	end
	-- 고리
	local r = if rig.mode == "race" then race.runners[rig.who] else nil
	local on = r ~= nil and r == s.me and r.place == 0 and not r.out and r.state ~= "splash"
	local gy, p
	if on then
		p = s.poses[r.idx]:hipAt(al)
		local _, _, y = race:groundBelow(create(p.x, r.pos.y - 0.5, p.z), 14, race:nearSeg(r.L.i))
		gy = y
	end
	Burst.a += ((if gy then 1 else 0) - Burst.a) * (1 - math.exp(-dt * 12))
	local a = Burst.a
	local T = if a < 0.05 then 1 else 1 - a
	if gy then
		local h = clamp((r.pos.y - 0.9 - gy) / 3, 0, 1)
		Burst.y = if r.grounded and Burst.y and math.abs(gy - Burst.y) < 0.6 then Burst.y + (gy - Burst.y) * 0.5 else gy
		local n = if r.grounded then r.groundN else create(0, 1, 0)
		Burst.n = Burst.n:Lerp(Vector3.new(n.x, n.y, n.z), 0.3).Unit
		Burst.h = h
		local up = Burst.n
		local x = up:Cross(Vector3.zAxis).Unit
		Burst.cf = CFrame.fromMatrix(W.pos(create(p.x, Burst.y + 0.035, p.z)), x, up)
	end
	if Burst.cf then
		local R = 2.64 * (1 + 0.25 * Burst.h)
		for i, q in ring do
			local b = Burst.cf * CFrame.Angles(0, i / 8 * pi * 2 + race.t * 0.2, 0) * CFrame.new(R, 0, 0)
			W.move(q[1], b)
			W.move(q[2], b * CFrame.new(0, 0.02, 0))
			if q.T ~= T then q[1].Transparency, q[2].Transparency = 0.45 + 0.55 * T, T end
			q.T = T
		end
		local dT = if on and Burst.h > 0.08 then T else 1
		if Burst.dT ~= dT then dot.Transparency = dT end
		Burst.dT = dT
		W.move(dot, Burst.cf * CFrame.Angles(0, 0, pi / 2))
	end
	-- 시상식 밤하늘
	if s.fw then
		s.fw -= dt
		if s.fw <= 0 then
			s.fw = 0.45 + rnd() * 0.7
			local g = race.course.goal
			local st = g.stand or { 0, 0, g.L - 5 }
			local b = g:toWorld((rnd() - 0.5) * 52, 0, 46 + rnd() * 26)
			Burst.rocket(create(b.x, g.o.y + 6, b.z), 15 + rnd() * 12, 10 + rnd() * 5)
			Audio.firework(rockets[#rockets].up)
			if s.fn % 5 == 0 then for k = -1, 1, 2 do Fx.confetti(g:toWorld(k * 3.4, st[2] + 1.2, st[3] - 1), g.o.y + st[2]) end end
			s.fn += 1
		end
	end
end
function Burst.rocket(p, h, r)
	local hue = rnd()
	table.insert(rockets, { p = p, h = h, r = r, t = 0, up = 0.9 + rnd() * 0.3, ring = rnd() < 0.35, a = Color3.fromHSV(hue, 0.75, 1), b = Color3.fromHSV((hue + 0.12) % 1, 0.6, 1) })
end
return Burst
