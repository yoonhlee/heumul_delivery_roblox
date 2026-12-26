--!nonstrict
-- 에뮬레이터 시작점: 서버 하나와 클라이언트 여럿을 한 프로세스에서 가상 시계로 돌린다.
-- 명령(JSON)을 받아 결과(JSON)를 돌려준다. tools/viewer/drive.mjs 가 부른다.
local cache = {}
local function use(n)
	if not cache[n] then cache[n] = host.load(host.read("tools/emu/rt/" .. n .. ".luau"), n, nil)() end
	return cache[n]
end
local T = use("types")
local api = host.unjson(host.read("tools/emu/api.json"))
T.setEnums(api.enums)
local sched = use("sched")
local I = use("inst")(T, api, sched)
local geo = use("geo")(I)
local X = use("services")(T, I, sched, geo)
local S = function(o) return rawget(o, "_") end
local create, mag, dot = vector.create, vector.magnitude, vector.dot
local CF, Enum = T.CFrame, T.Enum
local proj
local server
local clients = {}
local FREE = { "Workspace", "Players", "Lighting", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack", "StarterPlayer", "SoundService", "TextChatService", "CollectionService", "RunService", "TweenService", "UserInputService" }
local REPL = { Workspace = true, Lighting = true, ReplicatedFirst = true, ReplicatedStorage = true, StarterGui = true, StarterPack = true, StarterPlayer = true, SoundService = true, Players = true }

-- ── 쪽(서버/클라이언트) 만들기 ──
local function newRealm(name, isServer)
	local r: any = { name = name, server = isServer, tags = {}, binds = {}, tweens = {}, keys = {}, actions = {}, mods = {}, dirty = {}, mouse = T.Vector2.new(0, 0), view = { w = 1280, h = 720 } }
	r.tagEvent = X.tagEvent(r)
	r.game = I.raw(r, "DataModel", "Game")
	for _, n in FREE do
		local q = r.game:GetService(n)
		if n == "Workspace" then r.workspace = q end
	end
	local t = I.raw(r, "Terrain")
	S(t).p.CFrame = CF.identity
	S(t).par = r.workspace
	table.insert(S(r.workspace).ch, t)
	S(r.workspace).p.Terrain = t
	if not isServer then
		local cam = I.raw(r, "Camera", "Camera")
		S(cam).par = r.workspace
		S(cam).p.CFrame = CF.new(0, 20, 20)
		table.insert(S(r.workspace).ch, cam)
		S(r.workspace).p.CurrentCamera = cam
	end
	I.event(r.workspace, "x")
	r.workspace.DescendantAdded:Connect(function(o) end)
	return r
end
local G = {} -- 스크립트에 보이는 이름들
for _, k in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "Rect", "Region3", "TweenInfo", "Font", "PhysicalProperties", "Content", "RaycastParams", "OverlapParams", "Random", "Enum", "DateTime", "typeof", "type" } do G[k] = T[k] end
for _, k in { "assert", "error", "pcall", "xpcall", "select", "tonumber", "tostring", "next", "pairs", "ipairs", "setmetatable", "getmetatable", "rawget", "rawset", "rawequal", "rawlen", "unpack", "math", "string", "table", "bit32", "utf8", "os", "coroutine", "debug", "buffer", "vector", "newproxy" } do G[k] = _G[k] or getfenv()[k] end
G.BrickColor = T.BrickColor

local runModule
local function env(r, scr)
	local e = r.env
	if not e then
		e = table.clone(G)
		e.game, e.workspace = r.game, r.workspace
		e.task = sched.lib(r)
		e.shared, e._G = {}, {}
		e.Instance = { new = function(c, p) return I.new(r, c, p) end, fromExisting = function(o) local n = o:Clone() n:ClearAllChildren() return n end }
		e.print = function(...)
			local a = table.pack(...)
			for i = 1, a.n do a[i] = tostring(a[i]) end
			host.log(`[{r.name}] {table.concat(a, " ")}`)
		end
		e.warn = function(...)
			local a = table.pack(...)
			for i = 1, a.n do a[i] = tostring(a[i]) end
			local s = `[{r.name}] 경고: {table.concat(a, " ")}`
			table.insert(X.log, { "warn", s })
			host.log(s)
		end
		e.time = function() return sched.now end
		e.tick = function() return 1.79e9 + sched.now end
		e.os = setmetatable({ clock = function() return sched.now end, time = function() return math.floor(1.79e9 + sched.now) end }, { __index = os })
		-- os.clock 은 시간을 재는 용도로도 쓰므로 진짜 시계를 더한다 (가상 시계 기준 + 실행에 걸린 시간은 빼고)
		e.elapsedTime = e.time
		for _, k in { "wait", "spawn", "delay" } do e[k] = function() error(k .. " 대신 task." .. k, 2) end end
		r.env = e
	end
	local q = setmetatable({ script = scr }, { __index = function(_, k) local v = e[k] if v == nil then error(`모르는 이름 '{tostring(k)}'`, 2) end return v end })
	q.require = function(m) return runModule(r, scr, m) end
	return q
end
local function byPath(scr, p)
	local at
	if string.sub(p, 1, 5) == "@self" then at, p = scr, string.sub(p, 7) else at = scr.Parent end
	for w in string.gmatch(p, "[^/]+") do
		if w == ".." then at = at.Parent elseif w ~= "." then
			at = at:FindFirstChild(w) or error(`require: {scr:GetFullName()} 에서 "{p}" 를 못 찾았다`, 3)
		end
	end
	return at
