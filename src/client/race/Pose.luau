--!nonstrict
--!native
--!optimize 2
-- 달리는 흐물이의 몸짓. 물리 한 틱마다 뼈 일곱 개와 팔 두 개의 자리를 정한다.
-- 윗몸과 머리는 스프링에 매달려 한 박자 늦게 따라오고, 디딘 발은 땅에 박혀 있다.
local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Vec)
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local sin, cos, abs, min, max, sqrt, floor, exp, atan2, pi = math.sin, math.cos, math.abs, math.min, math.max, math.sqrt, math.floor, math.exp, math.atan2, math.pi
local clamp, wrap, hyp = V.clamp, V.wrapPi, V.hyp
local qRot, qMul, qAxis = V.qRot, V.qMul, V.qAxis
local UP, X, Z, zero, one = create(0, 1, 0), create(1, 0, 0), create(0, 0, 1), vector.zero, vector.one
local Pose = {}
Pose.__index = Pose
local function sst(a, b, x)
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function unit(v, d)
	local l = mag(v)
	return if l > 1e-6 then v / l else d
end
-- a→b 를 위로 하는 틀
local function frame(a, b, hint)
	local y = unit(b - a, UP)
	local z = unit(hint - y * dot(hint, y), Z)
	return cross(y, z), y, z
end
local function axes(qv, qw) return qRot(qv, qw, X), qRot(qv, qw, UP), qRot(qv, qw, Z) end
local function bones() return { p = table.create(7, zero), x = table.create(7, X), y = table.create(7, UP), z = table.create(7, Z), s = table.create(7, one) } end
local function arm() return { a = zero, b = zero, c = zero, d = zero, n = X, th = 1, cv = 0.6 } end
local function cargo() return { p = zero, qv = zero, qw = 1, bx = 0, bz = 0, k = 0 } end
Pose.HOLD = require(script.Parent.Things).HOLD -- [명사] = { 손 높이, 반폭 }
local DEF = { 0.34, 0.34 }

function Pose.new(idx)
	return setmetatable({
		idx = idx, cur = bones(), prev = bones(), ac = { arm(), arm() }, ap = { arm(), arm() }, hand = { zero, zero }, handV = { zero, zero },
		chest = zero, chestV = zero, head = zero, headV = zero, sq = 0, sqV = 0, hyaw = 0, hyawV = 0, roll = 0, pitch = 0, dive = 0, gp = 0, piv = 0.42, low = 0, sl = 0, fl = 0, flV = 0, pfl = 0,
		feet = { zero, zero }, from = { zero, zero }, swing = { 1, 1 }, last = -1, face = { 0, 0, 0 }, fp = { 0, 0, 0 }, blinkT = 1 + (idx * 0.77) % 3, t = idx * 1.37, fresh = true, yaw = 0, pyaw = 0, shock = 0,
		cargo = cargo(), pcargo = cargo(), gy = 0, pgy = 0, base = zero, pbase = zero,
	}, Pose)
end
function Pose:squash(v) self.sqV -= v end

