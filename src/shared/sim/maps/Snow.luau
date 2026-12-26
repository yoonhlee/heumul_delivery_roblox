--!nonstrict
-- 눈꽃 산장: 얼음 비탈을 내려가 눈덩이가 구르는 길, 칼바람 능선을 지나 곤돌라를 타고 산장까지.
local Kit = require("../Kit")
local Haz = require("../Hazards")
local sm, sin, exp, max, min, abs, vec = Kit.sm, math.sin, math.exp, math.max, math.min, math.abs, vector.create
local Z = -25.4
local L = {
	top = { x0 = -5, x1 = 4.6, z0 = -5.5, z1 = 0, y = 12 },
	ice = { x0 = -2.5, x1 = 2.5, z0 = -20.5, z1 = -5.5, y0 = 7.8, y1 = 12, gap = { -16.2, -12.2 } },
	basin = { x0 = -3.4, x1 = 5.5, z0 = -28.4, z1 = -20.5, y = 7.8 },
	road = { x0 = 5.5, x1 = 21.5, z = Z, hw = 2.3, y0 = 7.8, y1 = 8.6, lanes = { 9.2, 16.4 } },
	ridge = { x0 = 21.5, x1 = 40, z = Z, hw = 1.4, y = 8.6, rocks = { 27, 34.4 } },
	dockA = { x0 = 40, x1 = 44, z0 = Z - 2.6, z1 = Z + 2.6, y = 8.6 },
	ride = { a = { 46.05, 8.6, Z }, b = { 59.95, 12.6, Z }, half = { 2.0, 1.6 } },
	dockB = { x0 = 62, x1 = 64, z0 = Z - 2.6, z1 = Z + 2.6, y = 12.6 },
	porch = { x0 = 64, x1 = 69.6, z0 = Z - 3.2, z1 = Z + 3.2, y = 12.6 },
	pad = { x = 67, z = Z, r = 1.55, y = 12.6 },
}
-- 땅: 북쪽(-z)은 골짜기로 떨어지고 남쪽(+z)은 설산으로 솟는다
local function terrain(x, z)
	local h = 9.5 + (z + 14) * 0.5
	if z > 6 then h += (z - 6) * 0.35 end
	h += 2.0 * sin(x * 0.06 + 1.1) + 1.1 * sin(x * 0.15 + z * 0.07) + 0.5 * sin(z * 0.31 + x * 0.11)
	h += 10 * sm(70, 125, x) + 8 * (1 - sm(-100, -40, x))
	h += 5 * exp(-((x - 12) ^ 2) / 140 - ((z + 9) ^ 2) / 90) -- 눈덩이가 굴러 내려오는 언덕
	h += 9.5 * exp(-((x - 70) ^ 2) / 170 - ((z + 21) ^ 2) / 260) -- 산장이 앉은 언덕
	if h < -2 then h = -2 + (h + 2) * 0.35 end
	local t = 1 - sm(3.6, 8.2, abs(x - 53 - 1.5 * sin(z * 0.08))) -- 곤돌라 아래 골짜기
	return h * (1 - t) + min(h, -6 + max(0, z + 18) * 0.5) * t
end
-- 눈덩이 길의 높이: v = 길 가운데에서 언덕 쪽으로 간 거리
local CHUTE = { { 17, 15.6 }, { 12, 13.4 }, { 7, 10.9 }, { 3.6, 8.9 }, { 2.3, 8.25 }, { -2.3, 8.25 }, { -3.4, 7.6 }, { -5, 5.4 }, { -7, 1.0 }, { -8, -3 } }
L.CHUTE = CHUTE
local function chuteY(v)
	for i = 2, #CHUTE do
		if v >= CHUTE[i][1] then
			local a, b = CHUTE[i - 1], CHUTE[i]
			return b[2] + (a[2] - b[2]) * math.clamp((v - b[1]) / (a[1] - b[1]), 0, 1)
		end
	end
	return -3
end
local function terrainCut(x, z)
	local h, I = terrain(x, z), L.ice
	local function p(x0, x1, z0, z1, y, m: number?) h = Kit.press(h, x, z, x0, x1, z0, z1, y, m) end
	p(-7, 7, 0, 15.6, 12)
	p(-5, 4.8, -5.5, 0, 12)
	for i = 0, 7 do
		local z1 = I.z1 - i * 15 / 8
		p(-3, 3, z1 - 15 / 8, z1, I.y1 - (i + 1) * 4.2 / 8)
	end
	p(-3.6, 5.6, -28.8, -20.5, 7.8)
	for i = 0, 3 do p(5.5 + i * 4, 9.5 + i * 4, Z - 2.6, Z + 2.6, 7.8 + i * 0.2) end
	p(21.5, 40, Z - 1.5, Z + 1.5, 8.6, 0.7)
	p(40, 44, Z - 2.8, Z + 2.8, 8.6)
	p(62, 76, Z - 4.4, Z + 4.4, 12.6)
	-- 서쪽 낭떠러지(얼음 비탈 왼쪽), 눈길과 능선의 북쪽, 능선 남쪽
	local function drop(d, y, e)
		local t = sm(0, 0.7, d) * (1 - sm(10, 24, d)) * math.clamp(e, 0, 1)
		h = h * (1 - t) + min(h, y) * t
	end
	if x < -2.7 then drop(-2.7 - x, 4, min(z + 26, -6 - z) / 3) end
	if z < Z - 2.4 and x > 3 then drop(Z - 2.4 - z, 2, min(x - 3, 46 - x) / 3) end
	if z < Z - 1.4 and x > 21 then drop(Z - 1.4 - z, 2.4, min(x - 21, 41 - x) / 1.5) end
	if z > Z + 1.45 and x > 22 then drop((z - Z - 1.45) * 0.9, 2.8, min(x - 22, 41 - x) / 1.5) end
	-- 눈덩이 홈
	if x > 5 and x < 22 and z > Z + 2.3 and z < Z + 20 then
		for _, lx in L.road.lanes do
			local d = abs(x - lx)
			if d < 1.9 then h += (chuteY(z - Z) - 0.05 - h) * (1 - sm(0.9, 1.9, d)) end
		end
	end
	return h
