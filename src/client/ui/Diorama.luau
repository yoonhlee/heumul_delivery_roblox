--!nonstrict
-- 신청서 카드에 들어가는 동네 모형. 그림 파일 없이 부품 몇십 개로 빚어 ViewportFrame 에 세운다.
local hex, V3, CF, rad = Color3.fromHex, Vector3.new, CFrame.new, math.rad
local SKY = {
	hill = { "#5db8f5", "#d9f2ff" }, snow = { "#8fb7ea", "#f3e6ee" }, neon = { "#1b1440", "#6a2f78" }, canyon = { "#7fb6e6", "#ffdcb4" },
}
local function kit(par)
	local function put(p, s, cf, c, mat)
		p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, s, cf, hex(c), Enum.Material[mat or "SmoothPlastic"]
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = par
		return p
	end
	local K = {}
	function K.box(x, y, z, w, h, d, c, mat, ry, rx) return put(Instance.new("Part"), V3(w, h, d), CF(x, y + h / 2, z) * CFrame.Angles(0, rad(ry or 0), 0) * CFrame.Angles(rad(rx or 0), 0, 0), c, mat) end
	function K.cyl(x, y, z, r, h, c, mat)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		return put(p, V3(h, r * 2, r * 2), CF(x, y + h / 2, z) * CFrame.Angles(0, 0, rad(90)), c, mat)
	end
	function K.ball(x, y, z, r, c, mat)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		return put(p, V3(r, r, r) * 2, CF(x, y, z), c, mat)
	end
	function K.roof(x, y, z, w, h, d, c, ry) -- 맞배지붕
		local at = CF(x, y, z) * CFrame.Angles(0, rad(ry or 0), 0)
		for _, s in { 0, 180 } do put(Instance.new("WedgePart"), V3(w, h, d / 2), at * CFrame.Angles(0, rad(s), 0) * CF(0, h / 2, -d / 4), c) end
	end
	function K.house(x, y, z, w, h, d, c, r, ry)
		K.box(x, y, z, w, h, d, c, nil, ry)
		K.roof(x, y + h, z, w + 0.3, h * 0.45, d + 0.5, r, ry)
		local at = CF(x, y, z) * CFrame.Angles(0, rad(ry or 0), 0)
		for _, q in { { -w * 0.24, 0.6, 0.42, 0.5, "#5b7a96" }, { w * 0.24, 0.3, 0.45, 0.8, "#c8553d" } } do put(Instance.new("Part"), V3(q[3], q[4] * h * 0.55, 0.06), at * CF(q[1], h * q[2] * 0.8 + 0.1, d / 2 + 0.02), q[5]) end
	end
	return K
end
local S = {}
function S.hill(k)
	k.box(0, -1.2, 0, 60, 1, 60, "#2f9fd0")
	k.cyl(0.6, -0.6, -1, 6.2, 0.5, "#efdcae") k.cyl(0.8, -0.3, -1.2, 5.6, 0.7, "#7fb04c") k.cyl(1.6, 0.4, -2, 4.2, 0.9, "#8abc55") k.cyl(2.2, 1.2, -2.8, 2.9, 0.9, "#97c860")
	k.house(2.2, 2.1, -3.1, 1.9, 1.5, 1.6, "#fff3dc", "#e2543f", -12) k.house(-0.9, 1.3, -2.4, 1.6, 1.3, 1.4, "#ffe0c4", "#3f8f86", 14) k.house(4.0, 1.3, -1.4, 1.5, 1.2, 1.3, "#fdf6e6", "#e0793f", -28)
	for i = 0, 6 do k.box(0.9 - i * 0.28, 1.06 - i * 0.2, 0.4 + i * 0.42, 1.3, 0.22, 0.46, "#efe6d2", nil, 22) end
	for _, t in { { -3.0, 0.4, -0.6, 1 }, { 3.6, 0.4, 1.2, 1.15 }, { -1.9, 0.4, 1.9, 0.8 } } do
		local x, y, z, s = t[1], t[2], t[3], t[4]
		k.cyl(x, y, z, 0.13 * s, 1.1 * s, "#7a5a48")
		for i, q in { { 0, 1.7, 0, 0.72 }, { 0.55, 1.35, 0.2, 0.55 }, { -0.5, 1.4, 0.15, 0.58 }, { 0.1, 1.35, 0.5, 0.5 } } do k.ball(x + q[1] * s, y + q[2] * s, z + q[3] * s, q[4] * s, if i % 2 == 0 then "#ffc4d6" else "#ffafc8") end
	end
	k.box(-5.4, -0.3, 3.0, 1.3, 0.4, 0.6, "#e8463a", nil, 24) k.box(-5.4, 0.1, 3.0, 0.5, 0.5, 0.45, "#ffffff", nil, 24)
