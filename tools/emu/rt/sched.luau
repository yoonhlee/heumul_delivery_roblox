--!nonstrict
-- 가상 시계와 실 스케줄러. 시간은 host 시계가 아니라 step 명령으로만 흐른다.
local S: any = { now = 0, waits = {}, deferred = {}, errors = {} }
local home = setmetatable({}, { __mode = "k" }) -- 실 → 서버/클라이언트
S.home = home
function S.report(realm, th, e)
	local msg = `[{realm and realm.name or "?"}] {tostring(e)}\n{if type(th) == "thread" then debug.traceback(th) else ""}`
	table.insert(S.errors, msg)
	host.log(msg)
end
local function run(realm, th, ...)
	if coroutine.status(th) ~= "suspended" then return end
	home[th] = realm
	local prev = S.realm
	S.realm = realm
	local ok, e = coroutine.resume(th, ...)
	S.realm = prev
	if not ok then S.report(realm, th, e) end
end
S.resume = run
local function toThread(f) return if type(f) == "thread" then f else coroutine.create(f) end
function S.spawn(realm, f, ...)
	local th = toThread(f)
	run(realm, th, ...)
	return th
end
-- conn 이 있으면 부르기 직전에 아직 이어져 있는지 본다
function S.defer(realm, f, conn, ...)
	local th = toThread(f)
	table.insert(S.deferred, { r = realm, th = th, c = conn, a = table.pack(...) })
	return th
end
function S.flush()
	local guard = 0
	while #S.deferred > 0 do
		local q = S.deferred
		S.deferred = {}
		for _, d in q do
			if not d.dead and (not d.c or d.c._on) then run(d.r, d.th, table.unpack(d.a, 1, d.a.n)) end
		end
		guard += 1
		if guard > 200 then error("이벤트가 끝없이 꼬리를 문다") end
	end
end
function S.wait(realm, t)
	local th = coroutine.running()
	table.insert(S.waits, { r = realm, th = th, t = S.now + (t or 0), from = S.now })
	return coroutine.yield()
end
function S.delay(realm, t, f, ...)
	local th = toThread(f)
	table.insert(S.waits, { r = realm, th = th, t = S.now + (t or 0), from = S.now, a = table.pack(...) })
	return th
end
function S.cancel(th)
	for _, l in { S.waits, S.deferred } do
		for i = #l, 1, -1 do
			if l[i].th == th then
				l[i].dead = true
				if l == S.waits then table.remove(l, i) end
			end
		end
	end
	if coroutine.status(th) == "suspended" then pcall(coroutine.close, th) end
end
function S.timers() -- 때가 된 실을 깨운다
	local due, keep = {}, {}
	for _, w in S.waits do table.insert(if w.t <= S.now + 1e-9 then due else keep, w) end
	S.waits = keep
	table.sort(due, function(a, b) return a.t < b.t end)
	for _, w in due do
		if w.a then run(w.r, w.th, table.unpack(w.a, 1, w.a.n)) else run(w.r, w.th, S.now - w.from) end
		S.flush()
	end
end
function S.lib(realm)
	return {
		wait = function(t) return S.wait(realm, t) end,
		spawn = function(f, ...) return S.spawn(realm, f, ...) end,
		defer = function(f, ...) return S.defer(realm, f, nil, ...) end,
		delay = function(t, f, ...) return S.delay(realm, t, f, ...) end,
		cancel = S.cancel,
		synchronize = function() end,
		desynchronize = function() end,
	}
end
return S
