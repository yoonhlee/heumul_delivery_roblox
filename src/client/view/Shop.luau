--!nonstrict
--!native
-- 창고 안의 움직이는 것: 뽑기 간판, 레버, 기록판, 바닥 그림, 희귀 조합의 황금 조명 / 길 끝의 발판과 손님
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Words, Skins, JellyBody = require(Shared.sim.Words), require(Shared.Skins), require(Shared.JellyBody)
local Mesh = require(Shared.Mesh)
local W, Prop = require(script.Parent.W), require(script.Parent.Prop)
local Input = require(script.Parent.Parent.Input)
local create, clamp, sin, cos, pi = vector.create, math.clamp, math.sin, math.cos, math.pi
local hex = Color3.fromHex
local Shop = {}
Shop.__index = Shop
local REELS = { Words.ADVERBS, Words.ADJECTIVES, Words.NOUNS }
local WAIT = 1.15
local function sst(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function frame(par, size, pos, color, o)
	o = o or {}
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.AnchorPoint = 0, Vector2.new(0.5, 0.5)
	f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency = size, pos, hex(color), o.t or 0
	f.Rotation = o.rot or 0
	if o.round then local c = Instance.new("UICorner") c.CornerRadius = UDim.new(o.round, 0) c.Parent = f end
	if o.stroke then local s = Instance.new("UIStroke") s.Color, s.Thickness = hex(o.stroke), o.thick or 8 s.Parent = f end
	f.Parent = par
	return f
end
local AT = function(x, y, z) return CFrame.new(W.pos(create(x, y, z))) end
local FACEZ = CFrame.Angles(0, pi, 0) -- 판의 앞면이 +z를 보게
local UPWARD = function(yaw) return CFrame.Angles(0, yaw or 0, 0) * CFrame.Angles(pi / 2, 0, 0) end -- 판의 앞면이 하늘을 보게

function Shop.new(S, parent)
	local g = S.g
	local self = setmetatable({ S = S, g = g, m = Instance.new("Folder"), t = 0, mode = "idle", la = 0, lv = 0, pulled = 0, gold = 0, light = 1, dark = 0, goldT = 0 }, Shop)
	self.m.Name = "Shop"
	self.m.Parent = parent
	local m = self.m
	-- 간판
	local O = CFrame.new(W.O)
	Prop.build("sign", m, { cf = O })
	Prop.build("leverBase", m, { cf = O })
	self.armAt = AT(3.7, 12.88, 0.58)
	self.arm = Prop.build("leverArm", m, { cf = O })
	Prop.build("board", m, { cf = O })
	local Y, z, Wd, H = 16.35, 0.27, 11.2, 2.5
	self.bulbs = { {}, {} }
	for i = 0, 37 do
		local x = -Wd / 2 + 0.2 + i * (Wd - 0.4) / 37
		for s = 0, 1 do
			local p = W.part(m, Vector3.one * 0.5, "#ffe9b0", "Neon", { shape = "Ball", noshadow = true, cf = AT(x, Y + (H / 2 - 0.1) * (if s == 0 then 1 else -1), z + 0.45) })
			table.insert(self.bulbs[(i + s) % 2 + 1], p)
		end
	end
	for i = 1, 7 do
		for s = -1, 1, 2 do
			table.insert(self.bulbs[(i + (s + 1) // 2) % 2 + 1], W.part(m, Vector3.one * 0.5, "#ffe9b0", "Neon", { shape = "Ball", noshadow = true, cf = AT(s * (Wd / 2 - 0.1), Y - H / 2 + i * H / 8, z + 0.45) }))
		end
	end
	-- 글자통 셋: 글자가 원통에 감긴 듯 위아래로 눌린다
	self.reels = {}
	for i, list in REELS do
		local x = (i - 2) * 3.55
		W.part(m, Vector3.new(3.05 * 4, 1.56 * 4, 0.3), "#fffaf0", "SmoothPlastic", { cf = AT(x, Y, z + 0.6) })
		local gui = Prop.panel(m, AT(x, Y, z + 0.66) * FACEZ, 3.05, 1.55, 150, { lit = 0.15, bright = 1.1 })
		local r = { n = #list, off = ((i - 1) * 2 + 0.5) / #list, vel = 0, spin = 0, lit = 0, slots = {} }
		for j, w in list do
			local f = frame(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), if j % 2 == 0 then "#fff1d6" else "#fffdf7")
			frame(f, UDim2.new(1, 0, 0, 5), UDim2.fromScale(0.5, 1), "#dcc79c")
			r.slots[j] = { f = f, t = Prop.text(f, w.ko, "#2a1712", UDim2.fromScale(0.92, 0.72), UDim2.fromScale(0.5, 0.5)) }
		end
		local sh = frame(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), "#2a1008")
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.26, 0.93), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.74, 0.93), NumberSequenceKeypoint.new(1, 0.35) })
		gr.Parent = sh
		sh.ZIndex = 5
		local gl = frame(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), "#ffd257", { t = 1 })
		gl.ZIndex = 4
		r.glow = gl
		self.reels[i] = r
	end
	Prop.text(Prop.panel(m, AT(0, Y + H / 2 + 0.36, z + 0.42) * FACEZ, 4.4, 0.6, 130, { lit = 0.2 }), "오늘의 배달", "#ffe9a8", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	Prop.text(Prop.panel(m, AT(3.7, 12.42, 0.79) * FACEZ, 0.86, 0.6, 160, { lit = 0.3 }), "당겨!", "#fff3d6", UDim2.fromScale(0.95, 0.72), UDim2.fromScale(0.5, 0.5))
	-- 기록판
	local b = Prop.panel(m, AT(-4.15, 14.15, 0.385) * FACEZ, 2.62, 1.36, 150, { lit = 0.8 })
	Prop.text(b, "연속 배달", "#f5f1e4", UDim2.fromScale(0.8, 0.19), UDim2.fromScale(0.5, 0.16), { thick = 1 })
	frame(b, UDim2.fromScale(0.42, 0.012), UDim2.fromScale(0.5, 0.275), "#c9cbbd", { rot = -0.6 })
	self.num = Prop.text(b, "0", "#ffd86b", UDim2.fromScale(0.9, 0.46), UDim2.fromScale(0.5, 0.52))
	self.rec = Prop.text(b, "", "#bfe2cf", UDim2.fromScale(0.9, 0.15), UDim2.fromScale(0.5, 0.87), { thick = 0.8 })
	self:_board()
	if S.first then self:_tutorial() end
	self:_pad()
	self:_house()
	self:_lamps()
	return self
end
function Shop:_board()
	local g = self.g
	self.num.Text = tostring(g.streak)
	self.rec.Text = `{g.diff.name} 최고 기록 {g.best}`
end

-- 첫 판에만: 바닥에 분필로 그린 조작 그림
function Shop:_tutorial()
	local n = Input.names()
	local C = "#fff8e6"
	self.floor = Instance.new("Folder")
	self.floor.Parent = self.m
	local function line(par, x0, y0, x1, y1, w)
		local dx, dy = x1 - x0, y1 - y0
		frame(par, UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + (w or 13), w or 13), UDim2.fromOffset((x0 + x1) / 2, (y0 + y1) / 2), C, { rot = math.deg(math.atan2(dy, dx)), round = 0.5 })
	end
	local function arrow(par, x0, y0, x1, y1)
		line(par, x0, y0, x1, y1)
		local a = math.atan2(y1 - y0, x1 - x0)
		for _, s in { -0.7, 0.7 } do line(par, x1, y1, x1 - cos(a + s) * 30, y1 - sin(a + s) * 30) end
	end
	local function guy(par, x, y)
		frame(par, UDim2.fromOffset(86, 82), UDim2.fromOffset(x, y - 78), C, { t = 1, round = 0.5, stroke = C, thick = 12 })
		frame(par, UDim2.fromOffset(92, 84), UDim2.fromOffset(x, y), C, { t = 1, round = 0.35, stroke = C, thick = 12 })
		for _, d in { -1, 1 } do
			frame(par, UDim2.fromOffset(13, 13), UDim2.fromOffset(x + d * 15, y - 82), C, { round = 0.5 })
			line(par, x + d * 18, y + 48, x + d * 21, y + 74)
		end
	end
	for i, q in { { "걷기", n.move }, { "점프", n.jump }, { "꾹 눌러 잡기", n.grab } } do
		local p = Prop.panel(self.floor, AT((i - 2) * 2.9, 12.03, 9.15) * UPWARD(pi), 2.5, 3.125, 160, { lit = 1 })
		if i == 1 then
			guy(p, 200, 190)
			arrow(p, 110, 190, 40, 190)
			arrow(p, 290, 190, 360, 190)
			arrow(p, 200, 82, 200, 34)
			arrow(p, 200, 282, 200, 326)
		elseif i == 2 then
			guy(p, 200, 170)
			line(p, 158, 150, 112, 104)
			line(p, 242, 150, 288, 104)
			line(p, 130, 300, 270, 300)
			arrow(p, 84, 290, 84, 190)
			arrow(p, 316, 290, 316, 190)
		else
			guy(p, 112, 210)
			line(p, 160, 190, 212, 176)
			line(p, 160, 212, 212, 210)
			frame(p, UDim2.fromOffset(120, 120), UDim2.fromOffset(290, 210), C, { t = 1, round = 0.05, stroke = C, thick = 12 })
			line(p, 290, 156, 290, 200)
			line(p, 264, 172, 316, 172)
		end
		local k = frame(p, UDim2.fromOffset(clamp(utf8.len(q[2]) * 46 + 40, 90, 330), 74), UDim2.fromOffset(200, 384), C, { t = 1, round = 0.22, stroke = C, thick = 8 })
		Prop.text(k, q[2], C, UDim2.new(1, -24, 0.78, 0), UDim2.fromScale(0.5, 0.5), { thick = 1.5 })
		Prop.text(p, q[1], C, UDim2.fromOffset(330, 52), UDim2.fromOffset(200, 464), { thick = 1.5 })
	end
