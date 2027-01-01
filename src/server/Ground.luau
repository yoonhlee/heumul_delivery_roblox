--!nonstrict
--!native
--!optimize 2
-- 땅 빚기: 동네의 높이 함수를 잘게 나눈 격자로 떠서 메시로 굳힌다. 가까운 땅은 동네 안에, 먼 산은 배경(그 동네에 있는 사람 눈에만 보인다)으로.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Mesh, Config = require(Shared.Mesh), require(Shared.Config)
local Plants = require(script.Parent.Plants)
local create = vector.create
local Ground = {}

local function folder(par, n)
	local f = par:FindFirstChild(n)
	if not f then
		f = Instance.new("Folder")
		f.Name = n
		f.Parent = par
	end
	return f
end
Ground.folder = folder
local clock = os.clock
local t0 = clock()
local function breathe() if clock() - t0 > 0.03 then task.wait() t0 = clock() end end
Ground.breathe = breathe
-- 메시 하나를 제자리에. 삼각형이 한도(2만)를 넘으면 나눠 놓는다. 실패하면 false
local LIMIT = 19000
function Ground.place(id, name, m, mat, o)
	if #m.t == 0 then return true end
	if #m.t > LIMIT then
		local n = math.ceil(#m.t / LIMIT)
		local lo, hi = m:bounds()
		local d = hi - lo
		local ax = if d.x > d.z then create(1, 0, 0) else create(0, 0, 1)
		local key = table.create(#m.t)
		for i, t in m.t do key[t] = vector.dot(m.p[t[1]], ax) end
		table.sort(m.t, function(a, b) return key[a] < key[b] end)
		for k = 1, n do
			local q, map = Mesh.new(), {}
			for i = math.floor((k - 1) * #m.t / n) + 1, math.floor(k * #m.t / n) do
				local t, r = m.t[i], {}
				for j = 1, 3 do
					local v = t[j]
					if not map[v] then map[v] = q:v(m.p[v], m.n[v], m.c[v]) end
					r[j] = map[v]
				end
				table.insert(q.t, r)
			end
			if not Ground.place(id, name .. "_" .. k, q, mat, o) then return false end
		end
		return true
	end
	o = o or {}
	local p, e = m:bake(name)
	if not p then
		warn("땅 메시를 굽지 못했습니다:", id, name, e)
		return false
	end
	local O = Config.ORIGIN[id]
	p.CFrame = CFrame.new(Vector3.new(O.x, O.y, O.z) + p:GetAttribute("Off"))
	p:SetAttribute("Off", nil)
	p.Material = mat
	p.CastShadow = o.shadow ~= false
	p.Transparency, p.Reflectance = o.t or 0, o.refl or 0
	p.Parent = if o.far then folder(folder(RS, "Backdrop"), id) else folder(workspace.World[id], o.grp or "Ground")
	return true
end

-- 가까운 벼랑: 길게 늘어진 삼각형을 잘게 쪼개고 돌결만큼 밀고 당긴다. 모든 셈이 자리에만 달려 있어 옆 조각과 이가 맞는다.
-- 메시를 쓸 수 있으면 땅을 빚고 true
function Ground.build(id)
	local src = script.Parent.ground:FindFirstChild(id)
	if not src or not workspace.World:FindFirstChild(id) then return false end
	if Plants.mesh == nil then Plants.forge("시험", function() local m = Mesh.new() m:blob(vector.zero, vector.one, 0, Color3.new(1, 1, 1)) return m end) end
	if not Plants.mesh then
		local q = require(src)
		if q.plain then q.plain() end
		return false
	end
	return require(src).build(Ground, Plants)
end
return Ground
