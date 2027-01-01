--!nonstrict
-- 소리 담당. 효과음 한 장·음악 한 장에서 필요한 토막만 틀고, 물리에서 온 사건을 소리로 옮긴다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SoundService, Content = game:GetService("SoundService"), game:GetService("ContentProvider")
local IDS, SHEET = require(Shared.SoundIds), require(Shared.SoundSheet)
local W = require(script.Parent.view.W)
local clamp, rnd, V3 = math.clamp, math.random, Vector3.new
local function R(a, b) return a + (b - a) * rnd() end
local Audio = { muted = false, log = nil }

local FILE = { IDS.SFX, IDS.MUSIC }
-- 번호가 비었을 때 대신 쓰는, 로블록스에 들어 있는 소리: { 이름, 빠르기, 크기 }
local BASE = "rbxasset://sounds/"
local STEP, JUMP, LAND, SPLASH, OUCH, PING, SNAP, CLICK, SWING = "action_footsteps_plastic.mp3", "action_jump.mp3", "action_jump_land.mp3", "impact_water.mp3", "uuhhh.mp3", "electronicpingshort.wav", "snap.mp3", "clickfast.wav", "swordslash.wav"
local STAND = {
	jump = { JUMP, 1.2, 0.5 }, land = { LAND, 1, 0.8 }, grab = { SNAP, 1.3, 0.5 }, pop = { SNAP, 0.8, 0.9 }, ui = { CLICK, 1.2, 0.6 }, boing = { JUMP, 1.8, 0.8 }, respawn = { PING, 1.4, 0.5 }, gold = { PING, 1.8, 0.7 },
	stamp0 = { LAND, 0.8, 1 }, stamp1 = { LAND, 0.75, 1 }, stamp2 = { LAND, 0.65, 1 }, pad0 = { PING, 0.8, 0.5 }, pad1 = { PING, 1, 0.5 }, pad2 = { PING, 1.25, 0.6 }, doorbell = { PING, 1.1, 0.7 }, bell = { PING, 1.6, 0.5 }, rescue = { PING, 1.5, 0.5 },
	splash = { SPLASH, 1, 1 }, scream0 = { OUCH, 1.2, 0.8 }, scream1 = { OUCH, 0.95, 0.8 }, oof0 = { OUCH, 1.5, 0.6 }, oof1 = { OUCH, 1.2, 0.6 }, whoosh = { SWING, 0.8, 0.6 }, swinghit = { LAND, 0.6, 1 }, crack = { SNAP, 1.6, 1 }, shatter = { SNAP, 0.6, 1 }, hit_porc = { SNAP, 1.5, 0.6 }, hit_glass = { SNAP, 1.9, 0.6 }, hit_metal = { LAND, 1.4, 0.8 }, hit_soft = { LAND, 0.8, 0.6 }, hit_wet = { LAND, 1.2, 0.6 },
	bonk = { LAND, 1.5, 0.9 }, splat = { LAND, 1.1, 0.7 }, flat = { LAND, 0.5, 1 }, unflat = { JUMP, 2, 0.7 }, flop = { LAND, 1.3, 0.6 }, step0 = { STEP, 1, 0.3 }, step1 = { STEP, 1.05, 0.3 }, step2 = { STEP, 0.95, 0.3 }, step3 = { STEP, 1.1, 0.3 },
	r_dive = { SWING, 1.15, 0.6 }, r_knock = { LAND, 0.85, 1 }, r_squeak = { JUMP, 2.2, 0.7 }, r_door = { LAND, 0.55, 1 }, r_steal = { SNAP, 1.8, 0.8 }, r_dispense = { PING, 1.35, 0.6 }, r_count = { PING, 0.75, 0.9 }, r_go = { PING, 1.5, 1 }, r_whistle = { PING, 2, 0.7 }, r_pass = { PING, 1.7, 0.7 }, r_three = { PING, 1.9, 0.6 }, r_out = { PING, 0.5, 0.8 }, r_launch = { SWING, 0.6, 0.5 }, r_boom = { LAND, 0.4, 1 }, fanfare = { PING, 1.25, 0.8 },
}
-- 물건마다 떨어질 때 나는 소리 { 이름, 높이 }
local HIT = {
	giraffe = { "hit_soft", 1 }, cake = { "hit_soft", 1.1 }, sloth = { "hit_soft", 0.9 }, fridge = { "hit_metal", 0.9 }, fish = { "hit_wet", 1 }, glass = { "hit_glass", 1 }, duck = { "r_squeak", 1.5 }, cactus = { "hit_soft", 1.2 }, piano = { "hit_metal", 0.7 }, snowman = { "hit_soft", 1.25 },
	octopus = { "hit_wet", 0.85 }, rocket = { "hit_metal", 1.25 }, guitar = { "hit_porc", 0.7 }, tv = { "hit_metal", 1.1 }, melon = { "hit_porc", 0.6 }, teapot = { "hit_metal", 1.5 }, bear = { "hit_soft", 0.95 }, jar = { "hit_porc", 0.8 }, icecream = { "hit_wet", 1.2 }, robot = { "hit_metal", 1.35 },
}
-- 장면마다 [음악 크기, 높은 소리를 얼마나 거둘지(dB), 관중, 바다]
local MOOD = {
	lobby = { 0.28, 0, 0, 0.26 }, wait = { 0.2, -12, 0.1, 0.22 }, intro = { 0.28, -7, 0.24, 0.22 }, grid = { 0.1, -18, 0.26, 0.22 }, count = { 0.06, -20, 0.2, 0.22 },
	race = { 0.33, 0, 0.17, 0.1 }, over = { 0.08, -15, 0.3, 0.22 }, result = { 0.22, -9, 0.2, 0.22 }, crown = { 0.27, 0, 0.3, 0.22 },
}