end

-- 배달 발판
function Shop:_pad()
	local P = self.g.pad
	local at = AT(P.x, P.y, P.z)
	local m = self.m
	for i = 0, 39 do
		W.part(m, Vector3.new(0.34 * 4, 0.24, 1.0), "#ffb70a", "SmoothPlastic", { noshadow = true, cf = at * CFrame.Angles(0, i / 40 * pi * 2, 0) * CFrame.new((P.r - 0.17) * 4, 0.08, 0) })
	end
	Prop.build("pad", m, { cf = at })
	local g = Prop.panel(m, at * CFrame.new(0, 0.1, 0) * UPWARD(pi / 2), 2.3, 2.3, 130, { lit = 0.9 })
	Prop.text(g, "여기에", "#2b1a14", UDim2.fromScale(0.9, 0.44), UDim2.fromScale(0.5, 0.27))
	Prop.text(g, "놓기", "#2b1a14", UDim2.fromScale(0.72, 0.46), UDim2.fromScale(0.5, 0.73))
	self.ring, self.padK = {}, 0
	for i = 0, 35 do
		table.insert(self.ring, W.part(m, Vector3.new(0.06, 2.4, 1.12), "#ffb81f", "Neon", { t = 0.9, noshadow = true, cf = at * CFrame.Angles(0, -i / 36 * pi * 2 + pi / 2, 0) * CFrame.new(P.r * 4, 1.3, 0) }))
	end
