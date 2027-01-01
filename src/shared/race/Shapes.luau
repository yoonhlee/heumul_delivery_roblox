--!strict
--!native
--!optimize 2
-- 장애물 조각의 모양: 겉면까지의 거리, 위에서 내려다본 높이. 부딪힘과 컴퓨터 선수의 눈이 같은 계산을 쓴다.
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local sqrt, abs, max, min = math.sqrt, math.abs, math.max, math.min
local S = {}

export type Shape = { k: number, h: vector, r: number, hh: number, R: number }
-- k: 1 상자(h 반크기) · 2 원기둥(축 y) · 3 알약(축 y) · 4 공
function S.box(w: number, h: number, l: number): Shape
	return { k = 1, h = create(w / 2, h / 2, l / 2), r = 0, hh = h / 2, R = sqrt(w * w + h * h + l * l) / 2 }
end
function S.cyl(r: number, h: number): Shape
	return { k = 2, h = vector.zero, r = r, hh = h / 2, R = sqrt(r * r + h * h / 4) }
end
function S.cap(r: number, h: number): Shape -- h = 둥근 끝을 뺀 길이
	return { k = 3, h = vector.zero, r = r, hh = h / 2, R = r + h / 2 }
end
function S.ball(r: number): Shape
	return { k = 4, h = vector.zero, r = r, hh = 0, R = r }
end

local function rot(qv: vector, qw: number, p: vector): vector
	local t = cross(qv, p) * 2
	return p + t * qw + cross(qv, t)
end
S.rot = rot

-- 겉면까지의 거리(속은 음수)와 바깥 방향
function S.dist(s: Shape, P: vector, qv: vector, qw: number, p: vector): (number, vector)
	local L = rot(-qv, qw, p - P)
	local k = s.k
	if k == 1 then
		local a = vector.abs(L) - s.h
		if a.x <= 0 and a.y <= 0 and a.z <= 0 then
			if a.x > a.y and a.x > a.z then
				return a.x, rot(qv, qw, create(if L.x < 0 then -1 else 1, 0, 0))
			elseif a.y > a.z then
				return a.y, rot(qv, qw, create(0, if L.y < 0 then -1 else 1, 0))
			end
			return a.z, rot(qv, qw, create(0, 0, if L.z < 0 then -1 else 1))
		end
		local n = vector.max(a, vector.zero) * vector.sign(L)
		local d = mag(n)
		return d, rot(qv, qw, n / d)
	elseif k == 2 then
		local r = max(sqrt(L.x * L.x + L.z * L.z), 1e-6)
		local ar, ay = r - s.r, abs(L.y) - s.hh
		if ar <= 0 and ay <= 0 then
			if ar > ay then return ar, rot(qv, qw, create(L.x / r, 0, L.z / r)) end
			return ay, rot(qv, qw, create(0, if L.y < 0 then -1 else 1, 0))
		end
		local u, v = max(ar, 0), max(ay, 0)
		local d = sqrt(u * u + v * v)
		return d, rot(qv, qw, create(L.x / r * u / d, (if L.y < 0 then -v else v) / d, L.z / r * u / d))
	elseif k == 3 then
		local q = create(L.x, L.y - max(-s.hh, min(s.hh, L.y)), L.z)
		local r = max(mag(q), 1e-6)
		return r - s.r, rot(qv, qw, q / r)
	end
	local r = max(mag(L), 1e-6)
	return r - s.r, rot(qv, qw, L / r)
end

-- p에서 곧장 내려다볼 때 처음 닿는 높이와 그 면의 방향. 없으면 -1e9, 처음부터 속이면 IN
S.IN = 1e6
local UP = create(0, 1, 0)
function S.down(s: Shape, P: vector, qv: vector, qw: number, p: vector): (number, vector)
	local L, D = rot(-qv, qw, p - P), rot(-qv, qw, create(0, -1, 0))
	local k = s.k
	if k == 1 then
		local h = s.h
		local a, b, ax, sg = 0, 1e9, 0, 1
		-- x
		if abs(D.x) < 1e-7 then
			if abs(L.x) > h.x then return -1e9, UP end
		else
			local u, v, e = (-h.x - L.x) / D.x, (h.x - L.x) / D.x, -1
			if u > v then u, v, e = v, u, 1 end
			if u > a then a, ax, sg = u, 1, e end
			if v < b then b = v end
		end
		if abs(D.y) < 1e-7 then
			if abs(L.y) > h.y then return -1e9, UP end
		else
			local u, v, e = (-h.y - L.y) / D.y, (h.y - L.y) / D.y, -1
			if u > v then u, v, e = v, u, 1 end
			if u > a then a, ax, sg = u, 2, e end
			if v < b then b = v end
		end
		if abs(D.z) < 1e-7 then
			if abs(L.z) > h.z then return -1e9, UP end
		else
			local u, v, e = (-h.z - L.z) / D.z, (h.z - L.z) / D.z, -1
			if u > v then u, v, e = v, u, 1 end
			if u > a then a, ax, sg = u, 3, e end
			if v < b then b = v end
		end
		if a > b then return -1e9, UP end
		if ax == 0 then return 1e6, UP end
		return p.y - a, rot(qv, qw, create(if ax == 1 then sg else 0, if ax == 2 then sg else 0, if ax == 3 then sg else 0))
	elseif k == 4 then
		local b, c = dot(L, D), dot(L, L) - s.r * s.r
		local q = b * b - c
		if c < 0 then return 1e6, UP end
		if q < 0 then return -1e9, UP end
		local t = -b - sqrt(q)
		if t < 0 then return -1e9, UP end
		return p.y - t, rot(qv, qw, (L + D * t) / s.r)
	end
	local rr, hh = s.r * s.r, s.hh
	local C = L.x * L.x + L.z * L.z - rr
	if abs(L.y) < hh and C < 0 then return 1e6, UP end
	local best, n = 1e9, UP
	local A, B = D.x * D.x + D.z * D.z, L.x * D.x + L.z * D.z
	if A > 1e-7 then
		local q = B * B - A * C
		if q >= 0 then
			local t = (-B - sqrt(q)) / A
			if t >= 0 and abs(L.y + D.y * t) <= hh then
				best, n = t, create((L.x + D.x * t) / s.r, 0, (L.z + D.z * t) / s.r)
			end
		end
	end
	if k == 2 then
		if abs(D.y) > 1e-7 then
			for e = -1, 1, 2 do
				local t = (e * hh - L.y) / D.y
				if t >= 0 and t < best then
					local x, z = L.x + D.x * t, L.z + D.z * t
					if x * x + z * z <= rr then best, n = t, create(0, e, 0) end
				end
			end
		end
	else
		for e = -1, 1, 2 do
			local o = L - create(0, e * hh, 0)
			local b, c = dot(o, D), dot(o, o) - rr
			if c < 0 then return 1e6, UP end
			local q = b * b - c
			if q >= 0 then
				local t = -b - sqrt(q)
				if t >= 0 and t < best then best, n = t, (o + D * t) / s.r end
			end
		end
	end
	if best > 1e8 then return -1e9, UP end
	return p.y - best, rot(qv, qw, n)
end
return S