-- ── 믹서 ──
local function group(name, to, v)
	local g = Instance.new("SoundGroup")
	g.Name, g.Volume, g.Parent = name, v, to
	return g
end
local master = group("Heumul", SoundService, 0.9)
local lim = Instance.new("CompressorSoundEffect") -- 한꺼번에 터져도 찢어지지 않게
lim.Threshold, lim.Ratio, lim.Attack, lim.Release, lim.GainMakeup, lim.Parent = -9, 12, 0.002, 0.16, 0, master
local G = { fx = group("Fx", master, 1), vo = group("Voice", master, 1), music = group("Music", master, 0), amb = group("Outside", master, 0), crowd = group("Crowd", master, 0) }
local far = Instance.new("EqualizerSoundEffect") -- 소개·마감 때는 음악이 벽 너머처럼 물러난다
far.LowGain, far.MidGain, far.HighGain, far.Parent = 0, 0, 0, G.music

-- ── 한 번 나는 소리: 카메라 둘레에 띄운 작은 스피커가 왼쪽·오른쪽을 정한다 ──
local box = Instance.new("Folder")
box.Name, box.Parent = "Speakers", workspace
local free, all = {}, 0
local function speaker()
	local s = table.remove(free)
	if s then return s end
	if all >= 40 then return nil end
	all += 1
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency, p.Size, p.CastShadow = "S", true, false, false, false, 1, V3(0.2, 0.2, 0.2), false
	local o = Instance.new("Sound")
	o.RollOffMode, o.RollOffMinDistance, o.RollOffMaxDistance = Enum.RollOffMode.Linear, 5000, 10000
	o.PlaybackRegionsEnabled = true
	o.Parent, p.Parent = p, box
	s = { p = p, o = o }
	o.Ended:Connect(function() if s.busy then s.busy = false table.insert(free, s) end end)
	return s
end
local clock, last, slow = 0, {}, 1
local function gate(k, gap)
	if clock - (last[k] or -9) < gap then return false end
	last[k] = clock
	return true
