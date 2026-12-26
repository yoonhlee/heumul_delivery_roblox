--!nonstrict
-- 네온 야시장: 배달 오토바이가 쌩쌩 달리는 길을 건너 벨트 시장, 고장 난 간판 아래를 지나 승강기로 옥탑방까지.
local Kit = require("../Kit")
local Haz = require("../Hazards")
local Z = -34.6
local L = {
	top = { x0 = -5, x1 = 4.6, z0 = -4.6, z1 = 0, y = 12 },
	road = { z0 = -17.4, z1 = -4.6, y = 12, hw = 3.2, lanes = { { z = -7.1, dir = 1 }, { z = -14.9, dir = -1 } }, isl = { -13.1, -8.9 } },
	market = { x0 = -2.6, x1 = 2.6, z0 = -30.8, z1 = -17.4, y = 12, belts = { { z = -20.2, w = 2.7, dir = -1 }, { z = -24.2, w = 2.7, dir = 1 }, { z = -28.2, w = 2.7, dir = -1 } } },
	corner = { x0 = -2.6, x1 = 4.6, z0 = -37.4, z1 = -30.8, y = 12 },
	deck = { x0 = 4.6, x1 = 20.4, z = Z, hw = 1.6, y = 12, signs = { 8.6, 17 } },
	dockA = { x0 = 20.4, x1 = 24.4, z0 = Z - 2.5, z1 = Z + 2.5, y = 12 },
	ride = { a = { 26.35, 12, Z }, b = { 35.35, 17.4, Z }, half = { 1.9, 1.55 } },
	roofA = { x0 = 37.3, x1 = 41.4, z0 = Z - 3, z1 = Z + 3, y = 17.4 },
	plank = { x0 = 41.4, x1 = 47.6, z = Z, hw = 0.72, y = 17.4 },
	roofB = { x0 = 47.6, x1 = 54.2, z0 = Z - 3.4, z1 = Z + 3.4, y = 17.4 },
	pad = { x = 51.6, z = Z, r = 1.55, y = 17.4 },
	street = 3,
}
local function terrain() return L.street end
local function solids(n)
	local out = {}
	local box = Kit.kit(out)
	local T, y = 1.2, 12
	Kit.warehouse(box)
	local t, r, m, c, d, A, a, b, p = L.top, L.road, L.market, L.corner, L.deck, L.dockA, L.roofA, L.roofB, L.plank
	box(t.x0, t.x1, y - T, y, t.z0, -0.26, "floor")
	box(-34, 34, y - T, y, r.z0, r.z1, "road") -- 큰길
	-- 인도 담: 길 양옆은 막혀 있어 옆으로 새지 않는다
	box(-7.2, -5, y, y + 1.1, t.z0 - 0.1, t.z0 + 0.1, "rail")
	box(4.6, 7.2, y, y + 1.1, t.z0 - 0.1, t.z0 + 0.1, "rail")
	box(-7.2, -2.6, y, y + 1.1, r.z0 - 0.1, r.z0 + 0.1, "rail")
	box(2.6, 7.2, y, y + 1.1, r.z0 - 0.1, r.z0 + 0.1, "rail")
	-- 시장: 벨트 사이 바닥
	local C = { m.z1 }
	for _, q in m.belts do
		table.insert(C, q.z + q.w / 2)
		table.insert(C, q.z - q.w / 2)
	end
	table.insert(C, m.z0)
	for i = 1, #C, 2 do
		box(m.x0, m.x1, y - T, y, C[i + 1], C[i], "floor")
		box(m.x0 - 0.3, m.x0, y, y + 1.1, C[i + 1], C[i], "stall")
		box(m.x1, m.x1 + 0.3, y, y + 1.1, C[i + 1], C[i], "stall")
	end
	for _, q in m.belts do
		box(m.x0, m.x1, y - T, y - 0.24, q.z - q.w / 2, q.z + q.w / 2, "under")
		-- 벨트가 시작되는 쪽엔 좌판, 끝나는 쪽은 뻥 뚫렸다
		if q.dir > 0 then box(m.x0 - 0.3, m.x0, y, y + 1.1, q.z - q.w / 2, q.z + q.w / 2, "stall") else box(m.x1, m.x1 + 0.3, y, y + 1.1, q.z - q.w / 2, q.z + q.w / 2, "stall") end
	end
	box(c.x0, c.x1, y - T, y, c.z0, c.z1, "floor")
	box(c.x0 - 0.3, c.x0, y, y + 1.1, c.z0 - 0.3, c.z1, "rail")
	box(c.x0, c.x1, y, y + 1.1, c.z0 - 0.3, c.z0, "rail")
	box(m.x1, c.x1, y, y + 1.1, c.z1 - 0.1, c.z1 + 0.1, "rail")
	box(c.x1 - 0.1, c.x1 + 0.1, y, y + 1.1, c.z0, Z - d.hw, "rail")
	box(c.x1 - 0.1, c.x1 + 0.1, y, y + 1.1, Z + d.hw, c.z1, "rail")
	box(d.x0, d.x1, y - 0.5, y, Z - d.hw, Z + d.hw, "deck")
	box(A.x0, A.x1, y - T, y, A.z0, A.z1, "floor")
	box(a.x0, a.x1, a.y - T, a.y, a.z0, a.z1, "roof")
	local hw = if n > 0 then p.hw else 1.2
	box(p.x0, p.x1, p.y - 0.12, p.y, Z - hw, Z + hw, "plank")
	box(b.x0, b.x1 + 0.6, b.y - T, b.y, b.z0, b.z1, "roof")
	box(b.x1, b.x1 + 0.6, b.y, b.y + 4.6, b.z0, b.z1, "house")
	local q, w = L.ride.half[2] + 0.1, 0.1
	for _, s in { -1, 1 } do
		local function side(D)
			local z = if s < 0 then D.z0 else D.z1
			box(D.x0, D.x1, D.y, D.y + 1.0, z - w, z + w, "rail")
		end
		local function fin(D, x, h) box(x - w, x + w, D.y, D.y + 1.0, if s < 0 then D.z0 else Z + h, if s < 0 then Z - h else D.z1, "rail") end
		side(A)
		fin(A, A.x0 + w, d.hw)
		fin(A, A.x1 - w, q)
		side(a)
		fin(a, a.x0 + w, q)
		fin(a, a.x1 - w, 1.4)
		side(b)
		fin(b, b.x0 + w, 1.4)
	end
	return out
