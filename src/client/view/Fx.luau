--!nonstrict
--!native
-- 튀는 것들: 먼지, 물방울, 반짝이, 색종이, 돌 부스러기, 물기둥
local W = require(script.Parent.W)
local create, cos, sin, pi, clamp = vector.create, math.cos, math.sin, math.pi, math.clamp
local hex = Color3.fromHex
local Fx = {}
local SMOKE, SPARK = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local function ns(...)
	local L = {}
	for _, q in { ... } do table.insert(L, NumberSequenceKeypoint.new(q[1], q[2], q[3] or 0)) end
	return NumberSequence.new(L)
end
Fx.ns = ns
function Fx.emitter(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Enabled, e.Texture = false, SMOKE
	for k, v in o do (e :: any)[k] = v end
	e.Parent = parent
	return e
end
Fx.SMOKE, Fx.SPARK = SMOKE, SPARK
local KIND = {
	dust = { Texture = SMOKE, Lifetime = NumberRange.new(0.45, 0.85), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(80, 80), Drag = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Size = ns({ 0, 0.5, 0.2 }, { 1, 2.8, 0.6 }), Transparency = ns({ 0, 0.45 }, { 1, 1 }), LightInfluence = 1 },
	drops = { Texture = "rbxasset://textures/particles/fire_sparks_main.dds", Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -48, 0), Drag = 0.4, Size = ns({ 0, 0.42, 0.14 }, { 1, 0.1 }), Transparency = ns({ 0, 0 }, { 0.8, 0.1 }, { 1, 1 }), LightInfluence = 1, LightEmission = 0.2 },
	spark = { Texture = SPARK, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(4, 13), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -8, 0), Drag = 1.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = ns({ 0, 1.2, 0.4 }, { 1, 0 }), Transparency = ns({ 0, 0 }, { 1, 0.6 }), LightEmission = 0.9, LightInfluence = 0 },
	mist = { Texture = SMOKE, Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(4, 11), SpreadAngle = Vector2.new(55, 55), Drag = 1.6, Rotation = NumberRange.new(0, 360), Size = ns({ 0, 1.6 }, { 1, 6.5 }), Transparency = ns({ 0, 0.72 }, { 1, 1 }), LightInfluence = 1 },
}
-- 한 번 터지는 입자
local pool = {}
local home
function Fx.burst(kind: string, p: vector, n: number, color, scale: number?, dir: Vector3?)
	if not home then return end
	local L = pool[kind]
	if not L then
		L = { i = 0 }
		pool[kind] = L
	end
	L.i = L.i % 10 + 1
	local q = L[L.i]
	if not q or not q.a.Parent then
		local a = Instance.new("Attachment")
		a.Parent = home
		q = { a = a, e = Fx.emitter(a, KIND[kind]), k = 1 }
		L[L.i] = q
	end
	local k = scale or 1
	if k ~= q.k then
		q.k = k
		local T = KIND[kind]
		local S = {}
		for i, w in T.Size.Keypoints do S[i] = NumberSequenceKeypoint.new(w.Time, w.Value * k, w.Envelope * k) end
		q.e.Size = NumberSequence.new(S)
		q.e.Speed = NumberRange.new(T.Speed.Min * k, T.Speed.Max * k)
	end
	q.a.WorldCFrame = if dir then CFrame.fromMatrix(W.pos(p), Vector3.xAxis, dir) else CFrame.new(W.pos(p))
	q.e.Color = ColorSequence.new(if typeof(color) == "Color3" then color else hex(color or "#dccbb0"))
	q.e:Emit(math.ceil(n))
end
-- 진짜로 날아다니는 작은 조각 (색종이, 사기 부스러기, 물방울)
local bits, free, bm = {}, {}, nil
local MAX = 170
function Fx.bit(p: vector, v: vector, size: Vector3, color, o)
	if #bits >= MAX or not bm then return end
	local q = table.remove(free)
	if not q then q = W.part(bm, size, "#ffffff", nil, { noshadow = true }) end
	q.Size, q.Color, q.Material, q.Transparency, q.Shape = size, if typeof(color) == "Color3" then color else hex(color), Enum.Material[o.mat or "SmoothPlastic"], o.t or 0, if o.ball then Enum.PartType.Ball elseif o.wedge then Enum.PartType.Wedge else Enum.PartType.Block
	table.insert(bits, { p = q, at = p, v = v, g = o.g or 13, drag = o.drag or 0.3, life = o.life or 1, t = 0, w = o.w or 8, r = math.random() * 6, ax = CFrame.Angles(math.random() * 6, math.random() * 6, 0), wob = o.wob or 0, floor = o.floor or -99, size = size })
