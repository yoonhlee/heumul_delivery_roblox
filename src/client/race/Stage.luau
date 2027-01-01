--!nonstrict
--!native
-- 코스의 겉모습. 부딪히는 몸통마다 어울리는 모양을 입히고, 물 위에 떠 있을 부력 기둥·아치·깃발·풍선 인형을 세운다.
-- 먼저 부딪힘 모양 그대로의 부품을 세워 두고, 구간마다 메시를 구워 차례로 갈아 끼운다. 메시를 못 쓰는 곳에서는 부품이 그대로 남는다.
local Cl = script.Parent.Parent
local W = require(Cl.view.W)
local UI = require(Cl.ui.UI)
local Blocks, K = require(script.Parent.Blocks), require(script.Parent.Kit)
local create, mag, norm, cross = vector.create, vector.magnitude, vector.normalize, vector.cross
local sin, cos, pi, floor, max, min, abs, sqrt, exp, clamp = math.sin, math.cos, math.pi, math.floor, math.max, math.min, math.abs, math.sqrt, math.exp, math.clamp
local A, V3, hex = CFrame.Angles, Vector3.new, Color3.fromHex
local TAU = pi * 2
local WHITE = "#f4f1e8"
local PAL = {
	{ deck = "#f3e8d2", stripe = "#ff9a3f", side = "#ff7434", side2 = "#ffb12e", rail = { "#2472dc", "#f4f0e6" }, acc = "#ffc928", hit = { "#f23a36", "#f7f1e6" }, post = "#2472dc", pad = { "#fff1cf", "#ffb52b" }, belt = { "#39414e", "#ffcf3d" }, disc = { "#ffd55a", "#ff8d3a" }, water = { "#28a9e6", "#54c4f2" } },
	{ deck = "#fbe3d6", stripe = "#ff7c9c", side = "#ee4f7c", side2 = "#ff8a5c", rail = { "#0f9a94", "#fff1e2" }, acc = "#ffd05a", hit = { "#6d3fe0", "#fff1e2" }, post = "#0f9a94", pad = { "#fff0dd", "#ff86a4" }, belt = { "#3a3550", "#ffd05a" }, disc = { "#ffe0a3", "#ff7f8f" }, water = { "#1fb3b0", "#4fd3cb" } },
	{ deck = "#e9e2f8", stripe = "#8b6bff", side = "#6246e0", side2 = "#9a5cf0", rail = { "#ffc42e", "#fffaf0" }, acc = "#ff5b9a", hit = { "#ff4668", "#fffaf0" }, post = "#ffc42e", pad = { "#f5efff", "#8b6bff" }, belt = { "#2f2c48", "#ffc42e" }, disc = { "#cbb8ff", "#8b6bff" }, water = { "#3f6df0", "#6a93ff" } },
}
local Stage = { PAL = PAL }
Stage.__index = Stage

-- ── 글씨 천 ── 얇은 판에 글자를 찍는다 (앞 = 판의 -Z)
local function sign(par, cf, w, h, text, bg, fg, o)
	o = o or {}
	local p = W.part(par, V3(w * 4, h * 4, 0.16), bg, "SmoothPlastic", { t = o.clear and 1 or 0, noshadow = o.clear })
	p.CFrame = cf
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 36, if o.lit then 0 else 1
	g.MaxDistance = 700
	g.Parent = p
	local px = h * 4 * 36
	local t = UI.disp(text, px * (o.k or 0.74), { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromScale(1, 1), TextColor3 = K.C(fg), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false, Parent = g })
	t.Rotation = o.rot or 0
	if o.edge then UI.stroke(t, px * 0.075, K.C(o.edge)) end
	return p
end

-- ── 몸통마다의 모양 ── (제 자리 틀, 미터)
local D = {}
local function edgeStripe(pr, w, l, e0, e1, c) -- 양옆을 따라 가는 줄
	pr:rect(-e1, -l, -e0, l, c)
	pr:rect(e0, -l, e1, l, c)
end
local function seams(pr, w, l)
	for i = -floor(l / 2.4), floor(l / 2.4) do
		pr:rect(-w, i * 2.4 - 0.05, w, i * 2.4 + 0.05, function(c) return K.shade(c, 0.9) end)
	end
end
local function checker(pr, x0, x1, y0, y1, s, a, b)
	local nx, ny = floor((x1 - x0) / s + 0.5), max(1, floor((y1 - y0) / s + 0.5))
	pr:rect(x0, y0, x1, y1, a)
	for j = 0, ny - 1 do
		for i = 0, nx - 1 do
			if (i + j) % 2 == 1 then pr:rect(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, x0 + (x1 - x0) * (i + 1) / nx, y0 + (y1 - y0) * (j + 1) / ny, b) end
		end
	end
end
local function hazard(pr, x0, x1, y0, y1, c, step) -- 비스듬한 줄
	pr:rect(x0, y0, x1, y1, WHITE)
	local h = y1 - y0
	for i = floor(x0 / step) - 1, floor(x1 / step) + 1 do
		local x = i * step
		local function q(a) return clamp(a, x0, x1) end
		if x + step / 2 > x0 and x - h < x1 then pr:paint({ { q(x), y0 }, { q(x + step / 2), y0 }, { q(x + step / 2 - h), y1 }, { q(x - h), y1 } }, c) end
	end
end
function D.floor(k, L, P, b, s)
	local w, l, h2 = L.w, L.l, L.l / 2
	local deck = if L.pat == "pool" then P.water[1] elseif L.pat == "summit" then P.pad[1] else P.deck
	k:mat(w, L.h, l, deck, P.side, function(pr)
		local e = w / 2
		if L.pat == "pool" then
			-- 얕은 물에 어른거리는 빛그물
			for i = 1, floor(w * l / 2.2) do
				local x, y = (math.noise(i * 3.7, 1.3) + 0.5) * w - w / 2, (math.noise(i * 5.1, 7.7) + 0.5) * l - h2
				local a, r = i * 2.4, 0.35 + 0.5 * abs(math.noise(i * 1.9, 4.2))
				pr:paint({ { x - cos(a) * r, y - sin(a) * r }, { x - sin(a) * 0.07, y + cos(a) * 0.07 }, { x + cos(a) * r, y + sin(a) * r }, { x + sin(a) * 0.07, y - cos(a) * 0.07 } }, K.C(P.water[2]):Lerp(Color3.new(1, 1, 1), 0.35))
			end
			return
		elseif L.pat == "summit" then
			checker(pr, -e, e, -h2, h2, 1.35, P.pad[1], P.acc)
			local x, y = e - 0.45, h2 - 0.45
			for _, q in { { -x, -y, x, -y + 0.3 }, { -x, y - 0.3, x, y }, { -x, -y, -x + 0.3, y }, { x - 0.3, -y, x, y } } do pr:rect(q[1], q[2], q[3], q[4], WHITE) end
			return
		end
		if L.ledge then
			for i = -3, 3 do pr:rect(i * 2.4 - 0.04, -h2, i * 2.4 + 0.04, h2, function(c) return K.shade(c, 0.91) end) end
			hazard(pr, -e, e, -h2, -h2 + 0.42, P.hit[1], 0.9)
			return
		end
		edgeStripe(pr, w, l, e - 1.05, e - 0.62, P.stripe)
		if L.pat == "ramp" then
			for i = -floor(h2 / 3.4), floor(h2 / 3.4) do pr:chevron(i * 3.4 + 1.5, e * 0.62, 0.9, K.C(P.deck):Lerp(K.C(P.stripe), 0.85)) end
		elseif L.pat == "bridge" then
			for _, x in { -1, 1 } do
				local a, c = x * (e - 0.62), x * e
				hazard(pr, min(a, c), max(a, c), -h2, h2, P.stripe, 1.1)
			end
		elseif L.pat == "start" then
			local z = 14.6 - 9.5
			checker(pr, -e, e, z - 0.62, z + 0.62, 0.62, WHITE, "#15171f")
			for i = -3, 2 do pr:rect((i + 0.5) * 2.7 - 0.045, -7.6, (i + 0.5) * 2.7 + 0.045, z - 0.62, K.C(P.deck):Lerp(K.C(P.stripe), 0.8)) end
		elseif L.pat == "finish" then
			local z = 9.5 - 12
			pr:rect(-e, z + 0.9, e, h2, K.C(P.deck):Lerp(K.C(P.stripe), 0.9))
			checker(pr, -e, e, z - 0.9, z + 0.9, 0.6, WHITE, "#15171f")
			for j = 0, 4 do
				for i = -3, 3 do
					local x, y = i * 3.2 + (if j % 2 == 1 then 1.6 else 0), z + 1.3 + j * 2.6 + 1.3
					if abs(x) < e - 1.2 and y < h2 - 0.4 then pr:disc(0.22, K.C(P.stripe):Lerp(K.C(WHITE), 0.8), x, y, 18) end
				end
			end
		end
		seams(pr, e, h2)
	end, { seed = b.id })
end
function D.step(k, L, P)
	k:mat(L.w, L.h, L.l, if L.i % 2 == 1 then P.pad[1] else P.deck, if L.i % 2 == 1 then P.side else P.side2, function(pr)
		for i = -3, 3 do pr:rect(i * 2.4 - 0.04, -L.l, i * 2.4 + 0.04, L.l, function(c) return K.shade(c, 0.91) end) end
		hazard(pr, -L.w / 2, L.w / 2, -L.l / 2, -L.l / 2 + 0.42, P.acc, 0.9)
	end)
end
function D.pad(k, L, P)
	k:round(L.r, L.h, P.pad[1], P.side2, P.side, function(pr)
		pr:disc(L.r - 0.75, P.pad[2], 0, 0, 64):disc(L.r - 1.25, P.pad[1], 0, 0, 64):disc(2.55, P.pad[2]):disc(2.33, P.pad[1])
		for i = -1, 1 do pr:chevron(i * 0.95 + 0.72, 0.95, 0.5, P.pad[2]) end
	end, 64)
end
local function wedge(r0, r1, a0, a1, tw) -- 부채꼴 조각들 (안에서 밖으로 휘며)
	local L, n = {}, 6
	for i = 0, n - 1 do
		local p, q = r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n
		local u, v = (tw or 0) * p, (tw or 0) * q
		table.insert(L, { { sin(a0 + u) * p, cos(a0 + u) * p }, { sin(a0 + v) * q, cos(a0 + v) * q }, { sin(a1 + v) * q, cos(a1 + v) * q }, { sin(a1 + u) * p, cos(a1 + u) * p } })
	end
	return L
end
local function pie(pr, n, r, c, tw)
	for i = 0, n - 1 do
		for _, q in wedge(0.5, r + 0.3, i / n * TAU, (i + 0.5) / n * TAU, tw) do pr:paint(q, c) end
	end
