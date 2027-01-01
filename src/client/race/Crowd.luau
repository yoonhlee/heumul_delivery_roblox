--!nonstrict
--!native
-- 흐물이 스무 명 (거친 판: 공과 막대)
local Cl = script.Parent.Parent
local W = require(Cl.view.W)
local create, mag = vector.create, vector.magnitude
local Crowd = {}
Crowd.__index = Crowd
function Crowd.new(looks, model, me)
	local self = setmetatable({ r = {}, me = me }, Crowd)
	for i, k in looks do
		local q = { body = {}, hand = {}, foot = {}, arm = {}, eye = {} }
		for j, d in { 2.9, 2.9, 2.75 } do q.body[j] = W.part(model, Vector3.one * d, k.hex, nil, { shape = "Ball" }) end
		for j = 1, 2 do
			q.hand[j] = W.part(model, Vector3.one * 0.95, k.hex, nil, { shape = "Ball" })
			q.foot[j] = W.part(model, Vector3.one * 1.1, k.hex2, nil, { shape = "Ball" })
			q.eye[j] = W.part(model, Vector3.one * 0.42, "#1a1420", nil, { shape = "Ball" })
			q.arm[j] = {}
			for n = 1, 4 do q.arm[j][n] = W.part(model, Vector3.one * 0.7, k.hex, nil, { shape = "Ball" }) end
		end
		self.r[i] = q
	end
	return self
end
function Crowd:event(e) end
function Crowd:tick(race, dt) end
function Crowd:ceremony(i) end
function Crowd:render(race, poses, al, dt, rig)
	for i, r in race.runners do
		local q, P = self.r[i], poses[i]
		local function put(p, at) W.move(p, CFrame.new(W.pos(at))) end
		if r.out then
			if not q.gone then
				q.gone = true
				for _, L in { q.body, q.hand, q.foot, q.eye, q.arm[1], q.arm[2] } do for _, p in L do W.move(p, CFrame.new(0, -500, 0)) end end
			end
			continue
		end
		q.gone = false
		local A, B = P.prev, P.cur
		local function at(n) return A.p[n] + (B.p[n] - A.p[n]) * al end
		put(q.body[1], at(1))
		put(q.body[2], at(2) + B.y[2] * 0.15)
		local h = at(3) + B.y[3] * 0.12
		put(q.body[3], h)
		for j = 1, 2 do
			put(q.foot[j], at(3 + j * 2) + create(0, 0.05, 0))
			local u, v = P.ap[j], P.ac[j]
			local function mix(k) return u[k] + (v[k] - u[k]) * al end
			local a, b, c, d = mix("a"), mix("b"), mix("c"), mix("d")
			for n, p in q.arm[j] do
				local t = n / 5
				local s = 1 - t
				put(p, a * (s * s * s) + b * (3 * s * s * t) + c * (3 * s * t * t) + d * (t * t * t))
			end
			put(q.hand[j], d)
			put(q.eye[j], h + B.z[3] * 0.31 + B.x[3] * (if j == 1 then 0.11 else -0.11) + B.y[3] * 0.05)
		end
	end
end
function Crowd:destroy() end
return Crowd
