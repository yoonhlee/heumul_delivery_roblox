--!nonstrict
-- 붉은 협곡: 모래 폭포가 쏟아지는 벼랑길, 무너지는 돌다리, 쿵돌이 신전, 회오리 언덕을 지나 오아시스 집까지.
local Kit = require("../Kit")
local Haz = require("../Hazards")
local sm, sin, max, min, abs = Kit.sm, math.sin, math.max, math.min, math.abs
local Z = -26.6
local L = {
	top = { x0 = -5, x1 = 4.6, z0 = -5.5, z1 = 0, y = 12 },
	ledge = { x0 = -2.1, x1 = 2.2, z0 = -22.4, z1 = -5.5, y0 = 9.4, y1 = 12, falls = { -9.6, -17.6 }, w = 2 },
	corner = { x0 = -2.6, x1 = 4.6, z0 = -29.6, z1 = -22.4, y = 9.4 },
	slab = { x0 = 4.6, n = 11, w = 1.55, z = Z, hw = 1.65, y = 9.4, solid = { { 0, 3, 7, 10 }, { 0, 3, 7, 10 }, { 0, 5, 10 }, { 0, 10 } } },
	temple = { x0 = 21.65, x1 = 36.4, z0 = Z - 2.3, z1 = Z + 2.3, y = 9.4, heads = { 25.0, 32.8 } },
	hill = { x0 = 36.4, x1 = 52.4, z0 = Z - 4, z1 = Z + 4, y0 = 9.4, y1 = 12.2, tw = { 40.8, 48.4 } },
	yard = { x0 = 52.4, x1 = 58.2, z0 = Z - 4, z1 = Z + 4, y = 12.2 },
	pad = { x = 55.5, z = Z, r = 1.55, y = 12.2 },
}
local function terrain(x, z)
	-- 넓은 협곡: 강은 z -44 근처를 동서로 흐르고, 남쪽은 붉은 절벽
	local rz = -47 + 4 * sin(x * 0.07 + 0.5)
	local d = abs(z - rz)
	local h = -1.6 + sm(4.5, 9, d) * 2.6 + max(0, d - 9) * 0.05
	if z > rz then
		local e = z - (-33 + 1.6 * sin(x * 0.21) + 1.2 * sin(x * 0.09 + 2))
		h += sm(0, 2.6, e) * 3.6 + sm(5, 8.4, e + 0.8 * sin(x * 0.3)) * 3.4 + sm(0, 40, z + 18) * 5
	else
		h += sm(12, 15, d) * 5 + sm(19, 22.5, d + 1.4 * sin(x * 0.17)) * 7 + sm(30, 34, d + 2 * sin(x * 0.11 + 1)) * 8
	end
	local t = (1 - sm(4.6, 7.6, abs(x - 13 - 1.2 * sin(z * 0.16)))) * (1 - sm(-17, -10, z)) -- 다리 아래로 갈라진 틈: 강물이 들어온다
	return h * (1 - t) + min(h, -1.2 + max(0, z + 24) * 0.35) * t
end
local function terrainCut(x, z)
	local h = terrain(x, z)
	if x > 2.6 and z < -3 and z > -24.5 then -- 벼랑길 오른쪽 절벽: 모래가 쏟아지는 곳
		local e = x - 2.6
		h = max(h, 9 + sm(0, 0.9, e) * 9 + sm(3, 5, e) * 3.5 - (1 - sm(-24.5, -20.5, z)) * 12 - sm(9, 17, x) * 14)
	end
	local function p(x0, x1, z0, z1, y, m: number?) h = Kit.press(h, x, z, x0, x1, z0, z1, y, m) end
	p(-7, 7, 0, 15.6, 12)
	p(-5, 4.8, -5.5, 0, 12)
	for i = 0, 5 do p(-2.3, 2.35, -5.5 - (i + 1) * 2.82, -5.5 - i * 2.82, 12 - (i + 1) * 0.433, 0.3) end
	p(-2.8, 4.7, -29.8, -22.4, 9.4)
	p(21.7, 36.4, Z - 2.9, Z + 2.9, 9.4)
	for i = 0, 3 do p(36.4 + i * 4, 40.4 + i * 4, Z - 4.3, Z + 4.3, 9.4 + i * 0.7) end
	p(52.4, 66, Z - 4.4, Z + 4.4, 12.2)
	if x < -2.2 and z < -4 and z > -31 then
		local e = -2.2 - x
		local t = sm(0, 0.7, e) * (1 - sm(12, 26, e)) * min(1, min(z + 31, -4 - z) / 3)
		h = h * (1 - t) + min(h, 2) * t
	end
	return h