end
-- 볼록 다각형만 칠할 수 있어서 테는 네모 조각으로 두른다
local function hoop(pr, r0, r1, c, n)
	n = n or 48
	for i = 0, n - 1 do
		local a, b = i / n * TAU, (i + 1) / n * TAU
		pr:paint({ { cos(a) * r0, sin(a) * r0 }, { cos(a) * r1, sin(a) * r1 }, { cos(b) * r1, sin(b) * r1 }, { cos(b) * r0, sin(b) * r0 } }, c)
	end
end
function D.round(k, L, P)
	k:round(L.r, 0.9, P.deck, P.side, nil, function(pr)
		pie(pr, 8, L.r, P.disc[1])
		hoop(pr, L.r - 0.95, L.r - 0.55, WHITE, 64)
	end, 72)
end
function D.rail(k, L, P)
	local c = if L.c == 2 then { P.water[1], "#f6f6f2" } else P.rail
	k:pen("vinyl")
	k:cap(L.r, L.l, c[1], c[2], { seg = if L.r > 0.45 then 20 else 14 })
end
D.guard = D.rail
function D.belt(k, L, P)
	k:pen("mat")
	k:box(L.w, L.h, L.l, 0.12, P.belt[1])
	k:sheet(K.Print.new({ { -L.w / 2 + 0.02, -L.l / 2 }, { -L.w / 2 + 0.24, -L.l / 2 }, { -L.w / 2 + 0.24, L.l / 2 }, { -L.w / 2 + 0.02, L.l / 2 } }, "#ebb81a"), function(x, z) return create(x, L.h / 2 + 0.02, z) end, create(0, 1, 0))
	k:sheet(K.Print.new({ { L.w / 2 - 0.24, -L.l / 2 }, { L.w / 2 - 0.02, -L.l / 2 }, { L.w / 2 - 0.02, L.l / 2 }, { L.w / 2 - 0.24, L.l / 2 } }, "#ebb81a"), function(x, z) return create(x, L.h / 2 + 0.02, z) end, create(0, 1, 0))
	for e = -1, 1, 2 do
		k:at(CFrame.new(0, L.h / 2 - 0.2, e * (L.l / 2 - 0.03)) * K.ALONG_X, function()
			k:pen("metal")
			k:lathe({ { 0.001, -L.w / 2, 0, -1 }, { 0.17, -L.w / 2, 0, -1 }, { 0.17, -L.w / 2, 1, 0 }, { 0.17, L.w / 2, 1, 0 }, { 0.17, L.w / 2, 0, 1 }, { 0.001, L.w / 2, 0, 1 } }, 14, "#c9cdd2")
		end)
	end
end
function D.wall(k, L, P, b, s, S) -- 세로 튜브를 나란히 세운 공기벽
	local n = floor(L.w / 0.86 + 0.5)
	local r = L.w / n / 2 * 1.1
	k:pen("vinyl")
	for i = 0, n - 1 do
		k:at(CFrame.new((i + 0.5) * (L.w / n) - L.w / 2, 0, 0), function() k:cap(r, L.h - 0.1, if i % 2 == 1 then P.side else P.side2, nil, { seam = 3, seg = 12 }) end)
	end
	k:at(CFrame.new(0, L.h / 2, 0), function() k:capx(0.42, L.w + 0.5, P.rail[1], P.rail[2], { seg = 20 }) end)
	local e = if L.pat == "back" then 1 else -1
	S(CFrame.new(0, -0.05, e * 0.56) * A(0, if e > 0 then pi else 0, 0), if L.pat == "back" then 9.6 else 8.6, 1.5, "흐물배 배달 대회", "#fff8ea", P.rail[1], { k = 0.8 })
end
function D.gate(k, L, P) k:pen("vinyl") k:capx(0.34, 15.2, P.hit[1], P.hit[2], { seam = 0.95, seg = 20 }) end
function D.post(k, L, P)
	k:pen("vinyl")
	k:cap(L.r, L.h, P.post, nil, { seam = 0.8, seg = 16 })
	k:at(CFrame.new(0, L.h / 2 + 0.12, 0), function() k:ball(0.2, 14, P.acc) end)
end
function D.stack(k, L, P, b, s, S)
	local seed = L.seed + 3
	local function R() seed += 1 return (sin(seed * 12.9898) * 43758.5453) % 1 end
	local nx, ny = 3, 4
	local bw, bh = L.w / nx, L.h / ny
	for j = 0, ny - 1 do
		for i = 0, nx - 1 do
			k:at(CFrame.new((i - 1) * bw + (R() - 0.5) * 0.035, (j + 0.5) * bh - L.h / 2, (R() - 0.5) * 0.07) * A(0, (R() - 0.5) * 0.07 + (if R() < 0.5 then pi else 0), 0), function()
				k:parcel(bw - 0.02, bh - 0.008, L.l, L.seed + j * 7 + i * 3, (if j == ny - 1 then "y" else "") .. (if i ~= 1 then "x" else ""))
			end)
		end
	end
end
function D.crate(k, L) k:parcel(L.w, L.h, L.l, L.seed) end
function D.hub(k, L, P)
	local r, h = L.r, L.h
	k:pen("vinyl")
	k:at(CFrame.new(0, -h / 2, 0), function() k:lathe({ { r, 0 }, { r * 1.02, 0.1 }, { r * 1.02, h * 0.42 }, { r * 0.95, h * 0.5, nil, nil, 0.7 }, { r * 1.02, h * 0.58 }, { r, h - 0.18 }, { r * 0.86, h - 0.02 }, { r * 0.5, h + 0.1 }, { 0.001, h + 0.14 } }, 40, P.acc, P.hit[2], 8) end)
	k:at(CFrame.new(0, h / 2 + 0.3, 0), function() k:ball(0.36, 20, P.hit[1]) end)
end
function D.sweeper(k, L, P, b)
	k:pen("vinyl")
	for _, a in b.parts do
		local p, v = a.p, a.v
		k:at(CFrame.new(p.x, p.y, p.z, v.x, v.y, v.z, a.w), function() k:cap(L.r, L.len, P.hit[1], P.hit[2], { seam = 0.92, seg = 18 }) end)
	end
	k:pen("metal")
	k:lathe({ { L.r0 + 0.06, -0.22, 1, 0 }, { L.r0 + 0.06, 0.22, 1, 0 }, { L.r0 + 0.06, 0.22, 0, 1 }, { 0.001, 0.22, 0, 1 } }, 28, "#d7dade")
end
function D.stamp(k, L, P, b, s, S) -- 커다란 고무도장이 매달려 흔들린다
	local y, r, h = -L.len, L.r, L.h
	k:pen("metal")
	k:lathe({ { 0.075, y + 1, 1, 0 }, { 0.075, 0, 1, 0 } }, 12, "#e6e2da")
	k:at(K.ALONG_X, function() k:lathe({ { 0.001, -0.28, 0, -1 }, { 0.2, -0.28, 0, -1 }, { 0.2, -0.28, 1, 0 }, { 0.2, 0.28, 1, 0 }, { 0.2, 0.28, 0, 1 }, { 0.001, 0.28, 0, 1 } }, 16, "#8d949c") end)
	k:pen("vinyl")
	k:at(CFrame.new(0, y, 0), function()
		k:lathe(K.soft({ { 0.001, -h / 2 - 0.02 }, { r * 0.5, -h / 2 - 0.02 }, { r * 0.82, -h / 2 - 0.015 }, { r * 0.93, -h / 2 + 0.05 }, { r * 0.985, -h / 2 + 0.17 }, { r * 0.965, -h / 2 + 0.29 }, { r * 0.90, -h / 2 + 0.36 } }, 3), 40, P.hit[1])
		k:lathe(K.soft({ { r * 0.90, -h / 2 + 0.34 }, { r * 0.975, -h / 2 + 0.40 }, { r * 0.998, -h / 2 + 0.52 }, { r, 0 }, { r * 0.995, h / 2 - 0.40 }, { r * 0.95, h / 2 - 0.20 }, { r * 0.82, h / 2 - 0.05 }, { r * 0.6, h / 2 + 0.03 }, { r * 0.42, h / 2 + 0.07 }, { 0.31, h / 2 + 0.14 }, { 0.255, h / 2 + 0.24 }, { 0.25, h / 2 + 0.34 }, { 0.30, h / 2 + 0.44 }, { 0.32, h / 2 + 0.53 }, { 0.27, h / 2 + 0.63 }, { 0.15, h / 2 + 0.69 }, { 0.001, h / 2 + 0.70 } }, 3), 40, P.hit[2])
	end)
	for e = 0, 1 do -- 휜 겉면을 따라 한 글자씩 붙인다
		for i, c in { "반", "송" } do S(CFrame.new(0, y + 0.03, 0) * A(0, e * pi + (1.5 - i) * -0.66, 0) * CFrame.new(0, 0, -r + 0.02), 0.72, 0.78, c, P.hit[2], P.hit[1], { clear = true, k = 0.92 }) end
	end
end
function D.drum(k, L, P)
	local r, w = L.r, L.w
	local c = if L.i % 2 == 1 then P.disc else { P.rail[2], P.rail[1] }
	k:pen("vinyl")
	local rows = { { r * 0.55, -w / 2 - 0.02 }, { r - 0.22, -w / 2 }, { r - 0.06, -w / 2 + 0.07 }, { r, -w / 2 + 0.24 } }
	for i = 1, 11 do table.insert(rows, { r, -w / 2 + 0.24 + (w - 0.48) * i / 12 }) end
	for _, q in { { r, w / 2 - 0.24 }, { r - 0.06, w / 2 - 0.07 }, { r - 0.22, w / 2 }, { r * 0.55, w / 2 + 0.02 } } do table.insert(rows, q) end
	k:lathe(rows, 60, c[1], c[2], 12)
	for e = -1, 1, 2 do
		k:at(CFrame.new(0, e * (w / 2 + 0.02), 0) * A(if e > 0 then 0 else pi, 0, 0), function() k:lathe({ { r * 0.56, 0 }, { r * 0.4, 0.1 }, { 0.24, 0.14 }, { 0.24, 0.42 }, { 0.001, 0.42 } }, 28, P.acc) end)
	end
