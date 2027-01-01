--!nonstrict
--!native
-- 코스의 겉모습 (거친 판: 부딪힘 모양 그대로)
local Cl = script.Parent.Parent
local W = require(Cl.view.W)
local Blocks = require(script.Parent.Blocks)
local Stage = {}
Stage.__index = Stage
local COL = { floor = "#ffd23f", solid = "#ff6f91", hit = "#e23d2c", bump = "#4fb8ff" }
function Stage.new(course, model)
	local self = setmetatable({ C = course, mov = {} }, Stage)
	for _, b in course.bodies do
		local L = {}
		for _, a in b.parts do
			local n0 = #L
			Blocks.shape(model, a.s, COL[a.role] or "#ffffff", nil, L)
			for i = n0 + 1, #L do
				local v, w, p = a.v, a.w, a.p
				L[i][2] = CFrame.new(p.x * 4, p.y * 4, p.z * 4, v.x, v.y, v.z, w) * L[i][2]
			end
		end
		local cf = W.cf(b.pos, b.qv, b.qw)
		for _, q in L do q[1].CFrame = cf * q[2] end
		if not b.fixed or b.kind == "stack" then table.insert(self.mov, { b = b, L = L }) end
	end
	return self
end
function Stage:event(e, race) end
function Stage:ceremony() end
function Stage:update(race, al, dt, rig)
	for _, m in self.mov do
		local b = m.b
		if b.dead then
			if not m.gone then
				m.gone = true
				for _, q in m.L do q[1]:Destroy() end
			end
			continue
		end
		if b.fixed then continue end
		local cf = W.cf(b.pos + b.vel * ((al - 1) / 60), b.qv, b.qw)
		for _, q in m.L do W.move(q[1], cf * q[2]) end
	end
end
function Stage:destroy() end
return Stage
