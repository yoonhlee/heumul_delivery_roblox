--!nonstrict
-- 배달왕의 왕관: 시상식에서 하늘에서 떨어져 우승자 머리에 얹힌다
local Cl = script.Parent.Parent
local W = require(Cl.view.W)
local K = require(script.Parent.Kit)
local create = vector.create
local sin, cos, pi, abs, sqrt, max = math.sin, math.cos, math.pi, math.abs, math.sqrt, math.max
local Crown = {}
local N, R = 5, 0.215
local function top(a) local f = abs((a / (2 * pi) * N) % 1 - 0.5) * 2 return 0.085 + 0.135 * f ^ 1.35 end
local function rad(h) return R + 0.10 * h + 0.55 * h * h end
local proto
local function build()
	if proto then return proto end
	local k = K.new()
	local GOLD = K.C("#ffc21a")
	k:pen("gold")
	for _, d in { 0.011, -0.011 } do
		k:grid(80, 5, function(i, j)
			local a = i / 80 * 2 * pi
			local h = top(a) * j / 5
			local r = rad(h) + d
			local c, s, sl = cos(a), sin(a), 0.10 + 1.1 * h
			return create(c * r, h, s * r), vector.normalize(create(c, -sl, s)) * (if d > 0 then 1 else -1), GOLD
		end)
	end
	k:grid(80, 3, function(i, j)
		local a, t = i / 80 * 2 * pi, pi * j / 3
		local h = top(a)
		local r = rad(h) + 0.011 * cos(t)
		return create(cos(a) * r, h + 0.011 * sin(t), sin(a) * r), create(cos(a) * cos(t), sin(t), sin(a) * cos(t)), GOLD
	end)
	for _, q in { { 0.004, 0.017 }, { 0.066, 0.012 } } do
		local y, r = q[1], q[2]
		local o = rad(y) + 0.004
		k:grid(56, 8, function(i, j)
			local a, t = i / 56 * 2 * pi, j / 8 * 2 * pi
			local w = o + r * cos(t)
			return create(cos(a) * w, y + r * sin(t), sin(a) * w), create(cos(a) * cos(t), sin(t), sin(a) * cos(t)), GOLD
		end)
	end
	for i = 0, N - 1 do
		local a = i / N * 2 * pi
		local h = top(a)
		local r = rad(h)
		k:at(CFrame.new(cos(a) * r, h + 0.026, sin(a) * r), function() k:ball(0.030, 12, GOLD) end)
	end
	k:pen("vinyl")
	for i = 0, N * 2 - 1 do
		local a = i / (N * 2) * 2 * pi
		local r = rad(0.036) + 0.014
		k:at(CFrame.new(cos(a) * r, 0.036, sin(a) * r), function() k:ball(if i % 2 == 0 then 0.023 else 0.017, 10, K.C(if i % 2 == 0 then "#e0142c" else "#1c6cff")) end)
	end
	k:pen("foam")
	local rows = {}
	for i = 0, 7 do local t = pi / 2 * i / 7 rows[i + 1] = { max(0.0005, 0.205 * cos(t)), 0.02 + 0.115 * sin(t) } end
	k:lathe(rows, 28, K.C("#b3122b"))
	proto = k:bake("Crown")
	return proto
end
function Crown.make(model)
	local ok, list = pcall(build)
	local out = {}
	if ok and list then
		for i, q in list do
			local p = q[1]:Clone()
			p.Parent = model
			out[i] = { p, q[2] }
		end
	else
		for i = 0, N - 1 do out[i + 1] = { W.part(model, Vector3.new(0.5, 0.8, 0.14), "#ffc21a"), CFrame.Angles(0, i / N * 2 * pi, 0) * CFrame.new(0, 0.4, 0.9) } end
	end
	return out
end
function Crown.put(c, p, x, y, z)
	local cf = CFrame.fromMatrix(W.pos(p), Vector3.new(x.x, x.y, x.z), Vector3.new(y.x, y.y, y.z), Vector3.new(z.x, z.y, z.z))
	for _, q in c do W.move(q[1], cf * q[2]) end
end
-- t: 시상식이 시작되고 지난 시간. 떨어져서 두 번 통통 튀고 앉는다 → 머리 위 높이
function Crown.drop(t)
	local T0, F = 0.55, 0.42
	local g = 2 * 2.4 / (F * F)
	if t < T0 then return 2.4 end
	local u = t - T0
	if u < F then return 2.4 - g * u * u / 2 end
	u -= F
	for _, h in { 0.20, 0.06 } do
		local d = 2 * sqrt(2 * h / 14)
		if u < d then return sqrt(2 * h * 14) * u - 7 * u * u end
		u -= d
	end
	return 0
end
return Crown