end
local function pin(k, r, h, P, c, f, S, y0) -- 오뚝이: 아래가 통통한 풍선 기둥, 앞뒤로 얼굴
	local H, col = h / 2, ({ P.hit[1], P.acc, P.rail[1] })[c % 3 + 1]
	local pr = K.soft({ { 0.001, -H }, { r * 0.45, -H + 0.005 }, { r * 0.80, -H + r * 0.12 }, { r, -H + r * 0.48 }, { r * 1.02, -H + r * 0.95 }, { r * 0.96, -H + h * 0.42 }, { r * 0.85, -H + h * 0.60 }, { r * 0.80, -H + h * 0.72 }, { r * 0.755, H - r * 0.46 }, { r * 0.60, H - r * 0.20 }, { r * 0.34, H - r * 0.05 }, { 0.001, H } })
	local function rAt(y)
		for i = 2, #pr do
			if pr[i][2] >= y then
				local a, b = pr[i - 1], pr[i]
				return a[1] + (b[1] - a[1]) * (y - a[2]) / max(1e-6, b[2] - a[2])
			end
		end
		return 0
	end
	k:pen("vinyl")
	k:lathe(pr, 28, col)
	local yb, w, q = -H + h * 0.4, h * 0.055, {}
	for i = 0, 8 do
		local u = i / 4 - 1
		q[i + 1] = { rAt(yb + u * w) + 0.016 * sqrt(max(0, 1 - u * u)), yb + u * w }
	end
	k:lathe(q, 28, P.rail[2])
	-- 얼굴: 겉면을 따라 오려 붙인다
	local R, fy = r * 0.835, -H + h * 0.68
	local sc = r * 1.15 / 340
	for e = -1, 1, 2 do
		local function on(x, y) -- 그림 점(가운데 0) → 겉면
			local t, Y = x * sc / R, fy + y * sc
			local rr = rAt(Y) + 0.008
			return create(sin(t) * rr * e, Y, cos(t) * rr * e), create(sin(t) * e, 0.1, cos(t) * e)
		end
		local function oval(x, y, a, b)
			k:grid(14, 2, function(i, j)
				local t, u = i / 14 * TAU, j / 2
				local p, n = on(x + cos(t) * a * u, y + sin(t) * b * u)
				return p, n, K.C("#1a1420")
			end)
		end
		oval(-58, 20, 17, 26)
		oval(58, 20, 17, 26)
		if f == 0 then
			k:grid(12, 1, function(i, j)
				local t, R1 = -pi + 0.25 + (pi - 0.5) * i / 12, 36 + (j - 0.5) * 13
				local p, n = on(cos(t) * R1, -12 + sin(t) * R1)
				return p, n, K.C("#1a1420")
			end)
		else
			k:grid(18, 1, function(i, j)
				local t, d = i / 18 * TAU, (j - 0.5) * 13
				local p, n = on(cos(t) * (17 + d), -34 + sin(t) * (20 + d))
				return p, n, K.C("#1a1420")
			end)
		end
	end
end
function D.disc(k, L, P, b)
	k:at(CFrame.new(0, -0.35, 0), function()
		k:round(L.r, 0.7, P.disc[1], P.side2, P.side, function(pr)
			pie(pr, 5, L.r, P.disc[2], 0.16 * (if L.w > 0 then 1 else -1))
			hoop(pr, L.r - 0.72, L.r - 0.42, WHITE, 64)
		end, 64)
	end)
	k:pen("vinyl")
	k:lathe({ { 0.95, 0 }, { 0.98, 0.12 }, { 0.96, 0.62 }, { 0.82, 0.84 }, { 0.45, 0.95 }, { 0.001, 0.98 } }, 36, P.rail[1], P.rail[2], 6)
	for i = 3, #b.parts do
		local a = b.parts[i]
		k:at(CFrame.new(a.p.x, a.p.y, a.p.z), function() pin(k, a.s.r, a.s.hh * 2 + a.s.r * 2, P, 1, if a.p.x > 0 then 0 else 1) end)
	end
end
function D.bollard(k, L, P) pin(k, L.r, L.h, P, L.i, L.i % 2) end
function D.seesaw(k, L, P)
	local i = L.i + 1
	local c, d = ({ P.disc[1], P.pad[1], P.disc[1] })[i], ({ P.disc[2], P.pad[2], P.disc[2] })[i]
	k:at(CFrame.new(0, 0.02, 0), function()
		k:mat(L.w, 0.36, L.len, c, if i == 2 then P.side else P.side2, function(pr)
			local e = L.w / 2
			for j = -3, 3 do pr:chevron(j * 1.9 + 0.6, e * 0.6, 0.55, d) end
			edgeStripe(pr, L.w, L.len, e - 0.34, e - 0.16, WHITE)
		end, { cr = 0.3 })
	end)
end
function D.tile(k, L, P)
	local c = ({ P.disc[1], P.pad[2], P.disc[2] })[(L.i + L.j) % 3 + 1]
	k:mat(L.w, 0.5, L.w, c, P.side2, function(pr)
		local e = L.w / 2 - 0.12
		for _, q in { { e - 0.16, WHITE }, { e - 0.30, c } } do
			local p, cr = {}, max(0.05, 0.32 - (e - q[1]))
			for s = 0, 3 do
				local sx, sz = if s == 0 or s == 3 then 1 else -1, if s < 2 then 1 else -1
				for u = 0, 4 do
					local t = (s + u / 4) * pi / 2
					table.insert(p, { sx * (q[1] - cr) + cos(t) * cr, sz * (q[1] - cr) + sin(t) * cr })
				end
			end
			pr:paint(p, q[2])
		end
	end, { ez = 1, cr = 0.45 })
	k:pen("vinyl")
	k:at(CFrame.new(0, 0.25, 0), function() k:lathe({ { 0.42, -0.01 }, { 0.40, 0.03 }, { 0.30, 0.07 }, { 0.15, 0.09 }, { 0.001, 0.095 } }, 20, P.rail[2]) end)
end
function D.orange(k, L) -- 귤: 땀구멍이 오톨도톨한 껍질과 꼭지
	local r, R = L.r, {}
	for i = 0, 22 do
		local a = -pi / 2 + pi * i / 22
		R[i + 1] = { max(1e-4, cos(a) * r), sin(a) * r * 0.96 * (1 - 0.05 * abs(sin(a)) ^ 6), cos(a), sin(a) }
	end
	k:pen("mat")
	local c1, c2, green = hex("#ff8a14"), hex("#ffa628"), hex("#8fa03a")
	local S = 40
	k:grid(S, 22, function(i, j)
		local q = R[j + 1]
		local t = (i % S) / S * TAU
		local n = create(cos(t) * q[3], q[4], sin(t) * q[3])
		local g = create(math.noise(n.x * 9, n.y * 9, 1 + L.seed), math.noise(n.y * 9, n.z * 9, 5), math.noise(n.z * 9, n.x * 9, 9))
		local m = 0.98 + 0.06 * math.noise(n.x * 14, n.y * 14, n.z * 14)
		local c = c1:Lerp(c2, clamp(0.5 + 0.4 * math.noise(n.x * 2, n.y * 2, n.z * 2 + L.seed), 0, 1))
		if j > 20 then c = c:Lerp(green, 0.75) end
		return create(cos(t) * q[1], q[2], sin(t) * q[1]), norm(n + g * 0.14), K.shade(c, m)
	end)
	k:at(CFrame.new(0, r * 0.9, 0) * A(0.12, 0, 0), function() k:lathe({ { 0.07, 0 }, { 0.05, 0.05 }, { 0.045, 0.13 }, { 0.001, 0.135 } }, 8, "#56702a") end)
	for i = 0, 1 do
		k:at(CFrame.new(0, r * 0.95, 0) * A(0, i * 2.4, 0.25), function()
			for sd = -1, 1, 2 do
				k:grid(6, 2, function(u, v)
					local t = u / 6
					return create(0.05 + t * 0.52, sin(t * 2.4) * 0.07 + sd * 0.004, (v - 1) * sin(t * pi) * 0.13), create(0, sd, 0), hex(if v == 1 then "#5f9a38" else "#4c8a2c")
				end)
			end
		end)
	end
end
function D.block(k, L, P, b, s, S) -- 빨간 우체통
	local r = L.w / 2
	k:pen("vinyl")
	k:at(CFrame.new(0, -L.h / 2, 0), function()
		k:lathe({ { r, 0 }, { r * 1.05, 0.08 }, { r, 0.2 }, { r * 0.92, 0.26 }, { r * 0.94, L.h * 0.72 }, { r * 1.04, L.h * 0.78 }, { r, L.h * 0.9 }, { r * 0.7, L.h * 1.02 }, { 0.001, L.h * 1.07 } }, 30, "#e8332c")
		k:at(CFrame.new(0, L.h * 0.62, -r * 0.93), function() k:box(0.5, 0.075, 0.06, 0.02, "#2a0b0a") end)
	end)
	S(CFrame.new(0, -L.h * 0.1, -r * 0.94), 0.6, 0.34, "우편", "#e8332c", "#fff3e2", { clear = true, k = 0.95 })
end
function D.hammer(k, L, P) -- 뿅망치
	local e, r, h = L.e, L.r, L.h
	k:pen("vinyl")
	k:at(CFrame.new(-e * L.len, 0, 0), function()
		for s = -1, 1, 2 do
			local y0, y1, pr, n = 0.42, h / 2, {}, 4
			table.insert(pr, { r * 0.66, y0, nil, nil, 0.75 })
			for i = 0, n - 1 do
				local a, b = y0 + (y1 - 0.26 - y0) * (i / n), y0 + (y1 - 0.26 - y0) * ((i + 0.5) / n)
				table.insert(pr, { r * 0.74, a + 0.01, nil, nil, 0.7 })
				table.insert(pr, { r * 0.95, b })
			end
			for _, q in { { r * 0.76, y1 - 0.26, nil, nil, 0.72 }, { r * 0.95, y1 - 0.21 }, { r, y1 - 0.13 }, { r * 0.97, y1 - 0.04 }, { r * 0.88, y1 }, { 0.001, y1 + 0.03 } } do table.insert(pr, q) end
			k:at(A(if s > 0 then 0 else pi, 0, 0), function() k:lathe(pr, 44, P.hit[1]) end)
		end
		k:lathe({ { r * 0.6, -0.46 }, { r * 0.82, -0.42 }, { r * 0.86, -0.3 }, { r * 0.86, 0.3 }, { r * 0.82, 0.42 }, { r * 0.6, 0.46 } }, 36, P.acc)
	end)
	k:at(CFrame.new(-e * (L.len - r * 0.8) / 2, 0, 0), function() k:capx(0.19, L.len - r * 0.8 + 0.3, P.acc, P.hit[2], { seam = 0.5, seg = 12 }) end)
	k:pen("metal")
	k:at(K.ALONG_Z, function() k:lathe({ { 0.001, -0.42, 0, -1 }, { 0.3, -0.42, 0, -1 }, { 0.3, -0.42, 1, 0 }, { 0.3, 0.42, 1, 0 }, { 0.3, 0.42, 0, 1 }, { 0.001, 0.42, 0, 1 } }, 20, "#cdd2d8") end)