end
function runModule(r, scr, m)
	if type(m) == "string" then m = byPath(scr, m) end
	if T.typeof(m) ~= "Instance" or not m:IsA("ModuleScript") then error(`require: ModuleScript 가 아니다 ({tostring(m)})`, 2) end
	local c = r.mods[m]
	if c == "loading" then error(`require 가 돌고 돈다: {m:GetFullName()}`, 2) end
	if c then return c[1] end
	r.mods[m] = "loading"
	local v = table.pack(host.load(S(m).src, m:GetFullName(), env(r, m))())
	if v.n ~= 1 then error(`ModuleScript 는 값 하나를 돌려줘야 한다: {m:GetFullName()}`, 2) end
	r.mods[m] = v
	return v[1]
end
local function runScript(r, scr)
	local ok, f = pcall(host.load, S(scr).src, scr:GetFullName(), env(r, scr))
	if not ok then sched.report(r, nil, f) return end
	sched.spawn(r, f)
	sched.flush()
end

-- ── 프로젝트 읽기 ──
local UN = {}
UN.s = function(v) return v[2] end UN.b, UN.f, UN.d, UN.i, UN.l, UN.cid = UN.s, UN.s, UN.s, UN.s, UN.s, UN.s
UN.v3 = function(v) return create(v[2], v[3], v[4]) end
UN.v2 = function(v) return T.Vector2.new(v[2], v[3]) end
UN.c3 = function(v) return T.Color3.new(v[2], v[3], v[4]) end
UN.cf = function(v) return CF.new(v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11], v[12], v[13]) end
UN.ud = function(v) return T.UDim.new(v[2], v[3]) end
UN.u2 = function(v) return T.UDim2.new(v[2], v[3], v[4], v[5]) end
UN.nr = function(v) return T.NumberRange.new(v[2], v[3]) end
UN.ns = function(v) local k = {} for _, q in v[2] do table.insert(k, T.NumberSequenceKeypoint.new(q[1], q[2], q[3])) end return T.NumberSequence.new(k) end
UN.cs = function(v) local k = {} for _, q in v[2] do table.insert(k, T.ColorSequenceKeypoint.new(q[1], T.Color3.new(q[2], q[3], q[4]))) end return T.ColorSequence.new(k) end
UN.font = function(v) return T.Font.new(v[2], Enum.FontWeight[v[3]], Enum.FontStyle[v[4]]) end
local ALIAS = { Color3uint8 = "Color", size = "Size", shape = "Shape", FormFactor = false, formFactorRaw = false }
local function fromModel(r, j, parent)
	local o = I.raw(r, j.c, j.n)
	local s = S(o)
	for k, v in j.p or {} do
		k = if ALIAS[k] ~= nil then ALIAS[k] else k
		if not k then continue end
		if v[1] == "attrs" then
			s.at = {}
			for n, q in v[2] do s.at[n] = UN[q[1]](q) end
		elseif v[1] == "tags" then
			s.tags = {}
			for _, t in v[2] do s.tags[t] = true end
		elseif k == "WorldPivotData" or k == "PrimaryPart" then
			continue
		else
			local a = s.f.p[k]
			if not a then host.log(`모델: {j.c}.{k} 를 모른다`) continue end
			if v[1] == "e" then
				local en = T.enums[(string.gsub(a[1], "^Enum%.", ""))]
				for _, it in en:GetEnumItems() do if it.Value == v[2] then s.p[k] = it end end
			else s.p[k] = UN[v[1]](v) end
		end
	end
	if s.f.isa.BasePart then s.p.CFrame = s.p.CFrame or CF.identity end
	if parent then s.par = parent table.insert(S(parent).ch, o) end
	for _, c in j.k or {} do fromModel(r, c, o) end
	return o
end
X.fromModel = fromModel
local function addFile(r, parent, path, name)
	if host.isdir(path) then
		name = name or string.match(path, "([^/]+)$")
		local init
		for _, f in { "init.luau", "init.server.luau", "init.client.luau" } do if host.exists(path .. "/" .. f) then init = f end end
		local o
		if init then
			o = I.raw(r, if init == "init.luau" then "ModuleScript" elseif init == "init.server.luau" then "Script" else "LocalScript", name)
			S(o).src = host.read(path .. "/" .. init)
		else o = I.raw(r, "Folder", name) end
		S(o).par = parent
		table.insert(S(parent).ch, o)
		for _, f in host.list(path) do if not string.match(f, "^init%.") then addFile(r, o, path .. "/" .. f, nil) end end
		return o
	end
	local base = string.match(path, "([^/]+)$")
	if string.match(base, "%.rbxm$") then
		if not host.exists(path) then host.log("아직 없음: " .. path) return nil end
		for _, j in host.load_model(path) do
			if name then j.n = name end
			fromModel(r, j, parent)
		end
		return nil
	end
	local cls, nm
	for _, q in { { "%.server%.luau$", "Script" }, { "%.client%.luau$", "LocalScript" }, { "%.luau$", "ModuleScript" } } do
		if not cls and string.match(base, q[1]) then cls, nm = q[2], (string.gsub(base, q[1], "")) end
	end
	if not cls then return nil end
	local o = I.raw(r, cls, name or nm)
	S(o).src = host.read(path)
	S(o).par = parent
	table.insert(S(parent).ch, o)
	return o
end
local function propVal(o, k, v)
	local a = S(o).f.p[k] or error(`project: {S(o).c}.{k} 없음`)
	local t = string.gsub(a[1], "^Datatype%.", "")
	if T.enums[(string.gsub(t, "^Enum%.", ""))] then return T.enums[(string.gsub(t, "^Enum%.", ""))][v] end
	if t == "Color3" then return T.Color3.new(v[1], v[2], v[3]) elseif t == "Vector3" then return create(v[1], v[2], v[3]) end
	return v