end
local function solids()
	local out = {}
	local box, slope = Kit.kit(out)
	local T = 3
	Kit.warehouse(box)
	local t, I, b, r, g, A, B, P = L.top, L.ice, L.basin, L.road, L.ridge, L.dockA, L.dockB, L.porch
	box(t.x0, t.x1, t.y - T, t.y, t.z0, -0.26, "floor")
	box(t.x1, t.x1 + 0.4, t.y - T, t.y + 1.1, t.z0, 0, "bank")
	box(t.x0 - 0.3, t.x0, t.y - T, t.y + 0.7, t.z0, 0, "bank")
	box(t.x0, I.x0 - 0.35, t.y - T, t.y + 0.7, t.z0 - 0.4, t.z0, "bank")
	box(I.x1 + 0.35, t.x1 + 0.4, t.y - T, t.y + 1.1, t.z0 - 0.4, t.z0, "bank")
	slope("z", I.x0, I.x1, I.y0, I.y1, I.z0, I.z1, "ice", 0.03)
	local function y(z) return I.y0 + (I.y1 - I.y0) * (z - I.z0) / (I.z1 - I.z0) end
	local function bank(x0, x1, z0, z1, h) slope("z", x0, x1, y(z0) + h, y(z1) + h, z0, z1, "bank", 0.15) end
	bank(I.x1, I.x1 + 0.7, I.z0, I.z1, 0.75)
	bank(I.x0 - 0.7, I.x0, I.gap[2], I.z1, 0.75)
	bank(I.x0 - 0.7, I.x0, I.z0, I.gap[1], 0.75)
	box(b.x0, b.x1, b.y - T, b.y, b.z0, b.z1, "floor")
	box(b.x0 - 0.5, b.x0, b.y - T, b.y + 0.9, b.z0 - 0.6, b.z1, "bank")
	table.insert(out, { c = vec((b.x0 + b.x1) / 2, b.y + 0.55, b.z0 - 0.3), h = vec((b.x1 - b.x0) / 2, 0.75, 0.6), tag = "cushion", soft = true })
	box(I.x1 + 0.7, b.x1 + 0.5, b.y - T, b.y + 1.6, b.z1, b.z1 + 0.6, "bank")
	box(b.x0, I.x0 - 0.7, b.y - T, b.y + 0.9, b.z1, b.z1 + 0.6, "bank")
	box(b.x1, b.x1 + 0.5, b.y - T, b.y + 1.2, r.z + r.hw, b.z1 + 0.6, "bank")
	box(b.x1, b.x1 + 0.5, b.y - T, b.y + 0.8, b.z0 - 0.6, r.z - r.hw, "bank")
	slope("x", r.x0, r.x1, r.y0, r.y1, r.z - r.hw, r.z + r.hw, "floor")
	-- 눈덩이 홈 사이의 눈 둑 (산 쪽)
	local c = { r.x0, r.lanes[1] - 1.15, r.lanes[1] + 1.15, r.lanes[2] - 1.15, r.lanes[2] + 1.15, r.x1 }
	for i = 1, #c, 2 do box(c[i], c[i + 1], 6, r.y0 + 0.9 + (c[i] - r.x0) * 0.057, r.z + r.hw, r.z + r.hw + 0.6, "bank") end
	box(g.x0, g.x1, g.y - T, g.y, g.z - g.hw, g.z + g.hw, "floor")
	for _, x in g.rocks do box(x - 1.7, x + 1.7, g.y - 1, g.y + 2.1, g.z - g.hw - 0.75, g.z - g.hw + 0.05, "rock") end
	box(A.x0, A.x1, A.y - T, A.y, A.z0, A.z1, "floor")
	box(B.x0, B.x1, B.y - T, B.y, B.z0, B.z1, "floor")
	local q = L.ride.half[2] + 0.1
	for _, D in { A, B } do
		for _, d in { -1, 1 } do
			local z = if d < 0 then D.z0 else D.z1
			box(D.x0, D.x1, D.y, D.y + 0.95, z - 0.1, z + 0.1, "rail")
			box(if D == A then D.x1 - 0.2 else D.x0, if D == A then D.x1 else D.x0 + 0.2, D.y, D.y + 0.95, if d < 0 then D.z0 else Z + q, if d < 0 then Z - q else D.z1, "rail")
			if D == A then box(D.x0, D.x0 + 0.2, D.y, D.y + 0.95, if d < 0 then D.z0 else Z + g.hw, if d < 0 then Z - g.hw else D.z1, "rail") end
		end
	end
	box(P.x0, P.x1 + 0.6, P.y - T, P.y, P.z0, P.z1, "floor")
	for _, z in { P.z0, P.z1 } do box(P.x0, P.x1, P.y, P.y + 0.95, z - 0.1, z + 0.1, "rail") end
	box(P.x1, P.x1 + 0.6, P.y, P.y + 5, P.z0 - 0.4, P.z1 + 0.4, "house")
	return out