end
function D.chute(k, L, P) -- 물미끄럼틀 바닥: 물길 따라 두 물색
	k:mat(L.w, L.h, L.l, P.water[1], P.water[1], function(pr)
		for i = 0, 5 do
			local x = (i + 0.25) / 6 * L.w - L.w / 2
			pr:rect(x, -L.l, x + L.w / 12, L.l, P.water[2])
		end
	end, { ez = 0.05 })
end
function D.lift(k, L, P)
	local i = L.i + 1
	k:mat(L.w, L.h, L.l, ({ P.disc[1], P.pad[1], P.disc[1] })[i], ({ P.side2, P.side, P.side2 })[i], function(pr) hazard(pr, -L.w / 2, L.w / 2, -L.l / 2, -L.l / 2 + 0.42, P.hit[1], 0.9) end)
	local pr = {}
	for q = 0, 12 do table.insert(pr, { if q % 2 == 1 then 1.25 else 1.05, -L.h / 2 - 3.4 + q * 0.283, nil, nil, if q % 2 == 1 then 1 else 0.72 }) end
	k:pen("vinyl")
	k:lathe(pr, 28, P.rail[1])
end
function D.hump(k, L, P) k:pen("vinyl") k:cap(L.r, L.l, P.acc, P.hit[2], { seam = 0.9, seg = 18 }) end
function D.dispenser(k, L, P)
	k:pen("vinyl")
	k:at(CFrame.new(0, -0.95, 0), function() k:lathe({ { 0.74, 0 }, { 0.80, 0.12 }, { 0.76, 0.30 }, { 0.66, 0.42 }, { 0.64, 0.62 }, { 0.74, 0.74 }, { 0.78, 0.88 }, { 0.72, 1.0 }, { 0.6, 1.04 }, { 0.001, 1.04 } }, 40, P.rail[1], P.rail[2], 10) end)
end
function D.podium(k, L, P, b, s, S)
	local r = L.r
	k:pen("vinyl")
	k:lathe({ { r + 0.18, -0.45 }, { r + 0.26, -0.36 }, { r + 0.18, -0.24 }, { r + 0.02, -0.2, nil, nil, 0.8 }, { r + 0.02, 0.24, nil, nil, 0.9 }, { r + 0.12, 0.30 }, { r + 0.12, 0.41 }, { r, 0.45 }, { 0.001, 0.45 } }, 40, "#ffc628")
	S(CFrame.new(0, 0.02, -r - 0.1), 0.95, 0.44, "1등", "#c2281b", "#fff6e6", { k = 0.9 })
end
function D.house(k, L, P, b, s, S) -- 마지막 고객의 집: 공기로 부풀린 집 한 채
	local w, h, l, n = L.w, L.h, L.l, 5
	k:pen("vinyl")
	for i = 0, n - 1 do
		k:at(CFrame.new(0, -h / 2 + (i + 0.5) * h / n, 0), function() k:box(w, h / n * 1.02, l, h / n * 0.42, if i % 2 == 1 then "#ffe9c9" else "#fff6e6", function(u) return 0.78 + 0.22 * clamp(sin(u * pi) * 2.2, 0, 1) end) end)
	end
	for e = -1, 1, 2 do
		for i = 0, 3 do k:at(CFrame.new(e * (w / 2 * (1 - (i + 0.5) / 4) + 0.1), h / 2 + 0.34 + i * 0.52, 0), function() k:capz(0.42, l + 0.9, if i % 2 == 1 then P.hit[1] else P.acc, nil, { seam = 3, seg = 24 }) end) end
	end
	k:sheet(K.Print.new({ { -w / 2 + 0.3, h / 2 }, { w / 2 - 0.3, h / 2 }, { 0, h / 2 + 2.2 } }, "#fff6e6"), function(x, y) return create(x, y, -l / 2 + 0.15) end, create(0, 0, -1))
	k:at(CFrame.new(0, h / 2 + 2.45, 0), function() k:capz(0.46, l + 1, P.acc, nil, { seam = 3, seg = 24 }) end)
	for e = -1, 1, 2 do
		k:at(CFrame.new(e * 2.35, 0.35, -l / 2 - 0.02) * A(0, pi, 0), function()
			k:pen("lamp")
			k:box(1.22, 1.22, 0.06, 0.01, "#ffdf9a")
			k:pen("vinyl")
			for _, q in { { 0, 0.68, 1.5, 0.16 }, { 0, -0.68, 1.5, 0.16 }, { -0.68, 0, 0.16, 1.5 }, { 0.68, 0, 0.16, 1.5 }, { 0, 0, 0.09, 1.3 }, { 0, 0, 1.3, 0.09 } } do k:at(CFrame.new(q[1], q[2], 0.04), function() k:box(q[3], q[4], if q[3] < q[4] then 0.15 else 0.12, 0.05, P.rail[1]) end) end
		end)
	end
	k:at(CFrame.new(0, -h / 2 + 1.3, -l / 2 - 0.03) * A(0, pi, 0), function()
		k:box(1.62, 2.6, 0.16, 0.08, P.side)
		k:at(CFrame.new(0, 0.5, 0.08), function() k:box(1.1, 1.0, 0.08, 0.05, P.side2) end)
		k:at(CFrame.new(0, -0.7, 0.08), function() k:box(1.1, 0.9, 0.08, 0.05, P.side2) end)
		k:pen("metal")
		k:at(CFrame.new(-0.55, -0.05, 0.2), function() k:ball(0.09, 12, "#ffd76a") end)
	end)
	S(CFrame.new(0, h / 2 + 0.78, -l / 2 - 0.02), 2.6, 1.05, "띵동!", "#fff6e6", P.hit[1], { k = 0.86, clear = true })
end

-- ── 구간마다 곁들이는 것 ── (경주 좌표에서 구간 원점을 뺀 자리)
local function pole(k, h, P)
	k:pen("metal")
	k:lathe({ { 0.075, -0.5 }, { 0.06, h }, { 0.001, h + 0.02 } }, 10, "#f0ece2")
	k:pen("vinyl")
	k:at(CFrame.new(0, h + 0.1, 0), function() k:ball(0.15, 12, P.acc) end)