end
-- o: 크기 g, 높이 r, 좌우 p(-1~1), 늦게 d, 목소리 v
local function start(n, o)
	local row = SHEET[n]
	local id = if row then FILE[row[1]] else 0
	local alt = STAND[n]
	if id == 0 and not alt then return end
	local s = speaker()
	if not s then return end
	local a, cam = s.o, workspace.CurrentCamera
	s.busy = true
	local rate, vol = (o.r or 1) * (if o.v then 1 else 0.62 + 0.38 * slow), o.g or 1
	if id ~= 0 then
		a.SoundId, a.PlaybackRegionsEnabled = "rbxassetid://" .. id, true
		a.PlaybackRegion = NumberRange.new(row[2], row[3])
	else
		a.SoundId, a.PlaybackRegionsEnabled = BASE .. alt[1], false
		rate *= alt[2]
		vol *= alt[3]
	end
	a.SoundGroup, a.PlaybackSpeed, a.Volume = if o.v then G.vo else G.fx, rate, vol
	local x = clamp(o.p or 0, -0.8, 0.8)
	s.p.CFrame = cam.CFrame * CFrame.new(x * 6, 0, -math.sqrt(1 - x * x) * 6)
	a:Play()
	-- 끝났다는 소식이 안 오는 경우(불러오기 실패)에도 스피커를 돌려받는다
	local mark = {}
	s.mark = mark
	task.delay((if id ~= 0 then row[3] - row[2] else 2) / math.max(rate, 0.2) + 1.5, function()
		if s.busy and s.mark == mark then a:Stop() s.busy = false table.insert(free, s) end
	end)
end
local function shot(n, o)
	o = o or {}
	if (o.g or 1) < 0.004 or Audio.muted then return end
	if Audio.log then table.insert(Audio.log, { clock + (o.d or 0), n, o.g or 1, (o.r or 1) * (if o.v then 1 else 0.62 + 0.38 * slow), o.p or 0 }) end
	if o.d and o.d > 0 then task.delay(o.d, start, n, o) else start(n, o) end
end
-- 어디서 났는가 → 좌우와 가까운 정도 (미터 좌표)
local function at(p)
	if not p then return { p = 0, k = 1 } end
	local cf = workspace.CurrentCamera.CFrame
	local d = (W.pos(p) - cf.Position) / 4
	local l = math.max(d.Magnitude, 0.01)
	return { p = d:Dot(cf.RightVector) / l * 0.7, k = clamp(9 / math.max(l, 5), 0.15, 1.15) }
end

-- ── 되풀이하는 소리 ──
local on = {}
local function loop(slot, n, v, to)
	local o = on[slot]
	if o and o.n == n then return end
	if o then
		o.dying = 1
		table.insert(on, o)
	end
	local row = SHEET[n]
	local id = FILE[row[1]]
	local s
	if id ~= 0 then
		s = Instance.new("Sound")
		s.Name, s.SoundId, s.SoundGroup, s.Looped, s.PlaybackRegionsEnabled = n, "rbxassetid://" .. id, to, true, true
		s.PlaybackRegion, s.LoopRegion = NumberRange.new(row[4], row[5]), NumberRange.new(row[4], row[5])
		s.Volume, s.Parent = 0, SoundService
		s:Play()
	end
	on[slot] = { n = n, s = s, v = v, k = if o then 0 else 1 }
end
local function ease(a, b, dt, t) return a + (b - a) * (1 - math.exp(-dt / t)) end

-- ── 밖에서 부르는 것 ──
local sayT, duck, mode, track = 0, 1, "lobby", nil
Audio.play = shot
function Audio.scene(k) -- "lobby" 또는 경주의 장면 이름. 음악은 로비와 경주가 서로 겹치며 바뀐다
	mode = if MOOD[k] then k else "race"
	local m = if mode == "lobby" then "music" else "music_race"
	if track == m then return end
	track = m
	loop("music", m, 1, G.music)
	loop("sea", "sea", 1, G.amb)
	if m == "music_race" then loop("crowd", "r_crowd", 1, G.crowd) end
end
function Audio.toggle()
	Audio.muted = not Audio.muted
	master.Volume = if Audio.muted then 0 else 0.9
	return Audio.muted
end
function Audio.duck(v) duck = if v then 0.25 else 1 end