end

-- 손님 집 문과 손님
local COL = { hill = "#35b86a", snow = "#4aa3ff", neon = "#ff8a3c", canyon = "#ff9a4a" }
function Shop:_house()
	local h = self.g.lv.house
	self.at = create(h.x, h.y, h.z)
	local id = self.g.lv.id
	self.pivot = AT(h.x - 0.04, h.y, h.z - 1.25)
	self.door = Prop.build("door_" .. id, self.m, { cf = self.pivot })
	self.room = Prop.build("room", self.m, { cf = CFrame.new(W.pos(self.at)) })
	self.room:show(false)
	self.a, self.v, self.want, self.ct = 0, 0, 0, 0
	local col = COL[id] or COL.hill
	self.guest = Instance.new("Model")
	self.arm2 = {}
	for i = 1, 13 do
		self.arm2[i] = { W.part(self.guest, Vector3.one, col, "SmoothPlastic", { shape = "Cylinder", refl = 0.06 }), W.part(self.guest, Vector3.one, col, "SmoothPlastic", { shape = "Ball", refl = 0.06 }) }
	end
	self.hand = Prop.solid("hand", self.guest, { tint = hex(col), refl = 0.06, keep = true, back = function() return { { W.part(nil, Vector3.new(1.7, 2, 1), col, nil, { shape = "Ball" }), CFrame.new(0, 0.9, 0) } } end })
	self.body = setmetatable({ parts = {}, offs = {}, base = {}, m = self.guest, cf = CFrame.identity }, Prop)
	task.spawn(function()
		local me = JellyBody.statue({ id = "guest", color = col, inner = "#eafff0" }, { hands = { create(0.3, 0.42, 0.1), create(-0.3, 0.42, 0.1) } })
		local p = me:bake("Guest")
		if p then
			p.Size *= 1.22
			p.Reflectance = 0.06
			self.body:add(p, CFrame.new(p:GetAttribute("Off") * 1.22))
		else
			self.body:add(W.part(nil, Vector3.new(2.6, 3.4, 2.5), col, nil, { shape = "Ball" }), CFrame.new(0, 2.6, 0))
			self.body:add(W.part(nil, Vector3.new(2.5, 2.4, 2.4), col, nil, { shape = "Ball" }), CFrame.new(0, 5.2, 0))
		end
	end)
