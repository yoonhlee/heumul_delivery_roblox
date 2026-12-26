--!nonstrict
--!native
--!optimize 2
-- 흔들다리: 발판마다 위아래·좌우 스프링을 직접 풀고, 그 결과를 움직이는 바닥으로 물리에 넣는다.
local V = require("./Vec")
local create = vector.create
local clamp, min, max, abs, sin = math.clamp, math.min, math.max, math.abs, math.sin
local Bridge = {}
Bridge.__index = Bridge

function Bridge.new(game, b)
	local self: any = setmetatable({ id = "bridge", c = b, g = game, n = b.n, pitch = (b.x1 - b.x0) / b.n, planks = {} }, Bridge)
	local ph = game.phys
	for i = 0, b.n - 1 do
		local u = (i + 0.5) / b.n
		local rest = b.y - 0.9 * 4 * u * (1 - u)
		local pl = { i = i, x = b.x0 + (i + 0.5) * self.pitch, rest = rest, y = rest, vy = 0, z = 0, vz = 0, roll = 0, vr = 0, load = 0, rl = 0, qv = vector.zero, qw = 1, slope = 0, gone = table.find(b.missing, i) ~= nil }
		pl.m = ph:addMover(create(pl.x, rest - 0.06, b.z))
		if not pl.gone then
			ph:addMoverBox(pl.m, vector.zero, create(self.pitch / 2 - 0.015, 0.06, b.hw), nil, nil, { fr = 0.7, haz = self, plank = pl, tag = "plank", hitFlat = true })
		else -- 발판이 빠진 자리엔 밧줄 세 줄만 남았다. 넓적한 물건은 걸치고 지나가지만 발은 쑥 빠진다.
			for _, z in { -0.36, 0, 0.36 } do
				ph:addMoverBox(pl.m, create(0, 0, z), create(self.pitch / 2 + 0.06, 0.05, 0.05), nil, nil, { fr = 0.3, hitP = false, ground = false, tag = "rope" })
			end
		end
		table.insert(self.planks, pl)
	end
	-- 땅과 만나는 턱은 비스듬히 깎는다
	for _, d in { -1, 1 } do
		local xe = if d < 0 then b.x0 else b.x1
		local x1, x0, y1, y0 = xe + d * 0.02, xe - d * 2, b.y, b.y - 0.65
		local a, len = math.atan2((y1 - y0) * d, 2.02), V.hyp(2.02, y1 - y0)
		local qv, qw = V.qAxis(create(0, 0, 1), a)
		local m = ph:addMover(create((x0 + x1) / 2 + sin(a) * 0.05, (y0 + y1) / 2 - math.cos(a) * 0.05, b.z))
		ph:addMoverBox(m, vector.zero, create(len / 2, 0.05, b.hw), qv, qw, { fr = 0.5, tag = "plank", hitFlat = true })
	end
	return self
end

function Bridge:reset()
	for _, p in self.planks do
		p.y, p.vy, p.z, p.vz, p.roll, p.vr, p.load, p.rl = p.rest, 0, 0, 0, 0, 0, 0, 0
	end
end

function Bridge:stepOn(p, box, land: number)
	local q = box.plank
	local k = if land > 0 then 1 + min(3, land * 0.35) else 1
	q.load += k
	q.rl += k * (p.pos.z - self.c.z - q.z)
end