-- ── 물건 이름을 엄숙하게 부른다 ──
local tts, wire, out, spoken
local function voice(c)
	if not IDS.SPEAK then return end
	if not tts then
		local ok = pcall(function()
			tts, out, wire = Instance.new("AudioTextToSpeech"), Instance.new("AudioDeviceOutput"), Instance.new("Wire")
			tts.VoiceId, tts.Pitch, tts.Speed, tts.Volume = "1", -5, 0.88, 1.6 -- 낮은 남자 목소리
			wire.SourceInstance, wire.TargetInstance = tts, out
			out.Parent, wire.Parent, tts.Parent = SoundService, SoundService, SoundService
		end)
		if not ok then IDS.SPEAK = false tts = nil return end
	end
	local s = `{c.adv.ko}, {c.adj.ko}, {c.noun.ko}.`
	if spoken == s then return end
	spoken = s
	tts.Text = s
	task.spawn(function() pcall(function() (tts :: any):LoadAsync() end) end)
end
Audio.prepare = voice -- 릴이 도는 동안 미리 받아 둔다
function Audio.announce(c)
	sayT = 2.6
	if Audio.log then table.insert(Audio.log, { clock, "say_", 0, 0, 0, c.adv.id, c.adj.id, c.noun.id }) end
	if Audio.muted then return end
	voice(c)
	if tts and tts.IsLoaded and pcall(function() tts.TimePosition = 0 tts:Play() end) then return end
	local d = 0
	for _, w in { c.adv, c.adj, c.noun } do
		local r = SHEET["say_" .. w.id]
		if r then
			shot("say_" .. w.id, { g = 0.85, d = d, v = true })
			d += math.max(0.35, r[3] - r[2] - 0.86)
		end
	end
end

-- ── 배달 대회 ── 내 몸과 가까운 것은 크게, 나머지 열아홉은 뭉뚱그려 작게.
local E = {}
-- 한 사건을 듣는 자리: me 내 일인가, d 얼마나 크게, p 왼쪽·오른쪽
local H = { me = false, d = 1, p = 0, e = nil, r = nil, race = nil }
local function sh(n, g, r, d) shot(n, { g = g * H.d, p = H.p, r = r, d = d }) end
local function once(k, t) return gate(if H.me then k .. "!" else k, t) end
local function vo(k, g, r, d)
	local i = H.e.p or 0
	if gate("rv" .. i, 0.35) and gate("rvo", 0.07) then shot(k .. i % 2, { g = g, r = r * (1 + ((i * 7) % 5 - 2) * 0.045), d = d, p = H.p, v = true }) end
end
function E.step() if once("st", if H.me then 0.09 else 0.07) then sh("step" .. rnd(0, 3), if H.me then 0.36 else 0.2, R(0.95, 1.12)) end end
function E.jump() if once("ju", 0.08) then sh("jump", 0.34, R(0.98, 1.08) * (if H.r and H.r.parcel then 0.88 else 1)) end end
function E.dive()
	if not once("dv", 0.08) then return end
	sh("r_dive", 0.6, R(0.94, 1.08))
	if H.me then vo("yay", 0.28, 1.12) end
end
function E.land(e) if e.v > 2.5 and once("la", 0.06) then sh("land", clamp(e.v * 0.06, 0.1, 0.6), R(0.94, 1.1)) end end
function E.boing() if once("bo", 0.1) then sh("boing", 0.7, R(0.95, 1.1)) end end
function E.bump() if once("bu", 0.08) then sh("boing", 0.62, R(1.2, 1.4)) end end
function E.knock()
	if not once("kn", 0.07) then return end
	sh("r_knock", 0.85, R(0.92, 1.1))
	vo("oof", 0.6 * H.d, R(0.94, 1.08), 0.03)
end
function E.whack(e) if once("wh", 0.09) then sh(if e.kind == "hammer" then "r_squeak" else "swinghit", 0.7, R(0.95, 1.12)) end end
function E.flat()
	if not once("fl", 0.1) then return end
	sh("r_squeak", 0.95, R(0.94, 1.02))
	sh("flat", 0.7, 1, 0.05)
end
function E.unflat() if once("uf", 0.1) then sh("unflat", 0.55, R(0.95, 1.1)) end end
function E.tackle()
	if not once("ta", 0.08) then return end
	sh("r_knock", 0.7, R(1.1, 1.25))
	sh("splat", 0.4, 1)