end
local function addNode(r, parent, name, node)
	local o
	if parent == nil then o = r.game else
		for _, c in S(parent).ch do if S(c).c == (node["$className"] or name) and c.Name == name then o = c end end
		if not o and node["$path"] then o = addFile(r, parent, node["$path"], name) end
		if not o and parent == r.game then o = r.game:GetService(name) end
		if not o and not node["$path"] then
			o = I.raw(r, node["$className"] or name, name)
			S(o).par = parent
			table.insert(S(parent).ch, o)
		elseif o and node["$path"] and not S(o).src and S(o).c ~= "Folder" then
			for _, f in host.list(node["$path"]) do addFile(r, o, node["$path"] .. "/" .. f, nil) end
		end
	end
	for k, v in node["$properties"] or {} do S(o).p[k] = propVal(o, k, v) end
	for k, v in node do if string.sub(k, 1, 1) ~= "$" then addNode(r, o, k, v) end end
end

-- ── 서버 → 클라이언트 복제 ──
local function replicated(o)
	local a = o
	while a do
		local p = S(a).par
		if p and S(p).c == "DataModel" then return REPL[S(a).c] == true end
		if S(a).c == "PlayerGui" or S(a).c == "Backpack" then return false end
		a = p
	end
	return false
end
local function mapVal(cr, v)
	if T.typeof(v) == "Instance" then return cr.map[v] end
	return v
end
local function copyTo(cr, o, par)
	local s = S(o)
	if s.c == "Terrain" or S(o).f.isa.Camera then return end
	if s.c == "Script" or s.c == "ServerStorage" then return end
	local c = cr.map[o]
	if not c then
		c = I.raw(cr, s.c)
		cr.map[o], cr.back[c] = c, o
	end
	local d = S(c)
	for k, v in s.p do if not s.f.cb[k] then d.p[k] = v end end
	d.src, d.x = s.src, s.x
	if s.at then d.at = table.clone(s.at) end
	if s.tags then d.tags = table.clone(s.tags) end
	for _, k in table.clone(s.ch) do copyTo(cr, k, c) end
	if d.par ~= par then I.setParent(c, par) end
	if I.under(c, cr.workspace) then I.walk(c, function(q) if S(q).f.isa.BasePart then geo.update(cr, q) end end) end
	return c
end
local function fixRefs(cr, o)
	I.walk(o, function(q)
		local s = S(q)
		for k, v in s.p do
			if T.typeof(v) == "Instance" then S(cr.map[q] or q).p[k] = cr.map[v] end
		end
	end)
end
local function hookServer(r)
	r.chg = {}
	r.onChange = function(o, k)
		if k == "Parent" then return end
		local c = r.chg[o]
		if not c then c = {} r.chg[o] = c end
		c[k] = true
	end
	r.onAttr = function(o, k)
		local c = r.chg[o]
		if not c then c = {} r.chg[o] = c end
		c["@"] = true
	end
end
local function flushServer()
	local r = server
	local ops = {}
	for o, bits in r.dirty do
		if bits32 then end
		if bit32.band(bits, 8) ~= 0 then table.insert(ops, { o, "die" }) elseif bit32.band(bits, 4) ~= 0 then table.insert(ops, { o, "tree" }) end
	end
	r.dirty = {}
	for o, ks in r.chg do
		if not S(o).dead then
			local v = {}
			for k in ks do if k ~= "@" then v[k] = S(o).p[k] == nil and "\0nil" or S(o).p[k] end end
			table.insert(ops, { o, "set", v, ks["@"] and { at = table.clone(S(o).at or {}), tags = table.clone(S(o).tags or {}) } })
		end
	end
	r.chg = {}
	if #ops == 0 then return end
	local RANK = { tree = 1, set = 2, die = 3 }
	table.sort(ops, function(a, b)
		if a[2] ~= b[2] then return RANK[a[2]] < RANK[b[2]] end
		return S(a[1]).id < S(b[1]).id
	end)
	for _, cr in clients do
		if not cr.ready then continue end
		X.send(false, cr, function()
			for _, q in ops do
				local o, k = q[1], q[2]
				local c = cr.map[o]
				if k == "die" then
					if c and not S(c).dead then
						if o == cr.charS then cr.char, cr.charS = nil, nil end
						c:Destroy()
					end
				elseif k == "tree" then
					local p = S(o).par
					if not S(o).dead then
						if replicated(o) then
							local cp = cr.map[p]
							if cp then
								if c and S(c).par ~= cp then I.setParent(c, cp) elseif not c then
									copyTo(cr, o, cp)
									fixRefs(cr, o)
								end
							end
						elseif c then I.setParent(c, nil) end
					end
				elseif c and not S(c).dead then
					for n, v in q[3] do
						if v == "\0nil" then v = nil end
						v = mapVal(cr, v)
						if cr.charS and n == "CFrame" and I.under(o, cr.charS) then continue end
						S(c).p[n] = v
						I.mark(c, 2)
						if n == "CFrame" or n == "Size" then geo.update(cr, c) end
						I.changed(c, n)
						if n == "Character" and S(o).c == "Player" then
							if v then
								if o == cr.back[cr.player] then cr.char, cr.charS = v, S(o).p.Character end
								I.event(c, "CharacterAdded", v)
							end
						end
					end
					if q[4] then
						local old = S(c).at or {}
						S(c).at = table.clone(q[4].at)
						for n, v in q[4].at do if old[n] ~= v then
							local e = S(c).ac and S(c).ac[n]
							if e then I.fire(e) end
							I.event(c, "AttributeChanged", n)
						end end
						for n in old do if q[4].at[n] == nil then local e = S(c).ac and S(c).ac[n] if e then I.fire(e) end end end
						for t in q[4].tags do if not (S(c).tags and S(c).tags[t]) then S(c).tags = S(c).tags or {} S(c).tags[t] = true cr.tagEvent(c, t, I.under(c, cr.game)) end end
						for t in S(c).tags or {} do if not q[4].tags[t] then S(c).tags[t] = nil cr.tagEvent(c, t, false) end end
					end
				end
			end
		end)
	end
