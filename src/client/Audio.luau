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
	jump = { JUMP, 1.2, 0.5 }, land = { LAND, 1, 0.8 }, grab = { SNAP, 1.3, 0.5 }, pop = { SNAP, 0.8, 0.9 }, slap = { LAND, 1.7, 0.8 }, ui = { CLICK, 1.2, 0.6 }, reeltick = { CLICK, 1.6, 0.5 }, print = { CLICK, 2, 0.4 }, seal = { LAND, 0.7, 1 }, boing = { JUMP, 1.8, 0.8 }, respawn = { PING, 1.4, 0.5 }, gold = { PING, 1.8, 0.7 },
	stamp0 = { LAND, 0.8, 1 }, stamp1 = { LAND, 0.75, 1 }, stamp2 = { LAND, 0.65, 1 }, reel0 = { SNAP, 0.7, 0.9 }, reel1 = { SNAP, 0.8, 0.9 }, reel2 = { SNAP, 0.95, 1 }, lever = { SNAP, 0.5, 0.8 }, pad0 = { PING, 0.8, 0.5 }, pad1 = { PING, 1, 0.5 }, pad2 = { PING, 1.25, 0.6 }, doorbell = { PING, 1.1, 0.7 }, bell = { PING, 1.6, 0.5 }, rescue = { PING, 1.5, 0.5 }, gatewarn = { PING, 0.7, 0.5 }, stompwarn = { PING, 0.55, 0.5 },
	splash = { SPLASH, 1, 1 }, scream0 = { OUCH, 1.2, 0.8 }, scream1 = { OUCH, 0.95, 0.8 }, oof0 = { OUCH, 1.5, 0.6 }, oof1 = { OUCH, 1.2, 0.6 }, whoosh = { SWING, 0.8, 0.6 }, swinghit = { LAND, 0.6, 1 }, stomp = { LAND, 0.45, 1 }, crack = { SNAP, 1.6, 1 }, shatter = { SNAP, 0.6, 1 }, hit_porc = { SNAP, 1.5, 0.6 }, hit_glass = { SNAP, 1.9, 0.6 }, hit_metal = { LAND, 1.4, 0.8 }, hit_soft = { LAND, 0.8, 0.6 }, hit_wet = { LAND, 1.2, 0.6 },
	bonk = { LAND, 1.5, 0.9 }, splat = { LAND, 1.1, 0.7 }, gateslam = { LAND, 0.55, 0.9 }, doorslam = { LAND, 0.9, 0.7 }, flop = { LAND, 1.3, 0.6 }, step0 = { STEP, 1, 0.3 }, step1 = { STEP, 1.05, 0.3 }, step2 = { STEP, 0.95, 0.3 }, step3 = { STEP, 1.1, 0.3 },
}
local MANY = { step = 4, shard = 4, reel = 3, stamp = 3, pad = 3, gasp = 2, scream = 2, oof = 2, strain = 2, yay = 2 }
local function any(k) return k .. rnd(0, MANY[k] - 1) end
-- 동네마다 [음악, 크기, 바깥 소리, 크기, 가끔 들리는 소리]
local PLACE = { lobby = { "music", 0.8, "sea", 0.9, "birds" }, hill = { "music", 1, "sea", 1, "birds" }, snow = { "music_snow", 0.86, "amb_snow", 0.75 }, neon = { "music_neon", 0.8, "amb_neon", 0.5 }, canyon = { "music_canyon", 0.86, "amb_canyon", 0.72, "hawk" } }
local HIT = { giraffe = "hit_porc", sloth = "hit_porc", cake = "hit_soft", fridge = "hit_metal", fish = "hit_wet", glass = "hit_glass" }
-- 장면마다 [음악 크기, 높은 소리를 얼마나 거둘지(dB)]
local MOOD = { lobby = { 0.3, 0 }, race = { 0.31, 0 }, ready = { 0.34, -17 }, reveal = { 0.12, -22 }, carry = { 0.31, 0 }, receipt = { 0.24, -9 }, success = { 0, 0 }, giveup = { 0.05, -22 }, fall = { 0, 0 }, ["break"] = { 0, 0 }, ascend = { 0, 0 } }

-- ── 믹서 ──
local function group(name, to, v)
	local g = Instance.new("SoundGroup")
	g.Name, g.Volume, g.Parent = name, v, to
	return g
