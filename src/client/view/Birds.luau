--!nonstrict
--!native
-- 갈매기
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Mesh = require(Shared.Mesh)
local W = require(script.Parent.W)
local create, sin, cos, pi, clamp = vector.create, math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local Birds = {}
local function sst(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local cache = {}
local function forge(key, f)
	if cache[key] == nil then cache[key] = f():bake(key) or false end
	return cache[key] and cache[key]:Clone() or nil
end

-- ── 새 ── 원을 그리며 날다가 가끔 날개를 편 채 미끄러진다. L: 가운데 x y z, 반지름 r, 빠르기 v, 엇갈림 p, 크기 s (스터드)
local G = { body = "#fbfbf7", bill = "#f2a516", tip = "#3a3d44", wing = "#c9d2da", beat = 9, w = 0.15 }
function Birds.flock(par, L)
	local body = forge("갈매기", function()
		local b = Mesh.new()
		local c, bill = hex(G.body), hex(G.bill)
		b:tube({ create(0, 0, 0.36), create(0, 0.01, 0.30), create(0, 0.02, 0.24), create(0, 0.03, 0.05), create(0, 0.01, -0.2), create(0, 0, -0.42) }, { 0.012, 0.03, 0.07, 0.10, 0.07, 0.03 }, 10, function(k) return if k <= 2 then bill else c end)
		return b
	end)
	local wing = forge("갈매기 날개", function()
		local b = Mesh.new()
		local N = 8
		for i = 0, N do
			local u = i / N
			local x, w = u * 0.95, G.w * (1 - 0.75 * u ^ 1.6)
			local z, c = 0.04 - 0.20 * u * u + 0.10 * sin(u * pi), if u > 0.82 then hex(G.tip) else hex(G.body):Lerp(hex(G.wing), u * 0.8)
			for _, s in { 1, -1 } do b:v(create(x, 0.02 + 0.05 * sin(u * pi), z + w * s * 0.6), create(0, 1, 0), c) end
		end
		for i = 0, N - 1 do
			local a = i * 2 + 1
			b:quad(a, a + 1, a + 3, a + 2)
			b:quad(a, a + 2, a + 3, a + 1)
		end
		return b
	end)
	if not body or not wing then return nil end
	local B = {}
	for i, q in L do
		local bb, l, r = body:Clone(), wing:Clone(), wing:Clone()
		for _, p in { bb, l, r } do
			p.CastShadow, p.Material, p.Parent = false, Enum.Material.SmoothPlastic, par
			p.Size *= q.s
		end
		B[i] = { q = q, b = bb, l = l, r = r, ob = CFrame.new(body:GetAttribute("Off") * q.s), ow = CFrame.new(wing:GetAttribute("Off") * q.s), dir = if i % 2 == 0 then -1 else 1 }
	end
	return function(t)
		for _, o in B do
			local q, dir = o.q, o.dir
			local a = q.p + t * q.v * dir
			local pos = Vector3.new(q.x + cos(a) * q.r, q.y + 5 * sin(t * 0.5 + q.p), q.z + sin(a) * q.r * 0.8)
			local v = Vector3.new(-sin(a), 0.05 * cos(t * 0.5 + q.p), cos(a) * 0.8) * dir
			local at = CFrame.lookAt(pos, pos - v) * CFrame.Angles(0, 0, -0.32 * dir)
			local f = 0.18 + 0.62 * sin(t * G.beat + q.p) * sst(-0.2, 0.5, sin(t * 0.7 + q.p * 3))
			W.move(o.b, at * o.ob)
			W.move(o.r, at * CFrame.new(0.11 * q.s, 0.07 * q.s, 0) * CFrame.Angles(0, 0, f) * o.ow)
			W.move(o.l, at * CFrame.new(-0.11 * q.s, 0.07 * q.s, 0) * CFrame.Angles(0, pi, 0) * CFrame.Angles(0, 0, f) * o.ow)
		end
	end
end
return Birds
