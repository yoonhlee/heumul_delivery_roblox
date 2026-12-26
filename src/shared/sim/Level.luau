--!nonstrict
--!optimize 2
-- 맵 하나 = 길 가운데 선 + 구간 + 단단한 것들 + 땅 + 장애물. 물리·화면·봇이 모두 같은 Level을 본다.
local V = require("./Vec")
local Phys = require("./Phys")
local hyp = V.hyp
local create = vector.create

local Level = {}
Level.__index = function(self, k)
	return Level[k] or self.def[k]
end

-- 난이도: 물건이 받는 충격, 장애물 박자, 밀어내는 힘, 난간, 구조 풍선. 숫자는 여기 한 곳에만 둔다.
Level.DIFFS = {
	{ id = 1, name = "순한맛", dmg = 0.6, rails = true, rescue = 1, line = "난간이 있고, 한 번은 풍선이 건져 줘요" },
	{ id = 2, name = "보통맛", dmg = 1, rails = false, rescue = 0, line = "흐물 배달의 기본 맛이에요" },
	{ id = 3, name = "매운맛", dmg = 1.3, rails = false, rescue = 0, line = "장애물이 많고 물건이 더 잘 깨져요" },
	{ id = 4, name = "불맛", dmg = 1.65, rails = false, rescue = 0, line = "쉴 틈이 거의 없어요" },
}

function Level.new(def)
	local self: any = setmetatable({ def = def, statics = {} }, Level)
	local s, R = 0, def.raw
	self.path = {}
	for i, p in R do
		if i > 1 then s += hyp(p[1] - R[i - 1][1], p[3] - R[i - 1][3]) end
		self.path[i] = { x = p[1], y = p[2], z = p[3], s = s }
	end
	self.len = s
	self.secS = { 0 }
	for _, c in def.cuts do table.insert(self.secS, (self:project(c[1], c[2]))) end
	return self
end

-- 길 위 s 미터 지점: x, y, z, 앞쪽(tx, tz)
function Level:at(s: number): (number, number, number, number, number)
	local P = self.path
	s = math.clamp(s, 0, self.len)
	local i = 2
	while i < #P and P[i].s < s do i += 1 end
	local a, b = P[i - 1], P[i]
	local d = b.s - a.s
	local t = if d > 0 then (s - a.s) / d else 0
	local l = hyp(b.x - a.x, b.z - a.z)
	if l == 0 then l = 1 end
	return a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, (b.x - a.x) / l, (b.z - a.z) / l
end

-- 가장 가까운 길: s, 떨어진 거리, 길 높이
function Level:project(x: number, z: number): (number, number, number)
	local P = self.path
	local best, bs, by = 1e9, 0, 0
	for i = 2, #P do
		local a, b = P[i - 1], P[i]
		local dx, dz = b.x - a.x, b.z - a.z
		local l2 = dx * dx + dz * dz
		if l2 == 0 then l2 = 1 end
		local t = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / l2, 0, 1)
		local d = hyp(x - a.x - dx * t, z - a.z - dz * t)
		if d < best - 1e-6 then best, bs, by = d, a.s + (b.s - a.s) * t, a.y + (b.y - a.y) * t end
	end
	return bs, best, by
end

function Level:section(s: number): number
	local i = 1
	while i < #self.secS and s >= self.secS[i + 1] do i += 1 end
	return i
end

-- 땅 높이표: 한 번 만들어 두고 모든 판이 같이 본다
function Level:heights()
	if self.H then return self.H end
	local b = self.def.box
	local x0, x1, z0, z1, n = b[1], b[2], b[3], b[4], b[5]
	local t, cut = table.create((n + 1) * (n + 1), 0), self.def.terrainCut
	for j = 0, n do
		for i = 0, n do t[j * (n + 1) + i + 1] = cut(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * j / n) end
	end
	local kx, kz, N = n / (x1 - x0), n / (z1 - z0), n + 1
	self.H = function(x: number, z: number): number
		local u, w = math.clamp((x - x0) * kx, 0, n - 0.001), math.clamp((z - z0) * kz, 0, n - 0.001)
		local i, j = math.floor(u), math.floor(w)
		local f, g = u - i, w - j
		local k = j * N + i + 1
		local a, c = t[k + 1], t[k + N]
		-- 삼각형 두 장
		if f + g < 1 then
			local o = t[k]
			return o + (a - o) * f + (c - o) * g
		end
		local d = t[k + N + 1]
		return d + (c - d) * (1 - f) + (a - d) * (1 - g)
	end
	return self.H
end

-- 붙박이 상자들 (난이도마다 한 벌). 난간까지 포함해서 미리 구워 둔다
function Level:world(diff: number)
	local w = self.statics[diff]
	if w then return w end
	w = Phys.new(18)
	for _, s in self.def.solids(diff - 1) do
		local qv, qw
		if s.a then qv, qw = V.qAxis(s.ax, s.a) end
		w:addBox(s.c, s.h, qv, qw, { tag = s.tag, fr = s.f or 0.7, ice = s.f ~= nil and s.f < 0.2, soft = s.soft, hitFlat = true })
	end
	if Level.DIFFS[diff].rails then -- 순한맛: 낭떠러지마다 난간
		for _, r in self.def.rails do
			local len = hyp(r[3] - r[1], r[4] - r[2])
			local yv, yw = V.qAxis(V.up, math.atan2(-(r[4] - r[2]), r[3] - r[1]))
			local pv, pw = V.qAxis(create(0, 0, 1), math.atan2(r[6] - r[5], len))
			local qv, qw = V.qMul(yv, yw, pv, pw)
			w:addBox(create((r[1] + r[3]) / 2, (r[5] + r[6]) / 2 + 0.55, (r[2] + r[4]) / 2), create(hyp(len, r[6] - r[5]) / 2, 0.55, 0.06), qv, qw, { tag = "guard", fr = 0.3, hitFlat = true })
		end
	end
	w:bake()
	self.statics[diff] = w
	return w
end

local cache = {}
Level.IDS = { "hill", "snow", "neon", "canyon" }
local maps = { hill = require("./maps/Hill"), snow = require("./maps/Snow"), neon = require("./maps/Neon"), canyon = require("./maps/Canyon") }
Level.DEFS = maps
function Level.of(id: string)
	local l = cache[id]
	if not l then
		l = Level.new(maps[id] or maps.hill)
		cache[id] = l
	end
	return l
end

return Level