end

-- ── 아바타 (기본 R15 블록 몸을 흉내 낸 미리보기용) ──
local SKIN = { { "#f2c79b", "#3f7fd6", "#3b3f4c" }, { "#e0a877", "#f0a63a", "#35556e" }, { "#8d5a3b", "#58b368", "#4a3a5c" } }
local LIMB = { -- 이름, 크기, 자리(허리 기준), 색 번호
	{ "Head", create(1.2, 1.2, 1.2), create(0, 1.55, 0), 1 }, { "UpperTorso", create(2, 1.6, 1), create(0, 0.2, 0), 2 }, { "LowerTorso", create(2, 0.4, 1), create(0, -0.8, 0), 3 },
	{ "LeftUpperArm", create(1, 1.17, 1), create(-1.5, 0.4, 0), 2 }, { "LeftLowerArm", create(1, 1.05, 1), create(-1.5, -0.35, 0), 1 }, { "LeftHand", create(1, 0.3, 1), create(-1.5, -0.85, 0), 1 },
	{ "RightUpperArm", create(1, 1.17, 1), create(1.5, 0.4, 0), 2 }, { "RightLowerArm", create(1, 1.05, 1), create(1.5, -0.35, 0), 1 }, { "RightHand", create(1, 0.3, 1), create(1.5, -0.85, 0), 1 },
	{ "LeftUpperLeg", create(1, 1.22, 1), create(-0.5, -1.5, 0), 3 }, { "LeftLowerLeg", create(1, 1.19, 1), create(-0.5, -2.3, 0), 3 }, { "LeftFoot", create(1, 0.3, 1), create(-0.5, -2.85, 0), 3 },
	{ "RightUpperLeg", create(1, 1.22, 1), create(0.5, -1.5, 0), 3 }, { "RightLowerLeg", create(1, 1.19, 1), create(0.5, -2.3, 0), 3 }, { "RightFoot", create(1, 0.3, 1), create(0.5, -2.85, 0), 3 },
}
function X.spawnCharacter(plr)
	local r = server
	local old = plr.Character
	if old then old:Destroy() end
	local m = I.new(r, "Model")
	m.Name = plr.Name
	local at = CF.new(0, 10, 0)
	local sp = {}
	I.walk(r.workspace, function(o) if S(o).c == "SpawnLocation" then table.insert(sp, o) end end)
	if #sp > 0 then
		local s = sp[(plr.UserId % #sp) + 1]
		at = s.CFrame * CF.new((plr.UserId * 3) % 7 - 3, 3.5, (plr.UserId * 5) % 5 - 2)
	end
	local pal = SKIN[plr.UserId % #SKIN + 1]
	local root = I.new(r, "Part")
	root.Name, root.Size, root.Transparency, root.CanCollide, root.CFrame = "HumanoidRootPart", create(2, 2, 1), 1, false, at
	root.Parent = m
	for _, l in LIMB do
		local p = I.new(r, "Part")
		p.Name, p.Size, p.Color, p.CanCollide = l[1], l[2], T.Color3.fromHex(pal[l[4]]), false
		p.CFrame = at * CF.new(l[3])
		p.Parent = m
	end
	m.PrimaryPart = root
	local h = I.new(r, "Humanoid")
	h.DisplayName = plr.DisplayName
	h.Parent = m
	I.new(r, "Animator").Parent = h
	m.Parent = r.workspace
	plr.Character = m
	S(plr).root = root
	I.event(plr, "CharacterAdded", m)
	sched.defer(r, function() I.event(plr, "CharacterAppearanceLoaded", m) end, nil)
end
local function pose(m, cf, ph, run, air)
	local sw = math.sin(ph) * run
	local R = {}
	for _, l in LIMB do
		local p = m:FindFirstChild(l[1])
		if p then
			local o = l[3]
			local a, piv = 0, nil
			local left = string.sub(l[1], 1, 4) == "Left"
			if string.find(l[1], "Arm") or string.find(l[1], "Hand") then a, piv = (if left then sw else -sw) * 0.9 + (if air then 2.6 else 0), create(o.x, 0.8, 0) elseif string.find(l[1], "Leg") or string.find(l[1], "Foot") then a, piv = (if left then -sw else sw) * 0.8 + (if air then (if left then 0.4 else -0.2) else 0), create(o.x, -0.95, 0) end
			local c = if piv then cf * CF.new(piv) * CF.Angles(a, 0, 0) * CF.new(o - piv) else cf * CF.new(o)
			S(p).p.CFrame = c
			I.mark(p, 2)
		end
	end
end
-- 클라이언트가 제 캐릭터를 움직인다 (기본 조작 스크립트 + 휴머노이드)
local function moveCharacter(r, dt)
	local m = r.char
	if not m or S(m).dead then return end
	local root = m:FindFirstChild("HumanoidRootPart")
	local h = m:FindFirstChildOfClass("Humanoid")
	if not root or not h then return end
	local hs = S(h)
	local q = r.body
	if not q or q.m ~= m then
		q = { m = m, v = create(0, 0, 0), ph = 0, face = CF.lookAlong(create(0, 0, 0), root.CFrame.LookVector), run = 0 }
		r.body = q
	end
	if S(root).vel then q.v = S(root).vel S(root).vel = nil q.air = true end
	local cam = r.workspace.CurrentCamera
	local f = 0
	local s = 0
	if not r.locked then
		if r.keys.W or r.keys.Up then f += 1 end
		if r.keys.S or r.keys.Down then f -= 1 end
		if r.keys.D or r.keys.Right then s += 1 end
		if r.keys.A or r.keys.Left then s -= 1 end
	end
	local look = cam.CFrame.LookVector
	look = create(look.x, 0, look.z)
	look = if mag(look) > 0.01 then vector.normalize(look) else create(0, 0, -1)
	local dir = look * f + vector.cross(look, create(0, 1, 0)) * s
	if hs.to then
		local d = hs.to - root.Position
		d = create(d.x, 0, d.z)
		if mag(d) < 1.2 then hs.to = nil I.event(h, "MoveToFinished", true) else dir = vector.normalize(d) end
	end
	if mag(dir) > 0.01 then dir = vector.normalize(dir) end
	hs.dir = dir
	if root.Anchored then return end
	local sp = h.WalkSpeed
	local hv = create(q.v.x, 0, q.v.z)
	hv += (dir * sp - hv) * math.min(1, dt * (if q.air then 4 else 12))
	local vy = q.v.y
	if (r.keys.Space or hs.jump) and not q.air and not r.locked then
		vy = if h.UseJumpPower then h.JumpPower else math.sqrt(2 * 196.2 * h.JumpHeight)
		q.air = true
		I.event(h, "StateChanged", Enum.HumanoidStateType.Running, Enum.HumanoidStateType.Jumping)
	end
	hs.jump = false
	vy -= r.workspace.Gravity * dt
	local p = root.CFrame.p + create(hv.x, vy, hv.z) * dt
	p = geo.push(r, p + create(0, -0.4, 0), 1.3, m) + create(0, 0.4, 0)
	local prm = T.RaycastParams.new()
	prm.FilterDescendantsInstances, prm.RespectCanCollide = { m }, true
	local hit, hp, hn = geo.ray(r, p + create(0, 1, 0), create(0, -5.4, 0), prm)
	local was = q.air
	if hit and p.y - hp.y < 3.02 and vy <= 0.1 or (hit and not q.air and p.y - hp.y < 3.9 and vy <= 0) then
		p = create(p.x, hp.y + 3, p.z)
		if was then I.event(h, "StateChanged", Enum.HumanoidStateType.Freefall, Enum.HumanoidStateType.Landed) end
		vy, q.air, q.floor = 0, false, hit
	else q.air = true end
	hs.air = q.air
	q.v = create(hv.x, vy, hv.z)
	S(root).vel2 = q.v
	if p.y < -80 then p, q.v = create(0, 12, 0), create(0, 0, 0) end
	if mag(dir) > 0.01 then q.face = q.face:Lerp(CF.lookAlong(create(0, 0, 0), dir), math.min(1, dt * 12)) end
	local sv = mag(hv)
	q.ph += sv * dt * 0.62
	q.run += ((if q.air then 0 else math.min(1, sv / 14)) - q.run) * math.min(1, dt * 10)
	local cf = q.face + p
	S(root).p.CFrame = cf
	I.mark(root, 2)
	pose(m, cf, q.ph, q.run, q.air)
	-- 서버와 다른 클라이언트로
	local sm = r.back[m]
	local ph, run, air = q.ph, q.run, q.air
	X.send(true, "chr" .. r.name, function()
		if S(sm).dead then return end
		local sr = sm:FindFirstChild("HumanoidRootPart")
		if not sr then return end
		if S(sr).p.Anchored then return end
		S(sr).p.CFrame = cf
		pose(sm, cf, ph, run, air)
		for _, o in clients do
			if o ~= r then X.send(true, "chr" .. r.name .. o.name, function()
				local om = o.map[sm]
				local x = om and not S(om).dead and om:FindFirstChild("HumanoidRootPart")
				if x then S(x).p.CFrame = cf I.mark(x, 2) pose(om, cf, ph, run, air) end
			end) end
		end
	end)
end
GETROOT = nil
I.GET.BasePart.AssemblyLinearVelocity = function(o, s) return s.vel or s.vel2 or create(0, 0, 0) end
local function defaultCamera(r, dt)
	local cam = r.workspace.CurrentCamera
	local sub = cam.CameraSubject
	if cam.CameraType ~= Enum.CameraType.Custom then return end
	local m = r.char
	local root = m and not S(m).dead and m:FindFirstChild("HumanoidRootPart")
	if not root then return end
	r.orbit = r.orbit or { yaw = nil, pitch = -0.28, d = 15 }
	local o = r.orbit
	if not o.yaw then local l = root.CFrame.LookVector o.yaw = math.atan2(-l.x, -l.z) end
	local f = root.CFrame.p + create(0, 1.5, 0)
	o.f = if o.f and mag(o.f - f) < 40 then o.f + (f - o.f) * math.min(1, dt * 18) else f
	local c = CF.Angles(0, o.yaw, 0) * CF.Angles(o.pitch, 0, 0)
	local prm = T.RaycastParams.new()
	prm.FilterDescendantsInstances = { m }
	local d = o.d
	local hit, _, _, l = geo.ray(r, o.f, c.b * d, prm)
	if hit and hit.Transparency < 0.5 then d = math.max(1, l - 0.6) end
	cam.CFrame = (c + o.f) * CF.new(0, 0, d)
	cam.Focus = CF.new(o.f)
end

-- ── 들어오고 나가기 ──
local ids = 0
local function join(name, opt)
	ids += 1
	local plr = I.raw(server, "Player", name)
	S(plr).p.UserId = 1000 + ids
	S(plr).p.DisplayName = opt.display or name
	S(plr).par = nil
	local r = newRealm("c" .. ids, false)
	r.view, r.device = opt.view or r.view, opt.device or "kbm"
	r.map, r.back = {}, {}
	r.idx = ids
	S(plr).client = r
	I.setParent(plr, server.game:GetService("Players"))
	flushServer()
	-- 처음 상태 통째로
	for _, svc in S(server.game).ch do
		if REPL[S(svc).c] then
			local c = r.game:GetService(S(svc).c)
			r.map[svc], r.back[c] = c, svc
		end
	end
	r.map[server.workspace.Terrain] = r.workspace.Terrain
	r.back[r.workspace.Terrain] = server.workspace.Terrain
	for _, svc in S(server.game).ch do
		if REPL[S(svc).c] then
			local c = r.map[svc]
			for k, v in S(svc).p do if k ~= "CurrentCamera" and k ~= "Terrain" then S(c).p[k] = v end end
			for _, q in S(svc).ch do copyTo(r, q, c) end
		end
	end
	local ts, tc = S(server.workspace.Terrain), S(r.workspace.Terrain)
	for k, v in ts.p do tc.p[k] = v end
	tc.x = ts.x
	for _, svc in S(server.game).ch do if REPL[S(svc).c] then fixRefs(r, svc) end end
	r.player = r.map[plr]
	local gui = I.raw(r, "PlayerGui")
	I.setParent(gui, r.player)
	local ps = I.raw(r, "PlayerScripts")
	I.setParent(ps, r.player)
	r.ready = true
	clients[ids] = r
	table.insert(X.log, { "join", name })
	I.event(server.game:GetService("Players"), "PlayerAdded", plr)
	sched.flush()
	local sps = r.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	if sps then
		for _, c in S(sps).ch do I.setParent(c:Clone(), ps) end
		local function src(a, b) for i, c in S(a).ch do S(S(b).ch[i]).src = S(c).src src(c, S(b).ch[i]) end end
		src(sps, ps)
		I.walk(ps, function(o) if S(o).c == "LocalScript" then runScript(r, o) end end)
	end
	if server.game:GetService("Players").CharacterAutoLoads then X.spawnCharacter(plr) end
	return ids
end
function X.leave(plr)
	local r = S(plr).client
	if not r or r.gone then return end
	r.gone = true
	clients[r.idx] = nil
	I.event(server.game:GetService("Players"), "PlayerRemoving", plr)
	sched.flush()
	if plr.Character then plr.Character:Destroy() end
	I.setParent(plr, nil)
end

-- ── 한 걸음 ──
local function step(dt)
	sched.now += dt
	X.pump()
	sched.timers()
	for _, r in clients do
		local binds = {}
		moveCharacter(r, dt)
		defaultCamera(r, dt)
		for _, b in r.binds do table.insert(binds, b) end
		table.sort(binds, function(a, b) return a.p < b.p end)
		local rs = r.game:GetService("RunService")
		for _, b in binds do sched.spawn(r, b.f, dt) end
		X.tweens(r, dt)
		I.event(rs, "PreRender", dt)
		I.event(rs, "RenderStepped", dt)
		sched.flush()
		I.event(rs, "PreAnimation", dt)
		I.event(rs, "PreSimulation", dt)
		I.event(rs, "Stepped", sched.now, dt)
		sched.flush()
		I.event(rs, "PostSimulation", dt)
		I.event(rs, "Heartbeat", dt)
		sched.flush()
	end
	X.tweens(server, dt)
	local rs = server.game:GetService("RunService")
	I.event(rs, "PreSimulation", dt)
	I.event(rs, "Stepped", sched.now, dt)
	I.event(rs, "PostSimulation", dt)
	I.event(rs, "Heartbeat", dt)
	sched.flush()
	flushServer()
end

-- ── 화면으로 보낼 것 ──
local OUT = { Workspace = true, Lighting = true, Players = true }
local function visible(r, o)
	local a = o
	while a do
		local p = S(a).par
		if p == r.game then return OUT[S(a).c] == true end
		a = p
	end
	return false
end
local function enc(v)
	local t = T.typeof(v)
	if t == "number" then return if v ~= v or math.abs(v) == math.huge then 1e9 else v elseif t == "string" or t == "boolean" then return v elseif t == "Vector3" then return { v.x, v.y, v.z } elseif t == "CFrame" then
		return { v.p.x, v.p.y, v.p.z, v.r.x, v.r.y, v.r.z, v.u.x, v.u.y, v.u.z, v.b.x, v.b.y, v.b.z }
	elseif t == "Color3" then return { v.r, v.g, v.b } elseif t == "EnumItem" then return v.Name elseif t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } elseif t == "UDim" then return { v.Scale, v.Offset } elseif t == "Vector2" then return { v.X, v.Y } elseif t == "NumberRange" then return { v.Min, v.Max } elseif t == "NumberSequence" then
		local o = {}
		for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value, k.Envelope }) end
		return o
	elseif t == "ColorSequence" then
		local o = {}
		for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value.r, k.Value.g, k.Value.b }) end
		return o
	elseif t == "Font" then return { v.Family, v.Weight.Name, v.Style.Name } elseif t == "Instance" then return { ref = S(v).id } elseif t == "Rect" then return { v.Min.X, v.Min.Y, v.Max.X, v.Max.Y } elseif t == "Content" then return v.Uri or "" end
	return nil
