--!nonstrict
--!optimize 2
-- 자동 배달원. 로비의 시범 화면을 보여 주고, 180가지 조합이 전부 배달되는지 시험할 때도 쓴다.
local V = require("./Vec")
local Game = require("./Game")
local clamp, min, max, abs, hyp, wrapPi, floor = math.clamp, math.min, math.max, math.abs, V.hyp, V.wrapPi, math.floor
local LEVER, DROPZ = Game.LEVER, Game.DROP.z
local LONG = { cake = 1.3, giraffe = 1.2, fish = 1.15 } -- 앞뒤로 긴 물건
local TICK = 1 / 60

local Bot = {}
Bot.__index = Bot

function Bot.new(game, idx: number, o: any?)
	local self: any = setmetatable({ g = game, lv = game.lv, idx = idx, o = o or {}, gates = {}, jumps = {}, pass = 0, dirX = 0 }, Bot)
	for _, h in game.hazards do
		if h.gates then
			for _, w in h:gates() do table.insert(self.gates, w) end
		end
		if h.jumps then
			for _, j in h:jumps() do table.insert(self.jumps, j) end
		end
	end
	table.sort(self.gates, function(a, b) return a.s0 < b.s0 end)
	self:reset()
	return self
end

function Bot:reset()
	self.angle, self.stuckT, self.bestS, self.regrip, self.settle, self.tries, self.t, self.open, self.gw, self.waitT, self.held = 0, 0, -1, 0, 0, 0, 0, nil, 0, 0, 0
end

function Bot:me()
	for _, p in self.g.players do
		if p.idx == self.idx then return p end
	end
	return nil
end

