--!nonstrict
-- 언덕 마을 배달길의 뼈대 치수. 물리와 화면이 같은 숫자를 쓴다.
-- 좌표: +y 위, 창고는 z>0, 길은 -z로 내려가다가 골목에서 +x로 꺾인다. 바다는 y=0.
local Kit = require("../Kit")
local Bridge = require("../Bridge")
local Gate = require("../Gate")
local sm, sin, exp, max, min, abs = Kit.sm, math.sin, math.exp, math.max, math.min, math.abs

local L = {
	top = { x0 = -5, x1 = 4.6, z0 = -5.5, z1 = 0, y = 12 },
	stairs = { x0 = -4.2, x1 = 1.7, z0 = -14.5, z1 = -5.5, n = 12, rise = 0.3, run = 0.75 },
	ramp = { x0 = 1.7, x1 = 4.4, z0 = -14.5, z1 = -5.5 },
	mid = { x0 = -4.2, x1 = 4.6, z0 = -19, z1 = -14.5, y = 8.4 },
	alley1 = { x0 = -1.65, x1 = 1.65, z0 = -30, z1 = -19, y0 = 7.2, y1 = 8.4 },
	corner = { x0 = -1.65, x1 = 1.65, z0 = -33.3, z1 = -30, y = 7.2 },
	alley2 = { x0 = 1.65, x1 = 16, z0 = -33.3, z1 = -30, y = 7.2 },
	plaza = { x0 = 16, x1 = 21, z0 = -34.6, z1 = -28.7, y = 7.2 },
	bridge = { x0 = 21, x1 = 35, z = -31.65, hw = 1.02, open = 1.46, n = 14, missing = { {}, { 7 }, { 4, 10 }, { 3, 7, 11 } }, y = 7.2 },
	far = { x0 = 35, x1 = 39, z0 = -34.4, z1 = -28.9, y = 7.2 },
	slope = { x0 = 39, x1 = 47, z0 = -33.9, z1 = -29.4, y0 = 7.2, y1 = 9.4 },
	porch = { x0 = 47, x1 = 51.6, z0 = -34.4, z1 = -28.9, y = 9.4 },
	pad = { x = 49.3, z = -31.65, r = 1.55, y = 9.4 },
	gateX = 9, gateH = 2.5,
}

-- 언덕 지형 높이 (길 바깥). 떨어진 것들이 닿는 바닥이자 화면 속 산비탈.
local function terrain(x, z)
	-- 큰 비탈: 바다(-z)로 내려가고 산(+z)으로 올라간다
	local h = 13.2 + z * 0.42
	if z > 18 then h += (z - 18) * 0.22 end
	h += 2.2 * sin(x * 0.055 + 0.6) + 1.2 * sin(x * 0.13 + z * 0.05 + 2.0)
	-- 서쪽 끝, 동쪽 끝은 조금 더 솟은 능선
	h += 9 * sm(55, 120, x) + 7 * (1 - sm(-110, -45, x))
	-- 현관 쪽 언덕
	h += 5.6 * exp(-((x - 52) ^ 2) / 300 - ((z + 27) ^ 2) / 260)
	-- 해안선 완만하게
	if h < 1.5 then h = 1.5 + (h - 1.5) * 0.55 end
	-- 흔들다리 아래 골짜기: 바닷물이 들어온다
	local cx, w = 28 + 2.2 * sin((z + 31) * 0.09), 5.4 + max(0, -(z + 34)) * 0.28 - max(0, z + 24) * 0.075
	if w > 0.5 then
		local t = 1 - sm(w * 0.55, w + 2.6, abs(x - cx))
		h = h * (1 - t) + min(h, -2.2 + max(0, z + 16) * 0.42) * t
	end
	return h
end