end
local SKIPC = { ModuleScript = true, LocalScript = true, Script = true, PlayerScripts = true, RemoteEvent = true }
local function frame(r, full)
	local out = { add = {}, set = {}, del = {}, mesh = {}, now = sched.now }
	r.known = if full then {} else r.known or {}
	r.meshRev = if full then {} else r.meshRev or {}
	local known = r.known
	local function props(o, s)
		local p = {}
		for k, v in s.p do
			if k ~= "Name" and not s.f.cb[k] then
				local e = enc(v)
				if e ~= nil then p[k] = e end
			end
		end
		if s.f.p.CFrame then
			for _, c in s.ch do if S(c).c == "SpecialMesh" then p["@sph"] = true end end
		end
		if s.x and s.x.mesh then
			p["@mesh"], p["@c"], p["@s"] = s.x.mesh, enc(s.x.c), enc(s.x.s)
			r.live = r.live or {}
			if s.x.live then r.live[s.x.mesh] = true end
			if not r.meshRev[s.x.mesh] then
				local m = X.meshes[s.x.mesh]
				local a, b = X.meshOut(m)
				r.meshRev[s.x.mesh] = m.rev
				table.insert(out.mesh, { s.x.mesh, a, b })
			end
		elseif s.x and s.c == "Terrain" then
			local c = {}
			for k, v in s.x do c[k] = enc(v) end
			p["@colors"] = c
		end
		if s.emit then p["@emit"] = s.emit s.emit = nil end
		if s.clear then p["@clear"] = true s.clear = nil end
		return p
	end
	local function add(o)
		local s = S(o)
		if SKIPC[s.c] then return end
		if not known[o] then
			known[o] = s.id
			table.insert(out.add, { s.id, s.c, if s.par then S(s.par).id else 0, o.Name, props(o, s) })
		end
		for _, c in s.ch do add(c) end
	end
	if full then
		r.dirty = {}
		for _, c in S(r.game).ch do if OUT[S(c).c] then add(c) end end
	else
		local d = r.dirty
		r.dirty = {}
		local l = {}
		for o, b in d do table.insert(l, { o, b }) end
		table.sort(l, function(a, b) return S(a[1]).id < S(b[1]).id end)
		for _, q in l do
			local o, b = q[1], q[2]
			local s = S(o)
			if s.dead or (bit32.band(b, 4) ~= 0 and not visible(r, o)) then
				if known[o] then
					table.insert(out.del, known[o])
					I.walk(o, function(c) known[c] = nil end)
				end
			elseif known[o] then
				table.insert(out.set, { s.id, props(o, s), if bit32.band(b, 4) ~= 0 then S(s.par).id else nil })
			elseif visible(r, o) then add(o) end
		end
		for o, v in known do if S(o).dead then known[o] = nil end end
	end
	for k in r.live or {} do
		local m = X.meshes[k]
		if r.meshRev[k] ~= m.rev then
			r.meshRev[k] = m.rev
			local a, b = X.meshOut(m)
			table.insert(out.mesh, { k, a, b })
		end
	end
	out.sky = S(r.game:GetService("Lighting")).id
	out.gui = S(r.player:FindFirstChildOfClass("PlayerGui")).id
	out.cam = S(r.workspace.CurrentCamera).id
	return out