end
function Shop:_guest(dt)
	local h = self
	self.v += ((self.want * 1.9 - self.a) * 130 - self.v * 13) * dt
	self.a += self.v * dt
	if self.a < 0 then self.a = 0 self.v *= -0.3 end
	self.door:move(self.pivot * CFrame.Angles(0, -self.a, 0))
	local open = self.a > 0.02
	if open ~= self.isOpen then
		self.isOpen = open
		self.room:show(open, self.m)
		self.guest.Parent = if open and self.on then self.m else nil
	end
	if not self.on then return end
	self.ct += dt
	local T, t = self.ct, self.ct - WAIT
	local X, Yy, Z = h.at.x, h.at.y, h.at.z
	local reach, back = sst(0.3, 0.66, t), sst(0.98, 1.56, t)
	local step, out = sst(0.9, 1.3, t) * (1 - sst(1.75, 2.2, t)), sst(1.75, 2.3, t)
	local hop = math.abs(sin(T * 8)) * (0.08 + 0.05 * (1 - reach))
	self.pull, self.taken = back, t > 1.72
	local b = create(X + 0.62 + step * 0.75 - out * 0.12, Yy + 0.01 + hop, Z + 0.42 + step * 0.55 - out * 0.3)
	self.body:move(CFrame.new(W.pos(b)) * CFrame.Angles(0, -pi / 2 - 0.12, 0) * CFrame.Angles(-0.12 * reach * (1 - out) + 0.2 * step, 0, 0.13 * sin(T * 8)))
	local home = create(X + 1.35, Yy + 0.85, Z - 0.35)
	local item = self.from + (home - self.from) * back + create(0, sin(back * pi) * 0.35, 0)
	self.item = item
	local sh, wv = create(b.x - 0.22, b.y + 1.14, b.z - 0.33), sin(T * 11)
	local wave = create(b.x - 0.30, b.y + 2.02 + 0.05 * wv, b.z - 0.62 + 0.24 * wv)
	local far = create(item.x + 0.62 * (1 - back * 0.7), item.y + 0.3, item.z)
	local k = reach * (1 - out)
	local tip = wave + (far - wave) * k
	local n, P = #self.arm2, {}
	for i = 0, n do
		local u = i / n
		local s = sin(u * pi)
		P[i] = sh + (tip - sh) * u + create(-s * 0.12 * (1 - k), s * (0.3 * (1 - back * 0.6) * k - 0.10 * (1 - k)) + sin(u * 7 + t * 18) * 0.05 * k * u, sin(u * 5 + t * 14) * 0.05 * u * k - s * 0.16 * (1 - k))
	end
	for i = 1, n do
		local p, q = P[i - 1], P[i]
		local a, c = W.pos(p), W.pos(q)
		local l = (c - a).Magnitude
		self.arm2[i][1].Size = Vector3.new(l, 0.98, 0.98)
		W.move(self.arm2[i][1], CFrame.lookAt((a + c) / 2, c) * CFrame.Angles(0, pi / 2, 0))
		W.move(self.arm2[i][2], CFrame.new(c))
	end
	local d = vector.normalize(P[n] - P[n - 1])
	local yv = Vector3.new(d.x, d.y, d.z)
	local xv = (if math.abs(yv.X) > 0.95 then Vector3.zAxis else Vector3.xAxis):Cross(yv).Unit
	self.hand:move(CFrame.fromMatrix(W.pos(P[n]), xv, yv))
