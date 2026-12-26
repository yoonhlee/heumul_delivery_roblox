--!nonstrict
--!native
-- 놀이에는 끼어들지 않는 동네 살림: 새, 비 오는 골목을 오가는 우산 쓴 흐물이와 오토바이, 노점의 김, 깜빡이는 네온.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Mesh = require(Shared.Mesh)
local W, Fx, Prop = require(script.Parent.W), require(script.Parent.Fx), require(script.Parent.Prop)
local create, sin, cos, pi, clamp, abs, max, floor = vector.create, math.sin, math.cos, math.pi, math.clamp, math.abs, math.max, math.floor
local hex, ns, norm, cross = Color3.fromHex, Fx.ns, vector.normalize, vector.cross
local Life = {}
local function sst(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local cache = {}
local function forge(key, f)
	if cache[key] == nil then cache[key] = f():bake(key) or false end
	return cache[key] and cache[key]:Clone() or nil
end

-- ── 새 ── 원을 그리며 날다가 가끔 날개를 편 채 미끄러진다. L: 가운데 x y z, 반지름 r, 빠르기 v, 엇갈림 p, 크기 s (스터드)
local BIRD = {
	gull = { body = "#fbfbf7", bill = "#f2a516", tip = "#3a3d44", wing = "#c9d2da", beat = 9, w = 0.15 },
	hawk = { body = "#6b4430", bill = "#e0a63a", tip = "#2a1a14", wing = "#8c5a3c", beat = 5, w = 0.24 },
}
function Life.birds(par, kind, L)
	local K = BIRD[kind]
	local body = forge(kind, function()
		local b = Mesh.new()
		local c, bill = hex(K.body), hex(K.bill)
		b:tube({ create(0, 0, 0.36), create(0, 0.01, 0.30), create(0, 0.02, 0.24), create(0, 0.03, 0.05), create(0, 0.01, -0.2), create(0, 0, -0.42) }, { 0.012, 0.03, 0.07, 0.10, 0.07, 0.03 }, 10, function(k) return if k <= 2 then bill else c end)
		return b
	end)
	local wing = forge(kind .. "날개", function()
		local b = Mesh.new()
		local N = 8
		for i = 0, N do
			local u = i / N
			local x, w = u * 0.95, K.w * (1 - 0.75 * u ^ 1.6)
			local z, c = 0.04 - 0.20 * u * u + 0.10 * sin(u * pi), if u > 0.82 then hex(K.tip) else hex(K.body):Lerp(hex(K.wing), u * 0.8)
			for _, s in { 1, -1 } do b:v(create(x, 0.02 + 0.05 * sin(u * pi), z + w * s * 0.6), create(0, 1, 0), c) end
		end
		for i = 0, N - 1 do
			local a = i * 2 + 1
			b:quad(a, a + 1, a + 3, a + 2)
			b:quad(a, a + 2, a + 3, a + 1)
		end
		return b
	end)
	if not body or not wing then return nil end
	local B = {}
	for i, q in L do
		local bb, l, r = body:Clone(), wing:Clone(), wing:Clone()
		for _, p in { bb, l, r } do
			p.CastShadow, p.Material, p.Parent = false, Enum.Material.SmoothPlastic, par
			p.Size *= q.s
		end
		B[i] = { q = q, b = bb, l = l, r = r, ob = CFrame.new(body:GetAttribute("Off") * q.s), ow = CFrame.new(wing:GetAttribute("Off") * q.s), dir = if i % 2 == 0 then -1 else 1 }
	end
	return function(t)
		for _, o in B do
			local q, dir = o.q, o.dir
			local a = q.p + t * q.v * dir
			local pos = Vector3.new(q.x + cos(a) * q.r, q.y + 5 * sin(t * 0.5 + q.p), q.z + sin(a) * q.r * 0.8)
			local v = Vector3.new(-sin(a), 0.05 * cos(t * 0.5 + q.p), cos(a) * 0.8) * dir
			local at = CFrame.lookAt(pos, pos - v) * CFrame.Angles(0, 0, -0.32 * dir)
			local f = 0.18 + 0.62 * sin(t * K.beat + q.p) * sst(-0.2, 0.5, sin(t * 0.7 + q.p * 3))
			W.move(o.b, at * o.ob)
			W.move(o.r, at * CFrame.new(0.11 * q.s, 0.07 * q.s, 0) * CFrame.Angles(0, 0, f) * o.ow)
			W.move(o.l, at * CFrame.new(-0.11 * q.s, 0.07 * q.s, 0) * CFrame.Angles(0, pi, 0) * CFrame.Angles(0, 0, f) * o.ow)
		end
	end
end

-- ── 우산 쓴 행인 ── 앞은 -Z, 단위 미터
local function lathe(b, x, y, z, P, seg, c)
	local base = #b.p
	for i, q in P do
		local a, d = P[max(1, i - 1)], P[math.min(#P, i + 1)]
		local tx, ty = d[1] - a[1], d[2] - a[2]
		for k = 0, seg - 1 do
			local th = k / seg * 2 * pi
			b:v(create(x + sin(th) * q[1], y + q[2], z + cos(th) * q[1]), norm(create(sin(th) * ty, -tx, cos(th) * ty) + create(0, 1e-5, 0)), if type(c) == "function" then c(i) else c)
		end
	end
	for i = 0, #P - 2 do
		for k = 0, seg - 1 do
			local q, w = base + i * seg + k + 1, base + i * seg + (k + 1) % seg + 1
			b:quad(q, w, w + seg, q + seg)
		end
	end
end
local PEOPLE = { "#ff6a4a", "#3a9bff", "#ffc23a", "#8a62ff", "#46c98a", "#ff7ab0" }
local SHADE = { { "#e8f2f6", "#b9d4e0" }, { "#d8342a", "#f4ead6" }, { "#2f62b8", "#f0c23a" }, { "#1f8a78", "#f4ead6" }, { "#f2b52c", "#f7ecd0" }, { "#8a3fa8", "#f1d6ea" } }
local function person(i)
	return forge("행인" .. i, function()
		local b, c = Mesh.new(), hex(PEOPLE[i % 6 + 1])
		local lite, dark = c:Lerp(Color3.new(1, 1, 1), 0.35), c:Lerp(Color3.new(0.08, 0.04, 0.10), 0.35)
		lathe(b, 0, 0.16, 0, { { 0.001, 0 }, { 0.24, 0.03 }, { 0.31, 0.16 }, { 0.30, 0.36 }, { 0.26, 0.54 }, { 0.28, 0.74 }, { 0.30, 0.90 }, { 0.25, 1.06 }, { 0.14, 1.16 }, { 0.001, 1.19 } }, 18, function(k) return dark:Lerp(lite, (k - 1) / 9) end)
		for _, s in { -1, 1 } do lathe(b, s * 0.10, 1.00, -0.275, { { 0.001, -0.045 }, { 0.026, -0.02 }, { 0.026, 0.02 }, { 0.001, 0.045 } }, 8, hex("#17181c")) end
		-- 손과 우산대, 우산
		b:tube({ create(0.26, 0.86, -0.06), create(0.33, 0.94, -0.18), create(0.24, 1.10, -0.24) }, { 0.055, 0.055, 0.06 }, 8, lite)
		b:tube({ create(0.22, 0.98, -0.24), create(0.12, 2.0, -0.12) }, 0.018, 6, hex("#c8ccd0"))
		local A, n, r, top = SHADE[(i * 5 + 1) % 6 + 1], 8, 0.76, create(0.11, 2.0, -0.11)
		for k = 0, n - 1 do
			local col = hex(A[k % 2 + 1])
			local function P(q, u) -- 살대 사이로 천이 살짝 처진다
				local sag = 1 - 0.05 * sin((q * n) % 1 * pi) * u
				local a = q * 2 * pi
				return top + create(cos(a) * r * u * sag, -r * 0.36 * u ^ 1.5, sin(a) * r * u * sag)
			end
			local base, M, N = #b.p, 4, 4
			for x = 0, M do
				for y = 0, N do
					local q, u = (k + x / M) / n, 0.02 + 0.98 * y / N
					local a = q * 2 * pi
					local nn = norm(create(cos(a) * 0.55 * u, 1, sin(a) * 0.55 * u))
					b:v(P(q, u), nn, col:Lerp(Color3.new(0, 0, 0), 0.10 * u))
				end
			end
			for x = 0, M - 1 do
				for y = 0, N - 1 do
					local q = base + x * (N + 1) + y + 1
					b:quad(q, q + N + 1, q + N + 2, q + 1)
					b:quad(q, q + 1, q + N + 2, q + N + 1)
				end
			end
		end
		b:tube({ top, top + create(-0.012, 0.10, 0.012) }, { 0.02, 0.008 }, 6, hex("#c8ccd0"))
		return b
	end)
end
local function boot()
	return forge("장화", function()
		local b = Mesh.new()
		lathe(b, 0, 0, 0, { { 0.001, 0 }, { 0.11, 0.01 }, { 0.12, 0.06 }, { 0.085, 0.16 }, { 0.08, 0.26 }, { 0.001, 0.27 } }, 10, hex("#e8b32c"))
		return b
	end)
end

-- ── 네온 골목 ──
local START = {}
local function flicker(ticks) -- 낡은 간판: 대부분 켜져 있다가 가끔 파르르 떤다
	local S = {}
	local function add(p)
		local g = p:FindFirstChildWhichIsA("SurfaceGui")
		if g then S[p] = { g = g, k = p:GetAttribute("Seed") or 1, b = g.Brightness, on = true } end
	end
	for _, p in CollectionService:GetTagged("Flicker") do add(p) end
	local A, R = CollectionService:GetInstanceAddedSignal("Flicker"):Connect(add), CollectionService:GetInstanceRemovedSignal("Flicker"):Connect(function(p) S[p] = nil end)
	table.insert(ticks, function(t)
		for _, q in S do
			local k = q.k * 5
			local on = not (sin(t * 0.71 + k) > 0.55 and sin(t * 23 + k * 3) * sin(t * 9.1 + k * 2) > 0.18)
			if on ~= q.on then
				q.on = on
				q.g.Brightness = if on then q.b else q.b * 0.22
			end
		end
	end)
	return function()
		A:Disconnect()
		R:Disconnect()
		for _, q in S do q.g.Brightness = q.b end
	end
end
local function steam(m, L)
	local M = L.market
	local cuts = { M.z1 }
	for _, v in M.belts do
		table.insert(cuts, v.z + v.w / 2)
		table.insert(cuts, v.z - v.w / 2)
	end
	table.insert(cuts, M.z0)
	local i = 0
	for k = 1, #cuts - 1 do
		local z0, z1 = cuts[k], cuts[k + 1]
		local belt = nil
		for _, v in M.belts do if abs(v.z - (z0 + z1) / 2) < 0.1 then belt = v end end
		for _, sd in { -1, 1 } do
			if belt and sd ~= -belt.dir then continue end
			local menu = i % 6 -- 떡볶이, 왕만두, 어묵에서 김이 오른다
			i += 1
			if menu ~= 0 and menu ~= 1 and menu ~= 3 then continue end
			for _, e in if menu == 1 then { -0.27, 0, 0.27 } else { -0.15, 0.15 } do
				local p = W.part(m, Vector3.new(1, 0.1, 1), "#ffffff", nil, { t = 1, noshadow = true, cf = CFrame.new(W.pos(create(sd * 3.15, 13.4, (z0 + z1) / 2 + e * abs(z1 - z0)))) })
				Fx.emitter(p, { Enabled = true, Rate = 5, Lifetime = NumberRange.new(1.5, 2.1), EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(2, 3.4), SpreadAngle = Vector2.new(14, 14), Drag = 0.4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), Size = ns({ 0, 0.7, 0.1 }, { 1, 2.7, 0.5 }), Transparency = ns({ 0, 1 }, { 0.15, 0.80 }, { 0.5, 0.88 }, { 1, 1 }), Color = ColorSequence.new(hex("#ffe4c8")), LightInfluence = 0.7 })
			end
		end
	end
end
function START.neon(m, ticks, L)
	local ST = L.street
	steam(m, L)
	local list = {}
	for i, q in { { 8.5, 21, -33.6, 0.9, 0 }, { 9, 24, -38.7, 1.1, 5 }, { 10, 33, -31.9, 1.0, 12 }, { 22.5, 35.5, -39.6, 0.85, 3 }, { 24, 35, -31.4, 1.15, 9 }, { 42.5, 56, -39.8, 1.0, 2 }, { 43, 52, -31.6, 0.9, 11 } } do
		local b, f1, f2 = person(i - 1), boot(), boot()
		if not b or not f1 then break end
		for _, p in { b, f1, f2 } do p.Material, p.Parent = Enum.Material.SmoothPlastic, m end
		list[i] = { x0 = q[1], x1 = q[2], z = q[3], v = q[4], p = q[5], b = b, f = { f1, f2 } }
	end
	table.insert(ticks, function(t)
		for _, o in list do -- 끝까지 걸어갔다가 돌아온다
			local T1, tw = (o.x1 - o.x0) / o.v, 1.2
			local p = (t + o.p) % (2 * T1 + 2 * tw)
			local x, yaw, mv = o.x0, 0, 1
			if p < T1 then
				x = o.x0 + p * o.v
			elseif p < T1 + tw then
				x, yaw, mv = o.x1, pi * sst(0, 1, (p - T1) / tw), 0.3
			elseif p < 2 * T1 + tw then
				x, yaw = o.x1 - (p - T1 - tw) * o.v, pi
			else
				yaw, mv = pi * (1 + sst(0, 1, (p - 2 * T1 - tw) / tw)), 0.3
			end
			local ph = (t + o.p) * o.v * 4.2
			local at = CFrame.new(W.pos(create(x, ST, o.z))) * CFrame.Angles(0, -pi / 2 - yaw, 0)
			W.move(o.b, at * CFrame.new(0, abs(sin(ph)) * 0.2 * mv, 0) * CFrame.Angles(0, 0, sin(ph) * 0.07 * mv) * CFrame.new(o.b:GetAttribute("Off")))
			for i, q in o.f do
				local a = ph + i * pi
				W.move(q, at * CFrame.new((i * 2 - 3) * 0.52, max(0, sin(a)) * 0.4 * mv, -cos(a) * 0.64 * mv) * CFrame.new(q:GetAttribute("Off")))
			end
		end
	end)
	-- 큰길을 지나가는 배달 오토바이
	local g = Instance.new("Model")
	g.Name = "Passerby"
	local bike, cap = Prop.build("bike0", g), Prop.build("helmet0", g)
	local who = Prop.solid("rider", g, { tint = hex("#ff9a3c"), refl = 0.06, keep = true })
	local lamp = W.part(g, Vector3.new(0.2, 0.2, 0.2), "#ffffff", nil, { t = 1, noshadow = true })
	bike:add(lamp, CFrame.new(0, 4, 2.4) * CFrame.Angles(0.2, pi, 0))
	local s = Instance.new("SpotLight")
	s.Face, s.Angle, s.Range, s.Color, s.Brightness = Enum.NormalId.Front, 60, 40, hex("#ffdf9e"), 3
	s.Parent = lamp
	table.insert(ticks, function(t)
		local x0, x1, v = -6, 74, 7.5
		local T1 = (x1 - x0) / v
		local p = (t + 3) % (T1 + 4)
		local on = p < T1
		if on ~= (g.Parent ~= nil) then g.Parent = if on then m else nil end
		if on then
			local cf = CFrame.new(W.pos(create(x0 + p * v, ST + sin(t * 31) * 0.008, -40.5))) * CFrame.Angles(0, pi / 2, 0)
			bike:move(cf)
			cap:move(cf)
			who:move(cf)
		end
	end)
	return flicker(ticks)
end
function START.hill(m, ticks)
	local B = {}
	for i = 1, 5 do B[i] = { x = W.O.X + 120 + i * 40, y = 105 + i * 11, z = W.O.Z - 130 - i * 28, r = 70 + i * 20, v = 0.17 - i * 0.012, p = i * 2.2, s = 1.5 } end
	local f = Life.birds(m, "gull", B)
	if f then table.insert(ticks, f) end
end
function START.canyon(m, ticks)
	local B = {}
	for i = 1, 3 do B[i] = { x = W.O.X + 60 + i * 70, y = 118 + i * 16, z = W.O.Z - 120 - i * 30, r = 62 + i * 22, v = 0.13 - i * 0.012, p = i * 2.4, s = 2.6 } end
	local f = Life.birds(m, "hawk", B)
	if f then table.insert(ticks, f) end
end

function Life.start(map, m, L)
	Life.stop()
	local me = { t = 0, ticks = {} }
	Life.now = me
	if START[map] then
		task.spawn(function()
			local f = START[map](m, me.ticks, L)
			if Life.now == me then me.free = f elseif f then f() end
		end)
	end
end
function Life.stop()
	local q = Life.now
	Life.now = nil
	if q and q.free then q.free() end
end
function Life.step(dt)
	local q = Life.now
	if not q then return end
	q.t += dt
	for _, f in q.ticks do f(q.t) end
end
return Life
