--!nonstrict
--!native
-- 소품: 부품 목록(models/Props)과 메시 자료로 만들고 통째로 옮긴다
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local List, Model = require(Shared.models.Props), require(Shared.Model)
local W = require(script.Parent.W)
local Prop = {}
Prop.__index = Prop
local WHITE = Color3.new(1, 1, 1)
local CLASS, SHAPE = { [3] = "WedgePart" }, { [1] = "Cylinder", [2] = "Ball" }

-- o: cf(처음 자리) recolor(색 바꾸기) name
function Prop.build(name: string, parent, o)
	o = o or {}
	local self = setmetatable({ parts = {}, offs = {}, base = {}, m = Instance.new("Model"), cf = o.cf or CFrame.identity }, Prop)
	self.m.Name = o.name or name
	for _, q in List[name] do
		local c = Color3.fromHex(q[12])
		if o.recolor then c = o.recolor(c, q) end
		local off = CFrame.new(q[2] * 4, q[3] * 4, q[4] * 4, q[5], q[6], q[7], q[8])
		local p = W.part(self.m, Vector3.new(q[9], q[10], q[11]) * 4, c, q[13], { class = CLASS[q[1]], shape = SHAPE[q[1]], t = if q[15] > 0 then q[15] else nil, refl = if q[16] > 0 then q[16] else nil, noshadow = q[14] == 0, cf = self.cf * off })
		table.insert(self.parts, p)
		table.insert(self.offs, off)
		table.insert(self.base, p.Transparency)
	end
	self.m.Parent = parent
	return self
end
function Prop:move(cf: CFrame)
	if cf == self.cf then return end
	self.cf = cf
	local offs = self.offs
	for i, p in self.parts do W.move(p, cf * offs[i]) end
end
function Prop:fade(t: number) -- 0 그대로 1 투명
	if math.abs((self.t or 0) - t) < 0.01 then return end
	self.t = t
	for i, p in self.parts do p.Transparency = 1 - (1 - self.base[i]) * (1 - t) end
end
function Prop:show(on: boolean, parent) self.m.Parent = if on then parent else nil end
function Prop:add(p: BasePart, off: CFrame)
	p.CFrame = self.cf * off
	table.insert(self.parts, p)
	table.insert(self.offs, off)
	table.insert(self.base, p.Transparency)
	p.Parent = self.m
	return p
end

-- 메시: 처음 한 번 구워 두고 베껴 쓴다. 못 굽는 곳이면 nil
local cache, wait_ = {}, {}
function Prop.mesh(id: string, tint: Color3?): MeshPart?
	local key = id .. (if tint then tint:ToHex() else "")
	while wait_[key] do task.wait() end
	if cache[key] == nil then
		wait_[key] = true
		local ok, r = pcall(function()
			local D = Model.get(id)
			local em = AssetService:CreateEditableMesh()
			local P, N, C, seen = {}, {}, {}, {}
			for i = 1, D.nv do
				P[i], N[i] = em:AddVertex(D.p[i] * 4), em:AddNormal(D.n[i])
				local h = D.c[i]
				if not seen[h] then
					local c = Model.color(h)
					seen[h] = em:AddColor(if tint then Color3.new(c.R * tint.R, c.G * tint.G, c.B * tint.B) else c, 1)
				end
				C[i] = seen[h]
			end
			for _, t in D.t do
				local f = em:AddTriangle(P[t.x], P[t.y], P[t.z])
				em:SetFaceNormals(f, { N[t.x], N[t.y], N[t.z] })
				em:SetFaceColors(f, { C[t.x], C[t.y], C[t.z] })
			end
			local _, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
			local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
			em:Destroy()
			p.Name, p.Color, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = id, WHITE, true, false, false, false
			p:SetAttribute("Mid", (D.lo + D.hi) * 2)
			return p
		end)
		cache[key] = if ok then r else false
		if not ok and not Prop.warned then Prop.warned = true warn("메시 소품을 부품으로 대신합니다:", r) end
		wait_[key] = nil
	end
	return if cache[key] then cache[key]:Clone() else nil
end
-- 메시를 불러와 붙인다. 준비되기 전이나 못 만들 때는 back() 이 대신 서 있는다
function Prop.solid(id: string, parent, o)
	o = o or {}
	local self = setmetatable({ parts = {}, offs = {}, base = {}, m = Instance.new("Model"), cf = o.cf or CFrame.identity }, Prop)
	self.m.Name = id
	self.m.Parent = parent
	task.spawn(function()
		local p = Prop.mesh(id, o.tint)
		if not self.m.Parent and not o.keep then return end
		if p then
			p.Material = Enum.Material[o.mat or "SmoothPlastic"]
			p.Reflectance = o.refl or 0
			if o.t then p.Transparency = o.t end
			self:add(p, CFrame.new(p:GetAttribute("Mid")))
		elseif o.back then
			for _, q in o.back() do self:add(q[1], q[2]) end
		end
	end)
	return self
end

-- 글자판: 앞(-Z)을 보는 얇은 투명 판
local UI = nil
function Prop.panel(parent, cf: CFrame, w: number, h: number, ppm: number?, o)
	o = o or {}
	UI = UI or require(script.Parent.Parent.ui.UI)
	local p = W.part(parent, Vector3.new(w * 4, h * 4, 0.05), WHITE, nil, { t = 1, noshadow = true, cf = cf, name = "Panel" })
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, (ppm or 100) / 4
	g.LightInfluence, g.Brightness, g.ClipsDescendants = o.lit or 1, o.bright or 1, true
	g.MaxDistance = o.far or 0
	g.Parent = p
	return g, p
end
function Prop.text(parent, s: string, color, size: UDim2, pos: UDim2, o)
	o = o or {}
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.BorderSizePixel = 1, 0
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size, t.Position = size, pos
	t.FontFace = o.font or UI.DISP
	t.Text, t.TextColor3, t.TextScaled = s, if typeof(color) == "Color3" then color else Color3.fromHex(color), true
	t.Parent = parent
	-- 한글은 굵은 글꼴이 없을 수 있어 같은 색 테두리로 살을 붙인다
	local k = Instance.new("UIStroke")
	k.Color, k.Thickness = if o.stroke then Color3.fromHex(o.stroke) else t.TextColor3, o.thick or 3
	k.Parent = t
	return t
end
return Prop