end
local function stepBits(dt)
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		if b.t >= b.life then
			W.move(b.p, CFrame.new(0, -400, 0))
			table.insert(free, b.p)
			bits[i] = bits[#bits]
			bits[#bits] = nil
			continue
		end
		b.v = (b.v - create(0, b.g * dt, 0)) * math.exp(-b.drag * dt)
		b.at += b.v * dt
		if b.wob > 0 then b.at += create(sin(b.t * 7 + b.r) * b.wob * dt, 0, cos(b.t * 6 + b.r) * b.wob * dt) end
		if b.at.y < b.floor then
			b.at = create(b.at.x, b.floor, b.at.z)
			b.v, b.w, b.wob = vector.zero, 0, 0
			b.ax = CFrame.identity
		else
			b.r += b.w * dt
		end
		if b.life - b.t < 0.25 then b.p.Size = b.size * math.max(0.05, (b.life - b.t) / 0.25) end
		W.move(b.p, CFrame.new(W.pos(b.at)) * b.ax * CFrame.Angles(if b.w == 0 then 0 else b.r, 0, if b.w == 0 then 0 else b.r * 0.4))
	end
end
local rnd = math.random
function Fx.chips(p: vector, n: number, k: number?, color)
	k = k or 1
	for _ = 1, n do
		local a, s = rnd() * 6.28, (0.8 + rnd() * 2) * k
		Fx.bit(p, create(cos(a) * s, 1.2 + rnd() * 2.4 * k, sin(a) * s), Vector3.new(0.14 + rnd() * 0.16, 0.08, 0.12 + rnd() * 0.18), color or "#fbf3e6", { life = 0.7 + rnd() * 0.7, w = 14 })
	end
end
local CONF = { "#ff4d4d", "#ffbf26", "#3fbf73", "#338cff", "#f280d9" }
function Fx.confetti(p: vector, floor: number)
	for i = 1, 120 do
		local a, s = rnd() * 6.28, 0.6 + rnd() * 2.6
		Fx.bit(p, create(cos(a) * s - 1.5, 5 + rnd() * 4, sin(a) * s), Vector3.new(0.42, 0.04, 0.26), CONF[i % 5 + 1], { g = 4.6, drag = 1.1, life = 3 + rnd() * 1.4, w = 5 + rnd() * 8, wob = 0.8, floor = floor + 0.02 })
	end
end
-- 물기둥 + 퍼지는 물결
local rings = {}
function Fx.splash(p: vector, k: number)
	local w = math.sqrt(k)
	for i = 1, math.ceil(58 * k) do
		local a, s = rnd() * 6.28, (1.6 + rnd() * 2.6) * w
		local mid = i % 3 == 0
		if mid then s *= 0.35 end
		local d = 0.10 + rnd() * rnd() * 0.42
		Fx.bit(create(p.x + cos(a) * 0.8 * w, p.y + 0.15, p.z + sin(a) * 0.8 * w), create(cos(a) * s, (if mid then 5 + rnd() * 5.5 else 3.2 + rnd() * 4.6) * w, sin(a) * s), Vector3.one * d * 2, "#eefaff", { g = 11, drag = 0.2, life = 0.8 + rnd() * 0.7, ball = true, t = 0.15, floor = -99 })
	end
	Fx.burst("mist", create(p.x, p.y + 0.3, p.z), 16 * k, "#f2fbff", 1.1 * w)
	for i = 0, 2 do
		local r = W.part(bm, Vector3.new(0.06, 1, 1), "#f4fcff", "SmoothPlastic", { shape = "Cylinder", t = 0.5, noshadow = true })
		table.insert(rings, { p = r, at = create(p.x, p.y + 0.02 + i * 0.004, p.z), t = -i * 0.22, k = w })
	end
end

function Fx.start(S, m)
	home = Instance.new("Part")
	home.Name, home.Anchored, home.CanCollide, home.CanQuery, home.CanTouch, home.Transparency, home.Size = "Fx", true, false, false, false, 1, Vector3.one
	home.CFrame = CFrame.new(W.O)
	home.Parent = m
	bm = Instance.new("Model")
	bm.Name = "Bits"
	bm.Parent = m
	table.clear(pool)
	table.clear(bits)
	table.clear(free)
	table.clear(rings)
	Fx.S = S
end
function Fx.stop()
	home, bm, Fx.S = nil, nil, nil
	table.clear(pool)
	table.clear(bits)
	table.clear(free)
	table.clear(rings)
end
local function tone(S, i)
	local w = S.info.who[i]
	local k = w and require(game:GetService("ReplicatedStorage").Shared.Skins).byId[w.skin]
	return hex(if k then k.color else "#ff6a5a")
end
function Fx.event(e, S)
	local g, t = S.g, e.t
	local p = e.p and g:byIdx(e.p)
	local foot = p and create(p.pos.x, p.pos.y - 0.86, p.pos.z)
	if t == "step" and p then
		if math.random() < 0.6 then Fx.burst("drops", foot, 1, tone(S, e.p), 0.55) end
		if S.info.map == "snow" or S.info.map == "canyon" then Fx.burst("dust", foot, 1, if S.info.map == "snow" then "#ffffff" else "#e8b98a", 0.5) end
	elseif t == "land" and p then
		if e.v > 2 then Fx.burst("dust", foot, 5, nil, clamp(e.v / 6, 0.5, 1.3)) end
	elseif t == "grab" then
		Fx.burst("drops", e.pos, 4, tone(S, e.p), 0.6)
	elseif t == "release" and e.why == "slip" then
		Fx.burst("drops", e.pos, 12, tone(S, e.p), 1.1)
	elseif t == "hit" then
		if e.v > 1.7 then Fx.burst("dust", e.pos, 5, nil, clamp(e.v / 5, 0.5, 1.4)) end
		if e.v > 3.4 then S.cam:shake(clamp(e.v * 0.035, 0, 0.3)) end
	elseif t == "crack" then
		Fx.burst("dust", e.pos, 6, "#f8f2ea", 0.8)
		Fx.chips(e.pos, clamp(e.dmg / 5, 2, 10))
	elseif t == "heave" and p then
		Fx.burst("dust", foot, 3, nil, 0.6)
	elseif t == "flop" and S.cv and S.cv.at then
		Fx.burst("dust", S.cv.at, 6)
	elseif t == "bonk" or t == "doorHit" then
		if p then Fx.burst("spark", p.pos, 8, "#ffe680") end
		S.cam:shake(0.3)
	elseif t == "respawn" and p then
		Fx.burst("spark", p.pos, 14, "#b3e6ff")
	elseif t == "late" then
		Fx.burst("drops", e.pos, 16, tone(S, e.p), 1.4)
	elseif t == "pad" then
		Fx.burst("spark", create(g.pad.x, g.pad.y + 0.4, g.pad.z), 14, "#ffc740")
	elseif t == "shatter" and S.cv and S.cv.at then
		local at = S.cv.at + create(0, 0.8, 0)
		Fx.burst("dust", at, 22, "#fbf5ee", 2.2)
		Fx.chips(at, 34, 2.4)
	elseif t == "dip" then
		Fx.splash(e.pos, 0.55)
	elseif t == "splash" then
		Fx.splash(e.pos, 1)
	elseif t == "success" then
		Fx.confetti(create(g.pad.x + 1.3, g.pad.y + 2.1, g.pad.z), g.pad.y)
	elseif t == "crossHit" and e.kind == "ball" then
		Fx.burst("dust", e.pos, 18, "#f7fbff", 2.6)
		Fx.chips(e.pos, 26, 1.7, "#ffffff")
		S.cam:shake(0.5)
	elseif t == "crumble" then
		Fx.burst("dust", e.pos, 14, "#ebb380", 2)
		Fx.chips(e.pos, 12, 1.4, "#c08a60")
		S.cam:shake(0.22)
	elseif t == "crackle" then
		Fx.burst("dust", e.pos, 4, "#ebb380", 0.8)
	elseif t == "stomp" then
		for i = 0, 7 do
			local a = i / 8 * pi * 2
			Fx.burst("dust", e.pos + create(cos(a) * 1.2, 0.15, sin(a) * 1.9), 3, "#ebb380", 1.7)
		end
	end
end
function Fx.render(sdt, dt, S)
	if not bm then return end
	stepBits(math.min(sdt, 1 / 20))
	for i = #rings, 1, -1 do
		local r = rings[i]
		r.t += sdt
		if r.t > 1.3 then
			r.p:Destroy()
			table.remove(rings, i)
		elseif r.t > 0 then
			local d = (1.2 + 9 * (1 - math.exp(-r.t * 1.8))) * r.k * 4
			r.p.Size = Vector3.new(0.06, d, d)
			r.p.Transparency = 0.62 + 0.38 * r.t / 1.3
			W.move(r.p, CFrame.new(W.pos(r.at)) * CFrame.Angles(0, 0, pi / 2))
		else
			W.move(r.p, CFrame.new(0, -400, 0))
		end
	end
	local cv, g = S.cv, S.g
	-- 물건의 성질이 흘리는 것
	if cv and cv.at and not cv.gone and g.phase ~= "receipt" then
		Fx.acc = (Fx.acc or 0) + sdt
		if Fx.acc > 0.09 then
			Fx.acc = 0
			local b, adj = cv.at, cv.adj
			local function near(k) return create((rnd() - 0.5) * k, 0.4 + rnd() * 0.8, (rnd() - 0.5) * k) end
			if adj == "slippery" and rnd() < 0.5 + cv.k then Fx.burst("drops", b + near(0.9), 1, "#ccf2ff", 0.4) end
			if g.combo and g.combo.rare and rnd() < 0.7 then Fx.burst("spark", b + near(1.4), 1, "#ffcc4d", 0.5) end
			if adj == "floaty" and rnd() < 0.7 then Fx.bit(b + near(1.4), create(0, 0.7 + cv.k, 0), Vector3.one * (0.3 + rnd() * 0.3), "#bfe3ff", { g = -0.6, drag = 0.2, life = 0.9, ball = true, t = 0.55 }) end
		end
	end
end
return Fx