end
local master = group("Heumul", SoundService, 0.9)
local lim = Instance.new("CompressorSoundEffect") -- 한꺼번에 터져도 찢어지지 않게
lim.Threshold, lim.Ratio, lim.Attack, lim.Release, lim.GainMakeup, lim.Parent = -9, 12, 0.002, 0.16, 0, master
local G = { fx = group("Fx", master, 1), vo = group("Voice", master, 1), music = group("Music", master, 0), amb = group("Outside", master, 0), str = group("Rubber", master, 0) }
local far = Instance.new("EqualizerSoundEffect") -- 창고 안에서는 음악이 벽 너머로 들린다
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
function Audio.play(n, o)
	o = o or {}
	if n == "shard" then
		if not gate("sh", 0.018) then return end
		local cf = workspace.CurrentCamera.CFrame
		local d = if o.pos then o.pos - cf.Position else cf.LookVector
		shot(any("shard"), { g = 0.34 * (o.g or 1) * clamp(36 / math.max(d.Magnitude, 20), 0.15, 1.15) * 1.6, r = R(0.85, 1.25), p = d.Unit:Dot(cf.RightVector) * 0.7 })
		return
	end
	shot(n, o)
end
local place, birdT, sayT, duck, party = "lobby", 6, 0, 1, false
function Audio.place(id) -- 동네가 바뀌면 음악과 바깥 소리를 겹치며 갈아 끼운다
	place = if PLACE[id] then id else "hill"
	birdT = R(5, 10)
	local P = PLACE[place]
	loop("music", P[1], P[2], G.music)
	loop("amb", P[3], P[4], G.amb)
	loop("stretch", "stretch", 1, G.str)
end
local mode = "lobby"
function Audio.scene(s)
	if PLACE[s] then
		Audio.place(s)
		mode = if s == "lobby" then "lobby" else "ready"
		return
	end
	mode = s
	if s == "fall" or s == "break" or s == "ascend" then G.music.Volume = 0 end -- 뚝
end
function Audio.toggle()
	Audio.muted = not Audio.muted
	master.Volume = if Audio.muted then 0 else 0.9
	return Audio.muted
end
function Audio.duck(v) duck = if v then 0.25 else 1 end

local function near(g, pos, r) -- 가까이 있는 사람 기준: 멀면 들리지 않는다
	local d = 99
	for _, p in g.players do
		if p.state ~= "gone" and pos then d = math.min(d, vector.magnitude(vector.create(p.pos.x - pos.x, (p.pos.y - pos.y) * 0.6, p.pos.z - pos.z))) end
	end
	return clamp(1.35 * (1 - d / r), 0, 1)
end
local function wind(g)
	local h, p = g.wind, g.players[1] and g.players[1].pos
	if not h or not p or not h.F then return 1 end
	local ok, u = pcall(function() return (h.F.uv(p.x, p.z)) end)
	if not ok or type(u) ~= "number" then return 1 end
	return clamp(1 - math.max(0, -u, u - h.c.len) / 13, 0, 1)
end
local BELL = vector.create(9, 9.2, -31.6)
local E = {}
local function vo(k, i, o)
	i = i or 0
	if not gate("vo" .. i, 0.32) then return end
	o = o or {}
	shot(k .. i % 2, { g = o.g or 0.7, r = o.r or R(0.97, 1.04), d = o.d, v = true })
end
local function everyone(g, k, o)
	for i, q in g.players do shot(k .. q.idx % 2, { g = o.g, r = o.r or 1, d = (o.d or 0) + (i - 1) * (o.gap or 0.07), v = true }) end
end
function E.ready() Audio.scene("ready") end
function E.lever() shot("lever", { g = 0.9 }) Audio.spin = 0.34 Audio.spinT = 0 end
function E.reel(e) shot("reel" .. e.i, { g = 0.85 }) if e.i == 2 then Audio.spin = nil end end
function E.reveal(e)
	Audio.spin = nil
	Audio.scene("reveal")
	if e.combo.rare then shot("lightsout", { g = 0.9 }) shot("gold", { g = 0.75, d = 0.52 }) end