end

-- ── 입력 흉내 ──
local function input(r, q)
	local uis = r.game:GetService("UserInputService")
	local o = I.raw(r, "InputObject")
	local ty = q.type or (if q.key and string.match(q.key, "^Mouse") then q.key elseif q.key and (string.match(q.key, "^Button") or string.match(q.key, "^DPad")) then "Gamepad1" else "Keyboard")
	local st = if q.move then "Change" elseif q.down then "Begin" else "End"
	S(o).p = { UserInputType = Enum.UserInputType[ty], UserInputState = Enum.UserInputState[st], KeyCode = if ty == "Keyboard" or ty == "Gamepad1" then Enum.KeyCode[q.key] else Enum.KeyCode.None, Position = create(q.x or 0, q.y or 0, q.z or 0), Delta = create(q.dx or 0, q.dy or 0, 0) }
	r.lastInput = Enum.UserInputType[ty]
	if q.x then r.mouse = T.Vector2.new(q.x, q.y) end
	if ty == "Touch" then -- 손가락마다 같은 InputObject 를 쓴다
		r.touch = r.touch or {}
		local id = q.id or 1
		if st == "Begin" then r.touch[id] = o else
			local old = r.touch[id]
			if old then S(old).p = S(o).p o = old end
			if st == "End" then r.touch[id] = nil end
		end
	end
	if q.key and not q.move then r.keys[q.key] = q.down or nil end
	if q.key and string.match(q.key, "^Thumbstick") then
		r.sticks = r.sticks or {}
		r.sticks[q.key] = create(q.x, q.y, 0)
	end
	local eaten = q.eaten or false
	if q.key and not q.move then
		local best
		for n, a in r.actions do
			for _, k in a.k do if k.Name == q.key and (not best or (a.pr or 0) > (best.a.pr or 0)) then best = { n = n, a = a } end end
		end
		if best then sched.spawn(r, function() best.a.f(best.n, Enum.UserInputState[st], o) end) eaten = true end
	end
	I.event(uis, if st == "Begin" then "InputBegan" elseif st == "End" then "InputEnded" else "InputChanged", o, eaten)
	if st == "Begin" and q.key == "Space" then I.event(uis, "JumpRequest") end
	if st == "Begin" and q.key and not eaten then -- 가까운 안내 하나만 눌린다
		local me = r.game:GetService("Players").LocalPlayer
		local h = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local best, bd
		if h then
			I.walk(r.game, function(p)
				if p.ClassName ~= "ProximityPrompt" or not p.Enabled or p.KeyboardKeyCode.Name ~= q.key or not p.Parent:IsA("BasePart") then return end
				local d = (p.Parent.Position - h.Position).Magnitude
				if d <= p.MaxActivationDistance and (not bd or d < bd) then best, bd = p, d end
			end)
		end
		if best then I.event(best, "Triggered", me) end
	end
	return o
