--!nonstrict
--!native
--!optimize 2
-- 배달할 물건. 이고 있을 때는 흔들흔들 매달린 추, 놓치면 굴러다니는 진짜 물체.
local V = require("../sim/Vec")
local Item = require("./Item")
local Rigid = require("./Rigid")
local create, mag = vector.create, vector.magnitude
local clamp, hyp = V.clamp, V.hyp
local zero = vector.zero
local Parcel = {}
Parcel.__index = Parcel

function Parcel.new(race, id)
	return setmetatable({ race = race, id = id, state = "off", pos = zero, qv = zero, qw = 1, vel = zero, ang = zero, t = 0, hp = 1, hot = 0, slip = 0, flopT = 0, flopD = 0, sx = 0, sz = 0, svx = 0, svz = 0 }, Parcel)
end
function Parcel:load(combo)
	self.combo, self.it, self.hp = combo, Item.tune(combo), 1
	local it = self.it
	local r = 0.08
	local P, pr2, m = Rigid.corners(it.size, r)
	table.insert(P, zero)
	pr2[9] = m
	self.pts, self.pr, self.pr2 = P, r, pr2
	local h = it.size
	self.inv = create(3 / (h.y * h.y + h.z * h.z), 3 / (h.x * h.x + h.z * h.z), 3 / (h.x * h.x + h.y * h.y))
	self.R, self.e, self.mu = mag(h), it.rest, math.sqrt(it.fric * 0.8)
	self.wp = nil
end
function Parcel:hold(r)
	if self.by then self.by.parcel = nil end
	self.state, self.by, self.last, self.t, self.slip, self.flopD = "held", r, r, 0, 0, 0
	r.parcel = self
	self.flopT = self.it.flopT * (0.5 + 0.5 * self.race.R())
	self.sx, self.sz, self.svx, self.svz = 0, 0, 0, 0
end
-- 손을 떠난다
function Parcel:loose(pos, vel, spin, hot)
	local yaw = if self.by then self.by.yaw else 0
	if self.by then self.by.parcel = nil end
	self.by, self.state, self.t, self.hot, self.warp = nil, "loose", 0, hot or 0, true
	self.pos, self.vel, self.ang, self.qv, self.qw = pos, vel, spin, create(0, math.sin(yaw / 2), 0), math.cos(yaw / 2)
end
function Parcel:kill(why)
	if self.by then self.by.parcel = nil end
	self.by, self.state = nil, "off"
	self.race:emit({ t = "gone", why = why, pos = self.pos, id = self.id, p = self.last and self.last.idx })
end
function Parcel:step(dt)
	self.t += dt
	if self.state ~= "loose" then return end
	local race, it = self.race, self.it
	local L = race.loc
	race.course:locate(self.pos, self.seg or (self.last and self.last.L.i) or 1, L)
	self.seg = L.i
	local dv = Rigid.step(self, dt, race:nearSeg(L.i), 21 * it.grav, 0.15, if it.id == "cake" then 2.5 else 1)
	self.hot = math.max(0, self.hot - dt)
	if dv > 2.2 then
		race:emit({ t = "thud", pos = self.pos, v = dv, id = self.id })
		if it.fragile > 0 and dv > 5.4 - it.fragile * 1.7 and race.auth then
			self.hp -= clamp((dv - 2) * 0.16 * it.fragile, 0.2, 1)
			if self.hp <= 0 then return self:kill("break") end
			race:emit({ t = "crack", pos = self.pos, hp = self.hp, id = self.id })
		end
	end
	if it.flop > 0 and race.auth and self.t > 1 and mag(self.vel) < 3 and race.R() < 0.022 then
		local a, k = race.R() * 6.28, 1.4 + it.flop * 0.3
		self.vel = create(math.cos(a) * k, 3 + it.flop * 0.25, math.sin(a) * k)
		self.ang = create(math.sin(a) * 6, 2, -math.cos(a) * 6)
		race:emit({ t = "flopP", pos = self.pos, id = self.id })
	end
	if self.pos.y < race.sea + 0.1 then
		race:emit({ t = "dip", pos = self.pos, k = 0.4 })
		if race.auth then self:kill("sea") else self.state = "off" end
	end
end
-- 이고 있을 때: 몸의 빨라짐에 끌려 흔들린다. 미끄러운 물건은 진짜로 떨어진다
function Parcel:carry(r, ax, az, dt)
	local it, w = self.it, 8.5
	self.svx += (-ax * 0.055 * w - self.sx * w * w - self.svx * 3.4) * dt
	self.svz += (-az * 0.055 * w - self.sz * w * w - self.svz * 3.4) * dt
	self.sx += self.svx * dt
	self.sz += self.svz * dt
	local m = hyp(self.sx, self.sz)
	if m > 0.9 then self.sx, self.sz = self.sx * 0.9 / m, self.sz * 0.9 / m end
	if not r.sim then return end
	if it.slip > 0 then
		local k = hyp(ax, az)
		self.slip = clamp(self.slip + ((if k > 26 then (k - 26) * 0.045 * it.slip else 0) - 0.55) * dt, 0, 1)
		if self.slip >= 1 then return r:drop("slip", -ax * 0.05, -az * 0.05) end
	end
	if it.flop > 0 then
		self.flopT -= dt
		if self.flopT < 0.42 and self.flopD == 0 then
			self.flopD = if self.race.R() < 0.5 then -1 else 1
			self.race:emit({ t = "flopWind", p = r.idx, d = self.flopD })
		end
		if self.flopT < 0 then
			r:shove(self.flopD, it.flop)
			self.race:emit({ t = "flop", p = r.idx, d = self.flopD, pos = r.pos })
			self.flopT, self.flopD = it.flopT * (0.75 + 0.5 * self.race.R()), 0
		end
	end
end
return Parcel
