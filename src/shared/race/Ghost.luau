--!nonstrict
--!native
--!optimize 2
-- 여기서 움직이지 않는 선수: 받은 자리들 사이를 이어서, 진짜로 뛰는 것과 똑같은 모양(pos·vel·grounded·state…)을 만들어 준다.
local V = require("../Vec")
local create, mag = vector.create, vector.magnitude
local clamp, hyp, wrapPi = V.clamp, V.hyp, V.wrapPi
local min, max, exp = math.min, math.max, math.exp
local zero, UP = vector.zero, create(0, 1, 0)
local Ghost = {}
local TIMERS = { "actCd", "pickCd", "hitCd", "guard", "safe", "stun", "throwT", "reachT" }

function Ghost.push(r, q)
	local L = r.snaps
	if not L then
		L = {}
		r.snaps = L
	end
	local n = #L
	if n > 0 and q.t <= L[n].t then return end
	L[n + 1] = q
	if n > 24 then table.remove(L, 1) end
end
local function world(race, q)
	if q.body == 0 then return q.p end
	local b = race.course.bodies[q.body]
	return if b then V.qRot(b.qv, b.qw, q.p) + b.pos else q.p
end
Ghost.world = world

-- 서버: 사람의 몸은 늦게 오므로, 받은 빠르기로 지금 자리를 어림한다
function Ghost.guess(race, r, dt)
	local L = r.snaps
	local q = L and L[#L]
	for _, k in TIMERS do if r[k] > 0 then r[k] = max(0, r[k] - dt) end end
	r.pv = r.vel
	if not q then return end
	local age = clamp(race.t - q.t, 0, 0.35)
	local b = if q.body > 0 then race.course.bodies[q.body] else nil
	local p = world(race, q)
	local v = q.v
	if b then v -= race:surf(b, p) end -- 발판이 움직인 몫은 이미 들어 있다
	r.pos = p + create(v.x, if q.grounded then 0 else clamp(v.y, -6, 6), v.z) * age
	r.vel, r.v, r.yaw, r.grounded, r.diving, r.wet, r.ground = q.v, q.v, q.yaw, q.grounded, q.diving, q.wet, b
	r.tv, r.tw = q.tv, q.tw
	if r.state ~= "done" and r.state ~= q.state then
		r.state, r.stateT = q.state, 0
	end
	r.stateT += dt
	if q.safe then r.safe = max(r.safe, 0.1) end
	r.stamp = q.t
end

-- 화면: 시각 T의 자리를 앞뒤 소식 사이에서 찾는다
function Ghost.play(race, r, dt)
	local L = r.snaps
	for _, k in TIMERS do if r[k] > 0 then r[k] = max(0, r[k] - dt) end end
	r.stateT += dt
	r.pv = r.vel
	if not L or #L == 0 then return end
	local T = race.t
	-- 컴퓨터 선수의 소식은 앞날 것이라 늦출 까닭이 없고, 사람의 소식은 늦게 오는 만큼 늦춰 그린다
	local newest = L[#L]
	local late = T - newest.t + 0.055
	local d = r.lag or max(0, late)
	if late > d then d += (late - d) * min(1, dt * 6) else d += (late - d) * min(1, dt * 0.5) end
	r.lag = clamp(d, 0, 0.5)
	local tt = T - r.lag
	while #L > 2 and L[2].t <= tt do table.remove(L, 1) end
	local a, b = L[1], L[2]
	local p, yaw, q
	local far = false
	if not b then
		p, yaw, q = world(race, a), a.yaw, a
	else
		local u = clamp((tt - a.t) / max(b.t - a.t, 1e-3), 0, 1.5)
		if a.body == b.body then
			local m = a.p + (b.p - a.p) * u
			p = world(race, { body = a.body, p = m })
		else
			local x, y = world(race, a), world(race, b)
			p = x + (y - x) * u
			far = mag(y - x) > 4
		end
		yaw = a.yaw + wrapPi(b.yaw - a.yaw) * min(u, 1)
		q = if u >= 0.5 then b else a
		if a.body == b.body then far = mag(b.p - a.p) > 4 end
		if far then -- 되돌아온 사람은 사이를 잇지 않는다
			local z = if u < 1 then a else b
			p, yaw, q = world(race, z), z.yaw, z
		end
		if a.state == "down" and b.state == "down" then r.tv, r.tw = V.qSlerp(a.tv, a.tw, b.tv, b.tw, min(u, 1)) end
	end
	local was, ws, wd = r.grounded, r.state, r.diving
	local old = r.pos
	local v = (p - old) / dt
	if mag(p - old) > 2.2 then
		r.warp, v = true, zero
		r.vel = zero
	end
	r.pos, r.yaw = p, wrapPi(yaw)
	r.vel += (v - r.vel) * 0.45
	r.v = r.vel
	r.grounded, r.diving, r.wet = q.grounded, q.diving and q.state == "run", q.wet
	r.ground = if q.body > 0 then race.course.bodies[q.body] else nil
	if r.state ~= "done" then
		if ws ~= q.state then
			r.state, r.stateT = q.state, 0
			if q.state == "down" then race:emit({ t = "knock", p = r.idx, v = hyp(v.x, v.z), pos = p, why = "ghost" })
			elseif q.state == "flat" then race:emit({ t = "flat", p = r.idx, pos = p })
			elseif q.state == "splash" then r.falls += 1 race:emit({ t = "splash", p = r.idx, pos = p })
			elseif ws == "flat" then race:emit({ t = "unflat", p = r.idx })
			elseif ws == "down" then race:emit({ t = "getup", p = r.idx })
			elseif ws == "splash" then r.safe = 0.9 race:emit({ t = "back", p = r.idx, pos = p }) end
		end
	end
	if r.state ~= "down" and r.tw < 0.99999 then r.tv, r.tw = V.qSlerp(r.tv, r.tw, zero, 1, 1 - exp(-dt * 12)) end
	if q.stun then r.stun = max(r.stun, 0.08) end
	if r.diving and not wd then race:emit({ t = "dive", p = r.idx, pos = p }) end
	if r.state == "run" then
		if was and not r.grounded and r.vel.y > 2 then race:emit({ t = "jump", p = r.idx, pos = p }) end
		if not was and r.grounded then race:emit({ t = "land", p = r.idx, v = clamp(-(r.pv.y), 0, 14), pos = p }) end
	end
	r.air = if r.grounded then 0 else r.air + dt
	local gv = if r.ground then race:surf(r.ground, p) else zero
	r.groundVel = create(gv.x, 0, gv.z)
	r.gN = (r.gN or r.idx) + 1
	if r.grounded and r.gN % 5 == 0 then -- 비탈의 기울기 (발과 엎드린 몸이 맞춰 눕는다)
		local near = race:near(r)
		local y0, y1, y2 = nil, nil, nil
		local function at(x, z)
			local G, _, y = race:groundBelow(create(p.x + x, p.y, p.z + z), 2, near)
			return if G then y else nil
		end
		y0, y1, y2 = at(0, 0), at(0.25, 0), at(0, 0.25)
		r.groundN = if y0 and y1 and y2 and math.abs(y1 - y0) < 0.3 and math.abs(y2 - y0) < 0.3 then vector.normalize(create((y0 - y1) * 4, 1, (y0 - y2) * 4)) else UP
		r.groundY = y0 or p.y - 0.9
	end
	local hv = hyp(r.vel.x - gv.x, r.vel.z - gv.z)
	r.slideK += ((if r.wet and hyp(r.vel.x, r.vel.z) > 6 then 1 else 0) - r.slideK) * min(1, dt * 7)
	if r.grounded and r.state ~= "down" then
		local o = r.stepPhase
		r.stepPhase += (if hv > 0.3 then 1.1 + hv * 0.62 else 0) * dt
		if math.floor(o) ~= math.floor(r.stepPhase) and hv > 1 and not r.diving and r.slideK < 0.5 then race:emit({ t = "step", p = r.idx, pos = p, v = hv }) end
	end
	r.input.jump = false
	if r.parcel then r.parcel:carry(r, clamp((r.vel.x - r.pv.x) / dt, -60, 60), clamp((r.vel.z - r.pv.z) / dt, -60, 60), dt) end
end
return Ghost
