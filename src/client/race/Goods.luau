--!nonstrict
--!native
--!optimize 2
-- 머리에 인 물건들. 같은 물건은 한 번만 빚어 두고 베껴 쓴다. 형용사는 빛깔과 질감으로 드러난다.
local AssetService = game:GetService("AssetService")
local Cl = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Words = require(Shared.race.Words)
local V = require(Shared.Vec)
local W, UI = require(Cl.view.W), require(Cl.ui.UI)
local K, Things = require(script.Parent.Kit), require(script.Parent.Things)
local create, mag = vector.create, vector.magnitude
local min, max, clamp, sin, cos, pi, abs, exp = math.min, math.max, math.clamp, math.sin, math.cos, math.pi, math.abs, math.exp
local FAR = CFrame.new(0, -500, 0)
local WHITE = Color3.new(1, 1, 1)
local Goods = {}
Goods.__index = Goods
function Goods.tall(id) return Things.TALL[id] or 1.5 end

-- ── 형용사의 겉모습 ── { 색 바꾸기, 비침, 재질 }
local function finish(adj, k)
	if adj == "heavy" then -- 쇠로 부어 제 색을 칠한 것: 색은 깊어져도 무엇인지는 한눈에 보인다
		return function(c)
			local h, s, v = c:ToHSV()
			return Color3.fromHSV(h, min(1, s * 1.04), v * (0.84 - 0.08 * k))
		end, 0.08 + 0.05 * k, Enum.Material.Metal
	elseif adj == "fragile" then -- 얇은 백자
		return function(c) return c:Lerp(Color3.fromHex("#fdfaf3"), 0.28 + 0.22 * k) end, 0.16 + 0.08 * k
	elseif adj == "slippery" then -- 기름칠
		return function(c) return c:Lerp(WHITE, 0.03) end, 0.20 + 0.14 * k
	elseif adj == "bouncy" then -- 말랑 젤리
		return function(c) local h, s, v = c:ToHSV() return Color3.fromHSV(h, min(1, s * 1.16), min(1, v * 1.08 + 0.02)) end, 0.10
	elseif adj == "floaty" then
		return function(c) return c:Lerp(WHITE, 0.14 + 0.08 * k) end, 0.02
	end
	return function(c) return c end, nil
end
local function level(combo) return clamp(math.round((combo.s - 0.5) / 2 * 2) / 2, 0, 1) end
local geo, made = {}, {} -- 모양(색 없이), 구워 둔 부품
local broken = false
Goods.pause = function() end
local function shape(id)
	local g = geo[id]
	if g == nil then
		g = Things.build(id)
		geo[id] = g
	end
	return g
end
-- 구워 둔 부품 묶음: { { 부품, 가운데 CFrame, 휘는 자료 }, … }
local function bake(combo)
	local id, adj, lv = combo.noun.id, combo.adj.id, level(combo)
	local key = id .. adj .. lv
	local m = made[key]
	if m then
		while m == true do task.wait() m = made[key] end
		return m or nil
	end
	if broken then return nil end
	made[key] = true
	local ok, r = pcall(function()
		local g = shape(id)
		Goods.pause()
		local fn, refl, mat = finish(adj, lv)
		local seen = {}
		local t = K.new()
		for slot, b in g.s do
			local C = table.create(#b.c)
			for i, c in b.c do
				local q = seen[c]
				if not q then q = fn(c) seen[c] = q end
				C[i] = q
			end
			t.s[slot] = setmetatable({ p = b.p, n = b.n, c = C, t = b.t }, getmetatable(b))
		end
		local L = t:bake(id, Goods.pause)
		if not L then error("메시 API 가 꺼져 있습니다", 0) end
		for _, q in L do
			local p = q[1]
			if p.Material == Enum.Material.SmoothPlastic then
				if mat then p.Material = mat end
				p.Reflectance = if refl then max(refl, p.Reflectance) else p.Reflectance
			end
			if string.find(p.Name, "_glass") then
				p.Material, p.Transparency, p.Reflectance = Enum.Material.Glass, if adj == "heavy" then 0.12 else 0.34, 0.16
				p.DoubleSided = true
			end
		end
		return L
	end)
	if not ok then
		broken = true
		warn("[흐물 배달] 물건 모양을 못 만들어 상자로 바꿨어요: " .. tostring(r))
	end
	made[key] = if ok then r else false
	return if ok then r else nil
end
Goods.bake = bake
-- 놀이가 시작되기 전에 이번 판의 물건을 다 빚어 둔다
function Goods.new(race, model)
	local self = setmetatable({ model = model, v = {}, t = 0, live = true, race = race }, Goods)
	task.spawn(function()
		local t0 = os.clock()
		Goods.pause = function() if os.clock() - t0 > 0.004 then task.wait() t0 = os.clock() end end
		for _, r in race.runners do
			if not self.live then return end
			if r.combo then bake(r.combo) end
			Goods.pause()
		end
		self.done = true
	end)
	return self
end

-- 메시를 쓸 수 없는 곳: 물건 이름을 크게 적은 택배 상자
local function parcel(model, q, combo)
	local h, ko = combo.noun.size, combo.noun.ko
	local size, at = Vector3.new(h.x, h.y, h.z) * 8, Vector3.new(0, h.y * 4, 0)
	local hue = Color3.fromHSV(Words.index(Words.NOUNS, q.id) / 20, 0.72, 0.95)
	local function add(s, c)
		local p = W.part(model, s, c, "Cardboard")
		table.insert(q.parts, { p = p, size = s, off = at })
		return p
	end
	local box = add(size, Color3.fromHex("#c99a63"))
	add(Vector3.new(size.X * 0.24, size.Y + 0.03, size.Z + 0.03), hue)
	for _, f in { "Front", "Back", "Left", "Right" } do
		local w = if f == "Left" or f == "Right" then size.Z else size.X
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = (Enum.NormalId :: any)[f], Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 1, 160
		g.ZOffset, g.Parent = 0.1, box
		local px = math.min(size.Y * 0.46, w * 0.78 / max(1, utf8.len(ko) or 1)) * 40
		UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.94, 0, 0, px * 1.5), BackgroundColor3 = UI.CREAM, Parent = g }, { UI.round(px * 0.2) })
		UI.disp(ko, px, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromScale(1, 1), TextColor3 = UI.INK, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2, Parent = g })
	end