end
local cg, W = L.ride, math.pi / 2
return {
	id = "snow", L = L, name = "눈꽃 산장", shop = "눈꽃산장점", line = "미끄럽고 바람 부는 겨울 산", sections = { "창고 문", "얼음 비탈", "눈덩이 길", "칼바람 능선", "곤돌라" },
	raw = { { 0, 12, 11 }, { 0, 12, 0 }, { 0, 12, -5.5 }, { 0, 7.8, -20.5 }, { 0, 7.8, Z }, { 5.5, 7.8, Z }, { 21.5, 8.6, Z }, { 40, 8.6, Z }, { 44, 8.6, Z }, { 46.05, 8.6, Z }, { 59.95, 12.6, Z }, { 64, 12.6, Z }, { 67, 12.6, Z } },
	cuts = { { 0, -4.2 }, { 3.6, Z }, { 20.4, Z }, { 40.6, Z } },
	respawn = { { x = 0, y = 12, z = 6, yaw = math.pi }, { x = 0, y = 12, z = -3.2, yaw = math.pi }, { x = 1.2, y = 7.8, z = Z, yaw = W }, { x = 20.6, y = 8.62, z = Z, yaw = W }, { x = 41.4, y = 8.6, z = Z, yaw = W } },
	pad = L.pad, house = { x = 69.6, y = 12.6, z = Z }, face = { 1, 0 }, terrain = terrain, terrainCut = terrainCut, solids = solids, box = { -40, 100, -80, 30, 124 }, demo = { x = 46.0, y = 8.6, z = Z, fall = 1.2 }, water = function() return nil end, killY = -12, dry = "snow",
	rails = { { -2.56, -16.2, -2.56, -12.2, 9.0, 10.12 }, { 5.5, Z - 2.36, 21.5, Z - 2.36, 7.8, 8.6 }, { 21.5, Z - 1.46, 40, Z - 1.46, 8.6, 8.6 }, { 21.5, Z + 1.46, 40, Z + 1.46, 8.6, 8.6 } },
	hazards = function(g)
		local n, r, q, duo = g.diff.id, L.road, L.ridge, g.nPlayers > 1
		g.wind = Haz.Wind.new(g, { ax = "x", ox = q.x0, oz = Z, len = q.x1 - q.x0, hw = q.hw, y = q.y, dir = 1, acc = ({ 12, 16, 20, 23 })[n], on = ({ 1.5, 1.8, 2.0, 2.1 })[n], off = ({ 4.8, 3.9, 3.3, 3.1 })[n], warn = 1.1, phase = 0, shelters = { { u = q.rocks[1] - q.x0, w = 2.0 }, { u = q.rocks[2] - q.x0, w = 2.0 } } })
		local T = ({ 5.2, 4.2, 3.6, 3.15 })[n] + (if duo then ({ 0, 0, 0.3, 0.65 })[n] else 0) -- 둘이 들면 행렬이 길어지는 만큼 틈도 넓다
		g.balls = Haz.Crosser.new(g, { kind = "ball", ax = "x", ox = r.x0, oz = Z, hw = r.hw, r = 0.85, speed = ({ 6, 7, 7.6, 8.4 })[n], kp = 3.6, kc = 4.2, dv = 4.0, prof = CHUTE, lanes = { { u = r.lanes[1] - r.x0, period = T, phase = T * 0.1 }, { u = r.lanes[2] - r.x0, period = T, phase = T * 0.55 } } })
		g.ride = Haz.Ride.new(g, { kind = "gondola", ax = "x", ox = cg.a[1], oz = Z, a = cg.a, b = cg.b, half = cg.half, mu = 0.4, side = if n == 1 then 0.9 else 0, time = ({ 6.4, 6.2, 5.6, 5 })[n], tilt = ({ 0.16, 0.26, 0.32, 0.38 })[n], max = ({ 0.12, 0.2, 0.25, 0.29 })[n], sway = ({ 0.01, 0.03, 0.06, 0.09 })[n] })
		return { g.wind, g.balls, g.ride }
	end,
	bot = {},
}
