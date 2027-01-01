--!nonstrict
--!native
--!optimize 2
-- 한 판의 경주. 60Hz로만 움직인다.
-- auth = true 인 쪽(서버)이 물건의 주인·도착 순서·탈락을 정하고, 저마다의 몸은 그 몸의 주인이 움직인다.
-- 로블록스 기능을 하나도 쓰지 않아서 Studio 없이도 수백 판을 돌려 볼 수 있다.
local V = require("../Vec")
local S = require("./Shapes")
local Rng = require("./Rng")
local Course = require("./Course")
local Runner = require("./Runner")
local Parcel = require("./Parcel")
local Brain = require("./Brain")
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local clamp, hyp, wrapPi = V.clamp, V.hyp, V.wrapPi
local max, min, abs, sin, cos, floor, sqrt = math.max, math.min, math.abs, math.sin, math.cos, math.floor, math.sqrt
local dist = S.dist
local zero = vector.zero
local PR = Runner.P.r
local FEET = 0.9

local Race = {}
Race.__index = Race
Race.DT = 1 / 60
local DT = Race.DT
local NONE = { crate = false, floor = true, rail = true, belt = true, step = true, post = true, wall = true, guard = true }

-- o: { course, runners = { { name, human?, sim?, skill, spite, combo, … } }, quota, seed, final, limit, auth, grace, order }
function Race.new(o)
	local self = setmetatable({ course = o.course, quota = o.quota, seed = o.seed or 1, final = o.final == true, limit = o.limit or 210, auth = o.auth ~= false, grace = o.grace or 0, sea = 0, t = 0, frame = 0, phase = "wait", phaseT = 0, runT = 0, ev = {}, done = {}, pend = {}, parcels = {}, loc = { x = 0, y = 0, z = 0, i = 1, s = 0 }, trio = {}, debris = o.debris }, Race)
	self.R = Rng(self.seed * 31 + 7)
	local C = self.course
	for i, s in C.segs do
		local L = {}
		for k = math.max(1, i - 1), math.min(#C.segs, i + 1) do table.move(C.segs[k].parts, 1, #C.segs[k].parts, #L + 1, L) end
		self.trio[i] = L
		for _, b in s.movers do Course.moveTo(b, 0, 0) end
	end
	self.saws = {}
	for _, b in C.bodies do if b.kind == "seesaw" then table.insert(self.saws, b) end end
	self.runners = {}
	for i, info in o.runners do self.runners[i] = Runner.new(self, i, info) end
	local n = #self.runners
	local order = o.order
	if not order then
		order = {}
		for i = 1, n do order[i] = i end
		for i = n, 2, -1 do
			local j = floor(self.R() * i) + 1
			order[i], order[j] = order[j], order[i]
		end
		-- 사람은 둘째·셋째 줄 가운데부터 채운다: 앞뒤로 경쟁자가 다 보인다
		local pref, k = { 8, 7, 9, 13, 12, 14, 3, 2, 4, 18, 17, 19, 6, 10, 11, 15, 1, 5, 16, 20 }, 0
		for _, r in self.runners do
			if not r.human then continue end
			repeat k += 1 until not pref[k] or pref[k] <= n
			if not pref[k] then break end
			local at = table.find(order, r.idx)
			order[at], order[pref[k]] = order[pref[k]], order[at]
		end
	end
	self.order = order
	local st = C.start
	for s, ri in order do
		local q, r = st.slots[(s - 1) % #st.slots + 1], self.runners[ri]
		r:put(st:toWorld(q[1], 0, q[2]), st.yaw)
		r.slot = s
		C:locate(r.pos, 1, r.L)
		self:give(r, r.combo)
		r.safe = 0
	end
	self.brains = {}
	for i, r in self.runners do
		if r.sim and (not r.human or o.auto) then self.brains[i] = Brain.new(self, r, r.info) end
	end
	return self
end
function Race:emit(e)
	e.time = self.t
	self.ev[#self.ev + 1] = e
end
function Race:drain()
	local e = self.ev
	self.ev = {}
	return e
end
function Race:setPhase(p)
	self.phase, self.phaseT = p, 0
	self:emit({ t = "phase", phase = p })
end
-- 다른 기기에 알릴 일. 서버와 화면이 저마다 바꿔 끼운다 (혼자 돌릴 때는 아무 일도 안 한다)
function Race:send(kind, r, ...) end

function Race:near(r)
	local L, out, p = self.trio[r.L.i], r.nb, r.pos
	if not out then
		out = {}
		r.nb = out
	end
	table.clear(out)
	local n = 0
	for _, a in L do
		local d, rr = p - a.P, a.R + 2
		if dot(d, d) < rr * rr then
			n += 1
			out[n] = a
		end
	end
	return out
end
function Race:nearSeg(i) return self.trio[i] end
-- 몸통 b 위의 한 점이 움직이는 빠르기
function Race:surf(b, p)
	local v = if b.fixed then zero else b.vel + cross(b.ang, p - b.pos)
	return if b.belt then v + b.belt else v
end
function Race:groundBelow(p, reach, parts)
	local best, ha = p.y - reach, nil
	for _, a in parts do
		if a.look.head or a.b.dead or a.b.off then continue end
		local y = S.down(a.s, a.P, a.qv, a.qw, p)
		if y > best and y <= p.y then best, ha = y, a end
	end
	if not ha then return nil, zero end
	return ha, self:surf(ha.b, create(p.x, best, p.z)), best
end

function Race:newParcel(combo)
	local p
	for _, q in self.parcels do if q.state == "off" then p = q break end end
	if not p then
		p = Parcel.new(self, #self.parcels + 1)
		table.insert(self.parcels, p)
	end
	p:load(combo)
	p.ver = (p.ver or 0) + 1
	return p
end
function Race:give(r, combo)
	local p = self:newParcel(combo)
	p:hold(r)
	return p
end
-- 상자에서 꺼내는 새 물건: 무엇이 나올지는 꺼내 봐야 안다. 지금 누가 들고 있는 것과는 겹치지 않는다
function Race:draw()
	local Words = require("./Words")
	local R, used = self.R, {}
	for _, p in self.parcels do if p.state ~= "off" then used[p.combo.noun.id] = true end end
	local pool = {}
	for _, n in Words.NOUNS do if not used[n.id] then table.insert(pool, n.id) end end
	if #pool == 0 then for _, n in Words.NOUNS do table.insert(pool, n.id) end end
	return Words.make(Words.ADVERBS[floor(R() * 4) + 1].id, Words.ADJECTIVES[floor(R() * #Words.ADJECTIVES) + 1].id, pool[floor(R() * #pool) + 1])
end

-- 장애물을 시각 t로
function Race:obstacles(dt)
	for _, s in self.course.segs do
		if s.sleep then continue end
		for _, b in s.movers do
			if b.step then b.step(b, self, dt) end
			Course.moveTo(b, self.t, dt)
			if b.live then b.off = not b.live(b) end
		end
	end
end

function Race:step(inputs)
	self.frame += 1
	self.phaseT += DT
	if self.phase ~= "wait" and not self.clock then self.t += DT end
	if self.phase == "go" then self.runT += DT end
	self:obstacles(DT)
	local live, hold = self.phase == "go" or self.phase == "over", self.phase == "count" or self.phase == "wait"
	for _, r in self.runners do
		if r.out or not r.sim then continue end
		local br, I = self.brains[r.idx], r.input
		if r.state == "done" then
			self:_cheer(r)
		elseif br then
			br:think(I, live)
		else
			local q = inputs and inputs[r.idx]
			I.x, I.z, I.jump, I.act = if q then q.x else 0, if q then q.z else 0, q ~= nil and q.jump == true, q ~= nil and q.act == true
		end
		if hold then I.x, I.z, I.jump, I.act = 0, 0, br ~= nil and I.jump, false end
	end
	local puppet = self.puppet
	for _, r in self.runners do
		if r.out then continue end
		if r.sim then r:step(DT) elseif puppet then puppet(self, r, DT) end
	end
	self:_crowd()
	local play = self.parcelStep
	for _, p in self.parcels do if play then play(self, p, DT) else p:step(DT) end end
	for _, r in self.runners do
		if r.out then continue end
		if r.sim then self:_touch(r) end
		self:_rules(r)
	end
	if self.auth then
		self:_pick()
		self:_commit()
	end
	if self.phase == "go" then self:_rank() end
end

-- 사람끼리 몸이 겹치면 서로 반씩 밀려난다
function Race:_crowd()
	local L = self.runners
	for i, a in L do
		if a.out or a.state == "flat" or a.state == "splash" or a.state == "done" then continue end
		for j = i + 1, #L do
			local b = L[j]
			if b.out or b.state == "flat" or b.state == "splash" or b.state == "done" or not (a.sim or b.sim) then continue end
			local d = b.pos - a.pos
			if abs(d.x) > 0.7 or abs(d.z) > 0.7 or abs(d.y) > 1.2 then continue end
			local gy = max(0, abs(d.y) - 0.52)
			local h = sqrt(d.x * d.x + d.z * d.z + gy * gy)
			if h >= 0.68 or h < 1e-4 then continue end
			local n = create(d.x / h, if d.y > 0 then gy / h else -gy / h, d.z / h)
			local push = (0.68 - h) * 0.5
			local vn = dot((a.v or a.vel) - (b.v or b.vel), n)
			if a.sim then
				a.pos -= n * push
				if vn > 0 then a.v -= n * vn * 0.5 end
			end
			if b.sim then
				b.pos += n * push
				if vn > 0 then b.v += n * vn * 0.5 end
			end
		end
	end
end

-- 남의 몸에 힘을 쓴다: 내가 움직이는 몸이면 바로, 아니면 그 몸의 주인에게 알린다
function Race:affect(o, kind, x, y, z, why, by)
	if o.sim then
		if kind == "knock" then return o:knock(x, y, z, why, by) end
		if kind == "shove" then
			o.hitCd, o.shoveT = 0.5, 0.3
			o.v = create(o.v.x + x, y, o.v.z + z)
		end
		return true
	end
	self:send("affect", o, kind, x, y, z, why, by)
	return true
end

-- 벽에 붙어 서서 0.3초 넘게 밀고 있는가
local function lean(r, n)
	local I = r.input
	if r.leanF ~= nil and r.race.frame - r.leanF > 2 then r.lean = 0 end
	if not I or -(I.x * n.x + I.z * n.z) < 0.5 then return false end
	if r.leanF ~= r.race.frame then r.lean = (r.lean or 0) + Race.DT end
	r.leanF = r.race.frame
	return r.lean > 0.3
end
-- 장애물에 맞았나
function Race:_touch(r)
	local st = r.state
	if st == "down" then self:_breakers(r) return end
	if st ~= "run" then return end
	local pos, y0 = r.pos, r.pos.y - FEET
	local parts = r.nb
	if not parts then return end
	for _, a in parts do
		local b = a.b
		if NONE[b.kind] or b.dead then continue end
		if b.kind == "stack" then
			if b.st.fake then
				self:_stack(b, r)
			elseif self.phase == "go" and r.hitCd <= 0 then
				local d, n = dist(a.s, a.P, a.qv, a.qw, pos)
				if d < 0.42 and self.brains[r.idx] and lean(r, n) then self.brains[r.idx].bumped = b.id end -- 천천히 밀어 봐도 꿈쩍 않으면 진짜 벽
				if d < 0.40 then
					local v = -(r.pv.x * n.x + r.pv.z * n.z)
					if v > 2.6 then
						r.hitCd = 0.5
						b.st.hit, b.st.k = self.t, clamp(v / 6.5, 0.4, 1.2)
						local br = self.brains[r.idx]
						if br then br.bumped = b.id end
						if r.diving or v > 6.0 then
							r:knock(n.x * 3.2, 2.6, n.z * 3.2, "wall")
						else
							r:stagger(0.45)
							r.shoveT = 0.26
							r.v = create(n.x * 3.4, 2, n.z * 3.4)
						end
						self:emit({ t = "bonk", p = r.idx, pos = r.pos, v = v, b = b.id })
						return
					end
				end
			end
			continue
		end
		local role = a.role
		if role ~= "hit" and role ~= "bump" then continue end
		local best, by, n = 1e9, 0, zero
		for k = 1, if r.diving then 2 else 3 do
			local h = if r.diving then (if k == 1 then 0.5 else 0.85) elseif k == 1 then 0.45 elseif k == 2 then 0.9 else 1.32
			local d, m = dist(a.s, a.P, a.qv, a.qw, create(pos.x, y0 + h, pos.z))
			if d - PR < best then best, by, n = d - PR, y0 + h, m end
		end
		if best > 0.05 then continue end
		-- 닿은 자리에서 장애물이 움직이는 빠르기
		local c = create(pos.x, by, pos.z) - n * PR
		local v = b.vel + cross(b.ang, c - b.pos)
		local hn = hyp(n.x, n.z)
		local ux, uz = if hn > 0.05 then n.x / hn else 0, if hn > 0.05 then n.z / hn else 0
		if a.look.head and v.y < -3 and a.P.y > y0 + 0.4 then
			r:flatten()
			return
		end
		local rel = dot(v - r.pv, n)
		if role == "bump" then
			if r.hitCd > 0 or hn < 0.3 then continue end
			r.hitCd = 0.35
			local k = 6.2 * a.pow + max(0, rel) * 0.28
			self:emit({ t = "bump", p = r.idx, b = b.id, j = a.j, pos = c, n = n })
			if r.wet and r.grounded then -- 미끄럼틀에서는 핀볼처럼 옆으로 튕기며 계속 내려간다
				local g = r.groundN
				local gh = max(hyp(g.x, g.z), 1e-6)
				local gx, gz = g.x / gh, g.z / gh
				local dn = clamp(r.pv.x * gx + r.pv.z * gz, 3.5, 11) * 0.82
				local q = ux * gx + uz * gz
				local sx, sz = ux - gx * q, uz - gz * q
				local sl = max(hyp(sx, sz), 1e-6)
				r.shoveT = 0.16
				r.v = create(gx * dn + sx / sl * 4.4, 1.6, gz * dn + sz / sl * 4.4)
				continue
			end
			r.shoveT = 0.34
			r.v = create(ux * k + r.pv.x * 0.15, 2.6 * a.pow + 0.6, uz * k + r.pv.z * 0.15)
			if r.diving and rel > 7 then r:knock(ux * 4, 3, uz * 4, "bump") end
			continue
		end
		if (a.soft > 0 and rel < a.soft) or r.hitCd > 0 or rel < 1.2 then continue end
		local sp, k = mag(v), clamp(3.2 + rel * 0.62, 4, 11.5) * a.pow
		local mx = ux * 0.55 + (if sp > 0.5 then v.x / sp else 0) * 0.45
		local mz = uz * 0.55 + (if sp > 0.5 then v.z / sp else 0) * 0.45
		if r:knock(mx * k, 2.8 + k * 0.26, mz * k, b.kind) then
			self:emit({ t = "whack", p = r.idx, b = b.id, kind = b.kind, v = rel, pos = c })
			return
		end
	end
	-- 사람끼리: 몸을 날려 들이받으면 상대가 비틀거린다. 무거운 물건을 인 사람은 불도저다
	local push = r:item().push
	if self.phase ~= "go" or not (r.diving or push > 1.3) then return end
	for _, o in self.runners do
		if o == r or o.out or o.hitCd > 0 or o.state ~= "run" or o.diving then continue end
		local dx, dz = o.pos.x - pos.x, o.pos.z - pos.z
		local d = hyp(dx, dz)
		if d > 0.86 or abs(o.pos.y - pos.y) > 1 or d < 1e-4 then continue end
		local v = ((r.pv.x - o.vel.x) * dx + (r.pv.z - o.vel.z) * dz) / d
		if r.diving and v > 5.2 then
			o.hitCd = 0.8
			self:affect(o, "knock", dx / d * 4.4, 2.6, dz / d * 4.4, "tackle", r)
			self:emit({ t = "tackle", p = r.idx, to = o.idx, pos = o.pos })
		elseif not r.diving and v > 2.4 and o:item().push <= push then
			o.hitCd = 0.5
			local k = 1.54 * push
			self:affect(o, "shove", dx / d * k, 1.6, dz / d * k, "push", r)
			self:emit({ t = "shoved", p = o.idx, by = r.idx, pos = o.pos })
		end
	end
end
function Race:_breakers(r)
	local S0 = self.course.segs
	for k = max(1, r.L.i - 1), r.L.i do
		for _, q in S0[k].rows or {} do
			for _, d in q.doors do if d.fake and not d.b.dead then self:_stack(d.b, r) end end
		end
	end
end
-- 빈 상자 벽: 달려들면 와르르 무너진다
function Race:_stack(b, r)
	if b.dead or self.phase ~= "go" then return end
	local a = b.parts[1]
	local d, n = dist(a.s, a.P, a.qv, a.qw, r.pos)
	if d > 0.42 then return end
	local v = max(-(r.pv.x * n.x + r.pv.z * n.z), 0)
	if v < 1.4 and r.state ~= "down" and not lean(r, n) then return end
	self:crash(b, r.pos, -n, v, r.idx)
	r:stagger(0.12)
	self:send("crash", r, b, r.pos, -n, v)
end
function Race:crash(b, pos, dir, v, idx)
	if b.dead then return end
	b.dead, b.brokeT = true, self.t
	self:emit({ t = "crash", b = b.id, p = idx, pos = pos, n = dir, v = v })
end

-- 앞쪽에 물건을 든 사람
function Race:victim(r, reach, high, cone)
	local best, bd, s, c = nil, reach, sin(r.yaw), cos(r.yaw)
	for _, o in self.runners do
		if o == r or not o.parcel or o.guard > 0 or o.state == "done" or o.safe > 0 or o.out or o.state == "splash" then continue end
		local dx, dz = o.pos.x - r.pos.x, o.pos.z - r.pos.z
		local d = hyp(dx, dz)
		if d < bd and abs(o.pos.y - r.pos.y) < high and (dx * s + dz * c) / max(d, 1e-4) > cone then best, bd = o, d end
	end
	return best
end
function Race:steal(r, o)
	if not self.auth then return self:send("steal", r, o) end
	local p = o.parcel
	if not p or r.parcel then return end
	p:hold(r)
	r.guard, r.steals = 1.6, r.steals + 1
	if o.sim then
		o:stagger(0.55)
		o.pickCd = 0.3
	end
	self:emit({ t = "steal", p = r.idx, from = o.idx, id = p.id, pos = o.pos })
end

function Race:_rules(r)
	local C = self.course
	C:locate(r.pos, r.L.i, r.L)
	r.best = max(r.best, r.L.s)
	local s = C.segs[r.L.i]
	if r.sim then
		if r.state == "splash" then
			if r.stateT > 1.15 then self:_back(r) end
			return
		end
		if r.state == "done" then return end
		if s.cp and r.L.z > 0.4 and r.L.i > r.cp and r.grounded then
			r.cp = r.L.i
			self:emit({ t = "cp", p = r.idx, i = r.L.i })
		end
		if r.pos.y - FEET < self.sea + 0.1 then
			r.falls += 1
			r.state, r.stateT, r.diving, r.v = "splash", 0, false, create(0, -3, 0)
			self:emit({ t = "splash", p = r.idx, pos = r.pos })
			return
		end
	end
	if self.phase ~= "go" or r.state == "splash" or r.state == "done" then return end
	if not self.auth then -- 내 화면: 결승선을 넘은 것을 서버에 알린다. 등수는 서버가 정한다
		if r.sim and (r.goalT or -9) < self.t and self:_inGoal(s, r.L, r.pos) then
			r.goalT = self.t + (if r.parcel then 0.4 else 2.5)
			if r.parcel then self:send("goal", r) else self:emit({ t = "empty", p = r.idx }) end
		end
		return
	end
	-- 상자에서 새 물건 꺼내기
	if not r.parcel and s.boxes and r.state == "run" and r.pickCd <= 0 then
		for k, q in s.boxes do
			if hyp(r.L.x - q[1], r.L.z - q[2]) < 1.15 and abs(r.L.y - FEET) < 0.8 then
				local p = self:give(r, self:draw())
				r.pickCd = 0.3
				self:emit({ t = "dispense", p = r.idx, seg = s.i, k = k, id = p.id, pos = r.pos })
				break
			end
		end
	end
	if r.sim and self:_inGoal(s, r.L, r.pos) then
		if r.parcel then
			self:arrive(r, "run")
		elseif (r.empT or 0) < self.t then
			r.empT = self.t + 2.5
			self:emit({ t = "empty", p = r.idx })
		end
	end
end
function Race:_inGoal(s, L, p)
	if not s.goal then return false end
	local q = s.goalR
	if q then return hyp(L.x - q[1], L.z - q[3]) < q[4] and L.y > q[2] - 0.2 end
	return L.z > s.goal and L.y < 4 and (not p or p.y < s.o.y + 5)
end
-- 도착했다는 말. 사람의 소식은 늦게 오므로 잠깐 모아 두었다가 시각 차례로 도장을 찍는다
function Race:arrive(r, how, at)
	if r.place > 0 or r.cand then return end
	r.cand = { r = r, how = how, t = at or self.t, run = self.runT - (self.t - (at or self.t)) }
	table.insert(self.pend, r.cand)
end
function Race:_commit()
	local P = self.pend
	if #P == 0 or self.phase ~= "go" then return end
	table.sort(P, function(a, b) return a.t < b.t end)
	while P[1] and self.t >= P[1].t + self.grace do
		local q = table.remove(P, 1)
		self:finish(q.r, q.how, q.run)
		if self.phase ~= "go" then break end
	end
end
function Race:finish(r, how, run)
	if r.place > 0 or #self.done >= self.quota then return end
	table.insert(self.done, r)
	r.place, r.time, r.how = #self.done, run or self.runT, how
	self:_settle(r)
	self:emit({ t = "finish", p = r.idx, place = r.place, time = r.time, how = how, pos = r.pos })
	if #self.done >= self.quota then self:setPhase("over") end
end
function Race:_settle(r)
	r.state, r.stateT, r.diving, r.stun, r.tv, r.tw = "done", 0, false, 0, zero, 1
end

-- 시상식: 우승자는 단상 위, 나머지는 뒤에 둘러선다
local SEAT = { { -1.75, 0.8 }, { 2.75, 0.6 }, { -2.9, 0.1 }, { 3.85, 0 }, { -3.95, -0.8 }, { 1.75, 1.7 } } -- 왼쪽 앞은 우승자의 물건 자리
function Race:ceremony()
	local g, w = self.course.goal, self.done[1]
	if not (g.stand and w) then return nil end
	g.podium.st.on = true
	Course.moveTo(g.podium, self.t, 0)
	local L = {}
	for _, r in self.runners do if r ~= w and not r.out then table.insert(L, r) end end
	table.sort(L, function(a, b) return if a.best ~= b.best then a.best > b.best else a.idx < b.idx end)
	table.insert(L, 1, w)
	local st = g.stand
	for k, r in L do
		r.parcel = nil
		if k - 1 > #SEAT then
			r.out = true
			continue
		end
		local p = if k == 1 then g:toWorld(st[1], st[2] + 0.95, st[3]) else g:toWorld(st[1] + SEAT[k - 1][1], st[2] + 0.05, st[3] + SEAT[k - 1][2])
		r:put(p, g.yaw + math.pi)
		r.state, r.stand, r.settled, r.cheer, r.sim, r.place = "done", true, true, true, true, if k == 1 then 1 else 0
		self.course:locate(r.pos, #self.course.segs, r.L)
	end
	for _, p in self.parcels do p.state, p.by = "off", nil end
	return w
end
-- 통과한 사람은 결승선 뒤에서 자리를 잡고 구경한다
function Race:_cheer(r)
	local I, g = r.input, self.course.goal
	I.act = false
	if r.stand then
		I.x, I.z = 0, 0
		r.yaw = g.yaw + math.pi
		I.jump = r.place ~= 1 and sin(self.t * 3.1 + r.idx * 2.1) > 0.9
		return
	end
	local k, x, z = r.place - 1, 0, 0
	if g.goalR then
		z = g.goalR[3] - 0.4
	else
		x = (k % 6 - 2.5) * 2.1 + (if k // 6 % 2 == 1 then 0.9 else 0)
		z = g.goal + 11.6 - k // 6 * 2.1
	end
	local dx, dz = x - r.L.x, z - r.L.z
	local d = hyp(dx, dz)
	r.cheer = true
	if d > 0.45 and not r.settled then
		local w, c, s = min(1, d * 0.7) / d, cos(g.yaw), sin(g.yaw)
		I.x, I.z, I.jump = (c * dx + s * dz) * w, (-s * dx + c * dz) * w, false
	else
		r.settled = true
		I.x, I.z = 0, 0
		r.yaw += wrapPi(g.yaw + math.pi - r.yaw) * 0.12
		I.jump = sin(self.t * 3.4 + r.idx * 1.7) > 0.86
	end
end
function Race:_back(r)
	local s = self.course.segs[r.cp]
	local k = (r.idx * 7 + r.falls * 3) % 5 - 2
	local p = if s.cp then s:toWorld(k * 1.1, 0, s.cp.z + (if r.idx % 2 == 1 then 0.6 else -0.6)) else s:toWorld(k * 2, 0, 8 + r.idx % 3)
	r:put(p + create(0, 2.6, 0), s.yaw + s.turn)
	r.safe = 0.9
	self.course:locate(r.pos, r.cp, r.L)
	self:emit({ t = "back", p = r.idx, pos = p })
	if self.auth then self:regive(r) else self:send("back", r) end
end
-- 바다에서 돌아온 사람이 빈손이면 처음 맡았던 물건을 다시 준다
function Race:regive(r)
	if r.parcel then return end
	local c = r.combo
	for _, q in self.parcels do if q.state ~= "off" and q.combo.noun.id == c.noun.id then c = self:draw() break end end -- 그새 남의 손에 있으면 다른 것
	local p = self:give(r, c)
	self:emit({ t = "regive", p = r.idx, id = p.id, pos = r.pos })
end

-- 굴러다니는 물건 줍기, 날아온 물건에 맞기, 결승선에 던져 넣기
function Race:_pick()
	local g = self.course.goal
	for _, p in self.parcels do
		if p.state ~= "loose" then continue end
		local x, last = p.pos, p.last
		if self.phase == "go" and last and last.place == 0 and not last.cand and hyp(x.x - g.o.x, x.z - g.o.z) < g.L + 8 then
			local L = self.loc
			L.x, L.y, L.z = g:toLocal(x)
			if self:_inGoal(g, L) and L.z < g.L and abs(L.x) < g.W / 2 then
				self:arrive(last, "throw")
				self:emit({ t = "goalin", p = last.idx, id = p.id, pos = x })
				if not last.parcel then p:hold(last) end
				continue
			end
		end
		local sp, best, bd = mag(p.vel), nil, 0.95
		for _, r in self.runners do
			if r.out or r.state == "splash" or r.state == "done" then continue end
			local dx, dz, dy = r.pos.x - x.x, r.pos.z - x.z, x.y - (r.pos.y - 0.1)
			local d = hyp(dx, dz)
			if d > 1.1 or abs(dy) > 1.25 then continue end
			if p.hot > 0 and sp > 5.5 and r ~= last and d < 0.8 and r.state == "run" and r.hitCd <= 0 and r.safe <= 0 then
				local k, h = clamp(sp * 0.42 * (p.it.mass / 6), 3, 7), max(hyp(p.vel.x, p.vel.z), 1e-4)
				r.hitCd = 0.5
				if self:affect(r, "knock", p.vel.x / h * k, 2.6, p.vel.z / h * k, "parcel", last) then
					self:emit({ t = "beaned", p = r.idx, by = last and last.idx, pos = x })
					p.hot, p.vel = 0, create(p.vel.x * -0.2, 3, p.vel.z * -0.2)
					break
				end
			end
			if r.parcel or r.state ~= "run" or r.diving or r.pickCd > 0 or (r == last and p.t < 0.45) or sp > 12 then continue end
			if d < bd then best, bd = r, d end
		end
		if best and self.phase == "go" then
			local mine = last == best
			p:hold(best)
			best.pickCd = 0.2
			self:emit({ t = "pick", p = best.idx, id = p.id, mine = mine, pos = x })
		end
	end
end
function Race:_rank()
	if self.frame % 6 ~= 0 and self.ranked then return end
	local L = self.ranked or {}
	table.clear(L)
	for _, r in self.runners do if not r.out then table.insert(L, r) end end
	table.sort(L, function(a, b)
		local p, q = if a.place > 0 then a.place else 99, if b.place > 0 then b.place else 99
		if p ~= q then return p < q end
		if a.L.s ~= b.L.s then return a.L.s > b.L.s end
		return a.idx < b.idx
	end)
	for i, r in L do r.rank = i end
	self.ranked = L
	self.leader = L[#self.done + 1] or L[1]
	if self.auth and self.runT > self.limit then
		self:emit({ t = "timeup" })
		for _, r in table.clone(L) do if self.phase == "go" and r.place == 0 then self:finish(r, "time") end end
	end
end
-- 중간에 나간 사람
function Race:leave(r)
	if r.out then return end
	if r.parcel then r.parcel:kill("leave") end
	r.out = true
	self:emit({ t = "left", p = r.idx, pos = r.pos })
	local n = 0
	for _, q in self.runners do if not q.out and q.place == 0 then n += 1 end end
	if self.phase == "go" and #self.done + n < self.quota then self.quota = #self.done + n end
	if self.phase == "go" and #self.done >= self.quota then self:setPhase("over") end
end
return Race
