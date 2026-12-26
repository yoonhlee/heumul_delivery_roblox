--!nonstrict
-- 인스턴스 나무 흉내: 이름·속성·메서드·이벤트를 api.json(공식 문서에서 뽑은 것)과 대조해서 없는 것을 쓰면 오류를 낸다.
return function(T, api, sched)
	local I: any = {}
	local typeOf, want = T.typeof, T.want
	local IM: any = {}
	T.TYPE[IM] = "Instance"
	local classes = api.classes
	local info = {} -- 클래스마다 물려받은 것까지 펼친 표
	local M, DEF, SET, GET = {}, {}, {}, {} -- 메서드, 기본값, 쓰기 훅, 읽기 훅 (클래스별)
	I.M, I.DEF, I.SET, I.GET, I.IM = M, DEF, SET, GET, IM
	local nextId = 0

	local function classInfo(c)
		local f = info[c]
		if f then return f end
		local a = classes[c]
		if not a then error(`모르는 클래스 {c}`, 3) end
		f = { name = c, p = {}, m = {}, e = {}, cb = {}, isa = { [c] = true }, tags = a.tags or {} }
		local up = a.inherits
		if type(up) == "table" then up = up[1] end
		if up and up ~= "Object" and classes[up] then
			local g = classInfo(up)
			for _, k in { "p", "m", "e", "cb", "isa" } do
				for n, v in g[k] do f[k][n] = v end
			end
			f.up = g
		elseif up == "Object" then
			f.isa.Object = true
			local o = classes.Object
			for n, v in o.p do f.p[n] = v end
			for n, v in o.m do f.m[n] = v end
			for n, v in o.e do f.e[n] = v end
		end
		for n, v in a.p do f.p[n] = v end
		for n, v in a.m do f.m[n] = v end
		for n, v in a.e do f.e[n] = v end
		for _, n in a.c do f.cb[n] = true end
		info[c] = f
		return f
	end
	I.classInfo = classInfo
	local function hook(tbl, f, k)
		while f do
			local t = tbl[f.name]
			if t and t[k] ~= nil then return t[k] end
			f = f.up
		end
		return nil
	end

	-- ── 신호 ──
	local SM: any, CM: any = {}, {}
	T.TYPE[SM], T.TYPE[CM] = "RBXScriptSignal", "RBXScriptConnection"
	CM.__index = function(s, k)
		if k == "Connected" then return s._on end
		if k == "Disconnect" then return function(q) q._on = false end end
		error(`{k} is not a valid member of RBXScriptConnection`, 2)
	end
	local sigm = {}
	SM.__index = function(_, k)
		local m = sigm[k]
		if m then return m end
		error(`{tostring(k)} is not a valid member of RBXScriptSignal`, 2)
	end
	function I.signal(realm, name) return setmetatable({ _c = {}, _r = realm, _n = name }, SM) end
	function sigm.Connect(s, f)
		if type(f) ~= "function" then error("Attempt to connect failed: Passed value is not a function", 2) end
		local c = setmetatable({ _on = true, _f = f }, CM)
		table.insert(s._c, c)
		return c
	end
	sigm.ConnectParallel = sigm.Connect
	function sigm.Once(s, f)
		local c
		c = sigm.Connect(s, function(...)
			c._on = false
			f(...)
		end)
		return c
	end
	function sigm.Wait(s)
		local th = coroutine.running()
		sigm.Once(s, function(...) sched.resume(s._r, th, ...) end)
		return coroutine.yield()
	end
	local function fire(s, ...) -- 이벤트는 바로 부르지 않고 미뤘다가 부른다 (SignalBehavior = Deferred)
		local c = s._c
		local n = 0
		for i = 1, #c do
			local q = c[i]
			if q._on then
				n += 1
				c[n] = q
				sched.defer(s._r, q._f, q, ...)
			end
		end
		for i = #c, n + 1, -1 do c[i] = nil end
	end
	I.fire = fire
	function I.event(o, name, ...)
		local s = rawget(o, "_").ev[name]
		if s then fire(s, ...) end
	end

	-- ── 값 검사 ──
	local NUM = { float = true, int = true, double = true, int64 = true, number = true }
	local function check(v, t, what)
		if NUM[t] then
			if type(v) ~= "number" then error(`{what}: 숫자여야 하는데 {typeOf(v)}`, 4) end
			if v ~= v then error(`{what}: NaN`, 4) end
			return
		end
		local q = typeOf(v)
		if t == "boolean" or t == "string" then
			if q ~= t and not (t == "string" and q == "number") then error(`{what}: {t} 이어야 하는데 {q}`, 4) end
			return
		end
		if t == "ContentId" then if q ~= "string" then error(`{what}: ContentId 문자열이어야 하는데 {q}`, 4) end return end
		local data = string.sub(t, 1, 9) == "Datatype."
		t = string.gsub(string.gsub(t, "^Datatype%.", ""), "^Enum%.", "")
		if T.enums[t] and not data then
			if q ~= "EnumItem" or v.EnumType ~= T.enums[t] then error(`{what}: Enum.{t} 이어야 하는데 {tostring(v)}`, 4) end
			return
		end
		if classes[t] then
			if v ~= nil and (q ~= "Instance" or not rawget(v, "_").f.isa[t]) then error(`{what}: {t} 이어야 하는데 {q}`, 4) end
			return
		end
		if t == "Object" then return end
		if q ~= t then error(`{what}: {t} 이어야 하는데 {q}`, 4) end
	end
	local ZERO: any = { boolean = false, string = "", ContentId = "", float = 0, int = 0, double = 0, int64 = 0 }
	local function default(f, k, t)
		local d = hook(DEF, f, k)
		if d ~= nil then return d end
		d = ZERO[t]
		if d ~= nil then return d end
		t = string.gsub(string.gsub(t, "^Datatype%.", ""), "^Enum%.", "")
		if t == "Vector3" then return T.Vector3.zero elseif t == "Vector2" then return T.Vector2.zero elseif t == "Color3" then return T.Color3.new(1, 1, 1) elseif t == "CFrame" then return T.CFrame.identity elseif t == "UDim2" then return T.UDim2.new() elseif t == "UDim" then return T.UDim.new() elseif t == "Content" then return T.Content.none end
		if classes[t] or t == "Object" then return nil end
		if T.enums[t] then
			local lo
			for _, e in T.enums[t]:GetEnumItems() do
				if not lo or e.Value < lo.Value then lo = e end
			end
			return lo
		end
		error(`{f.name}.{k} 의 기본값을 에뮬레이터가 모른다 ({t})`, 4)
	end

	-- ── 나무 ──
	local function mark(s, bit)
		local r = s.r
		if r.dirty then r.dirty[s.o] = bit32.bor(r.dirty[s.o] or 0, bit) end
	end
	I.mark = function(o, bit) mark(rawget(o, "_"), bit or 2) end
	local function walk(o, f)
		f(o)
		for _, c in rawget(o, "_").ch do walk(c, f) end
	end
	I.walk = walk
	local function under(a, b)
		while a do
			if a == b then return true end
			a = rawget(a, "_").par
		end
		return false
	end
	I.under = under
	local function changed(o, k)
		local s = rawget(o, "_")
		local p = s.pc and s.pc[k]
		if p then fire(p) end
		if s.ev.Changed then fire(s.ev.Changed, k) end
		if s.r.onChange and not s.quiet then s.r.onChange(o, k) end
	end
	I.changed = changed
	local function setParent(o, par)
		local s = rawget(o, "_")
		if s.dead and par ~= nil then error(`The Parent property of {s.p.Name or s.c} is locked`, 3) end
		if s.par == par then return end
		if par and under(par, o) then error(`Attempt to set parent of {o.Name} would result in circular reference`, 3) end
		local old = s.par
		if old then
			local ch = rawget(old, "_").ch
			table.remove(ch, table.find(ch, o))
		end
		s.par = par
		if par then table.insert(rawget(par, "_").ch, o) end
		s.r.tree = (s.r.tree or 0) + 1
		mark(s, 4)
		if old then
			I.event(old, "ChildRemoved", o)
			local a = old
			while a do
				local e = rawget(a, "_").ev.DescendantRemoving
				if e then walk(o, function(d) fire(e, d) end) end
				a = rawget(a, "_").par
			end
		end
		if par then
			I.event(par, "ChildAdded", o)
			local a = par
			while a do
				local e = rawget(a, "_").ev.DescendantAdded
				if e then walk(o, function(d) fire(e, d) end) end
				a = rawget(a, "_").par
			end
		end
		walk(o, function(d) I.event(d, "AncestryChanged", o, par) end)
		if s.r.tags then
			walk(o, function(d)
				local t = rawget(d, "_").tags
				if t then for tag in t do s.r.tagEvent(d, tag, par ~= nil and under(o, s.r.game)) end end
			end)
		end
		changed(o, "Parent")
	end
	I.setParent = setParent

	function I.raw(realm, c, name)
		local f = classInfo(c)
		nextId += 1
		local o = setmetatable({}, IM)
		rawset(o, "_", { o = o, c = c, f = f, p = {}, ch = {}, ev = {}, r = realm, id = nextId })
		if name then rawget(o, "_").p.Name = name end
		realm.count = (realm.count or 0) + 1
		return o
	end
	local BAN = { MeshPart = false }
	function I.new(realm, c, parent)
		local f = classInfo(c)
		for _, t in f.tags do
			if t == "NotCreatable" or t == "Service" then error(`Unable to create an Instance of type "{c}"`, 3) end
		end
		local o = I.raw(realm, c)
		local init = hook(SET, f, "init")
		if init then init(o, rawget(o, "_")) end
		if parent then setParent(o, parent) end
		return o
	end

	IM.__index = function(o, k)
		local s = rawget(o, "_")
		local f = s.f
		if k == "Parent" then return s.par end
		if k == "ClassName" then return s.c end
		if k == "Name" then return s.p.Name or s.c end
		local a = f.p[k]
		if a then
			local g = hook(GET, f, k)
			if g then return g(o, s) end
			local v = s.p[k]
			if v ~= nil then return v end
			if a[4] == 1 then error(`{f.name}.{k}: 스크립트에서 읽을 수 없는 속성`, 2) end
			return default(f, k, a[1])
		end
		local m = hook(M, f, k)
		if m then
			if not f.m[k] and not f.cb[k] then error(`{k} 는 {f.name} 의 메서드가 아니다 (api.json)`, 2) end
			return m
		end
		if f.e[k] ~= nil then
			local e = s.ev[k]
			if not e then
				e = I.signal(s.r, k)
				s.ev[k] = e
			end
			return e
		end
		for _, c in s.ch do
			if c.Name == k then return c end
		end
		if f.m[k] then error(`{f.name}:{k}() 는 에뮬레이터에 아직 없다`, 2) end
		error(`{tostring(k)} is not a valid member of {f.name} "{I.full(o)}"`, 2)
	end
	IM.__newindex = function(o, k, v)
		local s = rawget(o, "_")
		local f = s.f
		if k == "Parent" then
			if v ~= nil and typeOf(v) ~= "Instance" then error(`Parent: Instance 여야 하는데 {typeOf(v)}`, 2) end
			if v and rawget(v, "_").r ~= s.r then error("다른 쪽(서버/클라이언트) 인스턴스를 부모로 삼았다", 2) end
			return setParent(o, v)
		end
		if f.cb[k] then
			s.p[k] = v
			return
		end
		local a = f.p[k]
		if not a then error(`{tostring(k)} is not a valid member of {f.name} "{I.full(o)}"`, 2) end
		if a[2] == 1 then error(`{f.name}.{k} 는 읽기 전용`, 2) end
		if a[3] == 1 then error(`{f.name}.{k} 는 스크립트에서 쓸 수 없다`, 2) end
		check(v, a[1], `{f.name}.{k}`)
		local h = hook(SET, f, k)
		if h then
			local r = h(o, s, v)
			if r ~= nil then v = r else return end
		end
		if s.p[k] == v and v ~= nil then return end
		s.p[k] = v
		mark(s, 2)
		changed(o, k)
	end
	IM.__tostring = function(o) return o.Name end
	function I.full(o)
		local n = o.Name
		local p = rawget(o, "_").par
		while p and rawget(p, "_").c ~= "DataModel" do
			n = p.Name .. "." .. n
			p = rawget(p, "_").par
		end
		return n
	end

	-- ── 누구나 갖는 메서드 ──
	local m: any = {}
	M.Instance = m
	M.Object = m
	function m.IsA(o, c) classInfo(c) return rawget(o, "_").f.isa[c] == true end
	function m.GetChildren(o) return table.clone(rawget(o, "_").ch) end
	function m.GetDescendants(o)
		local out = {}
		local function go(q)
			for _, c in rawget(q, "_").ch do
				table.insert(out, c)
				go(c)
			end
		end
		go(o)
		return out
	end
	function m.FindFirstChild(o, n, rec)
		for _, c in rawget(o, "_").ch do
			if c.Name == n then return c end
		end
		if rec then
			for _, c in rawget(o, "_").ch do
				local r = m.FindFirstChild(c, n, true)
				if r then return r end
			end
		end
		return nil
	end
	function m.FindFirstChildOfClass(o, n)
		classInfo(n)
		for _, c in rawget(o, "_").ch do
			if rawget(c, "_").c == n then return c end
		end
		return nil
	end
	function m.FindFirstChildWhichIsA(o, n, rec)
		classInfo(n)
		for _, c in if rec then m.GetDescendants(o) else rawget(o, "_").ch do
			if rawget(c, "_").f.isa[n] then return c end
		end
		return nil
	end
	function m.FindFirstAncestor(o, n)
		local p = rawget(o, "_").par
		while p do
			if p.Name == n then return p end
			p = rawget(p, "_").par
		end
		return nil
	end
	function m.FindFirstAncestorOfClass(o, n)
		local p = rawget(o, "_").par
		while p do
			if rawget(p, "_").c == n then return p end
			p = rawget(p, "_").par
		end
		return nil
	end
	function m.FindFirstAncestorWhichIsA(o, n)
		local p = rawget(o, "_").par
		while p do
			if rawget(p, "_").f.isa[n] then return p end
			p = rawget(p, "_").par
		end
		return nil
	end
	function m.WaitForChild(o, n, t)
		local s = rawget(o, "_")
		local t0 = sched.now
		while true do
			local c = m.FindFirstChild(o, n)
			if c then return c end
			if t and sched.now - t0 > t then return nil end
			if not t and sched.now - t0 > 20 then error(`Infinite yield possible on '{I.full(o)}:WaitForChild("{n}")'`, 2) end
			sched.wait(s.r, 0)
		end
	end
	function m.IsDescendantOf(o, p) return o ~= p and under(o, p) end
	function m.IsAncestorOf(o, p) return o ~= p and under(p, o) end
	function m.GetFullName(o) return I.full(o) end
	function m.Destroy(o)
		local s = rawget(o, "_")
		if s.dead then return end
		I.event(o, "Destroying")
		setParent(o, nil)
		walk(o, function(d)
			local q = rawget(d, "_")
			q.dead = true
			for _, e in q.ev do for _, c in e._c do if q ~= s then c._on = false end end end
			for _, e in q.pc or {} do for _, c in e._c do c._on = false end end
			if q.r.dirty then q.r.dirty[d] = 8 end
		end)
	end
	m.Remove = nil
	function m.ClearAllChildren(o) for _, c in table.clone(rawget(o, "_").ch) do m.Destroy(c) end end
	function m.Clone(o)
		if o.Archivable == false then return nil end
		local map = {}
		local function copy(q)
			local s = rawget(q, "_")
			local n = I.raw(s.r, s.c)
			local d = rawget(n, "_")
			for k, v in s.p do
				if not s.f.cb[k] then d.p[k] = v end
			end
			if s.at then d.at = table.clone(s.at) end
			if s.tags then d.tags = table.clone(s.tags) end
			d.x = s.x
			map[q] = n
			for _, c in s.ch do
				if c.Archivable ~= false then
					local k = copy(c)
					rawget(k, "_").par = n
					table.insert(d.ch, k)
				end
			end
			return n
		end
		local n = copy(o)
		for _, d in map do -- 안쪽을 가리키던 참조를 새것으로
			local p = rawget(d, "_").p
			for k, v in p do
				if typeOf(v) == "Instance" and map[v] then p[k] = map[v] end
			end
		end
		return n
	end
	function m.GetPropertyChangedSignal(o, k)
		local s = rawget(o, "_")
		if not s.f.p[k] then error(`{k} is not a valid property name.`, 2) end
		s.pc = s.pc or {}
		local e = s.pc[k]
		if not e then
			e = I.signal(s.r, k)
			s.pc[k] = e
		end
		return e
	end
	function m.SetAttribute(o, k, v)
		local s = rawget(o, "_")
		local t = typeOf(v)
		if t == "table" or t == "Instance" or t == "function" then error(`{t} is not a supported attribute type`, 2) end
		if not string.match(k, "^[%w_]+$") then error("속성 이름에는 영문·숫자·_ 만: " .. k, 2) end
		s.at = s.at or {}
		if s.at[k] == v then return end
		s.at[k] = v
		if s.ac and s.ac[k] then fire(s.ac[k]) end
		I.event(o, "AttributeChanged", k)
		if s.r.onAttr then s.r.onAttr(o, k) end
	end
	function m.GetAttribute(o, k) local a = rawget(o, "_").at return if a then a[k] else nil end
	function m.GetAttributes(o) return table.clone(rawget(o, "_").at or {}) end
	function m.GetAttributeChangedSignal(o, k)
		local s = rawget(o, "_")
		s.ac = s.ac or {}
		s.ac[k] = s.ac[k] or I.signal(s.r, k)
		return s.ac[k]
	end
	function m.AddTag(o, t)
		local s = rawget(o, "_")
		s.tags = s.tags or {}
		if s.tags[t] then return end
		s.tags[t] = true
		if s.r.tagEvent then s.r.tagEvent(o, t, under(o, s.r.game)) end
		if s.r.onAttr then s.r.onAttr(o, nil) end
	end
	function m.RemoveTag(o, t) local s = rawget(o, "_") if s.tags then s.tags[t] = nil end if s.r.tagEvent then s.r.tagEvent(o, t, false) end end
	function m.HasTag(o, t) local s = rawget(o, "_") return s.tags ~= nil and s.tags[t] == true end
	function m.GetTags(o) local r = {} for t in rawget(o, "_").tags or {} do table.insert(r, t) end return r end
	function m.QueryDescendants() error("QueryDescendants 는 아직 없다") end
	return I
end