end
local function decor(k, s, P, S, put2)
	local function put(x, y, z, f, ry)
		local p = s:toWorld(x, y, z) - s.o
		k:at(CFrame.new(p.x, p.y, p.z) * A(0, s.yaw + (ry or 0), 0), f)
	end
	local sea = -s.o.y
	local function float(x, z, r) -- 바다에 뜬 도넛
		put(x, 0, z, function()
			local R, q = r + 0.75, 0.55
			k:pen("vinyl")
			k:at(CFrame.new(0, sea - (s:toWorld(x, 0, z).y - s.o.y), 0), function()
				local L = {}
				for j = 0, 10 do
					local b = j / 10 * TAU
					L[j + 1] = { R + q * cos(b), 0.12 + q * sin(b), cos(b), sin(b) }
				end
				k:lathe(L, 40, P.rail[1], P.rail[2], 8)
			end)
		end)
		local w = s:toWorld(x, 0, z)
		table.insert(put2.feet, { w.x, w.z, r + 1.27 })
	end
	local function leg(x, z, r, top)
		local y = top or s:toWorld(x, 0, z).y - 0.86
		put(x, 0, z, function()
			k:pen("vinyl")
			if y > 0.6 then k:at(CFrame.new(0, sea + (y - 1.2) / 2, 0), function() k:cap(r, y + 1.8, P.side2, P.rail[2], { seam = 1.5, seg = 18 }) end) end
		end)
		float(x, z, r)
	end
	local function yo(z) return (if s.rise then s.rise(z) else 0) + s.o.y - 0.86 end
	local kind = s.kind
	local function each(name, f)
		for _, b in s.bodies do
			if b.kind == name then
				local x, y, z = s:toLocal(b.pos)
				f(b, x, y, z)
			end
		end
	end
	if kind == "pad" then
		leg(0, s.L / 2, 1.9)
		for e = -1, 1, 2 do leg(e * (s.W / 2 - 1.6), s.L / 2, 0.9) end
	elseif kind == "sweep" then leg(0, s.L / 2, 2.8)
	elseif kind == "discs" then each("disc", function(b, x, y, z) leg(0, z, 1.5, s.o.y - 0.66) end)
	elseif kind == "drums" then
		each("drum", function(b, x, y, z)
			for e = -1, 1, 2 do
				leg(e * (s.W / 2 + 0.75), z, 0.5, s.o.y - 1)
				put(e * (s.W / 2 + 0.36), -1.9, z, function() k:pen("metal") k:box(0.24, 0.62, 0.62, 0.06, "#d5d9de") end)
			end
		end)
	elseif kind == "tiles" then
		for _, z in { 0.8, s.L - 0.8 } do for e = -1, 1, 2 do leg(e * (s.W / 2 - 1.6), z, 0.8) end end
	elseif kind == "seesaw" then
		for _, z in { 0.8, 13.6, s.L - 0.8 } do for e = -1, 1, 2 do leg(e * 4, z, 0.8) end end
		each("seesaw", function(b, x, y, z)
			put(x, -0.75, z, function() k:pen("vinyl") k:capx(0.42, b.look.w - 0.3, P.rail[1], P.rail[2], { seam = 0.7, seg = 20 }) end)
			leg(x, z, 0.62, s.o.y - 1.1)
		end)
	elseif kind == "lifts" then
		for _, q in s.liftZ do for e = -1, 1, 2 do leg(e * 4.4, q[3] + 1.4, 0.9, s.o.y + q[2] + 1.3) end end
		for e = -1, 1, 2 do leg(e * 4, 1.2, 0.8) end
	else
		local n, w = max(1, floor(s.L / 9 + 0.5)), s.W / 2 - 1.5
		for i = 0, n - 1 do
			local z = (i + 0.5) * s.L / n
			if s.W > 8 then for e = -1, 1, 2 do leg(e * w, z, 0.95, yo(z) - 0.1) end else leg(0, z, 1.2, yo(z)) end
		end
	end
	if kind == "summit" then for _, z in { 14, 26 } do for e = -1, 1, 2 do leg(e * 3.2, z, 1.3, yo(z) - 0.6) end end end
	-- 아치: 출발, 도착
	local function arch(z, w, h, word)
		local r = 0.6
		for e = -1, 1, 2 do float(e * w / 2, z, r + 0.08) end
		put(0, 0, z, function()
			local pts, hw, cr, y0 = {}, w / 2, 2, sea - 0.3
			local n0 = max(5, floor((h - cr - y0) / 1.6 + 0.5))
			for i = 0, n0 do table.insert(pts, create(-hw, y0 + i * (h - cr - y0) / n0, 0)) end
			for i = 1, 6 do local a = i / 7 * pi / 2 table.insert(pts, create(-hw + cr - cos(a) * cr, h - cr + sin(a) * cr, 0)) end
			for i = 0, 8 do table.insert(pts, create(-hw + cr + (w - 2 * cr) * i / 8, h, 0)) end
			for i = 1, 6 do local a = pi / 2 - i / 7 * pi / 2 table.insert(pts, create(hw - cr + cos(a) * cr, h - cr + sin(a) * cr, 0)) end
			for i = n0, 0, -1 do table.insert(pts, create(hw, y0 + i * (h - cr - y0) / n0, 0)) end
			k:pen("vinyl")
			local at, len = k:hose(pts, r, P.rail[1], P.rail[2], 1.15, 18, { step = 0.4 })
			local bw = utf8.len(word) * 1.5 + 0.7
			k:at(CFrame.new(0, h - 0.05, 0), function() k:box(bw + 0.2, 1.75, 1.28, 0.3, "#fff8ea") end)
			for e = -1, 1, 2 do S(k.cf * CFrame.new(0, h - 0.05, e * 0.64) * A(0, if e > 0 then pi else 0, 0), bw, 1.55, word, "#fff8ea", if e > 0 then P.rail[1] else P.hit[1], { clear = true, k = 0.92 }, true) end
			k:pen("lamp")
			local n = floor(len / 1.5 + 0.5)
			for i = 0, n - 1 do
				local p, t = at((i + 0.5) / n * len)
				if p.y > 1 then k:at(CFrame.new(p.x - t.y * r * 0.99, p.y + t.x * r * 0.99, 0), function() k:ball(0.09, 8, ({ "#ffd27a", "#ff8fa6", "#8fe0ff" })[i % 3 + 1]) end) end
			end
		end)
	end
	local flags = put2.flags
	if kind == "start" then
		arch(14.6, 18.6, 8.2, "출발")
		flags({ { -9.4, 6.8, 14.6 }, { -7.8, 5.4, 0.3 } })
		flags({ { 9.4, 6.8, 14.6 }, { 7.8, 5.4, 0.3 } })
		for e = -1, 1, 2 do put(e * 7.8, 2.6, 0.3, function() pole(k, 3, P) end) end
	elseif kind == "finish" then
		arch(9.5, 16.6, 8.4, "도착")
		for e = -1, 1, 2 do put(e * 7.6, 0, 23.4, function() pole(k, 6.4, P) end) end
		flags({ { -8.3, 6.8, 9.5 }, { -7.6, 6.2, 23.4 } })
		flags({ { -7.6, 6.2, 23.4 }, { 7.6, 6.2, 23.4 } })
		flags({ { 7.6, 6.2, 23.4 }, { 8.3, 6.8, 9.5 } })
	elseif kind == "summit" then
		local h = s.house
		for e = -1, 1, 2 do
			put(e * 5, h[2], h[3] - 7.2, function() pole(k, 4.6, P) end)
			flags({ { e * 5, h[2] + 4.4, h[3] - 7.2 }, { e * 2.2, h[2] + 6.2, h[3] } })
			-- 지붕 모서리의 풍선 다발
			put(e * 3.7, h[2] + 4.4, h[3] + 0.2, function()
				k:pen("vinyl")
				for i, q in { { 0, 0, 0.5 }, { 0.55, 0.45, 0.42 }, { -0.35, 0.65, 0.45 }, { 0.2, 1.05, 0.38 } } do k:at(CFrame.new(q[1] * e, q[2], 0), function() k:ball(q[3], 16, ({ P.hit[1], P.acc, P.hit[1], P.side2 })[i]) end) end
			end)
		end
	end
	-- 상자가 드나드는 투입구: 검은 고무 솔 두 겹, 둘레에 노랑·검정 띠
	for _, h in s.lanes or {} do
		for _, q in h.row do
			if q.v >= 0 then continue end
			for _, z in { h.a + 0.55, h.b - 0.55 } do
				put(q.x, 0, z, function()
					local w, l = 4.26, 1.34
					k:pen("mat")
					k:at(CFrame.new(0, 0.03, 0), function() k:box(w, 0.04, l, 0.004, "#0b0c0f") end)
					local n = 26
					for e = -1, 1, 2 do
						for j = 0, n - 1 do
							k:at(CFrame.new((j + 0.5) / n * w - w / 2, 0.06 + 0.004 * (j * 7 % 3), e * l * 0.255) * A(e * (0.05 + 0.03 * (j * 5 % 4) / 3), 0, 0), function() k:box(w / n - 0.014, 0.024, l * 0.485, 0.006, if j * 5 % 3 ~= 0 then "#23262c" else "#30343c") end)
						end
						for j = 0, 15 do k:at(CFrame.new((j + 0.5) * (w + 0.2) / 16 - (w + 0.2) / 2, 0.05, e * (l / 2 + 0.05)), function() k:box((w + 0.2) / 16, 0.07, 0.12, 0.006, if j % 2 == 1 then "#f2b81c" else "#1b1c20") end) end
					end
				end)
			end
		end
	end
	-- 쉬는 자리: 춤추는 풍선 인형 둘. 난간 바깥, 저마다 제 부표 위에
	if kind == "pad" then
		for e = -1, 1, 2 do
			local x, z = e * (max(s.hw[1], s.hw[2]) / 2 + 1.9), s.L / 2 - 1.2
			leg(x, z, 0.62, s.o.y - 0.3)
			put(x, -0.12, z, function()
				k:round(0.95, 0.34, P.pad[1], P.side2, P.side, nil, 28)
				k:pen("vinyl")
				k:at(CFrame.new(0, 0.17, 0), function() k:lathe({ { 0.5, 0 }, { 0.52, 0.06 }, { 0.52, 0.32 }, { 0.49, 0.38 }, { 0.40, 0.41 }, { 0.36, 0.38 }, { 0.001, 0.36 } }, 24, "#3b4250") end)
			end)
			table.insert(put2.dancers, { p = s:toWorld(x, 0.05, z), ry = s.yaw + e * -0.4, a = if e > 0 then P.hit[1] else P.rail[1], b = if e > 0 then P.acc else P.rail[2], seed = s.i * 2 + (if e > 0 then 1 else 0) })
		end
	end
	for _, f in s.frames or {} do -- 도장 틀
		local w, h = f.w * 0.86, f.H + 0.45
		put(0, 0, f.z, function()
			local pts = {}
			for i = 0, 28 do
				local a = pi * i / 28
				local c, t = cos(a), sin(a)
				table.insert(pts, create(-w * math.sign(c) * abs(c) ^ 0.62, max(0, t) ^ 0.62 * (h + s.o.y + 0.8) - s.o.y - 0.8, 0))
			end
			k:pen("vinyl")
			k:hose(pts, 0.46, P.acc, P.rail[2], 1.3, 16, { step = 0.45, dense = 6 })
		end)
		for e = -1, 1, 2 do float(e * w, f.z, 0.45) end
	end
	each("hammer", function(b, x, y, z) -- 망치 축을 받치는 기둥
		leg(x + b.look.e * 0.1, z, 0.7, s.o.y + 0.4)
		for q = -1, 1, 2 do put(x, 0.35, z + q * 0.62, function() k:pen("vinyl") k:box(0.9, 2.5, 0.34, 0.16, P.rail[1]) end) end
	end)
	if s.pipes then -- 귤이 쏟아지는 관
		for _, x in s.pipes do
			put(x, s.dy + 4.1, s.L - 0.6, function()
				local pts = {}
				for i = 0, 14 do local a = i / 14 * pi / 2 table.insert(pts, create(0, 0.2 + sin(a) * 2.2, 2.2 - cos(a) * 2.2)) end
				table.insert(pts, create(0, 2.4, 5))
				table.insert(pts, create(0, 2.4, 7.5))
				k:pen("vinyl")
				k:hose(pts, 1.2, "#3fae5a", nil, nil, 26, { dense = 4, step = 0.3 })
				k:lathe({ { 1.2, -0.3 }, { 1.42, -0.28 }, { 1.46, 0 }, { 1.42, 0.28 }, { 1.2, 0.3 }, { 1.14, 0.2 }, { 1.12, -0.2 }, { 1.2, -0.3 } }, 30, "#4abf68")
				k:at(CFrame.new(0, 0.05, 0), function() k:lathe({ { 0.001, 0, 0, -1 }, { 1.18, 0, 0, -1 } }, 24, "#0d2413") end)
			end)
		end
		for e = -1, 1, 2 do leg(e * 6.9, s.L + 5.2, 0.6, s.o.y + s.dy + 6.2) end
		put(0, s.dy + 6.5, s.L + 5.2, function() k:pen("vinyl") k:capx(0.5, 14.6, P.rail[1], P.rail[2], { seg = 24 }) end)
	end
end

-- ── 풍선 인형 ── 바람이 아래에서 위로 훑고 지나간다
local NS, H0, H1 = 9, 0.34, 4.34
local function sway(h, t)
	local k = h * h * 0.036 / (1 + h * 0.03)
	local x, z = sin(t - h * 0.75) * k + sin(t * 1.7 - h * 1.5) * k * 0.55, cos(t * 0.8 - h * 0.6) * k * 0.75
	return create(x, h * (1 - 0.05 * (0.5 + 0.5 * sin(t * 2 - h))) - (x * x + z * z) * 0.17 / max(h, 0.6), z)
