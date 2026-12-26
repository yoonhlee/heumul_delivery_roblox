--!nonstrict
-- 부품 상자 찾기: 레이·겹침·캐릭터 발밑. 정밀한 물리가 아니라 "대략 거기 있나"를 답한다.
return function(I)
	local G: any = {}
	local dot, mag, create = vector.dot, vector.magnitude, vector.create
	local CELL = 24
	local function store(realm)
		local g = realm.geo
		if not g then
			g = { cells = {}, at = {} }
			realm.geo = g
		end
		return g
	end
	local function cellsOf(o)
		local s = rawget(o, "_")
		local c = s.p.CFrame
		if not c then return nil end
		local h = (s.p.Size or create(4, 1.2, 2)) * 0.5
		local e = vector.abs(c.r) * h.x + vector.abs(c.u) * h.y + vector.abs(c.b) * h.z
		local lo, hi = c.p - e, c.p + e
		return lo, hi
	end
	local function drop(g, o)
		local l = g.at[o]
		if l then
			for _, k in l do
				local c = g.cells[k]
				if c then c[o] = nil end
			end
			g.at[o] = nil
		end
	end
	function G.update(realm, o) -- 부품이 옮겨졌거나 새로 들어왔을 때
		local g = store(realm)
		drop(g, o)
		if not I.under(o, realm.workspace) then return end
		local lo, hi = cellsOf(o)
		if not lo then return end
		local l = {}
		local x0, x1, z0, z1 = lo.x // CELL, hi.x // CELL, lo.z // CELL, hi.z // CELL
		if (x1 - x0) * (z1 - z0) > 4000 then x0, x1, z0, z1 = 0, 0, 0, 0 l = { "big" } g.cells.big = g.cells.big or {} g.cells.big[o] = true g.at[o] = l return end
		for x = x0, x1 do
			for z = z0, z1 do
				local k = x * 65536 + z
				local c = g.cells[k]
				if not c then
					c = {}
					g.cells[k] = c
				end
				c[o] = true
				table.insert(l, k)
			end
		end
		g.at[o] = l
	end
	local seen = 0
	local function gather(realm, lo, hi, f)
		local g = store(realm)
		local done = {}
		local function each(c)
			if c then for o in c do if not done[o] then done[o] = true f(o) end end end
		end
		each(g.cells.big)
		for x = lo.x // CELL, hi.x // CELL do
			for z = lo.z // CELL, hi.z // CELL do each(g.cells[x * 65536 + z]) end
		end
	end
	local function passes(o, prm, forRay)
		local s = rawget(o, "_")
		if forRay and o.CanQuery == false then return false end
		if prm then
			if prm.RespectCanCollide and not o.CanCollide then return false end
			local hit = false
			for _, f in prm.FilterDescendantsInstances do
				if I.under(o, f) then hit = true break end
			end
			if prm.FilterType.Name == "Exclude" then return not hit else return hit end
		end
		return true
	end
	local function isBall(s) local sh = s.p.Shape return sh and sh.Name == "Ball" end
	-- 한 부품과 레이 (상자, 공, 쐐기는 상자로)
	local function hitPart(o, a, d)
		local s = rawget(o, "_")
		local c = s.p.CFrame
		local h = (s.p.Size or create(4, 1.2, 2)) * 0.5
		local q = a - c.p
		if isBall(s) then
			local r = math.min(h.x, h.y, h.z)
			local A, B, C = dot(d, d), dot(q, d), dot(q, q) - r * r
			local D = B * B - A * C
			if D < 0 then return nil end
			local t = (-B - math.sqrt(D)) / A
			if t < 0 or t > 1 then return nil end
			return t, vector.normalize(q + d * t)
		end
		local lo, ld = create(dot(c.r, q), dot(c.u, q), dot(c.b, q)), create(dot(c.r, d), dot(c.u, d), dot(c.b, d))
		local t0, t1, n = 0, 1, nil
		for _, k in { { lo.x, ld.x, h.x, c.r }, { lo.y, ld.y, h.y, c.u }, { lo.z, ld.z, h.z, c.b } } do
			if math.abs(k[2]) < 1e-9 then
				if math.abs(k[1]) > k[3] then return nil end
			else
				local u, v = (-k[3] - k[1]) / k[2], (k[3] - k[1]) / k[2]
				local sg = -1
				if u > v then u, v, sg = v, u, 1 end
				if u > t0 then t0, n = u, k[4] * sg end
				t1 = math.min(t1, v)
				if t0 > t1 then return nil end
			end
		end
		if not n then return nil end
		return t0, n
	end
	local terr = host.terrain
	local function solid(p)
		local x, y, z = p.x / 4, p.y / 4, p.z / 4
		local _, o = terr.get(math.floor(x), math.floor(y), math.floor(z))
		return o
	end
	-- 지형 높이: 칸 가운데 높이들을 부드럽게 이은 값
	function G.land(p, top, bot)
		local fx, fz = p.x / 4 - 0.5, p.z / 4 - 0.5
		local x, z = math.floor(fx), math.floor(fz)
		fx -= x
		fz -= z
		local function col(cx, cz)
			for y = math.floor(top / 4), math.floor(bot / 4), -1 do
				local m, o = terr.get(cx, y, cz)
				if m > 0 and o > 0.02 then return (y + o) * 4, m end
			end
			return nil
		end
		local a, m = col(x, z)
		local b, c, d = col(x + 1, z), col(x, z + 1), col(x + 1, z + 1)
		if not (a and b and c and d) then return a or b or c or d, m end
		return (a * (1 - fx) + b * fx) * (1 - fz) + (c * (1 - fx) + d * fx) * fz, m
	end
	function G.ray(realm, a, d, prm)
		local best, bn, bo = 2, nil, nil
		local b = a + d
		gather(realm, vector.min(a, b), vector.max(a, b), function(o)
			if passes(o, prm, true) then
				local t, n = hitPart(o, a, d)
				if t and t < best then best, bn, bo = t, n, o end
			end
		end)
		local tr = realm.workspace.Terrain
		if passes(tr, prm, false) and d.y < 0 then
			local h = G.land(a, a.y, b.y)
			if h and h <= a.y and h >= b.y then
				local t = (a.y - h) / -d.y
				if t < best then best, bn, bo = t, create(0, 1, 0), tr end
			end
		end
		if bo then return bo, a + d * best, bn, best * mag(d) end
		return nil
	end
	function G.inBox(realm, cf, size, prm)
		local out = {}
		local h = size * 0.5
		local e = vector.abs(cf.r) * h.x + vector.abs(cf.u) * h.y + vector.abs(cf.b) * h.z
		gather(realm, cf.p - e, cf.p + e, function(o)
			if passes(o, prm, true) then
				local lo, hi = cellsOf(o)
				local x, y = cf.p - e, cf.p + e
				if lo.x < y.x and hi.x > x.x and lo.y < y.y and hi.y > x.y and lo.z < y.z and hi.z > x.z then table.insert(out, o) end
			end
		end)
		return out
	end
	-- 캐릭터(반지름 r 인 공)를 벽에서 밀어낸다
	function G.push(realm, p, r, skip)
		gather(realm, p - create(r, r, r), p + create(r, r, r), function(o)
			if o.CanCollide and not I.under(o, skip) then
				local s = rawget(o, "_")
				local c = s.p.CFrame
				local h = (s.p.Size or create(4, 1.2, 2)) * 0.5
				local q = p - c.p
				local l = create(dot(c.r, q), dot(c.u, q), dot(c.b, q))
				local k = if isBall(s) then (if mag(l) > h.x then vector.normalize(l) * h.x else l) else vector.clamp(l, -h, h)
				local g = l - k
				local m = mag(g)
				if m > 1e-6 and m < r then
					local n = g / m
					local w = c.r * n.x + c.u * n.y + c.b * n.z
					w = create(w.x, 0, w.z)
					if mag(w) > 0.3 then p += w * (r - m) end
				end
			end
		end)
		return p
	end
	G.cellsOf = cellsOf
	return G
end
