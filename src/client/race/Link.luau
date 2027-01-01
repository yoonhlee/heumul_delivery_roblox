--!nonstrict
--!native
-- 서버가 알려 온 일을 내 경주에 옮긴다. 시각이 적혀 오므로, 그 시각이 되었을 때 일어나게 한다.
local RS = game:GetService("ReplicatedStorage")
local Shared, Net = RS:WaitForChild("Shared"), RS:WaitForChild("Net")
local V = require(Shared.sim.Vec)
local Wire, Ghost, Words, Race, Parcel = require(Shared.race.Wire), require(Shared.race.Ghost), require(Shared.race.Words), require(Shared.race.Race), require(Shared.race.Parcel)
local Ev, Fast = Net.Ev, Net.Fast
local mag, zero = vector.magnitude, vector.zero
local DT = Race.DT
local Link = {}
Link.__index = Link

local function parcelStep(race, p, dt)
	p:step(dt)
	local L = p.snaps
	if p.state ~= "loose" or not L or #L == 0 then return end
	local T = race.t
	while #L > 2 and L[2].t <= T do table.remove(L, 1) end
	local a, b = L[1], L[2]
	if T < a.t then return end
	local at, qv, qw
	if b then
		local u = math.clamp((T - a.t) / math.max(b.t - a.t, 1e-3), 0, 1)
		at = a.p + (b.p - a.p) * u
		qv, qw = V.qSlerp(a.qv, a.qw, b.qv, b.qw, u)
	elseif T - a.t < 0.12 then
		return
	else
		at, qv, qw = a.p, a.qv, a.qw
	end
	local d = at - p.pos
	if mag(d) > 3 then
		p.pos, p.qv, p.qw, p.warp = at, qv, qw, true
		return
	end
	p.pos += d * 0.16
	p.qv, p.qw = V.qSlerp(p.qv, p.qw, qv, qw, 0.14)
end

function Link.new(info, race, me)
	local self = setmetatable({ tag = info.tag, race = race, me = me, q = {}, n = 0, sent = 0 }, Link)
	race.clock, race.puppet, race.parcelStep = true, Ghost.play, parcelStep
	local tag = info.tag
	race.send = function(_, kind, r, a, b, c, d, e, f)
		if r ~= me and kind ~= "affect" then return end
		if kind == "loose" then
			a.mine = race.t
			a.snaps = nil
			Ev:FireServer("a", tag, "loose", b, c, d, e, f, race.t)
		elseif kind == "steal" then Ev:FireServer("a", tag, "steal", a.idx)
		elseif kind == "crash" then Ev:FireServer("a", tag, "crash", a.id, b, c, d)
		elseif kind == "goal" then Ev:FireServer("a", tag, "goal", race.t, r.pos)
		elseif kind == "back" then Ev:FireServer("a", tag, "back")
		elseif kind == "affect" and f == me then Ev:FireServer("a", tag, "affect", r.idx, a, vector.create(b, c, d)) end
	end
	return self
end
-- 내 쪽에서 먼저 일어난 일 가운데 남에게도 보여야 하는 것
function Link:mine(e)
	if not self.me or e.p and e.p ~= self.me.idx then return end
	if e.t == "tileOn" then Ev:FireServer("a", self.tag, "tile", e.b, e.at)
	elseif e.t == "bonk" then Ev:FireServer("a", self.tag, "bonk", e.b, e.v, e.pos) end