end
local function find(r, id)
	local f
	I.walk(r.game, function(o) if S(o).id == id then f = o end end)
	return f
end

-- ── 명령 ──
local C = {}
function C.start(q)
	proj = host.unjson(host.read(q.project or "default.project.json"))
	X.studio, X.noMesh = q.studio or false, q.noMesh or false
	for k, v in q.net or {} do X.net[k] = v end
	if q.disk then for k, v in q.disk do X.disk[k] = v end end
	server = newRealm("server", true)
	addNode(server, nil, "game", proj.tree)
	I.walk(server.workspace, function(o) if S(o).f.isa.BasePart and S(o).c ~= "Terrain" then geo.update(server, o) end end)
	I.walk(server.game, function(o) for t in S(o).tags or {} do server.tagEvent(o, t, true) end end)
	hookServer(server)
	server.dirty = {}
	I.walk(server.game:GetService("ServerScriptService"), function(o) if S(o).c == "Script" then runScript(server, o) end end)
	return { count = server.count }
end
function C.join(q) return { id = join(q.name, q) } end
function C.leave(q) X.leave(clients[q.c].back[clients[q.c].player]) return {} end
function C.step(q)
	local t0 = host.now()
	for _ = 1, q.n or 1 do step(q.dt or 1 / 60) end
	return { now = sched.now, ms = (host.now() - t0) * 1000, err = sched.errors }