end
local function solids()
	local out = {}
	local box, slope = Kit.kit(out)
	local T = 3
	Kit.warehouse(box)
	local t, l, c, m, h, y = L.top, L.ledge, L.corner, L.temple, L.hill, L.yard
	box(t.x0, t.x1, t.y - T, t.y, t.z0, -0.26, "floor")
	box(t.x1, t.x1 + 0.4, t.y - T, t.y + 3, t.z0, 0, "cliff")
	box(t.x0 - 0.3, t.x0, t.y - T, t.y + 0.7, t.z0, 0, "curb")
	box(t.x0, l.x0, t.y - T, t.y + 0.7, t.z0 - 0.3, t.z0, "curb")
	box(l.x1, t.x1 + 0.4, t.y - T, t.y + 3, t.z0 - 0.3, t.z0, "cliff")
	slope("z", l.x0, l.x1, l.y0, l.y1, l.z0, l.z1, "floor")
	box(l.x1, l.x1 + 1, l.y0 - T, l.y1 + 4, l.z0, l.z1, "cliff")
	box(c.x0, c.x1, c.y - T, c.y, c.z0, c.z1, "floor")
	box(l.x1, c.x1 + 0.3, c.y - T, c.y + 3, c.z1, c.z1 + 0.6, "cliff")
	box(c.x0 - 0.3, c.x0, c.y, c.y + 0.7, c.z0 - 0.3, c.z1, "curb")
	box(c.x0, c.x1, c.y, c.y + 0.7, c.z0 - 0.3, c.z0, "curb")
	box(c.x1 - 0.3, c.x1, c.y, c.y + 0.9, c.z0, Z - L.slab.hw, "curb")
	box(c.x1 - 0.3, c.x1, c.y, c.y + 0.9, Z + L.slab.hw, c.z1, "curb")
	box(m.x0, m.x1, m.y - T, m.y, m.z0, m.z1, "floor")
	box(m.x0, m.x1, m.y, m.y + 1.5, m.z0 - 0.5, m.z0, "wall")
	box(m.x0, m.x1, m.y, m.y + 1.5, m.z1, m.z1 + 0.5, "wall")
	box(h.x0 - 0.3, h.x0, m.y, m.y + 1.5, h.z0 - 0.4, m.z0, "wall")
	box(h.x0 - 0.3, h.x0, m.y, m.y + 1.5, m.z1, h.z1 + 0.4, "wall")
	slope("x", h.x0, h.x1, h.y0, h.y1, h.z0, h.z1, "sand", 0.6)
	slope("x", h.x0, h.x1, h.y0 + 0.6, h.y1 + 0.6, h.z0 - 0.4, h.z0, "curb")
	slope("x", h.x0, h.x1, h.y0 + 0.6, h.y1 + 0.6, h.z1, h.z1 + 0.4, "curb")
	box(y.x0, y.x1 + 0.6, y.y - T, y.y, y.z0, y.z1, "floor")
	box(y.x0, y.x1, y.y, y.y + 0.8, y.z0 - 0.4, y.z0, "curb")
	box(y.x0, y.x1, y.y, y.y + 0.8, y.z1, y.z1 + 0.4, "curb")
	box(y.x1, y.x1 + 0.6, y.y, y.y + 5, y.z0 - 0.4, y.z1 + 0.4, "house")
	return out