local function terrainCut(x, z)
	local h = terrain(x, z)
	local function p(x0, x1, z0, z1, y) h = Kit.press(h, x, z, x0, x1, z0, z1, y) end
	p(-7, 7, 0, 15.6, 12)
	p(-5, 4.8, -5.5, 0, 12)
	for i = 0, 5 do p(-4.4, 4.6, -14.5 + i * 1.5, -13 + i * 1.5, 8.2 + i * 0.6) end
	p(-4.4, 4.8, -19, -14.5, 8.4)
	p(-2, 2, -33.6, -19, 7.2)
	p(1.6, 21, -34.6, -28.7, 7.2)
	p(35, 39, -34.6, -28.7, 7.2)
	for i = 0, 3 do p(39 + i * 2, 41 + i * 2, -34.2, -29.1, 7.2 + i * 0.55) end
	p(47, 57, -36, -27, 9.4)
	-- 서쪽 낭떠러지: 계단과 길목 왼쪽은 확 꺼져 있다
	if x < -4.3 and z > -22 and z < 1.5 then
		local d = -4.3 - x
		local t = sm(0, 0.6, d) * (1 - sm(9, 20, d)) * min(1, min(z + 22, 1.5 - z) / 3)
		local y = if z > -5.5 then 12 elseif z > -14.5 then 12 + (z + 5.5) * 0.4 else 8.4
		h = h * (1 - t) + min(h, y - 5.2) * t
	end
	return h
end

-- 단단한 길 구조물
local function solids()
	local out = {}
	local box, slope = Kit.kit(out)
	local T, W = 3, 0.35
	Kit.warehouse(box)
	local t, s, r, m = L.top, L.stairs, L.ramp, L.mid
	box(t.x0, t.x1, t.y - T, t.y, t.z0, -0.26, "floor")
	box(t.x1, t.x1 + 0.4, t.y - T, t.y + 2.4, t.z0 - 9, 0, "wall")
	box(t.x0 - 0.3, t.x0, t.y - T, t.y + 0.5, -3.6, 0, "curb")
	for i = 0, s.n - 1 do
		local y, z1 = 12 - s.rise * (i + 1), s.z1 - s.run * i
		box(s.x0, s.x1, y - 2, y, z1 - s.run, z1, "stair")
	end
	slope("z", r.x0, r.x1 + 0.2, 8.4, 12, r.z0, r.z1, "ramp")
	box(m.x0, m.x1, m.y - T, m.y, m.z0, m.z1, "floor")
	box(m.x1, m.x1 + 0.4, m.y - T, m.y + 2.4, m.z0 - 0.4, m.z1, "wall")
	-- 길목에서 골목으로 좁아지는 담
	local a, c, b = L.alley1, L.corner, L.alley2
	box(a.x1, m.x1 + 0.4, m.y - T, m.y + 2.1, m.z0 - W, m.z0, "wall")
	box(m.x0, a.x0, m.y - T, m.y + 1.5, m.z0 - W, m.z0, "wall")
	slope("z", a.x0, a.x1, a.y0, a.y1, a.z0, a.z1, "floor")
	box(a.x0 - W, a.x0, 5, 9.6, c.z0 - W, a.z1, "wall")
	box(a.x1, a.x1 + W, 5, 10.2, b.z1, a.z1, "wall")
	box(c.x0, c.x1, c.y - T, c.y, c.z0, c.z1, "floor")
	box(b.x0, b.x1, b.y - T, b.y, b.z0, b.z1, "floor")
	box(c.x0 - W, b.x1, 5, 8.9, b.z0 - W, b.z0, "wall")
	box(b.x0, b.x1, 5, 9.7, b.z1, b.z1 + W, "wall")
	local p, br, f = L.plaza, L.bridge, L.far
	box(p.x0, p.x1, p.y - T, p.y, p.z0, p.z1, "floor")
	box(p.x0, p.x1 - 0.4, p.y, p.y + 0.85, p.z0 - W, p.z0, "curb")
	box(p.x0, p.x1 - 0.4, p.y, p.y + 1.6, p.z1, p.z1 + W, "curb")
	-- 다리 입구 턱: 다리 폭만 뚫려 있다
	for _, x in { p.x1, f.x0 + 0.35 } do
		box(x - 0.35, x, 7.2, 8.25, br.z + br.open, p.z1, "curb")
		box(x - 0.35, x, 7.2, 8.25, p.z0, br.z - br.open, "curb")
	end
	box(f.x0, f.x1, f.y - T, f.y, f.z0, f.z1, "floor")
	box(f.x0, f.x1, f.y, f.y + 0.85, f.z0 - W, f.z0, "curb")
	box(f.x0, f.x1, f.y, f.y + 1.6, f.z1, f.z1 + W, "curb")
	local sl, o = L.slope, L.porch
	slope("x", sl.x0, sl.x1, sl.y0, sl.y1, sl.z0, sl.z1, "slope")
	box(sl.x0, sl.x1 + 0.2, 6, 9.9, sl.z1, sl.z1 + W, "curb")
	box(sl.x0, sl.x1 + 0.2, 6, 9.9, sl.z0 - W, sl.z0, "curb")
	box(f.x1 - 0.2, f.x1 + W, 7.2, 8.8, sl.z1, f.z1, "curb")
	box(f.x1 - 0.2, f.x1 + W, 7.2, 8.4, f.z0, sl.z0, "curb")
	box(o.x0, o.x1 + 0.6, o.y - T, o.y, o.z0, o.z1, "floor")
	box(o.x0, o.x1, o.y, o.y + 0.9, o.z0 - W, o.z0, "curb")
	box(o.x0, o.x1, o.y, o.y + 1.4, o.z1, o.z1 + W, "curb")
	box(o.x0 - 0.05, o.x0 + W, o.y, o.y + 0.9, o.z0, sl.z0, "curb")
	box(o.x0 - 0.05, o.x0 + W, o.y, o.y + 0.9, sl.z1, o.z1, "curb")
	box(o.x1, o.x1 + 0.6, o.y, o.y + 5, o.z0 - W, o.z1 + W, "house")
	return out
