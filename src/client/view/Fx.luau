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
-- 물결 고리: 군데군데 끊어진 거품 띠와 그 안쪽의 거품 조각. 지름 1 로 빚어 두고 늘여 쓴다
local ripple
local function forge()
	if ripple ~= nil then return end
	ripple = false
	local Mesh = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Mesh)
	local b, up, R = Mesh.new(), create(0, 1, 0), Random.new(5)
	local A, B = hex("#ffffff"), hex("#dff3fb")
	local function at(a, r, c) return b:v(create(cos(a) * r, 0, sin(a) * r), up, c) end
	local N = 72
	for _, q in { { 0.478, 0.022, 0.0 }, { 0.36, 0.014, 4.0 } } do
		local I = {}
		for i = 0, N do
			local a = i % N / N * 2 * pi
			local w = q[2] * clamp(0.95 + 2.6 * math.noise(cos(a) * 2.3 + q[3], sin(a) * 2.3, 1.7), 0, 1.7)
			local r = q[1] + 0.018 * math.noise(cos(a) * 3.1, sin(a) * 3.1 + q[3], 6.1)
			I[i] = { at(a, r - w, B), at(a, r + w * 0.7, A), w }
		end
		for i = 0, N - 1 do
			local u, v = I[i], I[i + 1]
			if u[3] + v[3] > 0.004 then b:quad(u[1], v[1], v[2], u[2]) end
		end
	end
	for _ = 1, 70 do
		local a, r, l, w = R:NextNumber() * 2 * pi, 0.12 + 0.32 * math.sqrt(R:NextNumber()), R:NextNumber(0.006, 0.02), R:NextNumber(0.003, 0.008)
		b:quad(at(a - l / r, r, B), at(a, r - w, B), at(a + l / r, r, A), at(a, r + w, A))
	end
	local p = b:bake("물결")
	if p then
		p.Material, p.CastShadow = Enum.Material.SmoothPlastic, false
		ripple = p
	end
end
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
		local r
		if ripple then
			r = ripple:Clone()
			r.CFrame = CFrame.new(0, -400, 0)
			r.Parent = bm
		else r = W.part(bm, Vector3.new(0.06, 1, 1), "#f4fcff", "SmoothPlastic", { shape = "Cylinder", t = 0.5, noshadow = true }) end
		table.insert(rings, { p = r, mesh = ripple and CFrame.Angles(0, rnd() * 6.28, 0) or nil, at = create(p.x, p.y + 0.02 + i * 0.004, p.z), t = -i * 0.22, k = w })
	end
end

function Fx.stop()
	if home then home:Destroy() end
	if bm then bm:Destroy() end
	home, bm, Fx.S = nil, nil, nil
	table.clear(pool)
	table.clear(bits)
	table.clear(free)
	table.clear(rings)
end
function Fx.start(S, m)
	Fx.stop() -- 앞 라운드의 부스러기를 남기지 않는다
	task.spawn(forge)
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
			local u = r.t / 1.3
			if r.mesh then
				r.p.Size = Vector3.new(d, r.p.Size.Y, d)
				r.p.Transparency = math.floor((0.12 + 0.88 * u * u) * 16 + 0.5) / 16
				W.move(r.p, CFrame.new(W.pos(r.at) + Vector3.new(0, 0.16, 0)) * r.mesh)
			else
				r.p.Size = Vector3.new(0.06, d, d)
				r.p.Transparency = 0.72 + 0.28 * u
				W.move(r.p, CFrame.new(W.pos(r.at)) * CFrame.Angles(0, 0, pi / 2))
			end
		else
			W.move(r.p, CFrame.new(0, -400, 0))
		end
	end
end
return Fx