function Bot:think()
	local g, L, p = self.g, self.lv, self:me()
	local B = L.bot
	local out = { x = 0, z = 0, jump = false, grab = false, giveup = false }
	if not p or p.state ~= "walk" then return out end
	self.t += TICK
	local function go(tx, tz, sp, stop)
		local dx, dz = tx - p.pos.x, tz - p.pos.z
		local d = hyp(dx, dz)
		if d > (stop or 0.12) then
			local k = min(1, d * 2.2) * (sp or 1) / d
			out.x, out.z = dx * k, dz * k
		end
		return d
	end
	if g.phase == "ready" then
		if self.t < (self.o.lag or 0) then return out end -- 뜸을 들이면 장애물 박자가 달라진다
		local t = self.t
		self:reset()
		self.t = t
		if g.players[g.puller] == p then
			local d = go(LEVER.x, LEVER.z + 1.1)
			if d < 0.5 and g.phaseT > (self.o.leverDelay or 0.4) then out.grab = true end
		end
		return out
	end
	local cg = g.cargo
	if not cg or (g.phase ~= "carry" and g.phase ~= "reveal") then return out end
	local c = cg.root.com
	local cs = (L:project(c.x, c.z))
	local duo, other = #g.players > 1, nil
	if duo then other = if g.players[1] == p then g.players[2] else g.players[1] end
	local function inR(q) return q ~= nil and g.cargoS > q[1] and g.cargoS < q[2] end
	local onBr = inR(B.slow)
	-- 끌고 가야 하는 물건은 다리에서 앞에 서서 당긴다. 둘 다 뒤에 남았으면 같이 뒤에서 민다.
	local front
	if duo then front = self.idx == (self.o.front or 1) else front = g.dragging and inR(B.pull) end
	local my = (L:project(p.pos.x, p.pos.z))
	if duo and front and onBr and not p.grips and my < g.cargoS - 0.3 and self.stuckT > 1.5 then front = false end
	local ax, _, az, atx, atz = L:at(cs)
	local noun = cg.combo.noun.id
	local delicate = cg.frag > 1.6 or noun == "glass" or noun == "cake"

	if g.phase == "reveal" then -- 떨어질 자리에서 비켜서 기다린다
		go(0, DROPZ + (if duo and front then -1 else 1) * 2.4, 0.9, 0.3)
		return out
	end
	-- 진행이 멈췄는지
	if cs > self.bestS + 0.35 then
		self.bestS, self.stuckT = cs, 0
	else
		self.stuckT += TICK
	end
	if self.stuckT > (if self.gateWait or onBr then (if #self.gates > 0 then 14 else 9) else 4.5) then
		self.stuckT, self.bestS = 0, cs - 0.2
		self.tries += 1
		self.regrip = 0.5
		self.angle = ({ 0, 0.7, -0.7, 1.2, -1.2, 0.35, -0.35 })[self.tries % 7 + 1]
	end

	if not p.grips then
		self.held = 0
		if self.regrip > 0 then
			self.regrip -= TICK
			local s = if front then -0.5 else 0.5
			go(p.pos.x - atx * s, p.pos.z - atz * s, 0.7)
			return out
		end
		-- 잡을 자리: 앞사람은 진행 방향 앞, 뒷사람(혼자)은 뒤
		local sd = if front then 1 else -1
		local a = math.atan2(atx * sd, atz * sd) + self.angle
		local nd = g:nearCargo(p)
		local ca, R = math.atan2(p.pos.x - c.x, p.pos.z - c.z), max(1.35, hyp(p.pos.x - c.x, p.pos.z - c.z))
		local da = wrapPi(a - ca)
		if abs(da) > 0.5 and R < 4.5 then -- 물건을 빙 돌아간다
			local na, rr = ca + clamp(da, -0.7, 0.7), max(1.75, min(R, 2.4))
			go(c.x + math.sin(na) * rr, c.z + math.cos(na) * rr, 1)
			-- 좁은 데서는 옆으로 비비며 지난다
			if self.stuckT > 1.8 and nd < 0.6 then out.jump = floor(self.t * 2) % 2 == 0 end
		else
			local d = go(c.x, c.z, 0.85, 0.2)
			out.grab = nd < 0.62
			if nd > 1.6 and d > 3 then out.grab = false end
			local f = math.atan2(c.x - p.pos.x, c.z - p.pos.z)
			if out.grab and abs(wrapPi(f - p.yaw)) > 0.7 then out.grab = false end
		end
		self:_hazard(p, out, false)
		return out
	end
	-- 든 다음
	out.grab = true
	self.held += TICK
	if self.regrip > 0 then
		out.grab = false
		return out
	end
	if self.held < 0.45 then return out end
	if duo and not other.grips and other.state ~= "gone" and self.held < 6 then return out end
	-- 도착: 발판 가운데에 물건을 둔다
	if cs > L.len - 1.35 then
		local dx, dz = L.pad.x - c.x, L.pad.z - c.z
		local d = hyp(dx, dz)
		if d > 0.35 then out.x, out.z = dx / d * 0.6, dz / d * 0.6 end
		return out
	end
	local lx, _, lz = L:at(min(L.len, my + 1.3))
	if my >= L.len - 1.3 and front then
		lx += atx * 2
		lz += atz * 2
	end
	local lane = B.lane and B.lane(g, p)
	if lane then lx = lane end -- 무거우면 비탈길로
	local lean = 0
	for _, h in g.hazards do
		if h.lean then
			local l = h:lean(p.pos.x, p.pos.z)
			if l ~= 0 then lean = l end
		end
	end
	local o = self.open
	if o and o.side and o.side ~= 0 and not (o.anchor and g.dragging) and my > o.s0 - 2.6 and min(my, cs - 1) < o.s1 + 0.3 then lean = o.side * 2.3 end
	if lean ~= 0 then
		lx += -atz * lean
		lz += atx * lean
	end
	local dx, dz = lx - p.pos.x, lz - p.pos.z
	local dl = max(hyp(dx, dz), 1e-6)
	dx /= dl
	dz /= dl
	-- 물건 가운데가 길 가운데에 오게
	if lean == 0 and (not B.center or B.center(g, p)) then
		dx += (ax - c.x) * 0.35 * abs(atz)
		dz += (az - c.z) * 0.35 * abs(atx)
	end
	local blow, wd = 0, g.wind
	if wd and wd.k > 0.05 and p.pos.y > wd.c.y - 0.5 and my > wd.sOf(0) and my < wd.sOf(wd.c.len) and not wd:cover(p.pos.x, p.pos.z) then
		blow = wd.k
		dz -= wd.c.dir * wd.k * 0.75 -- 바람에 맞서 버틴다
	end
	local sp = (if delicate then 0.72 else 0.95) * (self.o.speed or 1)
	if cg.adj == "slippery" then sp *= if cg.s > 1.6 then 0.55 else 0.75 end
	if cg.adj ~= "fragile" then
		for _, w in self.gates do
			if (w.rush or (g.diff.id > 1 and cg.adj == "slippery" and self.o.dash)) and max(my, cs) + 1.3 > w.s0 - 1.2 and min(my, cs) - 1 < w.s1 then sp = max(sp, 0.92) end -- 모래 폭포 밑은 단숨에
		end
	end
	self.spd = sp * (if cg.adj == "flopping" then (if cg.s > 1.2 then 0.6 else 0.8) else 1)
	if cg.adj == "flopping" then
		sp *= 0.9
		if p.loose > 0.55 then self.settle = 0.5 end
		self.settle -= TICK
		if self.settle > 0 or (cg.s > 1.2 and cg.winding and cg.flopT - cg.flopClock < 0.12) then
			if blow > 0 then out.z = clamp(dz, -1, 1) end
			return out
		end
	end
	if p.stretch > 0.35 then -- 팔이 늘어나면 물건 쪽으로
		local gx, gz = p.gripCenter.x - p.pos.x, p.gripCenter.z - p.pos.z
		local gd, k = max(hyp(gx, gz), 1e-6), clamp((p.stretch - 0.35) * 1.8, 0, 1.4)
		local r = 1 - 0.6 * min(1, k)
		dx = dx * r + gx / gd * k
		dz = dz * r + gz / gd * k
	end
	if not duo and front and my < cs - 0.4 then
		self.regrip = 0.3
		out.grab = false
		return out
	end
	if duo and other.grips then
		local gap = abs(my - (L:project(other.pos.x, other.pos.z)))
		if front and other.stretch > 0.4 then sp *= 0.45 end
		if not front and gap < 1.35 and not g.dragging then sp *= 0.6 end
	end
	local n2 = hyp(dx, dz)
	if n2 > 1 then
		dx /= n2
		dz /= n2
	end
	out.x, out.z = dx * sp, dz * sp
	-- 문틀에 걸리면 뒤로 살짝 뺐다가 다시
	if self.stuckT > 2.2 and self.stuckT < 2.7 then
		out.x *= -0.7
		out.z *= -0.7
	end
	if self.stuckT > 3.2 and self.stuckT < 3.3 then out.jump = true end
	self:_hazard(p, out, true)
	if cg.adj == "floaty" and noun == "fridge" then -- 살살 출발해야 냉장고 문이 안 열린다
		self.ramp = if hyp(out.x, out.z) < 0.05 then 0 else min(1, (self.ramp or 0) + 1 / 50)
		local k = min(1, 0.35 + self.ramp * 0.65)
		out.x *= k
		out.z *= k
	end
	if cg.adj == "slippery" then -- 미끄러운 것은 방향도 속도도 살살 바꾼다
		local s = self.sm or { x = 0, z = 0 }
		self.sm = s
		local ex, ez = out.x - s.x, out.z - s.z
		local l, m = hyp(ex, ez), (if cg.s > 1.6 then 1.9 else 3) / 60
		local k = if l > m then m / l else 1
		s.x += ex * k
		s.z += ez * k
		out.x, out.z = s.x, s.z
	else
		self.sm = nil
	end
	return out
end

function Bot:_span(p, my, carry) -- 일행(사람과 물건)이 길에서 차지하는 앞뒤
	local g, lo, hi = self.g, my, my
	if carry then
		local e = LONG[g.combo.noun.id] or 0.95
		lo, hi = min(lo, g.cargoS - e), max(hi, g.cargoS + e)
		for _, q in g.players do
			if q.grips then lo, hi = min(lo, q.s), max(hi, q.s) end
		end
	end
	return lo, hi
end

function Bot:_hazard(p, out, carry: boolean)
	local g, gt = self.g, self.g.gate
	local my = (self.lv:project(p.pos.x, p.pos.z))
	self.gateWait = false
	if gt then -- 대문: 물건 끝이 어디까지 나가 있는지 보고 선다
		local lo, hi = self:_span(p, my, carry)
		if out.x > 0.05 and gt.s - my > 0.35 and gt.s - hi < (if carry then 0.75 else 1.6) and abs(p.pos.z - gt.mid) < 2 then
			local v = if not carry then 3.4 elseif g.dragging then 1.35 else clamp(2.75 * (self.spd or 0.9), 0.9, 2.6)
			local ok = gt:pass(min((gt.s + 0.25 - lo) / v, gt.c.open - 0.25))
			if ok then
				self.pass = 3
			elseif self.pass <= 0 then
				out.x, out.z, self.gateWait = 0, 0, true
			end
		end
	end
	self.pass = max(0, self.pass - TICK)
	self:_gates(p, out, carry, my)
	-- 빠진 발판: 끝에서 뛴다
	local y = p.pos.y - 0.9
	for _, j in self.jumps do
		if abs(p.pos.z - j.z) > 1.4 then continue end
		if y < j.y and p.pos.x > j.x0 - 0.42 and p.pos.x < j.x0 + 0.2 and out.x > 0.05 then
			out.jump = not p.lastJump
			out.x = max(out.x, 1)
		end
		if y < j.y + 0.4 and not p.grounded and p.pos.x > j.x0 - 0.5 and p.pos.x < j.x1 + 0.3 and self.dirX ~= 0 then out.x = self.dirX end -- 뛰는 동안엔 끝까지 민다
		if y < j.y and p.pos.x < j.x1 + 0.42 and p.pos.x > j.x1 - 0.2 and out.x < -0.05 then
			out.jump = not p.lastJump
			out.x = -1
		end
	end
	if out.jump then self.dirX = math.sign(out.x) elseif p.grounded then self.dirX = 0 end
end

-- 박자 맞춰 지나는 장애물: 일행이 다 지나갈 틈이 보일 때만 들어간다
function Bot:_gates(p, out, carry: boolean, my: number)
	local g, L, cs = self.g, self.lv, self.g.cargoS
	local _, _, _, tx, tz = L:at(my)
	local fwd = out.x * tx + out.z * tz
	local lo0, hi0 = self:_span(p, my, carry)
	-- 탈것 위: 도착할 때까지 가운데서 얌전히
	for _, h in g.hazards do
		if not h.ride or h.st == "B" or not h:on(p.pos.x, p.pos.y - 0.9, p.pos.z, 0.2) then continue end
		local c = h:at()
		local u = cs - (L:project(c.x, c.z))
		if h.st == "A" and carry and u < -0.05 and cs < h.s0 + 3 then continue end
		if h.st ~= "A" or carry then
			out.x, out.z = 0, if abs(p.pos.z - c.z) > 0.8 then math.sign(c.z - p.pos.z) * 0.4 else 0
			self.stuckT, self.gateWait = 0, true
			return
		end
	end
	if fwd < 0.05 then return end
	local v = if not carry then 3 elseif g.dragging then 1.35 else min(if g.cargo.adj == "heavy" then 1.62 else 9, 2.45 * (self.spd or 0.9), max(0.8, 2.7 * hyp(out.x, out.z)))
	for _, w in self.gates do
		local lo, hi = lo0, hi0
		if carry and g.dragging and w.solo then lo, hi = my - 0.15, my + 0.15 end -- 질질 끄는 무거운 물건은 간판이 못 밀어낸다. 사람만 틈에 맞춰 지난다
		if lo > w.s1 or (w.anchor and carry and g.dragging) then continue end
		local d, sl = w.s0 - hi, w.slack or 0.25
		if d > (if carry then 1.1 else 0.8) then break end
		if d < -sl and hi > w.s0 + sl then continue end
		local a, b = max(0, d) / v, (w.s1 - lo) / v
		if self.open == w and self.gw > 0 then
			self.gw -= TICK
			continue
		end
		-- 오래 기다렸으면 조금 욕심을 낸다
		if w.ok(a, a + (b - a) * clamp(1.2 - self.waitT / 9, 0.35, 1)) then
			self.open, self.gw, self.waitT = w, 1.2, 0
			continue
		end
		self.waitT += TICK
		if d > 0.5 then
			out.x *= 0.5
			out.z *= 0.5
		else
			local k = if d < 0 then -0.5 else 0
			out.x, out.z = tx * k, tz * k
		end
		self.gateWait = true
		self.stuckT = max(0, self.stuckT - TICK)
		return
	end
end

return Bot