end
E.beaned = E.tackle
function E.bonk()
	if not once("bk", 0.08) then return end
	sh("bonk", 0.7, R(0.94, 1.08))
	sh("splat", 0.36, 1, 0.08)
	vo("oof", 0.5 * H.d, R(0.94, 1.08))
end
function E.crash() if gate("cr", 0.05) then shot("r_door", { g = 0.85 * math.max(H.d, 0.25), p = H.p, r = R(0.94, 1.08) }) end end
function E.thud(e)
	local q = e.id and H.race.parcels and H.race.parcels[e.id]
	local n = q and HIT[q.combo.noun.id]
	if n and (e.v or 0) > 2 and gate("th", 0.09) then sh(n[1], clamp(e.v * 0.05, 0.08, 0.55), n[2] * R(0.95, 1.08)) end
end
function E.crack() if gate("ck", 0.1) then sh("crack", 0.6, R(0.94, 1.05)) end end
function E.gone(e) if e.why == "broken" and gate("sm", 0.08) then sh("shatter", 0.7, R(0.95, 1.08)) end end
function E.flop() if once("fp", 0.12) then sh("flop", 0.36, R(0.95, 1.1)) end end
function E.throw() if once("tw", 0.1) then sh("r_dive", 0.5, 1.25) end end
function E.drop() if once("dr", 0.1) then sh("pop", if H.me then 0.5 else 0.24, R(0.86, 1)) end end
function E.pick() if once("pk", 0.1) then sh("grab", 0.55, R(0.96, 1.08)) end end
function E.reach(e) if not e.ok and H.me then sh("r_dive", 0.22, 1.5) end end
function E.steal(e, who)
	if H.me or e.from == who then shot("r_steal", { g = 0.8, r = if e.from == who then 0.8 else 1.05 }) else sh("r_steal", 0.4, 1) end
end
function E.dispense() sh("r_dispense", if H.me then 0.7 else 0.3, if H.me then 1 else R(0.95, 1.08)) end
function E.splash()
	sh("splash", if H.me then 0.7 else 0.42, R(1.05, 1.3))
	if H.me then
		vo("scream", 0.4, 1.1)
		shot("r_oooh", { g = 0.4, d = 0.15 })
	end