end
function E.go() Audio.scene("carry") end
function E.step(e, g, a) shot(any("step"), { g = 0.46 * a.k * clamp(0.5 + (e.v or 2) * 0.2, 0.4, 1.1), r = (if e.p % 2 == 1 then 0.9 else 1.04) * (if e.foot and e.foot ~= 0 then 1.05 else 0.96) * R(0.95, 1.05), p = a.p }) end
function E.jump(e, g, a) shot("jump", { g = 0.32 * a.k, r = (if e.carry then 0.8 else 1) * (if e.p % 2 == 1 then 0.88 else 1) * R(0.96, 1.05), p = a.p }) end
function E.land(e, g, a) if e.v > 1.2 then shot("land", { g = clamp(e.v * 0.075, 0.08, 0.6) * a.k, r = R(0.92, 1.08), p = a.p }) end end
function E.getup(e, g, a) shot("jump", { g = 0.2 * a.k, r = 1.25, p = a.p }) end
function E.grab(e, g, a) shot("grab", { g = 0.5 * a.k, r = R(0.94, 1.08), p = a.p }) end
function E.release(e, g, a)
	if e.why == "slip" then
		shot("pop", { g = 0.95, p = a.p })
		shot("slap", { g = 0.75, d = 0.17, p = a.p })
		vo("oof", e.p, { d = 0.2 })
	elseif e.why ~= "end" then
		shot("grab", { g = 0.2 * a.k, r = 0.72, p = a.p })
	end
end
function E.hit(e, g, a)
	local n, k = g.combo and HIT[g.combo.noun.id], clamp((e.v - 0.5) / 7, 0, 1)
	if e.v > 0.8 and n and gate("hit", 0.07) then shot(n, { g = (0.12 + 0.8 * k) * a.k, r = R(0.93, 1.07) * (1.12 - 0.22 * k), p = a.p }) end
end
function E.crack(e, g, a)
	shot("crack", { g = clamp(0.5 + e.dmg * 0.014, 0.5, 0.95), r = R(0.94, 1.05), p = a.p })
	if gate("gasp", 1.1) then everyone(g, "gasp", { g = 0.5, d = 0.09, gap = 0.045, r = R(0.96, 1.06) }) end
end
function E.bounce(e, g, a) if gate("bo", 0.12) then shot("boing", { g = clamp(0.25 + e.v * 0.07, 0.25, 0.8) * a.k, r = clamp(1.35 - e.v * 0.06, 0.75, 1.3) * R(0.95, 1.05), p = a.p }) end end
function E.flopWind(e, g, a) shot("flopwind", { g = 0.55 * a.k }) end
function E.flop(e, g, a) shot("flop", { g = clamp(0.4 + (e.v or 3) * 0.05, 0.4, 0.8) * a.k, r = R(0.9, 1.1), p = a.p }) end
function E.doorOpen(e, g, a) shot("creak", { g = 0.5 * a.k, p = a.p }) end
function E.doorSlam(e, g, a) shot("doorslam", { g = clamp(0.25 + (e.v or 2) * 0.08, 0.25, 0.8) * a.k, r = R(0.95, 1.05), p = a.p }) end
function E.gateWarn() local b = at(BELL) shot("gatewarn", { g = 0.35 * b.k, p = b.p }) end
function E.gateOpen(e, g) shot("creak", { g = 0.3 * near(g, BELL, 20), r = 0.8 }) end
function E.gateShut(e, g) shot("gateslam", { g = 0.45 * near(g, BELL, 20) }) end
function E.gateHit() shot("gateslam", { g = 0.8, r = 1.1 }) end
function E.heave(e) if gate("hv" .. e.p, 0.7) then shot("strain" .. e.p % 2, { g = 0.34, r = R(1.05, 1.2), v = true }) end end
function E.bonk(e, g, a) shot("bonk", { g = 0.75, p = a.p }) shot("splat", { g = 0.45, d = 0.12, p = a.p }) vo("oof", e.p, { d = 0.02 }) end
E.doorHit = E.bonk
function E.leave(e, g, a) shot("splat", { g = 0.4, p = a.p }) end
function E.playerFall(e, g)
	last["vo" .. (e.p or 0)] = -9
	vo("scream", e.p, { g = 0.62 })
	if e.water then shot("splash", { g = 0.5, r = 1.2, d = 1.05 }) else shot("splat", { g = 0.6, d = 0.7 }) end
