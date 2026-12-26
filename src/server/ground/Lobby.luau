--!nonstrict
--!native
--!optimize 2
-- 흐물택배 광장: 한 장 한 장 깐 돌바닥과 포탈로 이어지는 색 돌길, 수평선의 섬들
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mesh, Noise, Config = require(Shared.Mesh), require(Shared.Noise), require(Shared.Config)
local create, sin, cos, pi, clamp, sqrt, floor, max, min = vector.create, math.sin, math.cos, math.pi, math.clamp, math.sqrt, math.floor, math.max, math.min
local vn, fbm = Noise.vn, Noise.fbm
local M = {}
-- 시작 자리 → 포탈. 돌을 물들일 길
local RED, BLUE = Color3.fromHex("#e4574a"), Color3.fromHex("#3f97e0")
-- 휘어지는 색 띠: { 시작, 조절점, 끝 }
local PATH = {
	{ { -1.0, 11 }, { -1.6, 1.5 }, { -7.65, -6.4 }, kind = 1 },
	{ { 1.0, 11 }, { 1.4, 1.0 }, { 6.55, -9.2 }, kind = 2 }, { { 1.0, 11 }, { 1.8, 2.4 }, { 11.05, -5.1 }, kind = 2 }, { { 1.0, 11 }, { 2.6, 4.2 }, { 12.9, 0.85 }, kind = 2 },
}
local C = {}
for i, h in { "#efe0c0", "#e6d3ae", "#f4e8cd", "#dcc7a0", "#eadab8" } do C[i] = Color3.fromHex(h) end
local TERRA, CREAM, DARK = Color3.fromHex("#d58a62"), Color3.fromHex("#fbf3df"), Color3.fromHex("#8e7a5c")

local function paving(G)
	local b, R = Mesh.new(), Random.new(7)
	-- 네모(또는 부채꼴) 돌 한 장: 윗면과 비스듬한 네 모서리
	local function tile(r0, r1, a0, a1, c, y)
		local g, bv = 0.02, 0.028
		local rm = (r0 + r1) / 2
		local function P(r, a, yy) return create(cos(a) * r, yy, sin(a) * r) end
		local ga, ba = g / rm, bv / rm
		local yT, yB = 0.022 + y, -0.012
		local n = max(1, floor((a1 - a0) * rm / 1.4))
		for s = 0, n - 1 do
			local s0, s1 = a0 + (a1 - a0) * s / n + (if s == 0 then ga else 0), a0 + (a1 - a0) * (s + 1) / n - (if s == n - 1 then ga else 0)
			local i0, i1 = s0 + (if s == 0 then ba else 0), s1 - (if s == n - 1 then ba else 0)
			local up = create(0, 1, 0)
			local e = c:Lerp(DARK, 0.35)
			local T = { b:v(P(r0 + g + bv, i0, yT), up, c), b:v(P(r1 - g - bv, i0, yT), up, c), b:v(P(r1 - g - bv, i1, yT), up, c), b:v(P(r0 + g + bv, i1, yT), up, c) }
			b:quad(T[4], T[3], T[2], T[1])
			local O = { P(r0 + g, s0, yB), P(r1 - g, s0, yB), P(r1 - g, s1, yB), P(r0 + g, s1, yB) }
			local I = { P(r0 + g + bv, i0, yT), P(r1 - g - bv, i0, yT), P(r1 - g - bv, i1, yT), P(r0 + g + bv, i1, yT) }
			local N = { create(sin(s0), 1, -cos(s0)), create(cos((s0 + s1) / 2), 1, sin((s0 + s1) / 2)), create(-sin(s1), 1, cos(s1)), create(-cos((s0 + s1) / 2), 1, -sin((s0 + s1) / 2)) }
			for k = 1, 4 do
				if (k == 1 and s > 0) or (k == 3 and s < n - 1) then continue end
				local j = k % 4 + 1
				local nn = vector.normalize(N[k])
				local q1, q2, q3, q4 = b:v(O[k], nn, e), b:v(O[j], nn, e), b:v(I[j], nn, c), b:v(I[k], nn, c)
				b:quad(q4, q3, q2, q1)
			end
		end
	end
	-- 가운데 문장: 빨강 반, 파랑 반의 해바라기 무늬
	for i = 0, 11 do
		local a0, a1 = i / 12 * 2 * pi + pi / 2, (i + 1) / 12 * 2 * pi + pi / 2
		local red = i < 6
		tile(0.0001, 0.9, a0, a1, if i % 2 == 0 then CREAM else (if red then RED else BLUE), 0)
		tile(0.9, 2.1, a0, a1, if i % 2 == 0 then (if red then RED else BLUE) else CREAM, 0)
	end
	local r = 2.1
	local ring = 0
	while r < 19.45 do
		ring += 1
		local band = ring % 6 == 1
		local w = min(if band then 0.30 else 0.56 + 0.10 * R:NextNumber(), 19.5 - r)
		if 19.5 - r - w < 0.3 then w = 19.5 - r end
		local n = floor(2 * pi * (r + w / 2) / (if band then 0.46 else 0.80) + 0.5)
		local off = R:NextNumber() * 6
		for i = 0, n - 1 do
			local a0, a1 = off + i / n * 2 * pi, off + (i + 1) / n * 2 * pi
			local am, rm = (a0 + a1) / 2, r + w / 2
			local x, z = cos(am) * rm, sin(am) * rm
			if z < -16.4 and math.abs(x) < 13.4 then continue end
			local c = if band then TERRA:Lerp(C[2], 0.15 + 0.25 * R:NextNumber()) else C[R:NextInteger(1, 5)]
			local k = 0.93 + 0.10 * fbm(x * 0.35, z * 0.35, 2) + 0.05 * R:NextNumber()
			tile(r, r + w, a0, a1, Color3.new(clamp(c.R * k, 0, 1), clamp(c.G * k, 0, 1), clamp(c.B * k, 0, 1)), R:NextNumber() * 0.006)
		end
		r += w
	end
	return G.place("Lobby", "돌바닥", b, Enum.Material.Concrete, { shadow = false })