end
local function dancerKit(a, b)
	local L = {}
	local HH, B0 = 4.7, 0.34
	local function rad(h)
		local d, q = HH - h, 0.36
		return B0 * (1 - 0.1 * h / HH) * (if d < q then sqrt(max(0, 1 - ((q - d) / q) ^ 2)) else 1)
	end
	for i = 1, NS do
		local k = K.new()
		k:pen("vinyl")
		local y0, y1 = H0 + (H1 - H0) * (i - 1) / NS, H0 + (H1 - H0) * i / NS
		local m = (y0 + y1) / 2
		local R = {}
		local function row(h, r, c, mm) table.insert(R, { r, h - m, nil, nil, mm or 1, c }) end
		local function col(h) return if h > 3.46 and h < 4.22 then K.C("#fff6e2") else K.C(a) end
		-- 위아래로 조금 물려서 꺾여도 틈이 없다
		row(y0 - 0.1, rad(y0) * 0.9, col(y0))
		for q = 0, 6 do local h = y0 + (y1 - y0) * q / 6 row(h, rad(h), col(h)) end
		if i == NS then for q = 1, 7 do local h = y1 + (HH - y1) * sin(q / 7 * pi / 2) row(h, max(0.002, rad(h)), K.C(a)) end else row(y1 + 0.1, rad(y1) * 0.9, col(y1)) end
		k:turn(R, (function() local C = {} for q = 0, 20 do C[q + 1] = { q / 20 * TAU, K.C(a), 1 } end return C end)())
		for _, h in { 3.46, 4.22 } do
			if h > y0 and h <= y1 then
				k:lathe({ { rad(h), h - m - 0.05 }, { rad(h) + 0.03, h - m - 0.03 }, { rad(h) + 0.03, h - m + 0.03 }, { rad(h), h - m + 0.05 } }, 20, b)
			end
		end
		if y0 < 4.06 and y1 > 3.7 then -- 얼굴
			local function on(x, h)
				local r = rad(h) + 0.014
				return create(sin(x / r) * r, h - m, -cos(x / r) * r), create(sin(x / r), 0, -cos(x / r))
			end
			local function blob(x, h, rx, ry, c)
				if h < y0 or h >= y1 then return end
				k:grid(14, 2, function(q, j) local t, u = q / 14 * TAU, j / 2 local p, n = on(x + cos(t) * rx * u, h + sin(t) * ry * u) return p, n, K.C(c) end)
			end
			for e = -1, 1, 2 do
				blob(e * 0.115, 3.98, 0.056, 0.082, "#0b0810")
				blob(e * 0.215, 3.83, 0.045, 0.032, "#ff9a8c")
			end
			if 3.75 >= y0 and 3.75 < y1 then k:grid(14, 1, function(q, j) local t = pi * (1.08 + 0.84 * q / 14) local r = 0.135 + (j - 0.5) * 0.042 * sin(pi * (0.12 + 0.76 * q / 14)) local p, n = on(cos(t) * r, 3.83 + sin(t) * r) return p, n, K.C("#0b0810") end) end
		end
		L[i] = k
	end
	local function tassel(k, o, d, l, w)
		local q = norm(d)
		local s = create(q.z, 0, -q.x)
		s = if mag(s) < 0.05 then create(1, 0, 0) else norm(s)
		local n = cross(s, q)
		for sd = -1, 1, 2 do
			k:grid(1, 6, function(u, v)
				local g = v / 6 * l
				return o + q * g + create(0, -0.34 * g * g, 0) + s * ((u - 0.5) * w * (1 - 0.35 * v / 6)) + n * (sd * 0.003), n * sd, K.C(b)
			end)
		end
	end
	for e = -1, 1, 2 do
		local k = K.new()
		k:pen("vinyl")
		local pts = {}
		for i = 0, 6 do local t = i / 6 pts[i + 1] = create(e * (0.1 + 1.26 * t), 0.02 + 0.3 * t + 0.62 * t * t, 0) end
		local at, len = K.curve(pts, 4)
		k:grid(14, 14, function(i, j)
			local u = min(1, j / 11)
			local c = if j > 11 then (j - 11) / 3 * pi / 2 else 0
			local p, t = at(u * len)
			local r0 = 0.155 * (1 - 0.22 * u)
			local nn = create(-t.y, t.x, 0)
			local d = nn * cos(i / 14 * TAU) + create(0, 0, sin(i / 14 * TAU))
			return p + t * (sin(c) * r0 * 0.8) + d * (r0 * cos(c)), norm(d * cos(c) + t * sin(c) + d * 0.01), K.C(a)
		end)
		local p, t = at(len)
		for q = 0, 5 do
			local w = q / 6 * TAU + 0.3
			local d = create(-t.y, t.x, 0) * cos(w) + create(0, 0, sin(w))
			tassel(k, p + t * 0.05 + d * 0.05, t + d * 0.62, 0.46, 0.085)
		end
		table.insert(L, k)
	end
	local k = K.new()
	k:pen("vinyl")
	for q = 0, 8 do
		local w, r = q / 9 * TAU + 0.2, if q % 2 == 1 then 0.75 else 0.42
		tassel(k, create(cos(w) * 0.05, -0.015, sin(w) * 0.05), create(cos(w) * r, 1, sin(w) * r), if q % 2 == 1 then 0.52 else 0.62, 0.095)
	end
	table.insert(L, k)
	return L
end

-- ── 짓기 ──
local KEY = {
	crate = function(L) return floor(L.w * 20) * 10 + L.seed % 3 end, stack = function(L) return (L.fake and "f" or "s") .. L.seed % 3 end,
	tile = function(L) return (L.i + L.j) % 3 end, drum = function(L) return L.i % 2 end, orange = function(L) return floor(L.r * 50) end, hammer = function(L) return L.e .. floor(L.len * 100) end,
	seesaw = function(L) return L.i end, lift = function(L) return L.i .. floor(L.w * 20) .. floor(L.l * 20) end, bollard = function(L) return L.i % 6 end, disc = function(L) return L.i .. (L.w > 0 and "a" or "b") end, stamp = function(L) return floor(L.len * 20) end,
}
local COL = { floor = "deck", solid = "post", hit = "acc", bump = "side" }
function Stage.new(course, model, pal)
	local self = setmetatable({ C = course, model = model, mov = {}, segs = {}, flows = {}, flags = {}, dancers = {}, foam = {}, made = {}, fly = {}, alive = true, pal = pal or course.spec.pal or 1 }, Stage)
	local P = PAL[self.pal]
	self.P = P
	local own = {}
	for _, b in course.bodies do -- 바탕: 부딪힘 모양
		local L = {}
		for _, a in b.parts do
			local n0 = #L
			local c = if b.kind == "stack" or b.kind == "crate" then "#b98a56" elseif b.kind == "belt" then P.belt[1] elseif b.kind == "chute" or b.look.pat == "pool" then P.water[1] elseif b.kind == "orange" then "#ff951c" elseif b.kind == "rail" then P.rail[if L.c == 1 then 2 else 1] else P[COL[a.role]] or WHITE
			Blocks.shape(model, a.s, c, nil, L)
			for i = n0 + 1, #L do
				local v, w, p = a.v, a.w, a.p
				L[i][2] = CFrame.new(p.x * 4, p.y * 4, p.z * 4, v.x, v.y, v.z, w) * L[i][2]
			end
		end
		local cf = W.cf(b.pos, b.qv, b.qw)
		for _, q in L do q[1].CFrame = cf * q[2] end
		own[b] = L
		if not b.fixed or b.kind == "stack" then
			local m = { b = b, L = L }
			table.insert(self.mov, m)
			own[b] = m
		end
	end
	self.own = own
	self.job = task.spawn(function()
		local ok, e = pcall(self._build, self)
		if not ok and self.alive then warn("코스 겉모습을 짓다 멈췄어요", e) end
		self.done = true
	end)
	return self
end
-- 한 프레임에 조금씩만 짓는다
local tick0 = 0
function Stage:_pause()
	if os.clock() - tick0 > (self.rush and 0.012 or 0.005) then
		task.wait()
		tick0 = os.clock()
	end
	if not self.alive then error("그만", 0) end
end
function Stage:_signs(list, par, base)
	local out = {}
	for _, q in list do table.insert(out, { sign(par, base * CFrame.new(q[1].Position * 4) * q[1].Rotation, q[2], q[3], q[4], q[5], q[6], q[7]), CFrame.new(q[1].Position * 4) * q[1].Rotation }) end
	return out
end
local function swap(L) for _, q in L do q[1]:Destroy() end end
function Stage:_proto(b)
	local key = b.kind .. tostring(if KEY[b.kind] then KEY[b.kind](b.look) else b.id)
	local q = self.made[key]
	if q == nil then
		local k, signs = K.new(), {}
		if not D[b.kind] then return nil end
		D[b.kind](k, b.look, self.P, b, self.C.segs[b.seg], function(...) table.insert(signs, { ... }) end)
		self:_pause()
		local L = k:bake(b.kind, function() self:_pause() end)
		q = if L then { L = L, signs = signs } else false
		self.made[key] = q
	end
	return q
end
function Stage:_build()
	local C, P = self.C, self.P
	local probe = K.new()
	probe:pen("vinyl")
	probe:ball(0.1, 6, WHITE)
	local one = probe:bake("probe")
	if not one then return end -- 메시를 쓸 수 없는 곳
	for _, q in one do q[1]:Destroy() end
	for si = #C.segs, 1, -1 do -- 첫 비행이 결승점에서 시작하니 그쪽부터 짓는다
		local s = C.segs[si]
		local k, signs = K.new(), {}
		local o = create(s.o.x, s.o.y, s.o.z)
		local gone = {}
		local feet = #self.foam
		local lines = {}
		for _, b in s.bodies do
			self:_pause()
			if b.fixed and b.kind ~= "stack" and D[b.kind] then
				local p = b.pos - o
				local cf = CFrame.new(p.x, p.y, p.z, b.qv.x, b.qv.y, b.qv.z, b.qw)
				k:at(cf, function() D[b.kind](k, b.look, P, b, s, function(c, ...) table.insert(signs, { cf * c, ... }) end) end)
				table.insert(gone, self.own[b])
				if b.kind == "belt" then self:_flowBelt(b) elseif b.kind == "chute" then self:_flowWater(b) end
			elseif not b.fixed or b.kind == "stack" then
				local q = self:_proto(b)
				if q then
					local m = self.own[b]
					local base = W.cf(b.pos, b.qv, b.qw)
					local L = {}
					for _, e in q.L do
						local p = e[1]:Clone()
						p.CFrame = base * e[2]
						p.Parent = self.model
						table.insert(L, { p, e[2] })
					end
					for _, e in self:_signs(q.signs, self.model, base) do table.insert(L, e) end
					swap(m.L)
					m.L = L
					m.size = L[1][1].Size
				end
			end
		end
		self:_pause()
		local anew = { feet = {}, dancers = {}, flags = function(l) table.insert(lines, l) end }
		decor(k, s, P, function(cf, w, h, t, a, c, op) table.insert(signs, { cf, w, h, t, a, c, op }) end, anew)
		self:_pause()
		local L = k:bake("Seg" .. si, function() self:_pause() end)
		if L then
			local base = W.cf(o, vector.zero, 1)
			for _, e in L do
				e[1].CFrame = base * e[2]
				e[1].Parent = self.model
			end
			self:_signs(signs, self.model, base)
			for _, g in gone do swap(g) end
		end
		for _, l in lines do self:_flagline(s, l) end
		for _, d in anew.dancers do self:_dancer(d) end
		for _, f in anew.feet do self:_foot(f) end
		self:_pause()
	end
	self:_loose()
end
-- 물건이 흘러가는 면: 한 도막을 여러 장 늘어놓고 함께 민다
function Stage:_flow(proto, n, M, L, base, v)
	local parts = {}
	for i = 1, n do
		local p = proto[1]:Clone()
		p.CFrame = base
		p.Parent = self.model
		parts[i] = p
	end
	table.insert(self.flows, { p = parts, size = proto[1].Size, off = proto[2].Position, M = M, L = L, base = base, v = v, n = n })