end
function S.snow(k)
	k.box(0, -1.2, 0, 60, 1, 60, "#e9f1fb") k.cyl(0.4, -0.3, -1, 5.8, 0.6, "#f7fbff") k.cyl(1.4, 0.3, -2, 4.2, 0.7, "#ffffff")
	for _, m in { { -6, -9, 6, 5.4 }, { 1.5, -11, 8, 7.4 }, { 8, -9, 6, 4.8 } } do k.roof(m[1], -0.6, m[2], 3, m[4], m[3], "#aebfdd", 90) k.roof(m[1], m[4] * 0.62 - 0.6, m[2] + 0.02, 3.1, m[4] * 0.4, m[3] * 0.42, "#ffffff", 90) end
	k.box(1.6, 1.0, -2.2, 2.5, 1.5, 1.9, "#9a6440", "WoodPlanks", -14) k.roof(1.6, 2.4, -2.2, 3.1, 1.2, 2.7, "#ffffff", -14) k.box(2.3, 2.9, -2.4, 0.4, 1.0, 0.4, "#8a4a3a", nil, -14) k.box(1.25, 1.35, -1.18, 0.5, 0.5, 0.1, "#ffd27a", "Neon", -14) k.box(2.1, 1.0, -1.38, 0.5, 0.95, 0.1, "#5d3a26", nil, -14)
	for _, t in { { -2.6, 0.3, -1.2, 1.25 }, { -4.2, -0.1, 0.4, 0.95 }, { 4.6, 0.2, -0.8, 1.1 }, { 3.6, 0.0, 1.5, 0.75 }, { -1.2, 0.2, 1.7, 0.7 } } do
		local x, y, z, s = t[1], t[2], t[3], t[4]
		k.cyl(x, y, z, 0.14 * s, 0.5 * s, "#6b4a38")
		for i = 0, 4 do k.cyl(x, y + (0.4 + i * 0.46) * s, z, (0.98 - i * 0.2) * s, 0.3 * s, "#3f7060") k.cyl(x, y + (0.62 + i * 0.46) * s, z, (0.86 - i * 0.2) * s, 0.18 * s, "#f8fcff") end
	end
	k.ball(-0.4, 0.75, 0.9, 0.55, "#ffffff") k.ball(-0.4, 1.55, 0.9, 0.38, "#ffffff") k.box(-0.4, 1.5, 1.3, 0.1, 0.1, 0.24, "#ff8a2a")
end
function S.neon(k)
	k.box(0, -1, 0, 60, 1, 60, "#2a2440") k.box(-0.2, 0.0, 1.6, 40, 0.02, 2.6, "#3c3460")
	for i, t in { { -5.2, -3.4, 2.4, 5.2, "#322c50" }, { -2.4, -4.2, 2.2, 7.0, "#3a3260" }, { 0.4, -3.6, 2.4, 4.4, "#2d2848" }, { 3.2, -4.4, 2.3, 6.2, "#383058" }, { 5.8, -3.3, 2.2, 4.8, "#302a4c" } } do
		k.box(t[1], 0, t[2], t[3], t[4], 2, t[5])
		for f = 1, math.floor(t[4]) - 1 do
			for w = -1, 1 do
				if (f * 3 + w * 5 + i * 7) % 4 ~= 0 then k.box(t[1] + w * 0.62, f + 0.1, t[2] + 1.0, 0.36, 0.46, 0.06, if (f + w + i) % 5 == 0 then "#8fd8ff" else "#ffc873", "Neon") end
			end
		end
	end
	k.box(-3.9, 1.3, -2.2, 0.5, 2.6, 0.3, "#ff3f9a", "Neon") k.box(1.7, 1.6, -2.3, 0.5, 2.2, 0.3, "#35d6e8", "Neon") k.box(4.6, 1.2, -2.0, 1.5, 0.6, 0.25, "#ffd23a", "Neon") k.box(-1.2, 2.2, -2.9, 1.7, 0.7, 0.25, "#ff6a3a", "Neon")
	for i, x in { -3.0, 0.2, 3.2 } do
		k.box(x, 0, 0.0, 1.7, 0.9, 1.0, "#7a4a36") k.box(x, 1.75, 0.2, 2.1, 0.12, 1.5, if i == 2 then "#ffcf3a" else "#e8394a", nil, 0, 14) k.box(x, 0.95, 0.3, 1.5, 0.1, 0.5, "#ffd9a0", "Neon")
		for _, s in { -0.9, 0.9 } do k.box(x + s, 0, 0.7, 0.07, 1.7, 0.07, "#c9c4da") k.ball(x + s, 1.55, 0.95, 0.16, "#ff7a4a", "Neon") end
	end
	k.box(-2.4, 0.02, 1.7, 1.1, 0.03, 0.9, "#a0407c", "Neon") k.box(1.6, 0.02, 2.0, 0.9, 0.03, 0.7, "#2f8fa8", "Neon")