end
function C.frame(q) return frame(clients[q.c], q.full) end
function C.input(q)
	local r = clients[q.c]
	input(r, q)
	sched.flush()
	return {}
end
function C.gui(q) -- 버튼 누르기 등
	local r = clients[q.c]
	local o = find(r, q.id) or error("gui: 없는 번호")
	if q.ev == "Activated" then
		local i = I.raw(r, "InputObject")
		S(i).p = { UserInputType = Enum.UserInputType[if r.device == "touch" then "Touch" else "MouseButton1"], UserInputState = Enum.UserInputState.End, KeyCode = Enum.KeyCode.None }
		I.event(o, "MouseButton1Down", 0, 0)
		I.event(o, "Activated", i, 1)
		I.event(o, "MouseButton1Click")
		I.event(o, "MouseButton1Up", 0, 0)
	else
		local i
		if q.x then i = input(r, { type = q.type or "Touch", down = q.ev == "InputBegan", move = q.ev == "InputChanged", x = q.x, y = q.y, id = q.tid, eaten = true }) end
		I.event(o, q.ev, i)
	end
	sched.flush()
	return {}
end
function C.eval(q) -- 시험용: 한쪽에서 코드 실행
	local r = if q.c == 0 or not q.c then server else clients[q.c]
	local scr = r.game:GetService("ReplicatedStorage")
	local f = host.load(q.code, "eval", env(r, scr))
	local out
	local ok = true
	sched.spawn(r, function() out = f() end)
	sched.flush()
	return { v = out }
end
function C.orbit(q) local r = clients[q.c] r.orbit = r.orbit or { yaw = 0, pitch = -0.28, d = 15 } for k, v in q do if k == "yaw" or k == "pitch" or k == "d" then r.orbit[k] = v end end return {} end
function C.log(q) local l = X.log if q.clear then X.log = l end local out = table.clone(l) table.clear(l) return { log = out, err = sched.errors, net = X.net } end
function C.net(q) for k, v in q.set do X.net[k] = v end return {} end
function C.disk() return X.disk end
function C.terrain(q) local a, b = host.terrain.mesh(q.path, q.x0, q.y0, q.z0, q.x1, q.y1, q.z1) return { a, b, rev = host.terrain.rev() } end
function C.trev() return { rev = host.terrain.rev() } end
function C.stat() return { now = sched.now, parts = server.count, mem = host.mem(), errs = #sched.errors } end
function C.run(q) -- 굽기 같은 도구 스크립트를 서버 쪽 환경에서
	server = server or newRealm("tool", true)
	local e = env(server, server.game:GetService("ServerScriptService"))
	rawset(e, "host", host)
	rawset(e, "emu", { I = I, T = T, X = X, S = S, addFile = addFile, realm = server, sched = sched, step = step })
	rawset(e, "args", q.args)
	local out
	sched.spawn(server, function() out = host.load(host.read(q.file), q.file, e)() end)
	for _ = 1, 20000 do
		sched.flush()
		if #sched.waits == 0 and #sched.deferred == 0 then break end
		sched.now += 1 / 60
		sched.timers()
	end
	return { v = out, err = sched.errors }
end
return function(line)
	local q = host.unjson(line)
	local f = C[q.op] or error("모르는 명령 " .. tostring(q.op))
	local r = f(q)
	return host.json(r or {})
end
