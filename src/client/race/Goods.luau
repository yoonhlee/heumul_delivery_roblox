--!nonstrict
--!native
-- 물건 스무 가지 (거친 판: 상자)
local Cl = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Words = require(Shared.race.Words)
local W = require(Cl.view.W)
local V = require(Shared.sim.Vec)
local Goods = {}
Goods.__index = Goods
function Goods.tall(id) return 1.1 end
function Goods.new(race, model)
	return setmetatable({ model = model, v = {} }, Goods)
end
function Goods:ceremony(combo) end
function Goods:tick(race, poses, dt)
	for _, p in race.parcels do p.pp, p.pqv, p.pqw = p.cp or p.pos, p.cqv or p.qv, p.cqw or p.qw p.cp, p.cqv, p.cqw = p.pos, p.qv, p.qw if p.warp then p.pp, p.warp = p.pos, false end end
end
function Goods:render(race, poses, al, dt, rig)
	for i, p in race.parcels do
		local q = self.v[i]
		if p.state ~= "off" and (not q or q.id ~= p.combo.noun.id) then
			if q then q.p:Destroy() end
			local h = p.it.size
			q = { id = p.combo.noun.id, p = W.part(self.model, Vector3.new(h.x, h.y, h.z) * 8, Color3.fromHSV(Words.index(Words.NOUNS, p.combo.noun.id) / 20, 0.5, 1)) }
			self.v[i] = q
		end
		if not q then continue end
		if p.state == "held" and p.by then
			local c, x, y, z = poses[p.by.idx]:cargoAt(al)
			W.move(q.p, CFrame.fromMatrix(W.pos(c + y * p.it.size.y), Vector3.new(x.x, x.y, x.z), Vector3.new(y.x, y.y, y.z), Vector3.new(z.x, z.y, z.z)))
		elseif p.state == "loose" then
			local v, w = V.qSlerp(p.pqv or p.qv, p.pqw or p.qw, p.qv, p.qw, al)
			W.move(q.p, W.cf((p.pp or p.pos) + (p.pos - (p.pp or p.pos)) * al, v, w))
		else
			W.move(q.p, CFrame.new(0, -500, 0))
		end
	end
end
function Goods:destroy() end
return Goods