end
function E.dip() if gate("di", 0.2) then sh("splash", 0.2, 1.7) end end
function E.back() sh("respawn", if H.me then 0.5 else 0.18, 1) end
function E.cp(e) if H.me then shot("pad" .. math.min(2, (e.i or 0) // 4), { g = 0.3 }) end end
function E.finish(e)
	shot("doorbell", { g = if H.me then 0.8 else 0.32, r = if H.me then 1 else R(0.98, 1.05) })
	shot("r_flutter", { g = if H.me then 0.7 else 0.3, d = 0.05 })
	if H.me then
		shot("r_pass", { g = 0.8, d = 0.15 })
		shot("r_cheer", { g = 0.75, d = 0.1 })
	elseif e.place == 1 then
		shot("r_cheer", { g = 0.4, d = 0.1, r = 0.96 })
	end
	if H.race.quota - e.place == 3 and H.race.quota > 4 then shot("r_three", { g = 0.8, d = 0.35 }) end
end
function Audio.race(e, S)
	local f = E[e.t]
	if not f then return end
	local who = S.rig.who or S.meIdx
	local r = e.p and S.race.runners[e.p]
	local a = at(e.pos or (r and r.pos))
	H.me = e.p ~= nil and e.p == who
	H.d = if H.me then 1 else clamp(a.k * 0.62 - 0.12, 0, 1)
	H.p = if H.me then a.p * 0.3 else a.p
	if H.d <= 0.05 and e.t ~= "finish" and e.t ~= "crash" and e.t ~= "steal" then return end
	H.e, H.r, H.race = e, r, S.race
	f(e, who)
end
function Audio.cue(k, a)
	if k == "stamp" then shot("stamp" .. (a - 1), { g = 0.8 })
	elseif k == "count" then shot("r_count", { g = 0.8 })
	elseif k == "go" then
		shot("r_go", { g = 0.95 })
		shot("r_cheer", { g = 0.65, d = 0.12 })
	elseif k == "whoosh" then
		shot("whoosh", { g = 0.6 })
		shot("r_cheer", { g = 0.3, d = 0.5, r = 0.95 })
	elseif k == "over" then
		shot("r_whistle", { g = 0.75 })
		if a then shot("r_cheer", { g = 0.6, d = 0.7 }) else
			shot("r_oooh", { g = 0.6, d = 0.5 })
			if a == false then shot("r_out", { g = 0.7, d = 0.9 }) end
		end
	elseif k == "crown" then
		shot("fanfare", { g = 0.8, d = 0.2 })
		shot("r_cheer", { g = 0.8, d = 0.35 })
		shot("r_cheer", { g = 0.5, d = 2.3, r = 0.93 })
	elseif k == "shut" then
		shot("r_door", { g = 0.55 })
		shot("stamp2", { g = 0.5, d = 0.26 })
	elseif k == "join" then shot("pop", { g = 0.5, r = R(1, 1.3) })
	elseif k == "found" then shot("r_pass", { g = 0.7 }) end
end
function Audio.firework(t)
	shot("r_launch", { g = 0.22, p = R(-0.6, 0.6), r = R(0.9, 1.15) })
	shot("r_boom", { g = 0.5, d = (t or 1) + 0.12, p = R(-0.6, 0.6), r = R(0.85, 1.12) })
end

-- ── 매 프레임 ── S: 경주(없으면 로비), scene: 지금 장면
local birdT = 6
function Audio.update(dt, S, scene)
	clock += dt
	slow = S and S.slow or 1
	sayT -= dt
	if scene and scene ~= "off" and scene ~= mode then Audio.scene(scene) end
	local M = MOOD[mode]
	local near, hot = 0, 1
	if mode == "race" and S then
		local race = S.race
		local r = race.runners[S.rig.who or 1]
		near = if r and r.L then clamp((r.L.s / math.max(race.course.length or 1, 1) - 0.72) / 0.25, 0, 1) else 0
		-- 마지막 세 자리, 결승의 막바지에는 음악이 조금 빨라진다
		if race.final then hot = if near > 0 then 1.06 else 1 elseif race.quota - #race.done <= 3 then hot = 1.06 end
	elseif mode == "lobby" then
		birdT -= dt
		if birdT < 0 then
			birdT = R(11, 24)
			shot("birds", { g = R(0.1, 0.2), r = R(0.9, 1.1), p = R(-0.7, 0.7) })
		end
	end
	G.music.Volume = ease(G.music.Volume, M[1] * (if sayT > 0 then 0.45 else 1) * duck, dt, 0.15)
	far.HighGain = ease(far.HighGain, M[2], dt, 0.15)
	far.MidGain = far.HighGain * 0.45
	G.crowd.Volume = ease(G.crowd.Volume, (M[3] + near * 0.24) * duck, dt, 0.4)
	G.amb.Volume = ease(G.amb.Volume, M[4] * duck, dt, 0.4)
	for k, o in on do
		if type(k) == "number" then continue end
		o.k = math.min(1, o.k + dt / 0.6)
		if o.s then o.s.Volume = o.v * o.k end
	end
	local m = on.music
	if m and m.s then m.s.PlaybackSpeed = ease(m.s.PlaybackSpeed, hot, dt, 0.5) end
	for i = #on, 1, -1 do
		local o = on[i]
		o.dying -= dt / 0.8
		if o.s then o.s.Volume = math.max(0, o.dying) * o.v * o.k end
		if o.dying <= 0 then
			if o.s then o.s:Destroy() end
			table.remove(on, i)
		end
	end
end
function Audio.start()
	Audio.scene("lobby")
	task.spawn(function()
		local list = {}
		for _, id in FILE do if id ~= 0 then table.insert(list, "rbxassetid://" .. id) end end
		if #list > 0 then pcall(function() Content:PreloadAsync(list) end) end
	end)
end
return Audio