end
function E.respawn() shot("respawn", { g = 0.45 }) end
function E.pad() shot("pad0", { g = 0.6 }) end
function E.padTick(e) shot("pad" .. e.k, { g = 0.6 }) end
function E.fail(e, g)
	Audio.scene(e.kind)
	if e.kind == "fall" then everyone(g, "scream", { g = 0.8, r = R(0.98, 1.02) })
	elseif e.kind == "ascend" then everyone(g, "scream", { g = 0.5, gap = 0.09, r = 1.12 }) shot("birds", { g = 0.8, d = 1.3 })
	elseif e.kind == "giveup" then everyone(g, "oof", { g = 0.6, r = 0.8, gap = 0.12 }) end
end
function E.shatter() shot("shatter") shot("birds", { g = 0.9, d = 1.35, v = true }) end
function E.splash() shot("splash") shot("birds", { g = 0.8, d = 2.1, v = true }) end
function E.success(e, g)
	Audio.scene("success")
	shot("pad2", { g = 0.7 })
	shot("dooropen", { g = 0.8, d = 0.05 })
	shot("doorbell", { g = 0.75, d = 0.12 })
	everyone(g, "yay", { g = 0.5, d = 0.45, gap = 0.06 })
	shot("fanfare", { g = 0.8, d = 0.72 })
end
function E.receipt() Audio.scene("receipt") end
-- 동네 장애물: 멀리 있는 것은 들리지 않게, 다가갈수록 크게
function E.windWarn(e, g) shot("gustwarn", { g = 0.75 * wind(g) }) end
function E.windOn(e, g) shot("gust", { g = 0.85 * wind(g), r = 2.6 / math.max(1.6, (e.dur or 2) + 0.7) }) end
local function ball(e) return e.kind and string.find(e.kind, "ball") ~= nil end
function E.crossStart(e, g, a) if ball(e) then shot("snowball", { g = 0.9 * near(g, e.pos, 18), r = R(0.92, 1.04), p = a.p, d = math.max(0, (e.tin or 0) - 1.15) }) end end
function E.crossNear(e, g, a)
	if ball(e) then return end
	local k = near(g, e.pos, 17)
	shot("horn", { g = 0.5 * k, r = R(0.96, 1.04), p = a.p })
	shot("scooter", { g = 0.7 * k, r = R(0.95, 1.08), p = a.p })
end
function E.crossHit(e, g, a)
	if not gate("xh", 0.25) then return end
	shot("swinghit", { g = 0.85, r = if ball(e) then 0.72 else 1.1, p = a.p })
	if ball(e) then shot("splat", { g = 0.7, r = 0.8, p = a.p }) end
end
function E.whoosh(e, g, a) shot("whoosh", { g = 0.6 * near(g, e.pos, 10), r = R(0.94, 1.06), p = a.p }) end
function E.swingHit(e, g, a) if gate("sw", 0.25) then shot("swinghit", { g = 0.95, p = a.p }) end end
function E.stompWarn(e, g, a) shot("stompwarn", { g = 0.6 * near(g, e.pos, 13), p = a.p }) end
function E.stomp(e, g, a) shot("stomp", { g = 0.95 * near(g, e.pos, 17), r = R(0.96, 1.04), p = a.p }) end
function E.pourWarn(e, g, a) shot("sandwarn", { g = 0.5 * near(g, e.pos, 12), p = a.p }) end
function E.pour(e, g, a) shot("sand", { g = 0.75 * near(g, e.pos, 14), r = 2.3 / math.max(1.5, (e.dur or 1.6) + 0.6), p = a.p }) end
function E.crackle(e, g, a) if gate("ck", 0.1) then shot("crackle", { g = 0.55, r = R(0.9, 1.15), p = a.p }) end end
function E.crumble(e, g, a) shot("crumble", { g = 0.75, r = R(0.92, 1.08), p = a.p }) end
function E.stoneBack(e, g, a) shot("stoneback", { g = 0.4 * near(g, e.pos, 12), r = R(0.94, 1.08), p = a.p }) end
function E.spun(e, g, a) if gate("sp", 0.6) then shot("spun", { g = 0.8, p = a.p }) end end
function E.bell() shot("bell", { g = 0.6 }) end
function E.rideGo(e) shot("ride", { g = 0.5, r = if e.kind == "lift" then 1.12 else 0.9 }) shot("clunk", { g = 0.5 }) end
function E.rideStop() shot("clunk", { g = 0.6, r = 0.92 }) shot("bell", { g = 0.25, r = 1.2 }) end
function E.flat(e, g, a) shot("flat", { g = 0.95, p = a.p }) vo("oof", e.p, { d = 0.05, r = 1.3 }) end
function E.unflat(e, g, a) shot("unflat", { g = 0.7, r = R(0.95, 1.1), p = a.p }) end
function E.rescue() shot("rescue", { g = 0.7 }) end
function Audio.event(e, S)
	local f = E[e.t]
	if not f then return end
	local g = S.g
	local q = e.p and g:byIdx(e.p)
	f(e, g, at(e.pos or (q and q.pos) or (S.cv and S.cv.at)))