end

local W = math.pi / 2
return {
	id = "hill", L = L, name = "언덕 마을", shop = "언덕마을점", line = "바닷바람 부는 계단 마을", sections = { "창고 문", "내리막 계단", "꺾인 골목", "흔들다리", "현관 비탈" },
	raw = { { 0, 12, 11 }, { 0, 12, 0 }, { -0.6, 12, -5.5 }, { -0.6, 8.4, -14.5 }, { 0, 8.4, -19 }, { 0, 7.2, -30 }, { 0, 7.2, -31.65 }, { 1.65, 7.2, -31.65 }, { 16, 7.2, -31.65 }, { 21, 7.2, -31.65 }, { 35, 7.2, -31.65 }, { 39, 7.2, -31.65 }, { 47, 9.4, -31.65 }, { 49.3, 9.4, -31.65 } },
	cuts = { { 0, -2.6 }, { 0, -18.2 }, { 18.6, -31.65 }, { 36.4, -31.65 } },
	respawn = { { x = 0, y = 12, z = 6, yaw = math.pi }, { x = -0.4, y = 12, z = -2.8, yaw = math.pi }, { x = 0, y = 8.4, z = -17.6, yaw = math.pi }, { x = 18.2, y = 7.2, z = -31.65, yaw = W }, { x = 36.8, y = 7.2, z = -31.65, yaw = W } },
	pad = L.pad, house = { x = 51.6, y = 9.4, z = -31.65 }, face = { 1, 0 }, terrain = terrain, terrainCut = terrainCut, solids = solids, box = { -40, 80, -70, 30, 110 }, demo = { x = 25.5, y = 7.2, z = -31.65, fall = 1.2 },
	water = function(x) return if x > 21 and x < 36 then 0 else nil end, killY = 0.2,
	rails = { { -4.32, -5.2, -4.32, -0.2, 12, 12 }, { -4.05, -14.5, -4.05, -5.5, 8.4, 12 }, { -4.05, -18.8, -4.05, -14.5, 8.4, 8.4 } },
	hazards = function(g)
		local n, a, b = g.diff.id, L.alley2, table.clone(L.bridge) :: any
		g.gate = Gate.new(g, { x = L.gateX, h = L.gateH, warn = 1.0, close = 0.42, reopen = 0.55, open = ({ 4.6, 3.5, 3.0, 2.8 })[n], shut = ({ 1.4, 1.7, 1.7, 1.7 })[n], hit = ({ 3.4, 4.4, 6.4, 8.5 })[n], y = a.y, z0 = a.z0, z1 = a.z1 })
		b.missing, b.wind = L.bridge.missing[n], ({ 0.12, 0.34, 0.62, 1.0 })[n]
		g.bridge = Bridge.new(g, b)
		return { g.gate, g.bridge }
	end,
	bot = {
		lane = function(g, p) return if g.dragging and p.pos.z < -0.8 and p.pos.z > -15 then 3.05 else nil end,
		center = function(g, p) return not g.dragging or p.pos.z < -15 end,
		pull = { 57, 79 }, slow = { 61.5, 79 },
	},
}