local NONE = { y = 0, rest = 0, z = 0, roll = 0 }
function Bridge:step(dt: number, game)
	self:_rails(dt, game)
	self:_ledge(game)
	if game.cargo then self:_net(dt, game.cargo) end
	local t, P, n, b = game.clock + game.subT, self.planks, self.n, self.c
	for i = 1, n do
		local p, a, c = P[i], P[i - 1] or NONE, P[i + 1] or NONE
		p.ay = 170 * (a.y - a.rest + c.y - c.rest - 2 * (p.y - p.rest)) - 9 * (p.y - p.rest) - 3.4 * p.vy - 12.5 * p.load
		p.az = 120 * (a.z + c.z - 2 * p.z) - 5 * p.z - 1.3 * p.vz + b.wind * sin(t * 0.9 + p.i * 0.5) * sin(math.pi * (p.i + 0.5) / n) + 2.2 * clamp(p.rl, -2, 2)
		p.ar = 60 * (a.roll + c.roll - 2 * p.roll) - 40 * p.roll - 5 * p.vr + 16 * clamp(p.rl, -2.4, 2.4)
	end
	for _, p in P do
		p.vy = clamp(p.vy + p.ay * dt, -4, 4)
		p.vz = clamp(p.vz + p.az * dt, -1.2, 1.2)
		p.vr += p.ar * dt
		p.y += p.vy * dt
		p.z += p.vz * dt
		p.roll = clamp(p.roll + p.vr * dt, -0.22, 0.22)
		local s = sin(math.pi * (p.i + 0.5) / n) -- 끝은 기둥에 묶여 있어 덜 처진다
		local lo = p.rest - 0.02 - 1.08 * s * s
		if p.y < lo then
			p.y = lo
			p.vy = max(0, p.vy)
		end
		p.load, p.rl = 0, 0
	end
	for i = 1, n do
		local p = P[i]
		local yl, yr = if i > 1 then P[i - 1].y else b.y, if i < n then P[i + 1].y else b.y
		p.slope = math.atan2(yr - yl, self.pitch * (if i == 1 or i == n then 1.5 else 2))
		local av, aw = V.qAxis(create(0, 0, 1), p.slope)
		local bv, bw = V.qAxis(create(1, 0, 0), p.roll)
		p.qv, p.qw = V.qMul(av, aw, bv, bw)
		game.phys:moveMover(p.m, create(p.x, p.y - 0.06, b.z + p.z), p.qv, p.qw)
	end
end

function Bridge:plankAt(x: number)
	return self.planks[clamp(math.floor((x - self.c.x0) / self.pitch), 0, self.n - 1) + 1]
end

-- 다리 난간 줄: 사람만 살짝 밀어 준다 (물건은 못 막는다)
function Bridge:_rails(dt: number, game)
	local b = self.c
	for _, p in game.players do
		if p.state ~= "walk" or p.pos.x < b.x0 - 0.1 or p.pos.x > b.x1 + 0.1 or p.pos.y < b.y - 1.2 then continue end
		local off, lim = p.pos.z - b.z - self:plankAt(p.pos.x).z, b.hw - 0.16
		if abs(off) > lim then
			p.body.v += create(0, 0, (-math.sign(off) * min((abs(off) - lim) * 5200, 1500) - p.vel.z * 90) * dt / 50)
		end
	end
end

-- 빠진 발판을 뛰어넘다 발끝이 턱에 닿으면 짚고 올라선다 (아슬아슬하게 못 미쳐 떨어지는 억울함을 없앤다)
function Bridge:_ledge(game)
	local b = self.c
	for _, p in game.players do
		if p.state ~= "walk" or p.grounded or abs(p.wishX) < 0.3 or abs(p.pos.z - b.z) > b.hw + 0.2 then continue end
		local d = math.sign(p.wishX)
		for i, q in self.planks do
			if not q.gone then continue end
			local gap = (q.x + d * self.pitch / 2 - p.pos.x) * d
			if gap < -0.15 or gap > 0.5 then continue end
			local n = self.planks[i + d]
			local f = p.pos.y - 0.9 - (if n and not n.gone then n.y else b.y)
			if f > -0.62 and f < 0.06 and p.vel.y < 2.4 then
				local v = p.body.v
				p.body.v = create(d * max(1.6, v.x * d), max(v.y, 1.2 - f * 4.2), v.z)
			end
		end
	end
end

-- 난간 그물: 천천히 미끄러지는 물건은 받아 주지만 휙 던져지면 못 막는다
function Bridge:_net(dt: number, cg)
	local b, c = self.c, cg.root.com
	if c.x < b.x0 - 0.2 or c.x > b.x1 + 0.2 then return end
	local pl = self:plankAt(c.x)
	local off = c.z - b.z - pl.z
	local e = abs(off) - 0.55
	if e < 0 or e > 1.1 or c.y > pl.y + 1.7 or c.y < pl.y - 0.4 then return end
	local s = math.sign(off)
	local f = -s * min(e * 34, 11)
	for _, p in cg.parts do
		p.v += create(0, 0, (f - (if p.v.z * s > 0 then p.v.z * 3.2 else 0)) * dt)
	end
end

-- 봇: 빠진 발판 끝에서 뛴다
function Bridge:jumps()
	local out = {}
	for _, p in self.planks do
		if p.gone then table.insert(out, { x0 = p.x - self.pitch / 2, x1 = p.x + self.pitch / 2, z = self.c.z, y = self.c.y + 0.8 }) end
	end
	return out
end

return Bridge