end
function Stage:_flowBelt(b)
	local L = b.look
	local M, d = 1.6, if L.v > 0 then 1 else -1
	local key = "belt" .. d .. floor(L.w * 20)
	local q = self.made[key]
	if not q then
		local k = K.new()
		k:pen("mat")
		local w = L.w / 2 - 0.26
		local dark = K.C(self.P.belt[1])
		local pr = K.Print.new({ { -w, -M / 2 }, { w, -M / 2 }, { w, M / 2 }, { -w, M / 2 } }, dark)
		for i = 0, 9 do pr:rect(-w, (i + 0.1) * 0.16 - M / 2, w, (i + 0.55) * 0.16 - M / 2, K.shade(dark, 0.84)) end
		local cw, s = w - 0.45, (w - 0.45) * 0.55
		-- 도막 하나에 꺾쇠가 들어가도록 이웃 도막 것까지 세 번 찍는다
		for j = -2, 2 do
			for e = -1, 1, 2 do
				local y = (j * M + 0.55) * d
				pr:paint({ { 0, y }, { e * cw, y - d * s }, { e * cw, y - d * (s + 0.42) }, { 0, y - d * 0.42 } }, K.C(self.P.belt[2]))
			end
		end
		k:sheet(pr, function(x, z) return create(x, 0, z) end, create(0, 1, 0))
		local R = k:bake("belt", function() self:_pause() end)
		q = R and R[1] or false
		if q then q[1].CastShadow = false end
		self.made[key] = { L = { q }, signs = {} }
		q = self.made[key]
	end
	local n = math.ceil(L.l / M) + 1
	self:_flow(q.L[1], n, M, L.l, W.cf(b.pos, b.qv, b.qw) * CFrame.new(0, (L.h / 2 + 0.012) * 4, 0), L.v)
end
function Stage:_flowWater(b)
	local L = b.look
	for layer = 1, 2 do
		local M = 7
		local k = K.new()
		k:pen("foam")
		local seed = layer * 31
		local function R() seed += 1 return (sin(seed * 12.9898) * 43758.5453) % 1 end
		local up = create(0, 1, 0)
		for i = 1, 74 do -- 길쭉한 물거품
			local edge = R() < 0.45
			local x = if edge then (if R() < 0.5 then -1 else 1) * (L.w / 2 - 0.3 - R() * R() * 1.6) else (R() - 0.5) * (L.w - 1)
			local z, l, w = (R() - 0.5) * M, 0.25 + R() * R() * 1.5, 0.035 + R() * 0.07
			local n = 8
			local c = k:v(create(x, 0, z), up, K.C("#f4fcff"))
			local I = {}
			for q = 0, n - 1 do
				local a = q / n * TAU
				local j = 0.75 + 0.5 * R()
				I[q + 1] = k:v(create(x + cos(a) * w * j, 0, clamp(z + sin(a) * l * 0.5 * j, -M / 2, M / 2)), up, K.C("#eaf8ff"))
			end
			for q = 1, n do k.b:tri(c, I[q % n + 1], I[q]) end
		end
		local Q = k:bake("foam", function() self:_pause() end)
		if not Q then return end
		local p = Q[1]
		p[1].CastShadow = false
		p[1].Transparency = if layer == 1 then 0.12 else 0.4
		self.made["foam" .. layer] = { L = { p }, signs = {} }
		self:_flow(p, math.ceil(L.l / M) + 1, M, L.l, W.cf(b.pos, b.qv, b.qw) * CFrame.new(0, (L.h / 2 + 0.008 + layer * 0.006) * 4, 0), if layer == 1 then 8.5 else 6.2)
	end
