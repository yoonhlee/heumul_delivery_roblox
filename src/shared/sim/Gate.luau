--!nonstrict
--!optimize 2
-- 골목 대문: 박자 맞춰 열렸다 닫히는 두 짝 미닫이 철문. 끼면 "쿵" 하고 다시 열린다.
local create = vector.create
local Gate = {}
Gate.__index = Gate

function Gate.new(game, c)
	local self: any = setmetatable({ id = "gate", c = c, g = game }, Gate)
	self.w, self.mid = (c.z1 - c.z0) / 2, (c.z0 + c.z1) / 2
	self.s = (game.lv:project(c.x, self.mid))
	self.leaves = {}
	for _, side in { -1, 1 } do
		local m = game.phys:addMover(create(c.x, c.y + c.h / 2 + 0.03, self.mid + side * self.w * 1.5))
		game.phys:addMoverBox(m, vector.zero, create(0.1, c.h / 2, self.w / 2), nil, nil, { fr = 0.2, haz = self, tag = "gate", ground = true })
		table.insert(self.leaves, { side = side, m = m })
	end
	local top = game.phys:addMover(create(c.x, c.y + c.h + 1.0, self.mid))
	game.phys:addMoverBox(top, vector.zero, create(0.3, 0.3, self.w + 0.3), nil, nil, { tag = "wall", hitFlat = true })
	self:reset()
	return self
end

function Gate:reset()
	self.open, self.phase, self.t, self.vel, self.warn = 1, "open", 0, 0, false
end

function Gate:bump(game): boolean -- 뭔가 끼었다
	if self.phase == "closing" and self.open > 0.06 and self.open < 0.9 then
		self.phase, self.t = "reopen", 0
		game:emit({ t = "gateHit" })
		return true
	end
	return false
end
function Gate:hitPlayer(game, p)
	if self.vel < -0.5 and self:bump(game) then p:knock(-1.6, 2.2, 0, game) end
end
function Gate:hitCargo(game): number
	return if self.vel < -0.5 and self:bump(game) then self.c.hit else 0
end

function Gate:step(dt: number, game)
	local g, was = self.c, self.open
	self.t += dt
	if self.phase == "open" then
		self.open = 1
		local w0 = g.open - g.warn
		if self.t >= w0 and self.t - dt < w0 then game:emit({ t = "gateWarn" }) end
		self.warn = self.t >= w0
		if self.t > g.open then self.phase, self.t = "closing", 0 end
	elseif self.phase == "closing" then
		self.open = math.max(0, self.open - dt / g.close)
		if self.open <= 0 then
			self.phase, self.t, self.warn = "shut", 0, false
			game:emit({ t = "gateShut" })
		end
	elseif self.phase == "shut" then
		if self.t > g.shut then
			self.phase, self.t = "reopen", 0
			game:emit({ t = "gateOpen" })
		end
	else
		self.open = math.min(1, self.open + dt / g.reopen)
		if self.open >= 1 then self.phase, self.t, self.warn = "open", 0, false end
	end
	self.vel = (self.open - was) / dt
	for _, l in self.leaves do
		game.phys:moveMover(l.m, create(g.x, g.y + g.h / 2 + 0.03, self.mid + l.side * self.w * (0.5 + self.open)))
	end
end

-- 봇: 막 열렸을 때만 지나간다
function Gate:pass(need: number): boolean
	return self.phase == "open" and self.t + need < self.c.open + 0.12
end

return Gate