end
local W, slab1 = math.pi / 2, L.slab.x0 + L.slab.n * L.slab.w
return {
	id = "canyon", L = L, name = "붉은 협곡", shop = "붉은협곡점", line = "모래바람 부는 고대 신전", sections = { "창고 문", "모래 폭포", "무너지는 다리", "쿵돌이 신전", "회오리 언덕" },
	raw = { { 0, 12, 11 }, { 0, 12, 0 }, { 0, 12, -5.5 }, { 0, 9.4, -22.4 }, { 0, 9.4, Z }, { 4.6, 9.4, Z }, { slab1, 9.4, Z }, { 36.4, 9.4, Z }, { 52.4, 12.2, Z }, { 55.5, 12.2, Z } },
	cuts = { { 0, -4.2 }, { 3.0, Z }, { slab1 + 0.6, Z }, { 35.4, Z } },
	respawn = { { x = 0, y = 12, z = 6, yaw = math.pi }, { x = 0, y = 12, z = -3.2, yaw = math.pi }, { x = 1.4, y = 9.4, z = Z, yaw = W }, { x = slab1 + 0.9, y = 9.4, z = Z, yaw = W }, { x = 36.0, y = 9.4, z = Z, yaw = W } },
	pad = L.pad, house = { x = 58.2, y = 12.2, z = Z }, face = { 1, 0 }, terrain = terrain, terrainCut = terrainCut, solids = solids, box = { -40, 80, -75, 30, 110 }, demo = { x = 7.3, y = 9.4, z = Z, fall = 1.2 }, water = function(x, z) return if terrain(x, z) < 0 then 0 else nil end, killY = 0.2,
	rails = { { -2.16, -22.4, -2.16, -5.5, 9.4, 12 }, { 4.6, Z - 1.72, slab1, Z - 1.72, 9.4, 9.4 }, { 4.6, Z + 1.72, slab1, Z + 1.72, 9.4, 9.4 } },
	hazards = function(g)
		local n, l, s, m, h, duo = g.diff.id, L.ledge, L.slab, L.temple, L.hill, g.nPlayers > 1
		g.falls = Haz.Belt.new(g, { kind = "sand", ax = "z", ox = 0, oz = l.z1, y = l.y1, slope = -(l.y1 - l.y0) / (l.z1 - l.z0), hw = 2.15, speed = ({ 1.6, 2.5, 3.0, 3.4 })[n], push = ({ 6, 11, 16, 17.5 })[n], on = ({ 1.3, 1.7, 1.8, 1.8 })[n], off = ({ 4.2, 3.2, 2.7, 2.7 })[n], warn = 0.9, items = { { u = l.z1 - l.falls[1], w = l.w, dir = -1, phase = 0 }, { u = l.z1 - l.falls[2], w = l.w, dir = -1, phase = 0.45 * ({ 5.5, 4.9, 4.5, 4.5 })[n] } } })
		g.crumble = Haz.Crumble.new(g, { ax = "x", ox = s.x0, oz = Z, n = s.n, w = s.w, hw = s.hw, y = s.y, solid = s.solid[n], hold = ({ 2.4, 1.6, 1.35, 1.25 })[n] + (if duo then 1.5 else 0), back = ({ 2.6, 3, 3, 3 })[n] })
		local T = ({ 1.35, 1.15, 0.85, 0.6 })[n]
		g.stomp = Haz.Stomp.new(g, { ax = "x", ox = m.x0, oz = Z, y = m.y, hi = 5.4, half = { 1.15, 1.95 }, up = 2.1 * T + 0.5, warn = 0.75, fall = 0.24, down = 0.75, rise = 1.1, dv = ({ 4.2, 4.8, 6.4, 7.6 })[n], items = { { u = m.heads[1] - m.x0, phase = 0 }, { u = m.heads[2] - m.x0, phase = 1.9 } } })
		g.twist = Haz.Twister.new(g, { ax = "x", ox = h.x0, oz = Z, amp = 2.7, period = ({ 10.5, 8.8, 7.5, 7.0 })[n] + (if duo then ({ 0, 0, 0.3, 0.6 })[n] else 0), r = 1.15, items = { { u = h.tw[1] - h.x0, phase = 0 }, { u = h.tw[2] - h.x0, phase = 0.5 } } })
		return { g.falls, g.crumble, g.stomp, g.twist }
	end,
	bot = {},
}