end
-- ── 물건 하나 ──
local function view(self, combo)
	local id = combo.noun.id
	local q = { id = id, combo = combo, parts = {}, t = 0, fit = Things.FIT[id] or {}, h = combo.noun.size, s = 1, bx = 0, bz = 0 }
	task.spawn(function()
		local L = bake(combo)
		if q.dead then return end
		if not L then
			parcel(self.model, q, combo)
			return
		end
		for i, x in L do
			local p = x[1]:Clone()
			p.CFrame = FAR
			p.Parent = self.model
			q.parts[i] = { p = p, size = p.Size, off = x[2].Position, tr = p.Transparency }
		end
	end)
	return q
end
Goods.view = view
local function kill(q)
	q.dead = true
	for _, x in q.parts do x.p:Destroy() end
end
-- o: 기준 자리(머리에 닿는 점 또는 가운데), 축 셋, u: 0 이고 있음 · 1 굴러다님
local function draw(q, o, x, y, z, u, s, fade)
	local f = q.fit
	if f.back then x, z = -x, -z end
	if f.lay and u > 0 then y, z = z, -y end -- 누운 기린
	local K0 = f.k or 1
	local c
	if u > 0 then
		c = if f.k then (f.c - f.at) * K0 else f.c or create(0, q.h.y, 0)
		o -= (x * c.x + y * c.y + z * c.z) * s
	end
	if u == 0 then o -= y * (0.05 * s) end -- 말랑한 머리에 살짝 파묻힌다
	local wob = q.wob or 0
	local sx, sy = s * (1 + wob), s * (1 - wob * 1.6)
	local cf = CFrame.fromMatrix(W.pos(o), Vector3.new(x.x, x.y, x.z), Vector3.new(y.x, y.y, y.z), Vector3.new(z.x, z.y, z.z))
	if u == 0 and (abs(q.bx) > 1e-3 or abs(q.bz) > 1e-3) then -- 흔들려 기운다
		local bx, bz = q.bx, q.bz
		if f.back then bx, bz = -bx, -bz end
		cf *= CFrame.fromEulerAnglesXYZ(clamp(bz * 0.62, -0.5, 0.5), 0, clamp(-bx * 0.62, -0.5, 0.5))
	end
	local scaled = sx ~= q.lx or sy ~= q.ly
	q.lx, q.ly = sx, sy
	for _, e in q.parts do
		if scaled then e.p.Size = Vector3.new(e.size.X * sx, e.size.Y * sy, e.size.Z * sx) end
		if fade ~= e.fade then e.fade = fade e.p.LocalTransparencyModifier = fade end
		W.move(e.p, cf * CFrame.new(e.off.X * sx, e.off.Y * sy, e.off.Z * sx))
	end
	q.hid = false
end
Goods.draw = draw
local function hide(q)
	if q.hid then return end
	q.hid = true
	for _, e in q.parts do W.move(e.p, FAR) end