end
-- 바닥에 박아 넣은 색 띠. 1인은 빨강, 2인은 빨강과 파랑이 나란히
local function ribbons(G)
	local b, R = Mesh.new(), Random.new(3)
	local up = create(0, 1, 0)
	for n, q in PATH do
		local L = 30
		local P, D = {}, {}
		for i = 0, L do
			local t = i / L
			local u = 1 - t
			P[i] = create(q[1][1] * u * u + q[2][1] * 2 * u * t + q[3][1] * t * t, 0, q[1][2] * u * u + q[2][2] * 2 * u * t + q[3][2] * t * t)
			D[i] = vector.normalize(create((q[2][1] - q[1][1]) * u + (q[3][1] - q[2][1]) * t, 0, (q[2][2] - q[1][2]) * u + (q[3][2] - q[2][2]) * t))
		end
		local y = 0.026 + n * 0.009
		local lanes = if q.kind == 1 then { { -0.62, -0.52, CREAM }, { -0.5, 0.5, RED }, { 0.52, 0.62, CREAM } } else { { -0.80, -0.70, CREAM }, { -0.68, -0.012, RED }, { 0.012, 0.68, BLUE }, { 0.70, 0.80, CREAM } }
		-- 받침 (줄눈)
		local base = lanes[#lanes][2] + 0.03
		for i = 0, L - 1 do
			for _, l in { { -base, base, DARK, y - 0.007, 0 }, unpack(lanes) } do
				local g = if l[5] then 0 else 0.022
				local s0, s1 = create(-D[i].z, 0, D[i].x), create(-D[i + 1].z, 0, D[i + 1].x)
				local yy = l[4] or y
				local k = if l[5] then 1 else 0.90 + 0.12 * R:NextNumber()
				local c = Color3.new(clamp(l[3].R * k, 0, 1), clamp(l[3].G * k, 0, 1), clamp(l[3].B * k, 0, 1))
				local a0, a1 = P[i] + D[i] * g, P[i + 1] - D[i + 1] * g
				local v1, v2, v3, v4 = b:v(a0 + s0 * l[1] + up * yy, up, c), b:v(a1 + s1 * l[1] + up * yy, up, c), b:v(a1 + s1 * l[2] + up * yy, up, c), b:v(a0 + s0 * l[2] + up * yy, up, c)
				b:quad(v4, v3, v2, v1)
			end
		end
	end
	return G.place("Lobby", "색 띠", b, Enum.Material.Concrete, { shadow = false })
end
-- 메시를 못 쓰는 게임: 겹쳐 놓은 원판과 네모로 같은 광장을 흉내 낸다
function M.plain()
	local par = Instance.new("Folder")
	par.Name, par.Parent = "Ground", workspace.World.Lobby
	local function put(size, cf, c, round)
		local p = Instance.new("Part")
		p.Shape = if round then Enum.PartType.Cylinder else Enum.PartType.Block
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material, p.Parent = size, cf, c, if round then Enum.Material.Pavement else Enum.Material.SmoothPlastic, par
	end
	local y = 0.05
	local function disc(r, c)
		y += 0.03
		put(Vector3.new(0.1, r * 8, r * 8), CFrame.new(0, y - 0.05, 0) * CFrame.Angles(0, 0, pi / 2), c, true)
	end
	for i, r in { 19.4, 18.9, 15.2, 14.8, 11.4, 11.0, 7.6, 7.2, 4.2, 3.8 } do disc(r, if i % 2 == 1 then TERRA else C[i // 2 % 5 + 1]) end
	for i, r in { 2.1, 1.75, 1.2, 0.8, 0.35 } do disc(r, ({ RED, CREAM, BLUE, CREAM, RED })[i]) end
	for n, q in PATH do
		local last
		for i = 0, 14 do
			local t = i / 14
			local u = 1 - t
			local p = Vector3.new((q[1][1] * u * u + q[2][1] * 2 * u * t + q[3][1] * t * t) * 4, y + n * 0.02, (q[1][2] * u * u + q[2][2] * 2 * u * t + q[3][2] * t * t) * 4)
			if last then
				local l = (p - last).Magnitude
				local cf = CFrame.lookAt((p + last) / 2, p)
				if q.kind == 1 then put(Vector3.new(4.2, 0.1, l * 0.94), cf, RED) else
					put(Vector3.new(2.7, 0.1, l * 0.94), cf * CFrame.new(-1.4, 0, 0), RED)
					put(Vector3.new(2.7, 0.1, l * 0.94), cf * CFrame.new(1.4, 0, 0), BLUE)
				end
			end
			last = p
		end
	end
end
-- 수평선의 섬: 가파른 봉우리와 초록 비탈, 모래톱
local function isle(G, i, x, z, rad, hi, seed)
	local b = Mesh.new()
	local A, S = 84, 46
	local R = Random.new(seed)
	local pk = {}
	for k = 1, 3 do
		local a = R:NextNumber() * 6.28
		pk[k] = { cos(a) * rad * 0.34 * R:NextNumber(), sin(a) * rad * 0.34 * R:NextNumber(), R:NextNumber(0.55, 1), R:NextNumber(0.34, 0.6) }
	end
	pk[1][3] = 1
	local function H(px, pz)
		local rr = sqrt(px * px + pz * pz) / rad
		local y = 0
		for _, q in pk do y = max(y, q[3] * math.exp(-(((px - q[1]) ^ 2 + (pz - q[2]) ^ 2) / (rad * q[4]) ^ 2) * 2.2)) end
		local rg = math.abs(fbm(px / rad * 3.1 + seed, pz / rad * 3.1, 4) - 0.5) * 2
		local r2 = math.abs(fbm(px / rad * 7.3 + seed, pz / rad * 7.3 + 4, 4) - 0.5) * 2
		y = y * (0.42 + 0.62 * (1 - rg) ^ 2 + 0.26 * (1 - r2)) + 0.16 * fbm(px / rad * 5 + 9, pz / rad * 5 + seed, 4)
		return hi * y * clamp((1 - rr) * 2.6, 0, 1) ^ 0.8 - 3 * clamp((rr - 0.86) / 0.14, 0, 1) - 1.6
	end
	local id = {}
	for s = 0, S do
		for a = 0, A - 1 do
			local t = a / A * 2 * pi
			local rr = (s / S) ^ 0.85 * rad * (1 + 0.16 * (fbm(cos(t) * 1.7 + seed, sin(t) * 1.7, 3) - 0.5) * 2)
			local px, pz = cos(t) * rr, sin(t) * rr
			local y, e = H(px, pz), rad * 0.03
			local n = vector.normalize(create(H(px - e, pz) - H(px + e, pz), 2 * e, H(px, pz - e) - H(px, pz + e)))
			local f, tr = fbm(px * 0.12, pz * 0.12 + seed, 3), vn(px * 0.55, pz * 0.55)
			local rock = clamp((0.70 - n.y) * 5 + (f - 0.5) * 1.6, 0, 1)
			local c = Color3.new(0.20 + 0.14 * f + 0.10 * tr, 0.36 + 0.14 * f + 0.12 * tr, 0.17 + 0.05 * f + 0.05 * tr):Lerp(Color3.new(0.60, 0.55, 0.49), rock * 0.85)
			if y < 0.6 then c = c:Lerp(Color3.new(0.90, 0.83, 0.66), clamp((0.6 - y) * 1.2, 0, 1)) end
			id[s * A + a] = b:v(create(x + px, y - 0.6, z + pz), n, c)
		end
	end
	for s = 0, S - 1 do
		for a = 0, A - 1 do
			local a1 = (a + 1) % A
			b:quad(id[s * A + a], id[s * A + a1], id[(s + 1) * A + a1], id[(s + 1) * A + a])
		end
	end
	return G.place("Lobby", "섬" .. i, b, Enum.Material.Grass, { far = true, shadow = false })
end
function M.build(G)
	if not paving(G) or not ribbons(G) then return false end
	for i, q in { { -165, -190, 70, 30, 3 }, { -50, -310, 110, 46, 8 }, { 130, -250, 84, 34, 12 }, { 245, -100, 60, 24, 5 }, { -270, -30, 76, 28, 21 }, { 230, 150, 56, 20, 17 }, { -180, 220, 64, 24, 31 }, { 40, 330, 90, 30, 44 } } do
		if not isle(G, i, q[1], q[2], q[3], q[4], q[5]) then return false end
	end
	return true
end
return M