end
function Link:snapshot(b)
	if Wire.tag(b) ~= self.tag then return end
	local s = Wire.read(b)
	local race = self.race
	if self.last and s.t <= self.last then return end
	self.last = s.t
	for _, q in s.runners do
		local r = race.runners[q.idx]
		if r and not r.sim then Ghost.push(r, q) end
	end
	for _, q in s.parcels do
		local p = race.parcels[q.id]
		if not p or p.state ~= "loose" or (p.mine and s.t < p.mine + 0.25) then continue end
		local L = p.snaps
		if not L then
			L = {}
			p.snaps = L
		end
		L[#L + 1] = q
		if #L > 16 then table.remove(L, 1) end
	end
	for _, q in s.saws do
		local w = race.course.bodies[q.id]
		if w then w.st.net = q.a end
	end
end
function Link:batch(list) for _, e in list do table.insert(self.q, e) end end

local function parcel(race, id, code)
	local p = race.parcels[id]
	while not p do
		p = Parcel.new(race, #race.parcels + 1)
		p:load(Words.decode(code or 0))
		table.insert(race.parcels, p)
		p = race.parcels[id]
	end
	return p
end
local A = {}
function A.over(self, race) race:setPhase("over") end
function A.hold(self, race, t, id, code, idx, how, x, y)
	local r, p = race.runners[idx], parcel(race, id, code)
	if not r then return end
	p.snaps, p.mine = nil, nil
	if r.parcel and r.parcel ~= p then r.parcel.state, r.parcel.by, r.parcel = "off", nil, nil end
	if p.by and p.by ~= r then p.by.parcel = nil end
	if p.code ~= code then
		p:load(Words.decode(code))
		p.code = code
	end
	p:hold(r)
	r.pickCd = 0.3
	if how == "steal" then
		local o = race.runners[x]
		r.guard = 1.6
		if o and o.sim then
			o:stagger(0.55)
			o.pickCd = 0.3
		end
		race:emit({ t = "steal", p = idx, from = x, id = id, pos = o and o.pos or r.pos })
	else
		race:emit({ t = how, p = idx, id = id, pos = r.pos, seg = x, k = y })
	end
end
function A.loose(self, race, t, id, idx, pos, vel, spin, hot, why)
	local r, p = race.runners[idx], parcel(race, id, 0)
	if r == self.me and p.state == "loose" then return end -- 이미 내 화면에서 놓았다
	if r and r.parcel == p then r.parcel = nil end
	p.last = r
	p.snaps, p.mine = nil, nil
	p:loose(pos, vel, spin, hot)
	if why == "throw" and r then r.throwT = 0.3 end
	race:emit({ t = if why == "throw" then "throw" else "drop", p = idx, why = why, pos = pos, id = id })
	for _ = 1, math.floor(math.clamp(race.t - t, 0, 0.35) / DT) do if p.state == "loose" then p:step(DT) end end
end
function A.goalin(self, race, t, id, idx, pos)
	local p, r = race.parcels[id], race.runners[idx]
	race:emit({ t = "goalin", p = idx, id = id, pos = pos })
	if p and r and not r.parcel then p:hold(r) end
end
function A.gone(self, race, t, id, why, pos)
	local p = race.parcels[id]
	if not p or p.state == "off" then return end
	p.pos = pos or p.pos
	p.snaps = nil
	p:kill(why)
end
function A.crack(self, race, t, id, hp, pos)
	local p = race.parcels[id]
	if p then p.hp = hp race:emit({ t = "crack", id = id, pos = pos }) end
end
function A.crash(self, race, t, b, idx, pos, n, v)
	local w = race.course.bodies[b]
	if w and not w.dead then race:crash(w, pos, n, v, idx) end
end
function A.bonk(self, race, t, b, idx, v, pos)
	local w = race.course.bodies[b]
	if not w or (self.me and idx == self.me.idx) then return end
	w.st.hit, w.st.k = race.t, math.clamp(v / 6.5, 0.4, 1.2)
	race:emit({ t = "bonk", p = idx, b = b, v = v, pos = pos })
end
function A.tile(self, race, t, b)
	local w = race.course.bodies[b]
	if w and (not w.st.at or w.st.at > t) then
		if not w.st.at then race:emit({ t = "tileOn", b = b, at = t, far = true }) end
		w.st.at = t
	end
end
function A.finish(self, race, t, idx, place, sec, how, pos)
	local r = race.runners[idx]
	if not r then return end
	race.done[place] = r
	r.place, r.time, r.how = place, sec, how
	race:_settle(r)
	race:emit({ t = "finish", p = idx, place = place, time = sec, how = how, pos = r.pos })
end
function A.left(self, race, t, idx)
	local r = race.runners[idx]
	if not r then return end
	if r.parcel then r.parcel:kill("leave") end
	r.out = true
	race:emit({ t = "left", p = idx, pos = r.pos })
end
function A.timeup(self, race) race:emit({ t = "timeup" }) end
local function echo(kind, make)
	A[kind] = function(self, race, t, idx, ...)
		if self.me and idx == self.me.idx then return end
		race:emit(make(idx, race, ...))
	end
end
A.bump = function(self, race, t, b, j, idx, pos, n) if not (self.me and idx == self.me.idx) then race:emit({ t = "bump", p = idx, b = b, j = j, pos = pos, n = n }) end end
echo("whack", function(i, race, kind, pos) return { t = "whack", p = i, kind = kind, pos = pos } end)
echo("tackle", function(i, race, to, pos) return { t = "tackle", p = i, to = to, pos = pos } end)
echo("shoved", function(i, race, by) return { t = "shoved", p = i, by = by } end)
echo("cp", function(i, race) return { t = "cp", p = i } end)
echo("reach", function(i, race)
	race.runners[i].reachT = 0.32
	return { t = "reach", p = i }
end)
function A.beaned(self, race, t, idx, by, pos) race:emit({ t = "beaned", p = idx, by = by, pos = pos }) end

function Link:step()
	local race, L = self.race, self.q
	local T = race.t
	while L[1] and (L[1][2] <= T or L[1][2] > T + 0.6) do
		local e = table.remove(L, 1)
		local f = A[e[1]]
		if f then f(self, race, table.unpack(e, 2, 10)) end
	end
	local me = self.me
	self.n += 1
	if me and not me.out and self.n % 3 == 0 and race.phase ~= "wait" then Fast:FireServer(Wire.me(race, me, self.tag)) end
end
function Link:hit(kind, x, y, z, why, by)
	local me, race = self.me, self.race
	if not me or me.out then return end
	local o = race.runners[by]
	race:affect(me, kind, x, y, z, why, o)
	if why == "tackle" and o then race:emit({ t = "tackle", p = by, to = me.idx, pos = me.pos }) end
end
return Link