end

-- 창고 불빛
function Shop:_lamps()
	local w = workspace:FindFirstChild("World")
	w = w and w:FindFirstChild(self.g.lv.id)
	self.lamps = {}
	for _, l in if w then w:GetDescendants() else {} do
		if l:IsA("PointLight") and l.Parent.Position.Z - W.O.Z > 0 and l.Parent.Position.Z - W.O.Z < 62 then table.insert(self.lamps, { l = l, b = l:GetAttribute("B") or l.Brightness }) l:SetAttribute("B", l:GetAttribute("B") or l.Brightness) end
	end
	local p = W.part(self.m, Vector3.one * 0.2, "#ffffff", nil, { t = 1, noshadow = true, cf = CFrame.lookAt(W.pos(create(0, 18.6, 6.2)), W.pos(create(0, 12, 6.2)), Vector3.zAxis) })
	local s = Instance.new("SpotLight")
	s.Face, s.Angle, s.Range, s.Color, s.Brightness, s.Shadows = Enum.NormalId.Front, 46, 40, hex("#ffc65a"), 0, true
	s.Parent = p
	self.spot = s
	-- 빛기둥: 위아래로 옅어지는 빔 두 장
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local anchor = W.part(self.m, Vector3.one, "#ffffff", nil, { t = 1, noshadow = true, cf = CFrame.new(W.O) })
	a0.CFrame, a1.CFrame = CFrame.new(0, 18.6 * 4, 6.2 * 4), CFrame.new(0, 12.1 * 4, 6.2 * 4)
	a0.Parent, a1.Parent = anchor, anchor
	local bm = Instance.new("Beam")
	bm.Attachment0, bm.Attachment1, bm.FaceCamera = a0, a1, true
	bm.Width0, bm.Width1, bm.Color, bm.LightEmission, bm.LightInfluence = 2, 15, ColorSequence.new(hex("#ffd36b")), 1, 0
	bm.Texture = "rbxasset://textures/particles/smoke_main.dds"
	bm.TextureMode = Enum.TextureMode.Stretch
	bm.Transparency = NumberSequence.new(1)
	bm.Parent = p
	self.beam = bm
end

function Shop:event(e, S)
	local t = e.t
	if t == "ready" then
		self.mode, self.goldT = "idle", 0
		for _, r in self.reels do r.lit = 0 end
		self.on, self.want, self.a, self.v, self.pull, self.taken = false, 0, 0, 0, nil, false
		self:_board()
	elseif t == "lever" then
		self.pulled, self.mode = 0.5, "spin"
		for i, r in self.reels do r.target, r.vel, r.spin, r.lit = nil, 0, 7.5 + (i - 1) * 0.9, 0 end
	elseif t == "reel" then
		local r = self.reels[e.i]
		local id, j = ({ e.combo.adv, e.combo.adj, e.combo.noun })[e.i].id, 1
		for q, w in REELS[e.i] do if w.id == id then j = q end end
		local c = (j - 0.5) / r.n
		local to = math.ceil(r.off - c) + c
		if to - r.off < 0.35 / r.n then to += 1 end
		if to - r.off > 1.3 / r.n then r.off = to - 1.3 / r.n end
		r.target, r.vel, r.spin, r.lit = to, r.spin / r.n, 0, 1
		if e.i == 3 then self.mode = "done" end
		S.cam:shake(0.22)
	elseif t == "reveal" then
		for i, w in { e.combo.adv, e.combo.adj, e.combo.noun } do
			local r = self.reels[i]
			for q, x in REELS[i] do
				if x.id == w.id then
					local c = (q - 0.5) / r.n
					if not r.target or math.abs(r.target % 1 - c) > 0.001 then r.off, r.target = c, c end
				end
			end
			r.spin, r.lit = 0, 1
		end
		self.mode = "done"
		self.goldT, self.dark = if e.combo.rare then 1 else 0, if e.combo.rare then 0.55 else 0
		self.on, self.want, self.a, self.v, self.pull, self.taken = false, 0, 0, 0, nil, false
		self:_board()
		if self.floor and self.g.round > 1 then self.floor:Destroy() self.floor = nil end
	elseif t == "success" then
		self.ct, self.on, self.want = 0, true, 1
		self.from = if self.g.cargo then self.g.cargo:center() else self.at
	end
end