end
-- 만국기 한 줄: 줄을 축으로 한꺼번에 흔들린다
local FLAG = { "#f23a36", "#ffc928", "#2472dc", "#2fae62", "#ffffff", "#ff7cab", "#7d5cff" }
function Stage:_flagline(s, l)
	local a, b = s:toWorld(l[1][1], l[1][2], l[1][3]), s:toWorld(l[2][1], l[2][2], l[2][3])
	local d = mag(b - a)
	local x = (b - a) / d
	local z = norm(cross(x, create(0, 1, 0)))
	local y = cross(z, x)
	local n = max(3, floor(d / 0.62 + 0.5))
	local k = K.new()
	k:pen("mat")
	local function at(u) return create((u - 0.5) * d, -sin(u * pi) * d * 0.055, 0) end
	k:grid(3, 16, function(i, j) local t = i / 3 * TAU return at(j / 16) + create(0, cos(t) * 0.014, sin(t) * 0.014), create(0, cos(t), sin(t)), K.C("#f4efe4") end)
	for i = 0, n - 1 do
		local p, q = at((i + 0.18) / n), at((i + 0.82) / n)
		local m = (p + q) / 2
		local c = K.C(FLAG[(i + s.i) % 7 + 1])
		local sw = 0.1 * sin(i * 2.1)
		for sd = -1, 1, 2 do
			local nn = norm(create(0.25 * sin(i * 1.7), 0.1, sd))
			local A1, A2, A3 = k:v(p, nn, c), k:v(q, nn, c), k:v(m + create(sw * 0.4, -0.46, sw), nn, K.shade(c, 0.92))
			if sd > 0 then k.b:tri(A1, A3, A2) else k.b:tri(A1, A2, A3) end
		end
	end
	local R = k:bake("flags", function() self:_pause() end)
	if not R then return end
	local m = (a + b) / 2
	local base = CFrame.fromMatrix(W.pos(m), V3(x.x, x.y, x.z), V3(y.x, y.y, y.z), V3(z.x, z.y, z.z))
	R[1][1].CFrame = base * R[1][2]
	R[1][1].Parent = self.model
	table.insert(self.flags, { p = R[1][1], cf = base, off = R[1][2], k = #self.flags * 1.3 })
end
function Stage:_dancer(d)
	local key = "dancer" .. d.a
	local q = self.made[key]
	if not q then
		q = { L = {}, signs = {} }
		for i, k in dancerKit(d.a, d.b) do
			local R = k:bake("dancer", function() self:_pause() end)
			if not R then return end
			q.L[i] = R[1]
		end
		self.made[key] = q
	end
	local o = { base = W.cf(d.p, vector.zero, 1) * A(0, d.ry, 0), seed = d.seed * 5, L = {} }
	for i, e in q.L do
		local p = e[1]:Clone()
		p.Parent = self.model
		o.L[i] = { p, e[2], p.Size }
	end
	table.insert(self.dancers, o)
end
-- 부표가 물에 닿는 자리의 거품 고리
function Stage:_foot(f)
	local q = self.made.foot
	if not q then
		local k = K.new()
		k:pen("foam")
		local up = create(0, 1, 0)
		for ring = 1, 3 do -- 안쪽은 촘촘, 바깥은 드문드문 끊긴 물결
			local n = 64
			local r0, r1 = ({ 1, 1.22, 1.5 })[ring], ({ 1.13, 1.28, 1.54 })[ring]
			for i = 0, n - 1 do
				local a, b = i / n * TAU, (i + 1) / n * TAU
				local function w(t, s) return 0.05 * math.noise(cos(t) * 2.2 + ring * 9, sin(t) * 2.2, s) + 0.06 * math.noise(cos(t) * 7, sin(t) * 7, s + ring) end
				local function th(t) return max(0, (if ring == 1 then 0.9 else 0.55) + (if ring == 1 then 0.8 else 2.4) * math.noise(cos(t) * 3.1 + ring * 4, sin(t) * 3.1, 2)) end
				local ta, tb = th(a), th(b)
				if ta + tb < 0.05 then continue end
				local function p(t, r, e) local R = r + w(t, 1) * 1.6 + e return create(cos(t) * R, 0, sin(t) * R) end
				local d = r1 - r0
				local c = K.C("#f6fdff")
				local I = { k:v(p(a, r0, 0), up, c), k:v(p(b, r0, 0), up, c), k:v(p(b, r0, d * tb), up, c), k:v(p(a, r0, d * ta), up, c) }
				k.b:tri(I[1], I[3], I[2])
				k.b:tri(I[1], I[4], I[3])
			end
		end
		local R = k:bake("foot", function() self:_pause() end)
		if not R then return end
		R[1][1].CastShadow, R[1][1].Transparency = false, 0.18
		q = { L = R, signs = {} }
		self.made.foot = q
	end
	local p = q.L[1][1]:Clone()
	local cf = CFrame.new(W.pos(create(f[1], 0.05, f[2]))) * A(0, f[1] * 3 + f[2], 0)
	p.CFrame = cf
	p.Parent = self.model
	table.insert(self.foam, { p = p, cf = cf, size = p.Size, r = f[3], k = f[1] + f[2] })
end
-- 무너진 상자벽에서 튀어나온 상자들
function Stage:_loose()
	local L = {}
	for i = 0, 3 do
		local k = K.new()
		k:parcel((3 - 0.5) / 3 - 0.02, 0.742, 0.86, i * 37 + 11)
		local R = k:bake("box", function() self:_pause() end)
		if not R then return end
		L[i + 1] = R[1]
	end
	self.made.loose = { L = L, signs = {} }
	self.loose = L
end

function Stage:event(e, race)
	if e.t ~= "crash" or not self.loose then return end
	local b = self.C.bodies[e.b]
	local s = self.C.segs[b.seg]
	local L = b.look
	local n = norm(create(e.n.x, 0, e.n.z))
	local V = clamp(e.v, 2, 9)
	for j = 0, 3 do
		for i = 0, 2 do
			while #self.fly >= 84 do table.remove(self.fly, 1).p:Destroy() end
			local lx, ly = (i - 1) * L.w / 3, (j + 0.5) * L.h / 4
			local c, sn = cos(s.yaw), sin(s.yaw)
			local pos = create(b.pos.x + c * lx, b.pos.y - L.h / 2 + ly, b.pos.z - sn * lx)
			local d = pos - e.pos
			local near = exp(-(d.x * d.x + d.z * d.z + (d.y - 0.2) ^ 2) * 0.35)
			local R = math.random
			local q = self.loose[(i + j * 2 + e.b) % 4 + 1]
			local p = q[1]:Clone()
			p.Parent = self.model
			table.insert(self.fly, { p = p, size = p.Size, off = q[2], s = s, y = b.pos.y - L.h / 2, t = 0, life = 7 + R() * 2.5, pos = pos, cf = A(0, s.yaw, 0), v = n * (V * (0.25 + 0.75 * near) + R() * 1.5) + create((R() - 0.5) * 2.6, 1.2 + near * 2.6 + R() * 1.2, (R() - 0.5) * 2.6), w = create(n.z, 0, -n.x) * (1.5 + R() * 4) + create(R() - 0.5, R() - 0.5, R() - 0.5) * 4 })
		end
	end
end
function Stage:ceremony() self.podium = true end
local function ss(a, e, x) local k = clamp((x - a) / (e - a), 0, 1) return k * k * (3 - 2 * k) end
-- 덩치 큰 장애물이 카메라나 내 앞을 가리면 고르게 비친다
function Stage:_veil(m, cf, rig, dt, me)
	local b = m.b
	local hm, st = b.kind == "hammer", b.kind == "stamp"
	local R = if hm then 1.9 elseif st then 1.35 else b.look.r
	local c = (cf * CFrame.new(if hm then -b.look.e * b.look.len * 4 else 0, if st then -b.look.len * 4 else 0, 0)).Position
	local eye = rig.cf.Position
	local d = (c - eye) / 4
	local L = d.Magnitude
	local k = ss(R + 0.7, R + 2.4, L)
	if me and L < 16 then
		local a = (me - eye) / 4
		local nl = a.Magnitude
		local nt = d:Dot(a) / max(nl, 0.01)
		local nr = sqrt(max(0, L * L - nt * nt))
		k = min(k, 1 - 0.75 * (1 - max(ss(R * 0.8, R * 1.2, nr), ss(nl + 0.3, nl + 1.4, nt))))
	end
	m.v = (m.v or 0) + (1 - k - (m.v or 0)) * min(1, dt * 9)
	local t = if m.v < 0.02 then 0 else floor(m.v * 20 + 0.5) / 20 * 0.95
	if m.t ~= t then
		m.t = t
		for _, q in m.L do if q[1].Name ~= "Part" then q[1].Transparency = t end end
	end
end
function Stage:update(race, al, dt, rig, me)
	local T = race.t - (1 - al) / 60
	local eye = rig.cf and rig.cf.Position or Vector3.zero
	for _, m in self.mov do
		local b = m.b
		if b.dead then
			if not m.gone then
				m.gone = true
				for _, q in m.L do q[1]:Destroy() end
				m.L = {}
			end
			continue
		end
		if b.kind == "podium" then
			local on = self.podium == true
			if m.on ~= on then
				m.on = on
				local cf = if on then W.cf(b.pos, b.qv, b.qw) else CFrame.new(0, -400, 0)
				for _, q in m.L do W.move(q[1], cf * q[2]) end
			end
			continue
		end
		local p = b.pos + b.vel * ((al - 1) / 60)
		local cf = W.cf(p, b.qv, b.qw)
		if b.kind == "stack" then
			local a
			if b.st.fake then a = (sin(race.t * 2.3 + b.id * 1.7) * 0.5 + sin(race.t * 5.1 + b.id) * 0.25) * 0.016
			elseif b.st.hit then
				local u = race.t - b.st.hit
				a = if u < 1.2 then 0.06 * b.st.k * exp(-u * 5.5) * sin(u * 30) else 0
				if not m.seal and m.size then -- 들이받은 자리에 찍히는 도장
					local s = sign(self.model, cf, 1.9, 1.2, "꽝", "#e8332c", "#e8332c", { clear = true, k = 1, edge = "#fff8ea", rot = -9 })
					m.seal = { s, CFrame.new(0, 0.48, (-b.look.l / 2 - 0.1) * 4), s.Size, race.t }
					table.insert(m.L, m.seal)
				end
			else continue end
			local h = b.look.h / 2 * 4
			cf = cf * CFrame.new(0, -h, 0) * (if b.st.fake then A(0, 0, -a) else A(a, 0, 0)) * CFrame.new(0, h, 0)
		elseif (b.kind == "hammer" or b.kind == "stamp" or b.kind == "orange") and m.size and rig.cf then self:_veil(m, cf, rig, dt, me) end
		for _, q in m.L do W.move(q[1], cf * q[2]) end
		if b.kind == "hammer" and m.size then
			local u = race.course.segs[b.seg].hamAt(race.t, b)
			local hit = if u > 1.27 and u < 1.72 then max(0, exp(-(u - 1.27) * 7) * 0.3 * (0.6 + 0.4 * cos((u - 1.27) * 40))) else 0
			if hit ~= m.hit then
				m.hit = hit
				m.L[1][1].Size = m.size * V3(1, 1 - hit, 1)
			end
		elseif b.kind == "tile" and m.size then
			local hot = if b.st.t and b.st.t >= 0 and b.st.t < 0.9 then floor(min(1, b.st.t / 0.3) * 8) / 8 else 0
			if hot ~= (m.hot or 0) then
				m.hot = hot
				for _, q in m.L do q[1].Color = Color3.new(1, 1, 1):Lerp(Color3.new(1, 0.36, 0.3), hot * 0.85) end
			end
		end
	end
	for _, f in self.flows do
		local off = f.v * T
		for i, p in f.p do
			local z0 = (i * f.M + off) % (f.n * f.M) - f.M
			local a, b = max(0, z0), min(f.L, z0 + f.M)
			if b - a < 0.03 then
				W.move(p, CFrame.new(0, -500, 0))
				continue
			end
			local w = (b - a) / f.M
			if p.Size.Z ~= f.size.Z * w then p.Size = f.size * V3(1, 1, w) end
			W.move(p, f.base * CFrame.new(f.off.X, f.off.Y, ((a + b) / 2 - f.L / 2) * 4))
		end
	end
	for _, q in self.flags do W.move(q.p, q.cf * A(0.22 * sin(T * 3.1 + q.k) + 0.1 * sin(T * 5.3 + q.k * 2), 0, 0) * q.off) end
	for _, q in self.foam do
		local s = q.r * (1 + 0.035 * sin(T * 1.25 + q.k))
		q.p.Size = q.size * V3(s, 1, s)
		W.move(q.p, q.cf * CFrame.new(0.5, 0, 0))
	end
	for _, d in self.dancers do
		if (d.base.Position - eye).Magnitude > 700 then continue end
		local t = T * 3.4 + d.seed
		local p0 = sway(H0, t)
		local top
		for i = 1, NS do
			local h1 = H0 + (H1 - H0) * i / NS
			local p1 = sway(h1, t)
			local y = norm(p1 - p0)
			local x = norm(cross(y, create(0, 0, 1)))
			local z = cross(x, y)
			local m = (p0 + p1) * 2
			local cf = CFrame.fromMatrix(V3(m.x, m.y, m.z), V3(x.x, x.y, x.z), V3(y.x, y.y, y.z), V3(z.x, z.y, z.z))
			W.move(d.L[i][1], d.base * cf * d.L[i][2])
			if i == 7 then
				for e = 1, 2 do
					local g = if e == 1 then -1 else 1
					W.move(d.L[NS + e][1], d.base * cf * CFrame.new(0, 0.1, 0) * A(0.25 * sin(T * 5.1 + d.seed + e * 2), 0.3 * sin(T * 3.7 + d.seed + e), g * (0.1 + 0.42 * sin(T * 7.4 + d.seed + g * 1.1))) * d.L[NS + e][2])
				end
			elseif i == NS then
				W.move(d.L[NS + 3][1], d.base * cf * CFrame.new(0, (4.7 - (H1 - (H1 - H0) / NS / 2)) * 4 - 0.1, 0) * A(0.3 * sin(T * 8 + d.seed), 0, 0.3 * cos(T * 6.3 + d.seed)) * d.L[NS + 3][2])
			end
			p0 = p1
		end
	end
	self:_boxes(race, T, dt)
end
-- 튀어나온 상자들: 화면에서만 구르는 가벼운 상자. 선수에게 채이고, 바닥 밖으로 나가면 바다에 빠진다
local BH = vector.create(0.41, 0.371, 0.43)
function Stage:_boxes(race, T, dt)
	dt = min(dt, 0.05)
	for i = #self.fly, 1, -1 do
		local q = self.fly[i]
		q.t += dt
		if q.t > q.life then
			q.p:Destroy()
			table.remove(self.fly, i)
			continue
		end
		if not q.rest then
			local cf = q.cf
			local v = q.v + create(0, -15 * dt, 0)
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local h = abs(x.Y) * BH.x + abs(y.Y) * BH.y + abs(z.Y) * BH.z -- 지금 자세에서 가장 낮은 모서리까지
			local p = q.pos + v * dt
			local lx, _, lz = q.s:toLocal(p)
			local floorY = if abs(lx) < q.s.W / 2 + 0.2 then q.y else -9
			local w = q.w
			if p.y - h < floorY and p.y > floorY - 0.5 then
				p = create(p.x, floorY + h, p.z)
				if v.y < -1.2 then
					v = create(v.x * 0.72, -v.y * 0.28, v.z * 0.72)
					w = w * 0.6 + create(v.z, 0, -v.x) * 0.5
				else
					v = create(v.x * (1 - 5 * dt), 0, v.z * (1 - 5 * dt))
					-- 가장 가까운 면으로 눕는다
					local b, by = x, 0
					for _, a in { x, y, z } do if abs(a.Y) > by then b, by = a * math.sign(a.Y), abs(a.Y) end end
					local t = b:Cross(Vector3.yAxis)
					w = create(t.X, t.Y, t.Z) * 9 + w * (1 - min(1, 9 * dt))
					if by > 0.9995 and mag(v) < 0.05 then q.rest = true end
				end
			elseif p.y < 0.1 and q.y > 0.5 then
				if not q.wet then
					q.wet = true
					if self.splash then self.splash(p) end
				end
				v = v * (1 - 4 * dt) + create(0, 13 * dt, 0)
				q.life = min(q.life, q.t + 1.4)
			end
			local a = mag(w) * dt
			if a > 1e-4 then
				local u = norm(w)
				cf = (CFrame.fromAxisAngle(V3(u.x, u.y, u.z), a) * cf):Orthonormalize()
			end
			q.cf, q.pos, q.v, q.w = cf, p, v, w
		end
		for _, r in race.runners do -- 달리는 발에 채인다
			local d = q.pos - r.pos
			if abs(d.x) < 0.75 and abs(d.z) < 0.75 and abs(d.y) < 1.1 and not r.out then
				local l = max(0.2, sqrt(d.x * d.x + d.z * d.z))
				if l < 0.72 then
					local sp = sqrt(r.vel.x ^ 2 + r.vel.z ^ 2)
					q.v = create(d.x / l * (1 + sp * 0.5) + r.vel.x * 0.35, max(q.v.y, sp * 0.22), d.z / l * (1 + sp * 0.5) + r.vel.z * 0.35)
					q.w = create(q.v.z, 0, -q.v.x) * 1.1
					q.rest = false
				end
			end
		end
		local k = if q.t > q.life - 0.5 then max(0.02, (q.life - q.t) / 0.5) else 1
		if k < 1 then q.p.Size = q.size * k end
		W.move(q.p, (q.cf + W.pos(q.pos)) * CFrame.new(q.off.Position * k))
	end
end
function Stage:destroy()
	self.alive = false
	self.proto = nil
	for _, q in self.made do if q then for _, e in q.L do if e and e[1] then e[1]:Destroy() end end end end
end
return Stage