end
function Goods:tick(race, poses, dt)
	for _, p in race.parcels do
		p.pp, p.pqv, p.pqw = p.cp or p.pos, p.cqv or p.qv, p.cqw or p.qw
		p.cp, p.cqv, p.cqw = p.pos, p.qv, p.qw
		if p.warp then p.pp, p.warp = p.pos, false end
	end
end
function Goods:render(race, poses, al, dt, rig)
	self.t += dt
	local eye = W.back(workspace.CurrentCamera.CFrame.Position)
	for i, p in race.parcels do
		local q = self.v[i]
		if p.state == "off" then
			if q then kill(q) self.v[i] = nil end
			continue
		end
		if not q or q.combo ~= p.combo then
			if q then kill(q) end
			q = view(self, p.combo)
			self.v[i] = q
		end
		if #q.parts == 0 then continue end
		q.t += dt
		-- 새로 나올 때 뿅
		local u = min(1, q.t / 0.24)
		local s = if u >= 1 then 1 else 0.6 + 0.4 * (1 + 2.2 * (u - 1) ^ 3 + 1.2 * (u - 1) ^ 2)
		local a, lv = p.combo.adj.id, level(p.combo)
		q.wob = if a == "bouncy" then sin(self.t * 9 + i) * (0.012 + 0.014 * lv) elseif a == "floaty" then 0.008 * sin(self.t * 2.4 + i) else 0
		if p.state == "held" and p.by then
			local r = p.by
			if r.out then hide(q) continue end
			local c, x, y, z, bx, bz = poses[r.idx]:cargoAt(al)
			q.bx, q.bz = bx, bz
			if a == "flopping" then -- 팔딱팔딱
				local w = sin(self.t * 13 + i * 2) * (0.10 + 0.10 * lv) * (0.5 + 0.5 * sin(self.t * 1.7 + i))
				q.bx += w
			end
			if a == "floaty" then c += y * (0.03 + 0.02 * sin(self.t * 2.2 + i)) end
			local l = mag(c + y * 0.3 - eye)
			draw(q, c, x, y, z, 0, s, if rig and rig.show then 0 elseif rig and r.idx ~= rig.who then poses[r.idx].fade or 0 else clamp((2.7 - l) / 1.3, 0, 0.86))
		elseif p.state == "loose" then
			local v, w = V.qSlerp(p.pqv or p.qv, p.pqw or p.qw, p.qv, p.qw, al)
			local x, y, z = V.qAxes(v, w)
			local o = (p.pp or p.pos) + (p.pos - (p.pp or p.pos)) * al
			draw(q, o, x, y, z, 1, s, if rig and rig.fade and not rig.show then math.floor(rig:fade(o) * 20 + 0.5) / 20 else 0)
		else
			hide(q)
		end
	end
	local c = self.show
	if c then -- 시상식: 끝까지 배달한 물건이 단상 곁에서 천천히 돈다
		c.t += dt
		local u = clamp((c.t - 1.5) / 0.45, 0, 1)
		if u > 0 and #c.q.parts > 0 then
			local a = self.t * 0.7
			local s = 1.25 * (1 + 2.2 * (u - 1) ^ 3 + 1.2 * (u - 1) ^ 2)
			draw(c.q, c.p, create(math.cos(a), 0, -sin(a)), create(0, 1, 0), create(sin(a), 0, math.cos(a)), 0, max(s, 0.05), 0)
		end
	end
end
-- 우승자의 물건을 작은 단 위에 올린다
function Goods:ceremony(combo)
	if not combo then return end
	local g = self.race.course.goal
	local st = g.stand
	local p = g:toWorld(st[1] + 1.72, st[2], st[3] - 0.35)
	for _, e in { { 1.24, 0.34, "#ffc21a", 0.17 }, { 1.08, 0.1, "#fff3da", 0.39 } } do
		W.move(W.part(self.model, Vector3.new(e[2], e[1], e[1]) * 4, e[3], "SmoothPlastic", { shape = "Cylinder" }), CFrame.new(W.pos(p + create(0, e[4], 0))) * CFrame.Angles(0, 0, math.pi / 2))
	end
	self.show = { q = view(self, combo), t = 0, p = p + create(0, 0.44, 0) }
end
function Goods:destroy()
	self.live = false
	for i, q in self.v do kill(q) self.v[i] = nil end
	if self.show then kill(self.show.q) self.show = nil end
end
-- 대회장을 떠날 때: 구워 둔 것을 비운다
function Goods.clear()
	for key, L in made do if type(L) == "table" then for _, q in L do q[1]:Destroy() end end made[key] = nil end
end
return Goods