end
local W = math.pi / 2
return {
	id = "neon", L = L, name = "네온 야시장", shop = "네온야시장점", line = "비 오는 밤, 불빛 번지는 도시", sections = { "창고 문", "오토바이 길", "벨트 시장", "흔들 간판", "화물 승강기", "옥상 널빤지" },
	raw = { { 0, 12, 11 }, { 0, 12, 0 }, { 0, 12, -17.4 }, { 0, 12, -30.8 }, { 0, 12, Z }, { 4.6, 12, Z }, { 20.4, 12, Z }, { 24.4, 12, Z }, { 26.35, 12, Z }, { 35.35, 17.4, Z }, { 41.4, 17.4, Z }, { 47.6, 17.4, Z }, { 51.6, 17.4, Z } },
	cuts = { { 0, -3.0 }, { 0, -17.6 }, { 3.4, Z }, { 20.8, Z }, { 38.6, Z } },
	respawn = { { x = 0, y = 12, z = 6, yaw = math.pi }, { x = 0, y = 12, z = -2.4, yaw = math.pi }, { x = 0, y = 12, z = -18.0, yaw = math.pi }, { x = 1.2, y = 12, z = Z, yaw = W }, { x = 21.8, y = 12, z = Z, yaw = W }, { x = 39, y = 17.4, z = Z, yaw = W } },
	pad = L.pad, house = { x = 54.2, y = 17.4, z = Z }, face = { 1, 0 }, terrain = terrain, terrainCut = terrain, solids = solids, box = { -40, 80, -75, 30, 40 }, demo = { x = 0, y = 12, z = -5.5, fall = 1.2 }, water = function() return nil end, killY = 2.4, dry = "street",
	rails = { { -2.66, -21.6, -2.66, -18.8, 12, 12 }, { 2.66, -25.6, 2.66, -22.8, 12, 12 }, { -2.66, -29.6, -2.66, -26.8, 12, 12 }, { 4.6, Z - 1.66, 20.4, Z - 1.66, 12, 12 }, { 4.6, Z + 1.66, 20.4, Z + 1.66, 12, 12 }, { 41.4, Z - 1.34, 47.6, Z - 1.34, 17.4, 17.4 }, { 41.4, Z + 1.34, 47.6, Z + 1.34, 17.4, 17.4 } },
	hazards = function(g)
		local n, r, duo = g.diff.id, L.road, g.nPlayers > 1
		local T = ({ 5.4, 4.3, 3.4, 3.0 })[n] + (if duo then ({ 0, 0, 0.3, 0.6 })[n] else 0) -- 둘이 들면 행렬이 길어지는 만큼 틈도 넓힌다
		g.bikes = Haz.Crosser.new(g, { kind = "bike", ax = "z", ox = 0, oz = r.z1, y = 12, hw = r.hw, r = 0.6, speed = ({ 8, 9.5, 10.5, 12 })[n], kp = 3.8, kc = ({ 4.2, 4.8, 5.6, 6.4 })[n], dv = ({ 4.2, 4.6, 6.0, 7.2 })[n], prof = { { -32, 12 }, { 32, 12 } }, lanes = { { u = r.z1 - r.lanes[1].z, dir = 1, period = T, phase = T * 0.05 }, { u = r.z1 - r.lanes[2].z, dir = -1, period = T, phase = T * 0.45 } } })
		local m, items = L.market, {}
		for _, b in m.belts do table.insert(items, { u = m.z1 - b.z, w = b.w, dir = b.dir }) end
		g.belt = Haz.Belt.new(g, { kind = "belt", ax = "z", ox = 0, oz = m.z1, y = 12, hw = 2.6, speed = ({ 0.7, 1.1, 1.65, 1.9 })[n], items = items })
		local d = L.deck
		g.swing = Haz.Swing.new(g, { ax = "x", ox = d.x0, oz = Z, py = 18.6, len = 5.2, amp = 0.98, period = ({ 6.8, 5.7, 5.1, 5.0 })[n] + (if duo then ({ 0, 0, 0.3, 0.6 })[n] else 0), half = { 0.2, 1.15, 0.75 }, hw = d.hw, kc = ({ 4.0, 5.0, 6.2, 7.2 })[n], dv = ({ 3.8, 4.3, 5.2, 6.2 })[n], items = { { u = d.signs[1] - d.x0, phase = 0 }, { u = d.signs[2] - d.x0, phase = 0.3 } } })
		g.ride = Haz.Ride.new(g, { kind = "lift", ax = "x", ox = L.ride.a[1], oz = Z, a = L.ride.a, b = L.ride.b, half = L.ride.half, mu = 0.6, side = if n == 1 then 0.9 else 0, time = ({ 5.6, 5.4, 4.8, 4.2 })[n], tilt = ({ 0.03, 0.06, 0.28, 0.42 })[n], max = ({ 0.03, 0.06, 0.20, 0.30 })[n], sway = ({ 0, 0, 0.05, 0.09 })[n] })
		return { g.bikes, g.belt, g.swing, g.ride }
	end,
	bot = {},
}
