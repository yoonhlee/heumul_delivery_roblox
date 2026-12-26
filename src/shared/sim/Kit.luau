--!nonstrict
-- 맵을 쌓는 공통 도구: 상자, 비탈, 어느 맵에나 있는 창고, 땅 누르기
local V = require("./Vec")
local create = vector.create
local sm = V.smooth
local K = {}

K.WH = { x0 = -6.5, x1 = 6.5, z0 = 0, z1 = 15, y = 12, h = 7.6, wall = 0.5 }
K.DOOR = { x0 = -1.55, x1 = 1.55, h = 2.62 }

-- 상자 하나 = {c 가운데, h 반크기, ax 축, a 각, tag, f 마찰, soft}
function K.kit(out)
	local function box(x0, x1, y0, y1, z0, z1, tag, o)
		local b = { c = create((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), h = create((x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2), tag = tag }
		for k, v in o or {} do b[k] = v end
		table.insert(out, b)
	end
	-- ax 'z': 높이가 z를 따라 ya(z0) -> yb(z1), 'x': x를 따라
	local function slope(ax, x0, x1, ya, yb, z0, z1, tag, f)
		local len = if ax == "z" then z1 - z0 else x1 - x0
		local a, hl, th = math.atan2(yb - ya, len), V.hyp(len, yb - ya) / 2, 1
		local n = if ax == "z" then create(0, math.cos(a), -math.sin(a)) else create(-math.sin(a), math.cos(a), 0)
		table.insert(out, {
			c = create((x0 + x1) / 2, (ya + yb) / 2, (z0 + z1) / 2) - n * th,
			h = if ax == "z" then create((x1 - x0) / 2, th, hl + 0.02) else create(hl + 0.02, th, (z1 - z0) / 2),
			ax = if ax == "z" then create(1, 0, 0) else create(0, 0, 1),
			a = if ax == "z" then -a else a,
			tag = tag,
			f = f,
		})
	end
	return box, slope
end

function K.warehouse(box)
	local w, d, T = K.WH, K.DOOR, 3
	box(w.x0 - 0.5, w.x1 + 0.5, w.y - T, w.y, -0.26, w.z1 + 0.5, "floor")
	box(w.x0 - 0.5, w.x0, w.y, w.y + w.h, -0.25, w.z1 + 0.5, "wall")
	box(w.x1, w.x1 + 0.5, w.y, w.y + w.h, -0.25, w.z1 + 0.5, "wall")
	box(w.x0 - 0.5, w.x1 + 0.5, w.y, w.y + w.h, w.z1, w.z1 + 0.5, "wall")
	box(w.x0, d.x0, w.y, w.y + w.h, -0.25, 0.25, "wall")
	box(d.x1, w.x1, w.y, w.y + w.h, -0.25, 0.25, "wall")
	box(d.x0, d.x1, w.y + d.h, w.y + w.h, -0.25, 0.25, "lintel")
end

-- 길 구조물 밑으로 땅을 눌러 준다
function K.press(h, x, z, x0, x1, z0, z1, y, m)
	m = m or 1.4
	local dx, dz = math.max(x0 - x, 0, x - x1), math.max(z0 - z, 0, z - z1)
	local d = V.hyp(dx, dz)
	if d < m then
		local t = d / m
		return math.min(h, (y - 0.5) * (1 - t) + h * t)
	end
	return h
end
K.sm = sm

return K