-- r: 선수(또는 같은 모양의 것), o: { dance, cheer, clap, sad, wave, held = 물건 id }
function Pose:tick(r, dt, o)
	local s = self
	s.t += dt
	local t = s.t
	s.cur, s.prev = s.prev, s.cur
	s.ac, s.ap = s.ap, s.ac
	s.cargo, s.pcargo = s.pcargo, s.cargo
	s.face, s.fp = s.fp, s.face
	for i = 1, 3 do s.face[i] = s.fp[i] end
	for i = 1, 2 do s.ac[i].th = s.ap[i].th end
	s.pyaw, s.pfl, s.pgy, s.pbase = s.yaw, s.fl, s.gy, s.base
	local c, cg = s.cur, s.cargo
	local fresh = s.fresh or r.warp
	r.warp, s.fresh = false, false
	local st, pos, vel, gv = r.state, r.pos, r.vel, r.groundVel
	local down, flat = st == "down", st == "flat"
	local air = not r.grounded and not down and not flat
	local parcel = r.parcel
	local hid = o.held or (parcel and parcel.combo.noun.id)
	local held = hid ~= nil
	local vx, vz = vel.x - gv.x, vel.z - gv.z
	local hv, sn, cs = hyp(vx, vz), sin(r.yaw), cos(r.yaw)
	local fv = vx * sn + vz * cs
	s.yaw = r.yaw
	c.yaw = r.yaw
	-- 기울기: 빨라지면 앞으로, 꺾으면 안쪽으로, 날리면 납작 엎드린다
	local lv = s.lv or vel
	local ax, az = (vel.x - lv.x) / dt, (vel.z - lv.z) / dt
	s.lv = vel
	local lat = clamp((ax * cs - az * sn) * 0.010, -0.24, 0.24)
	local fw = clamp((ax * sn + az * cs) * 0.006 + fv * (if held then 0.012 else 0.022), -0.25, 0.30)
	local k = if fresh then 1 else 0.13
	local w = if not down and not flat and not r.diving then r.slideK else 0
	s.sl = if fresh then w else s.sl + (w - s.sl) * (if w > s.sl then 0.16 else 0.10)
	if s.sl < 0.003 then s.sl = 0 end
	s.roll += ((if down or flat then 0 else -lat) - s.roll) * k
	s.pitch += ((if down or flat or r.diving then 0 else (if air then fw * 0.4 - clamp(vel.y, -8, 6) * 0.012 else fw) * (1 - s.sl) - 0.66 * s.sl) - s.pitch) * k
	s.dive += ((if r.diving then 1 else 0) - s.dive) * (if r.diving then 0.24 else 0.16)
	if fresh then s.dive = 0 end
	s.low += ((if r.diving then 0.26 else 0.24 * s.sl) - s.low) * 0.25
	if s.low < 0.002 then s.low = 0 end
	s.fl += s.flV * dt
	if flat then
		s.fl += (1 - s.fl) * 0.5
		s.flV = 0
	elseif s.fl ~= 0 or s.flV ~= 0 then
		s.flV += (-s.fl * 420 - s.flV * 13) * dt
		if abs(s.fl) < 0.002 and abs(s.flV) < 0.05 then s.fl, s.flV = 0, 0 end
	end
	local gn = r.groundN or UP
	s.gp += (clamp(if r.diving and r.grounded then atan2(gn.x * sn + gn.z * cs, gn.y) else 0, -0.6, 0.6) - s.gp) * (if fresh then 1 else 0.22)
	if abs(s.gp) < 0.001 then s.gp = 0 end
	s.piv += ((if down or r.diving then 0.9 else 0.42 + 0.48 * sst(0, 0.35, s.dive)) - s.piv) * (if fresh then 1 elseif down or r.diving then 0.45 else 0.16)
	-- 몸 틀
	local tv, tw = r.tv, r.tw
	local yv, yw = qAxis(UP, r.yaw)
	local bv, bw = qMul(tv, tw, yv, yw)
	bv, bw = qMul(bv, bw, qAxis(X, s.pitch + s.dive * 1.42 + s.gp))
	bv, bw = qMul(bv, bw, qAxis(Z, s.roll))
	local R, U, F = axes(bv, bw)
	local piv = s.piv
	local O = create(pos.x, pos.y - s.low - 0.9 + piv, pos.z)
	local function W(x, y, z) return O + R * x + U * (y - piv) + F * z end
	local feetY = pos.y - (if r.diving then 0.6 else 0.9)
	local cT, hT = W(0, 1.0, 0), W(0, 1.46, 0.02)
	local step = r.grounded and hv > 0.4 and not down
	local bob = if step then abs(sin(r.stepPhase * pi)) else 0
	local side = create(cs, 0, -sn)
	if step and not r.diving then
		local q = sin(r.stepPhase * pi) * 0.055 * min(1, hv / 4)
		cT += side * q
		hT += side * (q * 0.5)
	end
	if o.dance then
		local q = sin(t * 7.4)
		hT += side * (q * 0.13)
		cT -= side * (q * 0.05)
	end
	if fresh then
		s.chest, s.head, s.chestV, s.headV, s.hyaw, s.hyawV, s.sq, s.sqV, s.fl, s.flV = cT, hT, vel, vel, r.yaw, 0, 0, 0, 0, 0
		for i = 1, 2 do
			s.feet[i] = W(if i == 2 then -0.16 else 0.16, 0.075, 0.03)
			s.from[i], s.swing[i] = s.feet[i], 1
		end
	end
	s.chestV += (cT - s.chest) * (324 * dt) - (s.chestV - vel * 0.88) * (2 * 0.32 * 18 * dt)
	s.chest += s.chestV * dt
	local d = s.chest - cT
	local l = mag(d)
	if l > 0.24 then
		s.chest = cT + d * (0.24 / l)
		s.chestV += (vel - s.chestV) * 0.3
	end
	local h2 = hT + (s.chest - cT) * 1.2
	local hw, hz, hm = if held then 19 else 13.5, if held then 0.36 else 0.22, if held then 0.18 else 0.36
	s.headV += (h2 - s.head) * (hw * hw * dt) - (s.headV - vel * 0.88) * (2 * hz * hw * dt)
	s.head += s.headV * dt
	d = s.head - h2
	l = mag(d)
	if l > hm then
		s.head = h2 + d * (hm / l)
		s.headV += (vel - s.headV) * 0.3
	end
	s.hyawV += (wrap(r.yaw - s.hyaw) * 120 - s.hyawV * 11) * dt
	s.hyaw = wrap(s.hyaw + s.hyawV * dt)
	local hd = wrap(s.hyaw - r.yaw)
	if abs(hd) > 1 then s.hyaw = r.yaw + math.sign(hd) end
	if down or r.diving then s.hyaw = r.yaw end
	s.sqV += (-s.sq * 280 - s.sqV * 12) * dt
	s.sq = clamp(s.sq + s.sqV * dt, -0.36, 0.32)
	local sq = s.sq + (if air then clamp(vel.y * 0.022, -0.10, 0.12) else 0) + (if r.input and r.input.jump and r.grounded then -0.05 else 0)
	local hy = clamp(s.sq * 0.36 + bob * 0.07 * min(1, hv / 5) - 0.025, -0.2, 0.14)
	-- 발
	local free = not r.grounded or down or flat or r.diving or s.sl > 0.3
	local function slope(x, z) return -((x - pos.x) * gn.x + (z - pos.z) * gn.z) / max(0.5, gn.y) end
	for i = 1, 2 do
		local sd, f = if i == 2 then -1 else 1, s.feet[i]
		if free then
			local sw = sin(t * (if r.stun > 0 or air then 15 else 11) + (i - 1) * pi) * (if down then 0.18 elseif air then 0.15 else 0.03)
			local q = W(sd * (0.17 + (if down then 0.05 else 0)), if air then 0.06 else 0.09, 0.02 + sw)
			if s.sl > 0.02 and not down and not r.diving then -- 물살 위에서는 두 발을 앞으로 뻗고 엉덩이로 앉는다
				local e = 0.60 + sw * 1.6
				local x, z = pos.x + sn * e + cs * sd * 0.19, pos.z + cs * e - sn * sd * 0.19
				q += (create(x, feetY + 0.13 + abs(sw) * 1.2 - (if r.grounded then (sn * gn.x + cs * gn.z) * e / max(0.5, gn.y) else 0), z) - q) * s.sl
			end
			f += (q - f) * (if fresh then 1 else 0.42)
			if mag(f - q) > 0.3 then f += (q - f) * 0.6 end
			if down and r.groundY and f.y < r.groundY + 0.08 and r.grounded then f = create(f.x, r.groundY + 0.08, f.z) end
			s.swing[i], s.from[i], s.feet[i] = 1, f, f
			continue
		end
		local hx, hz2 = pos.x + R.x * sd * 0.165 + F.x * 0.03, pos.z + R.z * sd * 0.165 + F.z * 0.03
		local mv, ph = hv > 0.35, floor(r.stepPhase)
		local on = mv and ph % 2 == i - 1
		if on and s.last ~= ph * 2 + i then
			s.last = ph * 2 + i
			s.from[i], s.swing[i] = f, 0
		end
		local gy = feetY + 0.075 + slope(f.x, f.z)
		if s.swing[i] < 1 then
			s.swing[i] = max(s.swing[i], if mv then clamp((r.stepPhase % 1) * 1.12, 0, 1) else min(1, s.swing[i] + dt * 7))
			if not on and mv then s.swing[i] = 1 end
			local u = s.swing[i]
			local e, len, a = u * u * (3 - 2 * u), clamp(hv, 0, 7) * 0.062, s.from[i]
			local tx, tz = hx + (if hv > 0.01 then vx / hv * len else 0), hz2 + (if hv > 0.01 then vz / hv * len else 0)
			s.feet[i] = create(a.x + (tx - a.x) * e, gy + sin(u * pi) * (0.12 + 0.02 * hv), a.z + (tz - a.z) * e)
			s.from[i] = create(a.x + gv.x * dt, a.y, a.z + gv.z * dt)
		else
			local e = hyp(f.x - hx, f.z - hz2)
			if not mv and e > 0.1 then
				s.from[i] = f
				s.swing[i] = if s.swing[3 - i] < 1 then 1 else 0
			end
			local x, z = f.x, f.z
			if e > 0.5 then x, z = hx + (x - hx) * 0.5 / e, hz2 + (z - hz2) * 0.5 / e end
			s.feet[i] = create(x + gv.x * dt, f.y + (gy - f.y) * 0.6, z + gv.z * dt)
		end
	end
	-- 뼈
	local cp, cx, cy, cz, sc = c.p, c.x, c.y, c.z, c.s
	local hip = W(0, 0.46 + hy, 0)
	cp[1] = hip
	cx[1], cy[1], cz[1] = frame(hip, s.chest + (cT - s.chest) * 0.5, F)
	local q = 1 - sq * 0.45
	sc[1] = create(q, 1 + sq * 0.5, q)
	local chB = hip + cy[1] * (0.26 * (1 + sq * 0.55))
	local nv, nw = qAxis(UP, wrap(s.hyaw - r.yaw))
	local hl = qRot(nv, nw, Z)
	local hf = R * hl.x + U * hl.y + F * hl.z
	cp[2] = chB
	cx[2], cy[2], cz[2] = frame(chB, s.chest + (s.head - s.chest) * 0.35, F + (hf - F) * 0.35)
	q = 1 - sq * 0.35
	sc[2] = create(q, 1 + sq * 0.6, q)
	local hdB = chB + cy[2] * (0.34 * (1 + sq * 0.65)) + cz[2] * 0.01
	cp[3] = hdB
	cx[3], cy[3], cz[3] = frame(hdB, s.head, hf)
	sc[3] = create(1 - sq * 0.2, 1 + clamp(mag(s.head - hdB) - 0.4, -0.1, 0.12) * 0.6 + sq * 0.3, 1 - sq * 0.2)
	for i = 1, 2 do
		local B, sd = 2 + i * 2, if i == 2 then -1 else 1
		local top, ft = hip + cx[1] * (sd * 0.15 * sc[1].x) - cy[1] * 0.02, s.feet[i]
		local len = mag(top - ft)
		if len > 0.62 then
			ft = top + (ft - top) * (0.62 / len)
			s.feet[i], len = ft, 0.62
		end
		cp[B] = top
		cx[B], cy[B], cz[B] = frame(ft, top, F)
		local e = max(0.35, len / 0.365)
		local wd = 1 / sqrt(max(0.5, e))
		sc[B] = create(wd, e, wd)
		cp[B + 1] = ft
		local u = s.swing[i]
		local a = if u < 1 then (if u < 0.5 then 1 else -0.4) * sin(u * pi) * 0.7 else 0
		if free and air then a += 0.5 end
		local fx, fy, fz
		if free then fx, fy, fz = R, U, F else fx, fy, fz = create(cs, 0, -sn), UP, create(sn, 0, cs) end
		if a ~= 0 then -- 발목을 X축으로 돌린다
			local ca, sa = cos(a), sin(a)
			fy, fz = fy * ca + fz * sa, fz * ca - fy * sa
		end
		cx[B + 1], cy[B + 1], cz[B + 1] = fx, fy, fz
		sc[B + 1] = one
	end
	-- 인 물건: 정수리 위. 흔들리는 추를 따라 기운다
	cg.k = if held then 1 else 0
	local H = Pose.HOLD[hid] or DEF
	if held then
		local sx, sz = 0, 0
		if parcel then sx, sz = cs * parcel.sx - sn * parcel.sz, sn * parcel.sx + cs * parcel.sz end
		local hs = sc[3]
		local top = hdB + cy[3] * (0.465 * hs.y) - cz[3] * 0.01
		local pick = if parcel and parcel.t < 0.2 then 1 - parcel.t / 0.2 else 0
		top -= create(0, pick * 0.45, 0)
		-- 머리의 기울기와 몸의 방향 사이
		local e = 0.55 + 0.45 * s.dive
		local y0 = qRot(tv, tw, UP)
		local z0 = qRot(tv, tw, create(sn, 0, cs))
		local gy = unit(cy[3] + (y0 - cy[3]) * e, UP)
		local gz = unit(cz[3] + (z0 - cz[3]) * e, Z)
		local gx = unit(cross(gy, gz), X)
		gz = cross(gx, gy)
		local a1, a2 = sz * 0.35, -sx * 0.35
		gy, gz = gy * cos(a1) + gz * sin(a1), gz * cos(a1) - gy * sin(a1)
		gx, gy = gx * cos(a2) + gy * sin(a2), gy * cos(a2) - gx * sin(a2)
		local fd = if parcel and parcel.flopD ~= 0 then sin(t * 46) * 0.10 else 0
		if fd ~= 0 then gx, gz = gx * cos(fd * 2) - gz * sin(fd * 2), gz * cos(fd * 2) + gx * sin(fd * 2) end
		if s.dive > 0.01 then -- 몸을 날려도 물건은 두 손으로 앞에 받쳐 든다
			local D, cgp, sgp = 0.36 + H[1], cos(s.gp), sin(s.gp)
			local a = s.head + create(sn * D * cgp, -0.20 - D * sgp, cs * D * cgp)
			if r.grounded then a = create(a.x, max(a.y, feetY + 0.10 - 0.8 * sgp), a.z) end
			top += (a - top) * sst(0.05, 0.9, s.dive)
		end
		cg.p, cg.x, cg.y, cg.z = top, gx, gy, gz
		cg.bx, cg.bz = sx * 1.1 + fd, sz * 1.1
	end
	-- 팔
	for i = 1, 2 do
		local sd, a, h, hV = if i == 2 then -1 else 1, s.ac[i], s.hand[i], s.handV[i]
		local sh = chB + cx[2] * (sd * 0.19 * sc[2].x) + cy[2] * (0.21 * sc[2].y) + cz[2] * 0.02
		a.a = sh
		local hard, tx, ty, tz, kk, zz, cv = false, sd * 0.47, 0.60, 0.05, 150, 11, 0.75
		if held and not (o.wave and i == 1) then
			hard = true
			h = cg.p + cg.x * (sd * (H[2] + 0.045)) + cg.y * H[1] + cg.z * 0.02
			hV, cv = vel, 0.5
		else
			local ph = sin(r.stepPhase * pi + (if i == 2 then 0 else pi))
			if o.wave and i == 1 then
				tx, ty, tz, kk = 0.50 + 0.10 * sin(t * 11), 1.62, 0.12, 320
			elseif o.clap then
				local e = abs(sin(t * 7.5 + s.idx))
				tx, ty, tz, kk, zz = sd * (0.05 + 0.30 * e), 0.86 + 0.04 * e, 0.58 - 0.08 * e, 520, 30
			elseif o.cheer or r.cheer then
				tx, ty, tz, kk = sd * (0.42 + 0.06 * sin(t * 12 + sd)), 1.78, 0.05, 300
			elseif r.throwT > 0 then
				tx, ty, tz, kk, zz = sd * 0.24, 1.25, 0.75, 900, 40
			elseif r.reachT > 0 then
				tx, ty, tz, kk, zz, cv = sd * 0.17, 1.0, 0.92, 900, 40, 0.95
			elseif s.dive > 0.35 then
				tx, ty, tz, kk, zz = sd * 0.2, 1.86, 0.12, 420, 26
			elseif st == "splash" then
				tx, ty, tz, kk = sd * (0.42 + 0.16 * sin(t * 13 + (i - 1) * 3)), 1.62 + 0.26 * sin(t * 13 + (i - 1) * 3.1), 0.10, 260
			elseif down then
				tx, ty, tz, kk = sd * 0.6, 1.0 + 0.3 * sin(t * 13 + (i - 1) * 2), 0.15 * cos(t * 11 + i - 1), 110
			elseif r.stun > 0.05 or o.wobble then
				local e = t * 19 + (i - 1) * pi
				tx, ty, tz, kk = sd * 0.6, 1.12 + 0.34 * sin(e), 0.36 * cos(e), 420
			elseif air then
				tx, ty, tz, kk = sd * 0.60, 1.20 + 0.10 * sin(t * 17 + i - 1), -0.04, 210
			elseif hv > 0.6 then
				local e = min(1, hv / 5)
				tx, ty, tz, kk = sd * (0.44 + 0.06 * e), 0.66 + 0.10 * e + 0.09 * abs(ph) * e, -0.10 * e + 0.32 * ph * e, 240
			else
				tx, ty, tz = sd * 0.44, 0.50 + 0.012 * sin(t * 2 + i - 1), 0.07
			end
			local g = W(tx, ty, tz)
			if fresh then h, hV = g, vel end
			hV += (g - h) * (kk * dt) - (hV - vel) * (zz * dt)
			h += hV * dt
			if r.grounded and not down and h.y < feetY + 0.12 then h = create(h.x, feetY + 0.12, h.z) elseif down and r.grounded and r.groundY and h.y < r.groundY + 0.10 then
				h = create(h.x, r.groundY + 0.10, h.z)
				if hV.y < 0 then hV = create(hV.x, 0, hV.z) end
			end
		end
		local b = h - sh
		local L = max(mag(b), 1e-4)
		local mx = if hard then 1.5 else 0.80
		if L > mx then
			b *= mx / L
			h, L = sh + b, mx
		end
		if not hard then -- 몸통 속으로 손이 들어가지 않게
			local m = chB + create(0, 0.08, 0)
			local e = h - m
			local dd = mag(e)
			if dd < 0.42 then h += unit(e, X) * (0.42 - dd) end
		end
		s.hand[i], s.handV[i] = h, hV
		local out = cx[2] * sd
		local n
		a.d = h
		if hard then
			n = cg.x * sd + cg.y * 0.05
			a.c = h - (cg.y + cg.z * 0.25) * 0.24 + out * 0.10
			a.b = sh + out * 0.16 + create(0, 0.25, 0) -- 어깨가 불룩 튀어나오지 않게 비스듬히 올라간다
		else
			a.b = sh + out * (0.17 + 0.10 * clamp(1 - L / 0.7, 0, 1)) - create(0, 0.03, 0)
			local e = hV - vel
			a.c = h - unit(b, UP) * 0.22 + out * 0.10 - create(clamp(e.x, -4, 4), clamp(e.y, -4, 4), clamp(e.z, -4, 4)) * 0.018
			if down and r.grounded and r.groundY then
				a.c = create(a.c.x, max(a.c.y, r.groundY + 0.10), a.c.z)
				a.b = create(a.b.x, max(a.b.y, r.groundY + 0.12), a.b.z)
			end
			n = if ty > 1.4 then -cz[2] else cx[2] * sd - cz[2] * 0.3
		end
		local f = unit(a.d - a.c, UP)
		n -= f * dot(n, f)
		a.n = unit(if dot(n, n) < 0.01 then create(-f.z, 0, f.x) else n, X)
		a.th += (clamp((0.72 / max(L, 0.3)) ^ 0.55, 0.66, 1.08) - a.th) * 0.4
		a.cv = cv
	end
	-- 표정: 눈 깜빡임, 질끈/함박웃음, 놀람
	s.blinkT -= dt
	if s.blinkT < 0 then s.blinkT = 1.8 + (t * 7.31) % 1 * 3.2 end
	s.shock = max(0, s.shock - dt)
	local sm = if down or flat or r.stun > 0.15 or o.sad then 1 elseif o.cheer or r.cheer then -1 else 0
	local gs = if s.shock > 0 or (air and vel.y < -7) or st == "splash" then 1 elseif r.diving then 0.5 else 0
	local fc = s.face
	fc[1] += ((if s.blinkT < 0.13 then 1 else 0) - fc[1]) * 0.6
	fc[2] += (sm - fc[2]) * 0.35
	fc[3] += (gs - fc[3]) * 0.35
	s.gy = if flat and r.grounded and r.groundY and abs(r.groundY - feetY) < 0.5 then r.groundY else feetY
	s.base = create(pos.x, 0, pos.z)
	if fresh then
		local p = s.prev
		for _, key in { "p", "x", "y", "z", "s" } do table.move(c[key], 1, 7, 1, p[key]) end
		for i = 1, 2 do for key, v in s.ac[i] do s.ap[i][key] = v end end
		for key, v in cg do s.pcargo[key] = v end
		for i = 1, 3 do s.fp[i] = fc[i] end
		s.pyaw, s.pgy, s.pbase, s.pfl = s.yaw, s.gy, s.base, s.fl
	elseif held and s.pcargo.k == 0 then
		for key, v in cg do s.pcargo[key] = v end
	end
end
-- 머리 자리 (이름표·카메라)
function Pose:headAt(al) return self.prev.p[3] + (self.cur.p[3] - self.prev.p[3]) * al end
function Pose:chestAt(al) return self.prev.p[2] + (self.cur.p[2] - self.prev.p[2]) * al end
function Pose:hipAt(al) return self.prev.p[1] + (self.cur.p[1] - self.prev.p[1]) * al end
-- 인 물건의 자리와 축
function Pose:cargoAt(al)
	local a, b = self.pcargo, self.cargo
	local y = unit(a.y + (b.y - a.y) * al, UP)
	local x = a.x + (b.x - a.x) * al
	local z = unit(cross(x, y), Z)
	return a.p + (b.p - a.p) * al, cross(y, z), y, z, a.bx + (b.bx - a.bx) * al, a.bz + (b.bz - a.bz) * al
end
return Pose
