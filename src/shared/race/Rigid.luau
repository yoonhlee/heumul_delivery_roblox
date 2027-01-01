--!nonstrict
--!native
--!optimize 2
-- 굴러다니는 작은 물체 하나: 나자빠진 흐물이, 떨어진 물건, 무너진 상자.
-- 꼭짓점 몇 개(둥근 구슬)가 장애물 조각에 닿으면 튕기고 비빈다. 서로 쌓이는 일은 없어서 이만하면 된다.
local V = require("../sim/Vec")
local S = require("./Shapes")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local qRot, qMul, qNorm = V.qRot, V.qMul, V.qNorm
local dist = S.dist
local zero = vector.zero
local Rigid = {}

-- 모서리를 둥글린 상자의 꼭짓점들 (반크기 h, 둥글기 r)
function Rigid.corners(h, r)
	local q, P = h - create(r, r, r), {}
	for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do table.insert(P, q * create(x, y, z)) end end end
	local m = math.min(h.x, h.y, h.z)
	return P, { [9] = m - r }, m
end
-- b: pos, qv, qw, vel, ang, pts(꼭짓점), pr(구슬 반지름), inv(관성의 역수, 몸 기준), e 튕김, mu 마찰, R 둘레 반지름
-- 돌려주는 값: 가장 세게 부딪힌 빠르기, 닿은 조각
function Rigid.step(b, dt, parts, grav, ld, ad)
	local p, v, w = b.pos, b.vel, b.ang
	local qv, qw = b.qv, b.qw
	v = create(v.x, v.y - grav * dt, v.z) * (1 - (ld or 0) * dt)
	w = w * (1 - (ad or 0) * dt)
	p += v * dt
	local wl = mag(w)
	if wl > 1e-5 then
		local h = math.min(wl, 25) * dt / 2
		qv, qw = qNorm(qMul(w * (math.sin(h) / wl), math.cos(h), qv, qw))
	end
	local hit, touch = 0, nil
	local R, pr, inv, e, mu, role = b.R, b.pr, b.inv, b.e, b.mu, b.skip
	local near = b.near or {}
	b.near = near
	table.clear(near)
	for _, a in parts do
		local o = a.b
		if o.dead or o.off or a.look.head and role then continue end
		local d = p - a.P
		local rr = a.R + R + 0.05
		if dot(d, d) < rr * rr then near[#near + 1] = a end
	end
	if #near > 0 then
		local W = b.wp or table.create(#b.pts, zero)
		b.wp = W
		for i, q in b.pts do W[i] = qRot(qv, qw, q) end
		for it = 1, 2 do
			for _, a in near do
				local o = a.b
				for i = 1, #W do
					local c = W[i]
					local r0 = if b.pr2 and b.pr2[i] then b.pr2[i] else pr
					local d, n = dist(a.s, a.P, a.qv, a.qw, p + c)
					d -= r0
					if d >= 0 then continue end
					local rc = c - n * r0
					local vs = o.vel
					if not o.fixed then vs += cross(o.ang, p + rc - o.pos) end
					if o.belt then vs += o.belt end
					local rv = v + cross(w, rc) - vs
					local vn = dot(rv, n)
					if vn < 0 then
						local rn = cross(rc, n)
						local L = qRot(-qv, qw, rn) * inv
						local K = 1 + dot(cross(qRot(qv, qw, L), rc), n)
						local j = -vn * (1 + (if vn < -1 and it == 1 then e else 0)) / K
						if -vn > hit then hit, touch = -vn, a end
						local J = n * j
						local tv = rv - n * vn
						local tl = mag(tv)
						if tl > 1e-4 then
							local t = tv / tl
							local rt = cross(rc, t)
							local Kt = 1 + dot(cross(qRot(qv, qw, qRot(-qv, qw, rt) * inv), rc), t)
							J -= t * math.min(mu * j, tl / Kt)
						end
						v += J
						w += qRot(qv, qw, qRot(-qv, qw, cross(rc, J)) * inv)
						touch = touch or a
					end
					p += n * math.min(-d, 0.12) * (if it == 1 then 0.7 else 0.9)
				end
			end
		end
	end
	wl = mag(w)
	if wl > 25 then w *= 25 / wl end
	b.pos, b.vel, b.ang, b.qv, b.qw = p, v, w, qv, qw
	return hit, touch
end
return Rigid
