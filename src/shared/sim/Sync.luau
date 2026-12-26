--!nonstrict
--!native
--!optimize 2
-- 둘이 할 때의 동기화. 서버가 진짜 판을 돌리고, 클라이언트는 제 판을 조금 앞서 돌리다가
-- 서버가 보내온 "그 틱의 진짜 모습"과 "그 틱에 내가 예상했던 모습"의 차이만큼 지금을 고친다.
local V = require("./Vec")
local Phys = require("./Phys")
local create, mag = vector.create, vector.magnitude
local clamp, floor, max = math.clamp, math.floor, math.max
local zero = vector.zero
local wu8, wi8, wi16, wu16, wu32, wf32 = buffer.writeu8, buffer.writei8, buffer.writei16, buffer.writeu16, buffer.writeu32, buffer.writef32
local ru8, ri8, ri16, ru16, ru32, rf32 = buffer.readu8, buffer.readi8, buffer.readi16, buffer.readu16, buffer.readu32, buffer.readf32

local Sync = {}
local PH = { "ready", "spin", "reveal", "carry", "ending", "receipt" }
local ST = { "walk", "down", "flat", "gone" }
local KV = 400 -- 속도 눈금

local function w3(b, o, v)
	wf32(b, o, v.x)
	wf32(b, o + 4, v.y)
	wf32(b, o + 8, v.z)
	return o + 12
end
local function r3(b, o) return create(rf32(b, o), rf32(b, o + 4), rf32(b, o + 8)), o + 12 end
local function q16(v) return floor(clamp(v * KV, -32767, 32767) + 0.5) end
local function wv(b, o, v)
	wi16(b, o, q16(v.x))
	wi16(b, o + 2, q16(v.y))
	wi16(b, o + 4, q16(v.z))
	return o + 6
end
local function rv(b, o) return create(ri16(b, o) / KV, ri16(b, o + 2) / KV, ri16(b, o + 4) / KV), o + 6 end
local function wq(b, o, v, w)
	wi16(b, o, floor(v.x * 32767 + 0.5))
	wi16(b, o + 2, floor(v.y * 32767 + 0.5))
	wi16(b, o + 4, floor(v.z * 32767 + 0.5))
	wi16(b, o + 6, floor(w * 32767 + 0.5))
	return o + 8
end
local function rq(b, o)
	local v, w = create(ri16(b, o) / 32767, ri16(b, o + 2) / 32767, ri16(b, o + 4) / 32767), ri16(b, o + 6) / 32767
	local l = math.sqrt(vector.dot(v, v) + w * w)
	return v / l, w / l, o + 8
end