end
function S.canyon(k)
	k.box(0, -1.4, 0, 60, 1, 60, "#e8b67e") k.box(-1.6, -0.42, 1.8, 30, 0.05, 1.7, "#23a39a", nil, 14)
	local C = { "#a8452c", "#c65f38", "#d9794a", "#b9502f", "#e08e5c" }
	local function mesa(x, z, r, n, h) for i = 0, n - 1 do k.cyl(x + (i % 2) * 0.08, -0.4 + i * h, z, r * (1.1 - i * 0.05 - (i % 2) * 0.06), h, C[i % 5 + 1]) end end
	mesa(-4.6, -4.2, 2.5, 7, 0.72) mesa(5.0, -5.2, 2.9, 9, 0.72) mesa(0.6, -8, 3.2, 6, 0.7) mesa(-7.5, -8, 3, 9, 0.7)
	for _, q in { { -1.6, -1.6, 0.42, 4 }, { -0.5, -2.8, 0.36, 5 } } do for i = 0, q[4] - 1 do k.cyl(q[1], -0.4 + i * 0.55, q[2], q[3] * (1.15 - i * 0.12), 0.55, C[(i + 1) % 5 + 1]) end k.cyl(q[1], -0.4 + q[4] * 0.55, q[2], q[3] * 1.5, 0.4, "#d9794a") end
	k.box(2.4, -0.4, -1.4, 3.0, 0.5, 2.0, "#e8b682") for _, x in { 1.3, 2.05, 2.8, 3.5 } do k.cyl(x, 0.1, -0.7, 0.19, 1.7, "#f2cb98") end k.box(2.4, 1.8, -1.2, 3.1, 0.42, 1.7, "#f2cb98") for i = 0, 4 do k.box(1.3 + i * 0.55, 1.9, -0.34, 0.26, 0.24, 0.06, if i % 2 == 0 then "#1f9a93" else "#d8452f") end k.box(2.4, 0.1, -1.9, 2.6, 1.7, 0.3, "#b97a4c")
	for _, q in { { -3.6, 0.2, 1.0 }, { 4.8, 1.0, 1.2 }, { -5.2, 2.9, 0.8 } } do
		local x, z, s = q[1], q[2], q[3]
		k.cyl(x, -0.4, z, 0.24 * s, 1.7 * s, "#4f9a4a") k.ball(x, 1.3 * s - 0.4 + 0.4 * s, z, 0.24 * s, "#4f9a4a") k.box(x + 0.4 * s, 0.35 * s - 0.4, z, 0.6 * s, 0.24 * s, 0.24 * s, "#4f9a4a") k.cyl(x + 0.66 * s, 0.35 * s - 0.4, z, 0.16 * s, 0.75 * s, "#4f9a4a") k.box(x - 0.36 * s, 0.7 * s - 0.4, z, 0.5 * s, 0.22 * s, 0.22 * s, "#4f9a4a") k.cyl(x - 0.58 * s, 0.7 * s - 0.4, z, 0.15 * s, 0.6 * s, "#4f9a4a")
	end
end
local LOOK = { hill = { V3(-1.5, 5.4, 15), V3(0.5, 1.2, 0) }, snow = { V3(-1.2, 5.0, 15), V3(0.3, 1.5, 0) }, neon = { V3(-2.0, 3.8, 14), V3(0, 1.9, 0) }, canyon = { V3(1.2, 4.8, 15), V3(0.2, 1.1, 0) } }
local D = {}
-- pic 안에 하늘과 모형을 넣는다. 돌려주는 함수에 시간을 넣으면 살짝 둘러본다
function D.fill(pic, id)
	pic.BackgroundColor3 = Color3.new(1, 1, 1)
	local g = Instance.new("UIGradient")
	g.Rotation, g.Color, g.Parent = 90, ColorSequence.new(hex(SKY[id][1]), hex(SKY[id][2])), pic
	local v = Instance.new("ViewportFrame")
	v.Size, v.BackgroundTransparency, v.BorderSizePixel = UDim2.fromScale(1, 1), 1, 0
	v.Ambient, v.LightColor, v.LightDirection = hex(if id == "neon" then "#a89ad0" else "#c4c8d4"), hex(if id == "neon" then "#c8a8ff" else "#fff4dc"), V3(-0.6, -1, -0.7)
	local r = Instance.new("UICorner")
	r.CornerRadius, r.Parent = UDim.new(0, 9), v
	local cam = Instance.new("Camera")
	cam.FieldOfView = 26
	cam.Parent, v.CurrentCamera = v, cam
	S[id](kit(v))
	local e, a = LOOK[id][1], LOOK[id][2]
	local function look(t)
		cam.CFrame = CFrame.lookAt(a + CFrame.Angles(0, 0.20 * math.sin(t), 0):VectorToWorldSpace(e - a), a)
	end
	look(0)
	v.Parent = pic
	return look
end
return D
