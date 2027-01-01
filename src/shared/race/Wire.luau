--!nonstrict
--!native
--!optimize 2
-- 경주 통신의 짐 싸기. 한 사람 몫이 열 바이트 남짓이라 스무 명을 한 봉투(1000바이트 아래)에 담는다.
-- 움직이는 발판 위의 사람은 발판에서 잰 자리를 보낸다. 받는 쪽 시계가 조금 달라도 발이 미끄러지지 않는다.
local V = require("../sim/Vec")
local create = vector.create
local wu8, wi8, wi16, wf32 = buffer.writeu8, buffer.writei8, buffer.writei16, buffer.writef32
local ru8, ri8, ri16, rf32 = buffer.readu8, buffer.readi8, buffer.readi16, buffer.readf32
local clamp, floor, round = math.clamp, math.floor, math.round
local TAU = math.pi * 2
local Wire = {}
local STATE = { run = 0, down = 1, flat = 2, splash = 3, done = 4 }
local NAME = { [0] = "run", "down", "flat", "splash", "done" }

local function cm(v) return clamp(round(v * 100), -32767, 32767) end
local function wv(b, o, p)
	wi16(b, o, cm(p.x))
	wi16(b, o + 2, cm(p.y))
	wi16(b, o + 4, cm(p.z))
end
local function rv(b, o) return create(ri16(b, o) / 100, ri16(b, o + 2) / 100, ri16(b, o + 4) / 100) end
local function i8(v) return clamp(round(v * 127), -127, 127) end

-- 선수 하나. 쓰고 난 자리를 돌려준다
local function put(b, o, r, age)
	local g = r.ground
	local on = g ~= nil and not g.fixed and r.grounded
	wu8(b, o, r.idx)
	wu8(b, o + 1, STATE[r.state] + (if r.grounded then 8 else 0) + (if r.diving then 16 else 0) + (if r.stun > 0.05 then 32 else 0) + (if r.grounded and r.wet then 64 else 0) + (if r.safe > 0 then 128 else 0))
	wu8(b, o + 2, age)
	wu8(b, o + 3, if on then g.id else 0)
	local p = r.pos
	if on then p = V.qRot(-g.qv, g.qw, p - g.pos) end
	wv(b, o + 4, p)
	wu8(b, o + 10, floor((r.yaw % TAU) / TAU * 256 + 0.5) % 256)
	if r.state ~= "down" then return o + 11 end
	local s = if r.tw < 0 then -1 else 1
	wi8(b, o + 11, i8(r.tv.x * s))
	wi8(b, o + 12, i8(r.tv.y * s))
	wi8(b, o + 13, i8(r.tv.z * s))
	return o + 14
end
local function get(b, o, t)
	local f = ru8(b, o + 1)
	local q = { idx = ru8(b, o), state = NAME[f % 8] or "run", grounded = f // 8 % 2 == 1, diving = f // 16 % 2 == 1, stun = f // 32 % 2 == 1, wet = f // 64 % 2 == 1, safe = f >= 128, t = t - ru8(b, o + 2) / 200, body = ru8(b, o + 3), p = rv(b, o + 4), yaw = ru8(b, o + 10) / 256 * TAU, tv = vector.zero, tw = 1 }
	if q.state ~= "down" then return q, o + 11 end
	local v = create(ri8(b, o + 11), ri8(b, o + 12), ri8(b, o + 13)) / 127
	local l = vector.dot(v, v)
	if l > 1 then v, l = v / math.sqrt(l), 1 end
	q.tv, q.tw = v, math.sqrt(1 - l)
	return q, o + 14
end

local scratch = buffer.create(1400)
-- 서버 → 모두: 지금 시각의 모든 선수와 굴러다니는 물건, 시소의 기울기
function Wire.snap(race, tag)
	local b = scratch
	wu8(b, 0, tag)
	wf32(b, 1, race.t)
	local o, n = 6, 0
	for _, r in race.runners do
		if r.out then continue end
		o = put(b, o, r, if r.sim then 0 else clamp(round((race.t - (r.stamp or race.t)) * 200), 0, 255))
		n += 1
	end
	wu8(b, 5, n)
	local at = o
	o += 1
	n = 0
	for _, p in race.parcels do
		if p.state ~= "loose" or o > 850 then continue end
		n += 1
		wu8(b, o, p.id)
		wv(b, o + 1, p.pos)
		wi8(b, o + 7, i8(p.qv.x))
		wi8(b, o + 8, i8(p.qv.y))
		wi8(b, o + 9, i8(p.qv.z))
		wi8(b, o + 10, i8(p.qw))
		o += 11
	end
	wu8(b, at, n)
	at = o
	o += 1
	n = 0
	for _, s in race.saws do
		wu8(b, o, s.id)
		wi8(b, o + 1, clamp(round(s.st.a * 600), -127, 127))
		o += 2
		n += 1
	end
	wu8(b, at, n)
	local out = buffer.create(o)
	buffer.copy(out, 0, b, 0, o)
	return out
end
function Wire.tag(b) return if buffer.len(b) > 6 then ru8(b, 0) else -1 end
function Wire.read(b)
	local out = { t = rf32(b, 1), runners = {}, parcels = {}, saws = {} }
	local o = 6
	for i = 1, ru8(b, 5) do out.runners[i], o = get(b, o, out.t) end
	local n = ru8(b, o)
	o += 1
	for i = 1, n do
		local v, w = create(ri8(b, o + 7), ri8(b, o + 8), ri8(b, o + 9)) / 127, ri8(b, o + 10) / 127
		local l = math.sqrt(vector.dot(v, v) + w * w)
		if l < 0.1 then v, w, l = vector.zero, 1, 1 end
		out.parcels[i] = { id = ru8(b, o), p = rv(b, o + 1), qv = v / l, qw = w / l, t = out.t }
		o += 11
	end
	n = ru8(b, o)
	o += 1
	for i = 1, n do
		out.saws[i] = { id = ru8(b, o), a = ri8(b, o + 1) / 600 }
		o += 2
	end
	return out
end
-- 내 몸 → 서버
function Wire.me(race, r, tag)
	local b = buffer.create(22)
	wu8(b, 0, tag)
	wf32(b, 1, race.t)
	local o = put(b, 5, r, 0)
	local v = r.vel
	wi8(b, o, clamp(round(v.x * 6), -127, 127))
	wi8(b, o + 1, clamp(round(v.y * 6), -127, 127))
	wi8(b, o + 2, clamp(round(v.z * 6), -127, 127))
	return b
end
function Wire.readMe(b)
	if typeof(b) ~= "buffer" or buffer.len(b) ~= 22 then return nil end
	local t = rf32(b, 1)
	if t ~= t or math.abs(t) > 1e5 then return nil end
	local q, o = get(b, 5, t)
	q.v = create(ri8(b, o), ri8(b, o + 1), ri8(b, o + 2)) / 6
	return q, ru8(b, 0)
end
return Wire