-- 서버: 지금 모습을 담는다. lead[idx] = 그 사람 입력이 몇 틱 앞서 와 있나
local scratch = buffer.create(1200)
function Sync.pack(g, lead): buffer
	local b, o = scratch, 0
	wu32(b, 0, g.frame)
	wu8(b, 4, table.find(PH, g.phase) or 1)
	wf32(b, 5, g.hp)
	wf32(b, 9, g.padT)
	wf32(b, 13, g.giveUp)
	wf32(b, 17, g.runTime)
	wu8(b, 21, #g.players)
	o = 22
	for _, p in g.players do
		local c = p.body
		wu8(b, o, p.idx)
		wi8(b, o + 1, clamp(lead[p.idx] or 0, -127, 127))
		wu8(b, o + 2, table.find(ST, p.state) or 1)
		wu8(b, o + 3, (if p.input.jump then 1 else 0) + (if p.input.grab then 2 else 0) + (if p.input.giveup then 4 else 0) + (if p.grips then 8 else 0))
		wi8(b, o + 4, floor(clamp(p.input.x, -1, 1) * 127))
		wi8(b, o + 5, floor(clamp(p.input.z, -1, 1) * 127))
		wf32(b, o + 6, p.stateT)
		wf32(b, o + 10, p.yaw)
		o = w3(b, o + 14, c.pos)
		o = wv(b, o, c.v)
		if p.state ~= "walk" then
			o = wq(b, o, c.qv, c.qw)
			o = wv(b, o, c.w)
			wf32(b, o, p.flatT or 0)
			o += 4
		end
		if p.grips then
			wf32(b, o, p.liftH)
			wf32(b, o + 4, p.liftK)
			o = wq(b, o + 8, p.relV, p.relW)
			for _, gr in p.grips do
				wu8(b, o, table.find(g.cargo.cols, gr.owner) or 1)
				o = w3(b, o + 1, gr.l)
			end
		end
	end
	local cg = g.cargo
	wu8(b, o, if cg then #cg.parts else 0)
	wu8(b, o + 1, if cg and cg.tied then 1 else 0)
	wf32(b, o + 2, if cg and cg.flopT then cg.flopN * cg.flopT + cg.flopClock else 0)
	o += 6
	if cg then
		for _, q in cg.parts do
			o = w3(b, o, q.pos)
			o = wq(b, o, q.qv, q.qw)
			o = wv(b, o, q.v)
			o = wv(b, o, q.w)
		end
		for _, d in cg.doors do
			wf32(b, o, d.a)
			wf32(b, o + 4, d.w)
			o += 8
		end
	end
	local out = buffer.create(o)
	buffer.copy(out, 0, b, 0, o)
	return out
end

function Sync.read(b: buffer)
	local s: any = { frame = ru32(b, 0), phase = PH[ru8(b, 4)], hp = rf32(b, 5), padT = rf32(b, 9), giveUp = rf32(b, 13), runTime = rf32(b, 17), players = {}, parts = {}, doors = {} }
	local o = 22
	for _ = 1, ru8(b, 21) do
		local p: any = { idx = ru8(b, o), lead = ri8(b, o + 1), state = ST[ru8(b, o + 2)] }
		local fl = ru8(b, o + 3)
		p.jump, p.grab, p.giveup, p.held = bit32.band(fl, 1) > 0, bit32.band(fl, 2) > 0, bit32.band(fl, 4) > 0, bit32.band(fl, 8) > 0
		p.x, p.z = ri8(b, o + 4) / 127, ri8(b, o + 5) / 127
		p.stateT, p.yaw = rf32(b, o + 6), rf32(b, o + 10)
		p.pos, o = r3(b, o + 14)
		p.v, o = rv(b, o)
		p.qv, p.qw, p.w = zero, 1, zero
		if p.state ~= "walk" then
			p.qv, p.qw, o = rq(b, o)
			p.w, o = rv(b, o)
			p.flatT = rf32(b, o)
			o += 4
		end
		if p.held then
			p.liftH, p.liftK = rf32(b, o), rf32(b, o + 4)
			p.relV, p.relW, o = rq(b, o + 8)
			p.grips = {}
			for i = 1, 2 do
				local c = ru8(b, o)
				local l
				l, o = r3(b, o + 1)
				p.grips[i] = { col = c, l = l }
			end
		end
		table.insert(s.players, p)
	end
	local n = ru8(b, o)
	s.tied, s.flop = ru8(b, o + 1) == 1, rf32(b, o + 2)
	o += 6
	for i = 1, n do
		local q: any = {}
		q.pos, o = r3(b, o)
		q.qv, q.qw, o = rq(b, o)
		q.v, o = rv(b, o)
		q.w, o = rv(b, o)
		s.parts[i] = q
	end
	while o + 8 <= buffer.len(b) do
		table.insert(s.doors, { a = rf32(b, o), w = rf32(b, o + 4) })
		o += 8
	end
	return s
end

-- 클라이언트: 이 틱의 내 예상을 적어 둔다
local KEEP = 128
-- 한꺼번에 다 고치면 용수철 같은 관절이 되레 요동친다. 조금씩 따라붙고, 너무 멀면 통째로 옮긴다.
local KP, KVEL, SNAP = 0.22, 0.22, 1.3
function Sync.record(g, hist)
	local h = { frame = g.frame, phase = g.phase, players = {}, parts = {}, cargo = g.cargo }
	for _, p in g.players do
		local b = p.body
		h.players[p.idx] = { pos = b.pos, v = b.v, yaw = p.yaw, state = p.state, held = p.grips ~= nil }
	end
	if g.cargo then
		for i, q in g.cargo.parts do h.parts[i] = { pos = q.pos, qv = q.qv, qw = q.qw, v = q.v, w = q.w } end
	end
	hist[g.frame % KEEP + 1] = h
end

-- 서버가 준 모습 s 로 지금의 판 g 를 고친다. 돌려주는 값은 물건이 어긋났던 거리
function Sync.correct(g, s, hist, me: number): number
	local h = hist[s.frame % KEEP + 1]
	if not h or h.frame ~= s.frame then return 0 end
	local later = {}
	if g.syncFrom and s.frame < g.syncFrom then return 0 end -- 통째로 옮기기 전의 옛 소식
	local late = (g.frame - s.frame) / 60
	for f = s.frame, g.frame do
		local q = hist[f % KEEP + 1]
		if q and q.frame == f then table.insert(later, q) end
	end
	for _, sp in s.players do
		local p, hp = g:byIdx(sp.idx), h.players[sp.idx]
		if not p or not hp then continue end
		if sp.idx ~= me then -- 친구가 누르고 있는 것 (다음 소식까지 그대로 누른다고 본다)
			p.net = sp
		end
		local b = p.body
		if sp.state ~= hp.state then -- 넘어짐·추락은 서버 쪽이 맞다
			if p.state ~= sp.state then
				if p.grips then g:release(p, "end") end
				p.state, p.stateT = sp.state, sp.stateT + late
				b.locked = sp.state ~= "down" and sp.state ~= "gone"
				b.pos, b.v, b.qv, b.qw, b.w = sp.pos, sp.v, sp.qv, sp.qw, sp.w
				b.flat = sp.state == "flat"
				b.fr = if sp.state == "down" then 0.8 else 0
				p.flatT, p.goneT = sp.flatT or 0, 0
				if sp.state == "walk" then p.tiltV, p.tiltW = zero, 1 end
				p.ox = (p.ox or zero) + hp.pos - sp.pos
				Phys.refresh(b)
			end
			for _, q in later do
				local z = q.players[sp.idx]
				if z then z.state, z.pos, z.v = sp.state, sp.pos, sp.v end
			end
			continue
		end
		local dp, dv, dy = sp.pos - hp.pos, sp.v - hp.v, V.wrapPi(sp.yaw - hp.yaw)
		if mag(dp) < SNAP then dp, dv, dy = dp * KP, dv * KVEL, dy * 0.3 end
		if mag(dp) > 0.004 or mag(dv) > 0.02 then
			b.pos += dp
			b.v += dv
			p.ox = if mag(dp) > 2.5 then zero else (p.ox or zero) - dp
			Phys.refresh(b)
		end
		p.yaw += dy
		for _, q in later do
			local z = q.players[sp.idx]
			if z then
				z.pos += dp
				z.v += dv
				z.yaw += dy
			end
		end
		-- 손: 서로 다르게 알고 있으면 두 번 거듭 확인하고 서버를 따른다
		if sp.held ~= hp.held and sp.held ~= (p.grips ~= nil) then
			p.gripOff = (p.gripOff or 0) + 1
			if p.gripOff >= 2 then
				p.gripOff = 0
				if sp.held and g.cargo and #g.cargo.parts == #s.parts and p.state == "walk" then
					p.grips = {}
					for i, gr in sp.grips do
						local o = g.cargo.cols[gr.col]
						p.grips[i] = { side = if i == 1 then 1 else -1, owner = o, l = gr.l, world = g.cargo:toWorld(o, gr.l), f = 0 }
					end
					p.gripQ, p.liftH, p.liftK, p.relV, p.relW = p.grips[1].owner.grip, sp.liftH, sp.liftK, sp.relV, sp.relW
					p.stretch, p.stretchT, p.wet, p.loose, p.pvx, p.pvz = 0, 0, 0, 0, nil, nil
					p.gripCenter = (p.grips[1].world + p.grips[2].world) / 2
					g.cargo.tied, g.cargo.touched = s.tied, true
					g:emit({ t = "grab", p = p.idx, pos = p.gripCenter, fix = true })
				elseif not sp.held and p.grips then
					g:release(p, "slip")
				end
				for _, q in later do
					local z = q.players[sp.idx]
					if z then z.held = sp.held end
				end
			end
		else
			p.gripOff = 0
		end
	end
	local cg, off = g.cargo, 0
	if cg and h.cargo == cg and #cg.parts == #s.parts and #h.parts == #s.parts then
		cg.tied = s.tied
		if cg.flopT and cg.active and s.phase == "carry" then -- 팔딱 박자 맞추기
			local want = s.flop + late
			if math.abs(want - cg.flopN * cg.flopT - cg.flopClock) > 0.03 then
				cg.flopN = floor(want / cg.flopT)
				cg.flopClock = want - cg.flopN * cg.flopT
				cg.winding = cg.flopClock > cg.flopT - cg.flopWind
			end
		end
		for i, a in s.parts do off = max(off, mag(a.pos - h.parts[i].pos)) end
		if off > SNAP then -- 통째로: 서버 모습에서 늦은 만큼만 앞으로 민다
			g.syncFrom = g.frame + 1
			local fwd = s.parts[1].v * late
			for i, q in cg.parts do
				local a = s.parts[i]
				q.ox = (q.ox or zero) + q.pos - (a.pos + fwd)
				if mag(q.ox) > 3 then q.ox = nil end
				q.pos, q.v, q.w, q.qv, q.qw = a.pos + fwd, a.v, a.w, a.qv, a.qw
				Phys.refresh(q)
			end
			for i, d in cg.doors do
				if s.doors[i] then d.a, d.w = s.doors[i].a, s.doors[i].w end
			end
			return off
		end
		for i, q in cg.parts do
			local a, z = s.parts[i], h.parts[i]
			local dp, dv, dw = (a.pos - z.pos) * KP, (a.v - z.v) * KVEL, (a.w - z.w) * KVEL
			local ev, ew = V.qMul(a.qv, a.qw, -z.qv, z.qw)
			if ew < 0 then ev, ew = -ev, -ew end
			ev, ew = V.qNorm(ev * KP, 1 - (1 - ew) * KP)
			q.pos += dp
			q.v += dv
			q.w += dw
			q.qv, q.qw = V.qNorm(V.qMul(ev, ew, q.qv, q.qw))
			q.ox = (q.ox or zero) - dp
			if mag(ev) > 0.002 then
				local iv, iw = V.qMul(q.oqv or zero, q.oqw or 1, -ev, ew)
				q.oqv, q.oqw = iv, iw
			end
			Phys.refresh(q)
			for _, l in later do
				local c = l.parts[i]
				if c and l.cargo == cg then
					c.pos += dp
					c.v += dv
					c.w += dw
					c.qv, c.qw = V.qNorm(V.qMul(ev, ew, c.qv, c.qw))
				end
			end
		end
		for i, d in cg.doors do
			if s.doors[i] then d.a, d.w = d.a + (s.doors[i].a - d.a) * 0.3, d.w + (s.doors[i].w - d.w) * 0.3 end
		end
	end
	if s.phase == g.phase then g.hp, g.padT, g.giveUp, g.runTime = s.hp, s.padT, s.giveUp, s.runTime + (g.frame - s.frame) / 60 end
	return off
end

-- 눈에 보이는 어긋남은 스르르 줄인다 (한 틱마다)
function Sync.ease(g)
	local k = 0.86
	for _, p in g.players do
		if p.ox then p.ox = if mag(p.ox) < 0.001 then nil else p.ox * k end
	end
	if g.cargo then
		for _, q in g.cargo.parts do
			if q.ox then q.ox = if mag(q.ox) < 0.001 then nil else q.ox * k end
			if q.oqv then
				q.oqv, q.oqw = V.qSlerp(q.oqv, q.oqw, zero, 1, 1 - k)
				if q.oqw > 0.99999 then q.oqv, q.oqw = nil, nil end
			end
		end
	end
end

-- 입력 묶음: 최근 몇 틱을 겹쳐 보내 하나쯤 잃어버려도 괜찮게
function Sync.packInput(frame: number, list): buffer
	local n = #list
	local b = buffer.create(5 + n * 3)
	wu32(b, 0, frame)
	wu8(b, 4, n)
	for i, q in list do
		local o = 5 + (i - 1) * 3
		wi8(b, o, floor(clamp(q.x, -1, 1) * 127 + 0.5))
		wi8(b, o + 1, floor(clamp(q.z, -1, 1) * 127 + 0.5))
		wu8(b, o + 2, (if q.jump then 1 else 0) + (if q.grab then 2 else 0) + (if q.giveup then 4 else 0))
	end
	return b
end
function Sync.readInput(b: buffer): (number, any)
	if typeof(b) ~= "buffer" or buffer.len(b) < 5 then return 0, {} end
	local n = ru8(b, 4)
	if n > 24 or buffer.len(b) ~= 5 + n * 3 then return 0, {} end
	local out = {}
	for i = 1, n do
		local o = 5 + (i - 1) * 3
		local f = ru8(b, o + 2)
		out[i] = { x = clamp(ri8(b, o) / 127, -1, 1), z = clamp(ri8(b, o + 1) / 127, -1, 1), jump = bit32.band(f, 1) > 0, grab = bit32.band(f, 2) > 0, giveup = bit32.band(f, 4) > 0 }
	end
	return ru32(b, 0), out
end
return Sync