function Shop:_step(dt)
	local want = if self.pulled > 0 then 1.15 else 0
	self.pulled = math.max(0, self.pulled - dt)
	self.lv += ((want - self.la) * (if want > 0 then 420 else 160) - self.lv * (if want > 0 then 26 else 9)) * dt
	self.la = clamp(self.la + self.lv * dt, -0.25, 1.3)
	for _, r in self.reels do
		if r.target then
			r.vel += ((r.target - r.off) * 420 - r.vel * 22) * dt
			r.off += r.vel * dt
		elseif r.spin > 0 then
			r.off += r.spin / r.n * dt * 1.9
		end
	end
end
function Shop:render(dt, g)
	self.t += dt
	local n = math.max(1, math.ceil(dt * 60))
	for _ = 1, n do self:_step(dt / n) end
	self.arm:move(self.armAt * CFrame.Angles(self.la, 0, 0) * CFrame.new(-3.7 * 4, -12.88 * 4, -0.58 * 4))
	for _, r in self.reels do
		if r.off ~= r.shown or r.lit ~= r.lit0 then
			r.shown, r.lit0 = r.off, r.lit
			for j, s in r.slots do
				local d = ((j - 0.5) / r.n - r.off + 0.5) % 1 - 0.5
				local a = d * r.n / 1.18 * 1.55
				local on = math.abs(a) < 1.45
				s.f.Visible = on
				if on then
					local k = cos(a)
					s.f.Position = UDim2.fromScale(0.5, 0.5 - sin(a) / 1.4)
					s.f.Size = UDim2.fromScale(1, k * 0.94)
				end
			end
			r.glow.BackgroundTransparency = if r.lit > 0 then 0.78 else 1
		end
	end
	-- 전구
	local k = sin(self.t * (if self.mode == "spin" then 11 else 2.2)) > 0
	local gold = self.gold > 0.5
	if k ~= self.bk or gold ~= self.bg then
		self.bk, self.bg = k, gold
		for i, L in self.bulbs do
			local on = (i == 1) == k
			local c = if on then (if gold then hex("#ffd23c") else hex("#fff2c0")) else hex("#8a5a30")
			for _, p in L do p.Color = c end
		end
	end
	-- 희귀 조합: 불이 꺼졌다가 황금빛
	if self.dark > 0 then self.dark -= dt end
	local q = 1 - math.exp(-4.4 * dt)
	self.gold += ((if self.goldT > 0 and self.dark <= 0 then 1 else 0) - self.gold) * q
	self.light += ((if self.dark > 0 then 0 elseif self.goldT > 0 then 0.12 else 1) - self.light) * (1 - math.exp(-24 * dt))
	if g.phase == "carry" and g.phaseT > 3 then self.goldT = 0 end
	local lk = math.floor(self.light * 50 + self.gold * 5000)
	if lk ~= self.lk then
		self.lk = lk
		for _, l in self.lamps do l.l.Brightness = l.b * self.light end
		self.spot.Brightness = self.gold * 6
		self.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.55 * self.gold), NumberSequenceKeypoint.new(1, 1 - 0.12 * self.gold) })
		self.beam.Enabled = self.gold > 0.02
	end
	-- 발판 둘레의 빛
	local to = if g.phase == "carry" then (g.padT or 0) / 3 elseif g.phase == "ending" and g.result and g.result.ok then 1 else 0
	self.padK += (to - self.padK) * (1 - math.exp(-20 * dt))
	local idle = 0.9 + 0.05 * sin(self.t * 2.6)
	local lit = math.floor(self.padK * #self.ring + 0.5)
	if lit ~= self.ringLit or lit == 0 then
		self.ringLit = lit
		for i, p in self.ring do p.Transparency = if i <= lit then 0.25 else idle end
	end
	self:_guest(math.min(dt, 1 / 30))
	-- 손님이 물건을 끌고 들어간다
	local cv = self.S.cv
	if cv and self.on and self.pull then
		cv.off = self.item - self.from
		cv.scale = 1 - 0.62 * clamp(self.pull * 1.5 - 0.1, 0, 1)
		if self.taken and not cv.gone then cv.gone = true cv.m.Parent = nil end
	end
end
function Shop:destroy()
	for _, l in self.lamps do l.l.Brightness = l.b end
	self.guest:Destroy()
	self.m:Destroy()
end
return Shop