end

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

-- ── 배달 대회 ──
function Audio.cue(k, a)
	if k == "stamp" then shot("stamp" .. (a - 1), { g = 0.8 })
	elseif k == "count" then shot("pad0", { g = 0.8 })
	elseif k == "go" then shot("pad2", { g = 1 })
	elseif k == "whoosh" then shot("whoosh", { g = 0.6 }) end
end
function Audio.race(e, S)
	local a = at(e.pos)
	if e.t == "jump" then shot("jump", { g = 0.25 * a.k, p = a.p })
	elseif e.t == "splash" then shot("splash", { g = a.k, p = a.p })
	elseif e.t == "knock" then shot("bonk", { g = 0.7 * a.k, p = a.p }) end
end

-- ── 매 프레임 ──
local pull = {}
function Audio.update(dt, S)
	clock += dt
	slow = S and S.slow or 1
	sayT -= dt
	local g = S and S.g
	-- 릴 도는 소리: 뒤로 갈수록 느려진다
	if Audio.spin then
		Audio.spin -= dt
		if Audio.spin <= 0 then
			local k = clamp((g and g.phaseT or 0) / 2.6, 0, 1)
			Audio.spin = 0.045 + 0.075 * k * k
			shot("reeltick", { g = 0.3, r = R(0.94, 1.06) * (1 - 0.15 * k) })
		end
	end
	local st = 0
	if g and g.phase == "carry" then
		for _, p in g.players do
			local held = p.grips and p.grips ~= 0
			local s = if held then p.stretch or 0 else 0
			st = math.max(st, s)
			local w = s > 0.72
			if w and not pull[p.idx] and gate("st" .. p.idx, 2.2) then shot("strain" .. p.idx % 2, { g = 0.42, r = R(0.95, 1.08), v = true }) end
			pull[p.idx] = w
		end
	end
	if mode == "carry" or mode == "lobby" then
		birdT -= dt
		if birdT < 0 then
			birdT = R(11, 24)
			local n = PLACE[place][5]
			if n then shot(n, { g = R(0.1, 0.2), r = R(0.9, 1.1), p = R(-0.7, 0.7) }) end
		end
	end
	local M = MOOD[mode] or MOOD.carry
	G.music.Volume = ease(G.music.Volume, M[1] * (if sayT > 0 then 0.42 else 1) * duck, dt, if mode == "carry" then 0.25 else 0.12)
	far.HighGain = ease(far.HighGain, M[2], dt, 0.18)
	far.MidGain = far.HighGain * 0.45
	local inside = g and (g.phase == "ready" or g.phase == "spin" or g.phase == "reveal")
	local v = 0.36
	if inside then v = 0.05
	elseif place == "lobby" then v = 0.26
	elseif place == "hill" then v = 0.16 + 0.34 * clamp(1 - math.abs(W.back(workspace.CurrentCamera.CFrame.Position).x - 28) / 22, 0, 1) end -- 바닷가 다리에 다가갈수록 파도 소리
	G.amb.Volume = ease(G.amb.Volume, v * duck, dt, 0.4)
	-- 고무 팔: 늘어날수록 높고 크게
	local s = clamp((st - 0.22) / 0.78, 0, 1.15)
	G.str.Volume = ease(G.str.Volume, if s > 0 then 0.04 + 0.42 * s * s else 0, dt, 0.035)
	for k, o in on do
		if type(k) == "number" then continue end
		o.k = math.min(1, o.k + dt / 0.6)
		if o.s then o.s.Volume = o.v * o.k end
	end
	local m, r = on.music, on.stretch
	if m and m.s then m.s.PlaybackSpeed = ease(m.s.PlaybackSpeed, if g and g.phase == "carry" and g.hp < 35 then 1.07 else 1, dt, 0.4) end
	if r and r.s then r.s.PlaybackSpeed = ease(r.s.PlaybackSpeed, 0.75 + 1.25 * s, dt, 0.04) end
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
