--!nonstrict
--!native
--!optimize 2
-- 구간 열여섯 가지. 좌표는 구간 들머리의 바닥 가운데가 원점, +z가 앞.
-- 하나하나를 세 단어로 설명할 수 있어야 한다: "가짜 벽 뚫기", "뿅망치 사이 빠져나가기" …
local V = require("../sim/Vec")
local S = require("./Shapes")
local create = vector.create
local box, cyl, cap, ball = S.box, S.cyl, S.cap, S.ball
local qMul, qAxis, clamp = V.qMul, V.qAxis, V.clamp
local sin, cos, floor, abs, max, min, pi = math.sin, math.cos, math.floor, math.abs, math.max, math.min, math.pi
local X, Y, Z = create(1, 0, 0), create(0, 1, 0), create(0, 0, 1)
local TAU = pi * 2
local function frac(x) return x - floor(x) end
local function ease(x) return x * x * (3 - 2 * x) end
local hyp = V.hyp

return function(Course)
	local qe = Course.qe
	local G = {}

	-- 바닥 양옆의 통통한 난간
	local function rails(s, z0, z1, w, o)
		o = o or {}
		for e = -1, 1, 2 do
			local l, r = z1 - z0, o.r or 0.3
			s:add({ kind = "rail", p = create(e * (w / 2 - r * 0.2), (o.y or 0) + 0.24, (z0 + z1) / 2), rx = pi / 2, look = { r = r, l = l, c = if e > 0 then 0 else 1 }, parts = { { s = cap(r, l - r * 2), role = "solid" } } })
		end
	end

	-- 출발: 스무 자리. 신호가 울리면 앞의 막대가 솟는다
	function G.start(s)
		s.L, s.W = 19, 16
		s:floor(0, 0, 9.5, 16, 19, { look = { pat = "start" } })
		rails(s, 0, 19, 16)
		s:add({ kind = "wall", p = create(0, 1.3, 0.3), look = { w = 16, h = 2.6, l = 0.8, pat = "back" }, parts = { { s = box(16, 2.6, 0.8), role = "solid" } } })
		local qv, qw = qAxis(Z, pi / 2)
		s:add({ kind = "gate", p = create(0, 0.85, 14.6), look = { w = 15 }, st = { k = 0 }, parts = { { s = cap(0.34, 14.6), qv = qv, qw = qw, role = "solid" } },
			step = function(b, r, dt) if r.phase ~= "wait" and r.phase ~= "count" and b.st.k < 1 then b.st.k = min(1, b.st.k + dt * 2.6) end end,
			place = function(b, p, v, w) return p + create(0, ease(b.st.k) * 5.2, 0), v, w end })
		s.slots = {}
		for r = 0, 3 do
			for c = 0, 4 do table.insert(s.slots, { (c - 2) * 2.7 + (if r % 2 == 1 then 0.6 else -0.6), 12.6 - r * 2.5 }) end
		end
		s.arch = 14.6
	end

	-- 쉬는 자리: 여기를 지나면 다시 떨어져도 여기서 시작한다. 양옆 상자에서 새 물건을 꺼낼 수 있다.
	-- 앞뒤 구간의 폭에 맞춘 널찍한 광장 둘을 꺾어 붙이고 가에 난간을 둘렀다: 쉬는 자리에서는 그냥 달리다가 빠질 일이 없다
	function G.pad(s, o)
		s.L, s.turn, s.W = 11, o.turn or 0, 12
		local c = s.L / 2
		s.cp, s.arch = { z = c }, c
		table.insert(s.course.cps, s)
		s.seal = function(wi, wo, ni, no) -- wi·wo: 들머리와 날머리 폭, ni·no: 이웃 구간 입구의 폭
			local t = s.turn
			local w, D = min(wi, wo), max(wi, wo) / 2 * math.tan(abs(t) / 2) + 0.05
			local sn, k = sin(t), cos(t)
			local function out(x, z) return { x * k + z * sn, c - x * sn + z * k } end
			s.W, s.hw = w, { wi, wo }
			s:floor(0, 0, (c + D) / 2, wi, c + D, { look = { apron = 1 } })
			local q = out(0, (c - D) / 2)
			s:floor(q[1], -0.012, q[2], wo, c + D, { ry = t, look = { apron = 1 } })
			s:add({ kind = "pad", p = create(0, 0.03 - 0.17, c), look = { r = 4.3, h = 0.34 }, parts = { { s = cyl(4.3, 0.34), role = "floor" } } })
			local function bar(a, b, kind, col)
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local l = hyp(dx, dz)
				if l < 0.5 then return end
				s:add({ kind = kind, p = create((a[1] + b[1]) / 2, 0.24, (a[2] + b[2]) / 2), rx = pi / 2, ry = math.atan2(dx, dz), look = { r = 0.3, l = l + 0.3, c = col }, parts = { { s = cap(0.3, l - 0.3), role = "solid" } } })
			end
			for e = -1, 1, 2 do
				local g = if e * math.sign(t) >= 0 then 1 else -1
				local x0, x1 = e * (wi / 2 - 0.06), e * (wo / 2 - 0.06)
				local P2, P3, C1 = { x0, c - g * D - 0.7 }, out(x1, g * D + 0.7), if e > 0 then 0 else 1
				bar({ x0, 0 }, P2, "rail", C1)
				bar(P2, P3, "rail", C1)
				bar(P3, out(x1, c), "rail", C1)
				-- 다음 구간의 입구가 좁으면 그만큼 앞을 막아 준다
				if wo - no > 1 then bar(out(e * (no / 2 + 0.32), c - 0.36), out(e * (wo / 2 - 0.36), c - 0.36), "guard", 1 - C1) end
				if wi - ni > 1 then bar({ e * (ni / 2 + 0.32), 0.36 }, { e * (wi / 2 - 0.36), 0.36 }, "guard", 1 - C1) end
			end
			local bx = w / 2 - 1.5
			s.boxes = {}
			for e = -1, 1, 2 do
				local x = e * bx
				s:add({ kind = "dispenser", p = create(x, 0.95, c), ry = -e * 0.5, look = { e = e }, parts = { { s = box(1.5, 1.9, 1.3), role = "solid" } } })
				table.insert(s.boxes, { x - e * 1.0, c - 0.7, x })
			end
		end
	end

	-- 1. 가짜 벽 뚫기: 상자 벽 다섯 칸 가운데 빈 상자로 쌓은 것만 무너진다
	function G.doors(s, o, R)
		local n, w, H = 5, 3, 3
		local rows = o.rows or { 3, 2, 2 }
		s.L, s.W = #rows * 9 + 4, n * w
		s:floor(0, 0, s.L / 2, s.W, s.L)
		rails(s, 0, s.L, s.W)
		s.rows = {}
		for r, fakes in rows do
			local z = 8 + (r - 1) * 9
			local idx, F = { 0, 1, 2, 3, 4 }, {}
			for _ = 1, fakes do F[table.remove(idx, floor(R() * #idx) + 1)] = true end
			for i = 0, n do s:add({ kind = "post", p = create((i - n / 2) * w, H / 2 + 0.1, z), look = { h = H + 0.2, r = 0.26 }, parts = { { s = cap(0.26, H - 0.3), role = "solid" } } }) end
			local row = { z = z, doors = {} }
			for i = 0, n - 1 do
				local x, fake = (i - n / 2 + 0.5) * w, F[i] == true
				local b = s:add({ kind = "stack", p = create(x, H / 2, z), look = { w = w - 0.5, h = H, l = 0.86, fake = fake, seed = floor(R() * 1e6) }, st = { fake = fake }, parts = { { s = box(w - 0.48, H, 0.86), role = "solid" } } })
				table.insert(row.doors, { x = x, fake = fake, b = b })
			end
			table.insert(s.rows, row)
		end
		-- 미리 문 하나를 점찍고 달린다. 막히면 뚫린 곳이나 다른 문으로 간다. 앞사람이 뚫은 문을 따라가는 이는 일부뿐
		s.guide = function(bot, L)
			local ri
			for i, q in s.rows do if q.z > L.z - 0.9 then ri = i break end end
			if not ri then return nil end
			local r = s.rows[ri]
			local k, M, D = s.i * 10 + ri, bot.mem, r.doors
			local no = M["n" .. k] or {}
			M["n" .. k] = no
			local cur = M["d" .. k]
			local function open()
				local b, best = nil, 1e9
				for i, q in D do
					local e = abs(q.x - L.x)
					if q.b.dead and e < best then best, b = e, i end
				end
				return b, best
			end
			local function near(skip)
				local A = {}
				for i in D do if not (skip and no[i]) then table.insert(A, i) end end
				table.sort(A, function(a, b) return abs(D[a].x - L.x) < abs(D[b].x - L.x) end)
				return A
			end
			if cur and bot.bumped == D[cur].b.id then
				no[cur] = true
				bot.bumped = -1
				local b = open()
				if b and bot.R() < 0.8 then
					cur = b
				else
					local A = near(true)
					cur = A[floor(bot.R() * min(2, #A)) + 1] or b or 1
				end
				M["d" .. k] = cur
			end
			if not cur then
				local b, best = open()
				if b and bot.R() < (if best < 2.4 then 0.7 else 0.28) then cur = b else cur = near()[floor(bot.R() * bot.R() * 4) + 1] end
				M["d" .. k] = cur
			end
			local d = D[cur]
			local off = abs(L.x - d.x) > 0.95
			return d.x + bot.lane * 0.45, if off then (if L.z > r.z - 2.1 then r.z - 1.9 else max(L.z + 1.5, r.z - 2.2)) else r.z + 2.5
		end
	end

	-- 2. 컨베이어 거슬러 오르기: 상자가 마주 떠내려온다
	function G.belts(s, o, R)
		s.L, s.W = 32, 14.4
		local w = 4.6
		s:floor(0, 0, 1.5, s.W, 3)
		s:floor(0, 0, 16, s.W, 3.2)
		s:floor(0, 0, 30.5, s.W, 3)
		rails(s, 0, s.L, s.W)
		s.lanes = {}
		for h, ab in { { 3, 14.4 }, { 17.6, 29 } } do
			local a, b = ab[1], ab[2]
			local fast = (floor(R() * 2) * 2 + h - 1) % 3
			local row = {}
			for i = 0, 2 do
				local v = if i == fast then 3.4 else -(2.6 + R() * 0.9)
				local x = (i - 1) * (w + 0.15)
				s:floor(x, 0, (a + b) / 2, w, b - a, { kind = "belt", belt = create(0, 0, v), look = { v = v, pat = "belt" } })
				table.insert(row, { x = x, v = v })
				if v < 0 then
					local len = b - a + 2.6
					local N = max(1, floor(len / 5.8))
					local g, off = len / N, 0
					off = R() * g
					for k = 0, N - 1 do
						local sz = 1.25 + R() * 0.35
						local dx, ry = (R() - 0.5) * (w - sz - 0.5), (R() - 0.5) * 0.5
						s:add({ kind = "crate", p = create(x + dx, 0, 0), ry = ry, look = { w = sz, h = sz * 0.86, l = sz, seed = floor(R() * 1e6) }, parts = { { s = box(sz, sz * 0.86, sz), role = "hit", pow = 0.85, soft = 5.2 } },
							move = function(t, p, qv, qw) -- 끝에서 고꾸라지며 투입구 솔 사이로 빠지고, 처음에 솔을 비집고 올라온다
								local z = a - 1.3 + frac((v * t + off + k * g) / len) * len
								local zi, zo = a + 0.55, b - 0.55
								local e, f = clamp(1 - (z - zi) / 1.05, 0, 1.6), clamp(1 - (zo - z) / 1.05, 0, 1.6)
								local hh = max(e, f)
								local m = min(1, hh)
								local v2, w2 = qv, qw
								if m > 0 then v2, w2 = qMul(qv, qw, qAxis(X, (if f > e then 1 else -1) * m * 1.15)) end
								return create(p.x, sz * 0.43 + 0.01 - m * m * sz * 1.05 - max(0, hh - 1) * 4, clamp(z, zi, zo)), v2, w2
							end })
					end
				end
			end
			table.insert(s.lanes, { a = a, b = b, row = row })
		end
		s.guide = function(bot, L)
			local hi = if L.z < 15.8 then 1 else 2
			local row, k = s.lanes[hi].row, "b" .. s.i .. hi
			if not bot.mem[k] then
				local f = 1
				for i, q in row do if q.v > 0 then f = i end end
				bot.mem[k] = if bot.R() < 0.35 + 0.5 * bot.skill then f else floor(bot.R() * 3) + 1
			end
			return row[bot.mem[k]].x + bot.lane * 1.3, L.z + 5
		end
	end

	-- 3. 돌아가는 봉 넘기
	function G.sweep(s, o, R)
		local r, w, arms, a0 = 8.6, 0.92 * s.m, 2, R() * TAU
		s.L, s.W, s.inW = r * 2, 14, 11.6
		for _, z in { 1.7, s.L - 1.7 } do s:floor(0, -0.03, z, s.inW, 3.4) end
		s:add({ kind = "round", p = create(0, -0.45, r), look = { r = r, pat = "round" }, parts = { { s = cyl(r, 0.9), role = "floor" } } })
		s:add({ kind = "hub", p = create(0, 0.7, r), look = { r = 1.15, h = 1.4 }, parts = { { s = cyl(1.15, 1.4), role = "solid" } } })
		local len, P = r - 1.5, {}
		for i = 0, arms - 1 do
			local a, d = i / arms * TAU, 1.15 + len / 2
			local qv, qw = qe(pi / 2, a, 0)
			P[i + 1] = { s = cap(0.27, len - 0.54), p = create(sin(a) * d, 0, cos(a) * d), qv = qv, qw = qw, role = "hit", pow = 0.8 }
		end
		s:add({ kind = "sweeper", p = create(0, 0.45, r), look = { len = len, r = 0.27, arms = arms, r0 = 1.15 }, parts = P,
			move = function(t, p) return p, qAxis(Y, a0 + w * t * (1 + 0.006 * min(t, 60))) end })
		s.guide = function(bot, L)
			if L.z < r + 1 then return (if bot.lane < 0 then -1 else 1) * (2.6 + abs(bot.lane) * 2.6), r + 0.5 end
			return bot.lane * 3, s.L + 4
		end
	end

	-- 4. 흔들리는 도장 피하기: 좁은 다리 위로 커다란 도장이 오간다
	function G.pend(s, o, R)
		local n, gap, T, H, Lr, a0, W = o.n or 4, 6.2, 3.3, 7.7, 6.35, R() * TAU, 5.6
		s.L, s.W = n * gap + 5, W
		s:floor(0, 0, s.L / 2, W, s.L, { look = { pat = "bridge" } })
		s.frames = {}
		for i = 0, n - 1 do
			local z, ph = 4.4 + i * gap, a0 + i * 1.9 * s.m
			table.insert(s.frames, { z = z, H = H, w = W / 2 + 6.2 })
			s:add({ kind = "stamp", p = create(0, H, z), look = { len = Lr, r = 1.02, h = 1.5, i = i, H = H }, parts = { { s = cyl(1.02, 1.5), p = create(0, -Lr, 0), role = "hit", pow = 1 } },
				move = function(t, p) return p, qAxis(Z, sin(t / T * TAU + ph) * 1.02) end })
		end
	end

	-- 5. 구르는 통 건너기
	function G.drums(s, o, R)
		local n, r, gap, W = o.n or 5, 1.95, 4.32, 9.6
		s.L, s.W = n * gap + 2.75, W
		s:floor(0, 0, 0.6, W, 1.2)
		s:floor(0, 0, s.L - 0.6, W, 1.2)
		local e0 = if R() < 0.5 then 1 else -1
		local bv, bw = qAxis(Z, pi / 2)
		for i = 0, n - 1 do
			local v, z = (if i % 2 == 1 then -1 else 1) * e0 * (1.3 + R()), 1.2 + 0.32 + r + i * gap
			s:add({ kind = "drum", p = create(0, -r + 0.05, z), qv = bv, qw = bw, look = { r = r, w = W, v = v, i = i }, parts = { { s = cyl(r, W), role = "floor" } },
				move = function(t, p, qv, qw)
					local av, aw = qAxis(X, v / r * t % TAU)
					return p, qMul(av, aw, qv, qw)
				end })
		end
		-- 통 사이 골에 깔린 긴 베개: 골이 깊어 갇히는 일이 없게
		for i = 0, n do
			local ends = i == 0 or i == n
			local z = if i == n then s.L - 1.12 elseif i > 0 then 1.2 + 0.32 + r + (i - 0.5) * gap else 1.12
			local q = if ends then 0.5 else 0.42 -- 양 끝 베개는 바닥 높이까지 올라와 디딤돌이 된다
			s:add({ kind = "rail", p = create(0, if ends then -0.56 else -1.12, z), qv = bv, qw = bw, look = { r = q, l = W - 1.2, c = 2 }, parts = { { s = cap(q, W - 1.2), role = "floor" } } })
		end
	end

	-- 6. 회전판 갈아타기
	function G.discs(s, o, R)
		local r, g, n = 5.1, 11.3, o.n or 3
		s.L, s.W = n * g + 2.4, 11
		s:floor(0, 0, 0.45, 11, 0.9)
		s:floor(0, 0, s.L - 0.45, 11, 0.9)
		for i = 0, n - 1 do
			local z, w, a0, m = 1.2 + g / 2 + i * g, (if i % 2 == 1 then -1 else 1) * s.m * (0.72 + i * 0.1), R() * TAU, if i == 1 then 3 else 4
			local parts = { { s = cyl(r, 0.7), p = create(0, -0.35, 0), role = "floor" }, { s = cyl(0.95, 0.9), p = create(0, 0.45, 0), role = "solid", look = { hub = 1 } } }
			for k = 0, m - 1 do
				local a = k / m * TAU
				table.insert(parts, { s = cap(0.42, 0.75), p = create(sin(a) * 3.15, 0.72, cos(a) * 3.15), role = "bump", pow = 0.55 })
			end
			s:add({ kind = "disc", p = create(0, 0, z), look = { r = r, w = w, i = i, m = m }, parts = parts, move = function(t, p) return p, qAxis(Y, a0 + w * t) end })
		end
	end

	-- 7. 시소: 먼저 간 사람들이 기울여 놓는다
	function G.seesaw(s)
		local n, w, gx, len, rows, MAX = 3, 3.5, 4.15, 10.6, { 7.1, 20.1 }, 0.175
		s.L, s.W = 27.2, 12
		s:floor(0, 0, 0.8, 12, 1.6)
		s:floor(0, 0, 13.6, 12, 2.0)
		s:floor(0, 0, s.L - 0.8, 12, 1.6)
		for r, z in rows do
			for i = 0, n - 1 do
				s:add({ kind = "seesaw", p = create((i - 1) * gx, -0.2, z), look = { w = w, len = len, i = i, r = r }, st = { a = (if i % 2 == 1 then 1 else -1) * MAX * s.m, w = 0 }, parts = { { s = box(w, 0.36, len), p = create(0, 0.02, 0), role = "floor" } },
					step = function(b, race, dt)
						local q, T = b.st, 0
						for _, p in race.runners do
							if p.ground == b and p.L.i == s.i then T += p.L.z - z end
						end
						q.w += (T * 0.2 - q.a * 2.6 - q.w * 1.9) * dt
						q.a += q.w * dt
						if q.net then q.a += (q.net - q.a) * min(1, dt * 4) end -- 서버가 보낸 기울기로 슬그머니 맞춘다
						if abs(q.a) > MAX then
							q.a = MAX * math.sign(q.a)
							if q.w * q.a > 0 then q.w *= -0.15 end
						end
					end,
					place = function(b, p) return p, qAxis(X, b.st.a) end })
			end
		end
		s.guide = function(bot, L)
			local k, z = "w" .. s.i .. (if L.z > 13 then 1 else 0), if L.z > 13 then rows[2] else rows[1]
			bot.mem[k] = bot.mem[k] or floor(bot.R() * n)
			return (bot.mem[k] - 1) * gx + bot.lane * 0.9, max(L.z + 5, if L.z < z - 6 then z else 0)
		end
	end

	-- 8. 밟으면 꺼지는 뽁뽁이. 밟힌 시각(st.at)만 알면 모두가 같은 높이를 본다
	local function sink(u) -- 밟힌 뒤 u초 → 높이
		if u < 0.85 then return -0.05 - 0.04 * sin(u * 60) end
		if u < 2.45 then
			local d = u - 0.85
			local y = -0.05 - (if d < 0.41 then 11 * d * d else 1.85 + 9 * (d - 0.41))
			return max(-5, y)
		end
		return -5 * math.exp(-(u - 2.45) * 5)
	end
	function G.tiles(s, o, R)
		local g, nx, nz, w = 2.75, 5, o.n or 8, 2.42
		s.L, s.W = nz * g + 3, nx * g
		s:floor(0, 0, 0.75, s.W, 1.5)
		s:floor(0, 0, s.L - 0.75, s.W, 1.5)
		local gone = {}
		for j = 1, nz - 2 do if R() < 0.45 then gone[j * nx + floor(R() * nx)] = true end end
		for j = 0, nz - 1 do
			for i = 0, nx - 1 do
				if gone[j * nx + i] then continue end
				s:add({ kind = "tile", p = create((i - 2) * g, -0.25, 1.5 + g / 2 + j * g), look = { w = w, i = i, j = j }, st = { y = 0 }, parts = { { s = box(w, 0.5, w), role = "floor" } },
					step = function(b, race)
						local q = b.st
						if q.at and race.t - q.at > 3.4 then q.at = nil end
						if not q.at and race.phase ~= "count" and race.phase ~= "wait" then
							for _, p in race.runners do
								if p.ground == b and p.sim then
									q.at = race.t
									race:emit({ t = "tileOn", b = b.id, at = race.t })
									break
								end
							end
						end
						local y = if q.at then sink(race.t - q.at) else 0
						if q.y > -0.1 and y <= -0.1 and q.at and race.t - q.at < 1.2 then race:emit({ t = "tileOff", b = b.id }) end
						q.y = y
					end,
					place = function(b, p, v, k) return p + create(0, b.st.y, 0), v, k end,
					live = function(b) return b.st.y > -0.4 end })
			end
		end
	end

	-- 9. 굴러오는 귤 거슬러 오르기
	function G.balls(s, o, R)
		local L, rise, W, r, v = 38, 9.2, 13.4, 1.08, 5.5
		local a = math.atan2(rise, L - 4)
		local sl = (L - 4) / cos(a)
		s.L, s.W, s.dy = L, W, rise
		s:floor(0, 0, 1, W, 2)
		s:floor(0, rise, L - 1, W, 2)
		s:floor(0, rise / 2, L / 2, W, sl + 0.1, { rx = -a, look = { pat = "ramp" } })
		local function yAt(z) return clamp((z - 2) / (L - 4), 0, 1) * rise end
		s.rise = yAt
		local lanes, per = { -4.95, -1.65, 1.65, 4.95 }, 5.8
		s.pipes = lanes
		for e = -1, 1, 2 do s:add({ kind = "rail", p = create(e * (W / 2 - 0.05), rise / 2 + 0.25, L / 2), rx = pi / 2 - a, look = { r = 0.32, l = sl, c = if e > 0 then 0 else 1 }, parts = { { s = cap(0.32, sl - 0.64), role = "solid" } } }) end
		for i1, x in lanes do
			local i = i1 - 1
			local off = (i * 0.37 + R() * 0.12) * per
			local N = math.ceil(((L + 5) / v + 0.62) / per)
			for k = 0, N - 1 do
				s:add({ kind = "orange", p = create(x, 0, 0), look = { r = r, seed = i * 10 + k }, parts = { { s = ball(r), role = "hit", pow = 0.85 } },
					move = function(t, p)
						local u, F = frac((t + off) / (per * N) + k / N) * per * N, 0.62
						local d = max(0, u - F) * v
						local z = L - 0.6 - d
						local over = max(0, 0.4 - z)
						local y = yAt(z) + r / cos(a) - 0.02 - over * over * 1.6 - (if d > L + 4.6 then 30 else 0) + (if u < F then 4 * (1 - (u / F) * (u / F)) else 0)
						return create(p.x + sin(d * 0.21 + i) * 0.12, y, z), qAxis(X, -d / r)
					end })
			end
		end
		rails(s, 0, 2.5, W) -- 비탈 위아래 끝까지 난간을 잇는다
		rails(s, L - 2.5, L, W, { y = rise })
		for _, q in { { 10, -3.3 }, { 10, 3.3 }, { 18.5, 0 }, { 27, -3.3 }, { 27, 3.3 } } do
			s:add({ kind = "block", p = create(q[2], yAt(q[1]) + 0.6, q[1]), rx = -a, look = { w = 1.05, h = 1.35, l = 0.8 }, parts = { { s = box(1.05, 1.35, 0.8), role = "solid" } } })
		end
	end

	-- 10. 뿅망치 사이 빠져나가기
	function G.hammers(s, o, R)
		local n, gap, W, T, a0, r, h, len = o.n or 4, 6, 7.6, 3.5, R(), 1.48, 2.5, 2.95
		s.L, s.W = n * gap + 4, W
		s:floor(0, 0, s.L / 2, W, s.L)
		-- 한 바퀴: 들고 있기 → 움찔(예고) → 내려치기 → 눌러 두기 → 천천히 들기
		local function ang(u)
			u *= T
			local up = 1.45
			if u < 0.75 then return up end
			if u < 1.15 then return up + 0.16 * sin((u - 0.75) / 0.4 * pi * 0.5) end
			if u < 1.29 then
				local k = (u - 1.15) / 0.14
				return (up + 0.16) * (1 - k * k)
			end
			if u < 1.75 then return 0.035 * math.exp(-(u - 1.29) * 9) * abs(sin((u - 1.29) * 26)) end
			return up * ease(min(1, (u - 1.75) / max(0.4, T - 1.95)))
		end
		for i = 0, n - 1 do
			for e = -1, 1, 2 do
				local z, ph, px = 4.6 + i * gap, a0 + i * 0.31 + (if e > 0 then 0.5 else 0), e * (len + 1.85)
				local qv, qw = qAxis(Z, pi / 2)
				s:add({ kind = "hammer", p = create(px, h / 2, z), look = { e = e, r = r, h = h, len = len, i = i, z = z }, st = { ph = ph, T = T },
					parts = { { s = cyl(r, h), p = create(-e * len, 0, 0), role = "hit", pow = 1, look = { head = 1 } }, { s = cap(0.17, len - r - 0.1), p = create(-e * (len - r) / 2, 0, 0), qv = qv, qw = qw, role = "hit", pow = 0.6 } },
					move = function(t, p) return p, qAxis(Z, -e * ang(frac(t / T + ph))) end })
			end
		end
		s.hamAt = function(t, b) return frac(t / T + b.st.ph) * T end
	end

	-- 11. 물미끄럼틀
	function G.slide(s, o, R)
		local drop, L, W, flat = o.drop or 12, o.L or 44, 9.4, 5
		local run = L - 2 - flat
		local a = math.atan2(drop, run)
		local sl = run / cos(a)
		s.L, s.W, s.dy, s.wet = L, W, -drop, true
		local function yAt(z) return -clamp((z - 2) / run, 0, 1) * drop end
		s.rise = yAt
		s:floor(0, 0, 1, W, 2)
		s:floor(0, -drop, L - flat / 2, W, flat, { look = { pat = "pool" } })
		s:add({ kind = "chute", p = create(0, -drop / 2 - 0.45 / cos(a), 2 + run / 2), rx = a, look = { w = W, l = sl, h = 0.9 }, parts = { { s = box(W, 0.9, sl + 0.16), role = "floor", look = { wet = 1 } } } })
		for e = -1, 1, 2 do s:add({ kind = "rail", p = create(e * (W / 2 + 0.2), -drop / 2 + 0.42, 2 + run / 2), rx = pi / 2 + a, look = { r = 0.62, l = sl + 1.2, c = 2 }, parts = { { s = cap(0.62, sl), role = "solid" } } }) end
		for i, z in { 10, 17.5, 25, 32 } do
			for _, x in if i % 2 == 0 then { -2.9, 0, 2.9 } else { -1.45, 1.45 } do
				if R() < 0.12 then continue end
				s:add({ kind = "bollard", p = create(x, yAt(z) + 0.75, z), look = { r = 0.48, h = 1.7, i = i - 1 }, parts = { { s = cap(0.48, 0.75), role = "bump", pow = 0.8 } } })
			end
		end
	end

	-- 12. 오르락내리락 상자 타기
	function G.lifts(s, o, R)
		local n, up, d, led, wi, gx, T = o.n or 3, 2.25, 4.4, 2.5, 3.5, 4.0, 4.4
		s.L, s.W, s.dy = 2.4 + n * (d + led + 0.3), 12, up * n
		s:floor(0, 0, 1.2, 12, 2.4)
		local lv = {}
		for r = 0, n - 1 do
			local z0, y0 = 2.4 + r * (d + led + 0.3), r * up
			local q = { z0, y0, lifts = {} }
			table.insert(lv, q)
			s:floor(0, y0 + up, z0 + d + 0.2 + led / 2, 12, led + (if r == n - 1 then 0.1 else 0), { look = { ledge = 1 } })
			local a0 = R()
			for i = 0, 2 do
				local ph = a0 + i * 0.36
				q.lifts[i] = s:add({ kind = "lift", p = create((i - 1) * gx, y0 - 0.5, z0 + d / 2 + 0.06), look = { w = wi, l = d - 0.12, h = 1.0, r = r, i = i }, parts = { { s = box(wi, 1.0, d - 0.12), role = "floor" } },
					move = function(t, p, qv, qw)
						local u = frac(t / T + ph)
						return p + create(0, up * (if u < 0.30 then 0 elseif u < 0.52 then ease((u - 0.30) / 0.22) elseif u < 0.80 then 1 else 1 - ease((u - 0.80) / 0.20)), 0), qv, qw
					end })
			end
		end
		s.rise = function(z)
			local y = 0
			for _, q in lv do
				if z > q[1] + d then y = q[2] + up elseif z > q[1] then y = q[2] + up * (z - q[1]) / d end
			end
			return y
		end
		s.liftZ = {}
		for i, q in lv do s.liftZ[i] = { q[1], q[2], q[1] + d } end
		s.guide = function(bot, L)
			for r, q in lv do
				if L.z >= q[1] + d + 0.15 then continue end
				local z0, y0, k = q[1], q[2], "l" .. s.i .. r
				if L.z < z0 - 0.1 then
					local best, bi = 1e9, 1
					for i = 0, 2 do
						local low = q.lifts[i].pos.y - s.o.y + 0.5 - y0
						local sc = abs((i - 1) * gx - L.x) * 0.35 + (if low < 0.45 then 0 else 3 + low) + (if bot.mem[k] == i then -0.8 else 0)
						if sc < best then best, bi = sc, i end
					end
					bot.mem[k] = bi
					if best < 3 then return (bi - 1) * gx + bot.lane * 0.8, z0 + d * 0.55, false end
					return (bi - 1) * gx + bot.lane * 0.8, z0 - 0.75, true
				end
				local x = ((bot.mem[k] or 1) - 1) * gx
				if L.y - (y0 + up) > -0.42 then return x + bot.lane, z0 + d + 1.4 end
				return x + bot.lane * 0.8, z0 + d * 0.55, true
			end
			return nil
		end
	end

	-- 13. 풍선 기둥 숲
	function G.bumps(s, o, R)
		s.L, s.W = 27, 13
		s:floor(0, 0, s.L / 2, s.W, s.L)
		rails(s, 0, s.L, s.W)
		for j1, z in { 5, 10.3, 15.6, 20.9 } do
			local j = j1 - 1
			local n, ph, T = if j % 2 == 1 then 3 else 4, R() * TAU, 3.2 + R()
			for i = 0, n - 1 do
				s:add({ kind = "bollard", p = create((i - (n - 1) / 2) * 3.35, 0.95, z), look = { r = 0.62, h = 1.9, i = i + j, move = 1 }, parts = { { s = cap(0.62, 0.7), role = "bump", pow = 1 } },
					move = function(t, p, qv, qw) return p + create(sin(t / T * TAU + ph) * 1.35 * (if j % 2 == 1 then -1 else 1), 0, 0), qv, qw end })
			end
		end
	end

	-- 결승선. 물건을 던져 넣어도 된다
	function G.finish(s)
		s.L, s.W = 24, 14
		s:floor(0, 0, 12, 14, 24, { look = { pat = "finish", line = 9.5 } })
		rails(s, 0, 24, 14)
		local qv, qw = qAxis(Z, pi / 2)
		for _, z in { 3.0, 6.0 } do s:add({ kind = "hump", p = create(0, -0.1, z), qv = qv, qw = qw, look = { r = 0.42, l = 13.2 }, parts = { { s = cap(0.42, 12.4), role = "solid" } } }) end
		s.goal, s.arch = 9.5, 9.5
		s:add({ kind = "wall", p = create(0, 1.6, 23.6), look = { w = 14, h = 3.2, l = 0.8, pat = "goal" }, parts = { { s = box(14, 3.2, 0.8), role = "solid" } } })
	end

	-- 마지막: 상자 계단 꼭대기의 초인종을 먼저 누르기
	function G.summit(s, o)
		local n, st, d, W = o.n or 6, 0.84, 3.2, 9.6
		s.L, s.W, s.dy = 2 + n * d + 11, W, n * st
		s:floor(0, 0, 1, W, 2)
		for i = 0, n - 1 do s:floor(0, (i + 1) * st, 2 + i * d + d / 2, W - i * 0.25, d + 0.02, { h = st + 0.9, kind = "step", look = { i = i, n = n } }) end
		local y, z = n * st, 2 + n * d
		s:floor(0, y, z + 5.5, W + 1.4, 11, { h = 1.3, look = { pat = "summit" } })
		s.rise = function(q) return clamp(math.ceil((q - 2) / d), 0, n) * st end
		s.goal, s.goalR = z + 5.8, { 0, y, z + 7.6, 1.9 }
		s:add({ kind = "house", p = create(0, y + 1.9, z + 9.6), look = { w = 7.2, h = 3.8, l = 2.2 }, parts = { { s = box(7.2, 3.8, 2.2), role = "solid" } } })
		s.house, s.stand = { 0, y, z + 8.5 }, { 0, y, z + 5.2 }
		s.podium = s:add({ kind = "podium", p = create(0, y + 0.45, z + 5.2), look = { r = 1.0, h = 0.9 }, st = { on = false }, parts = { { s = cyl(1.0, 0.9), role = "floor" } }, step = function() end,
			place = function(b, p, v, w) return if b.st.on then p else p - create(0, 60, 0), v, w end })
		s.guide = function(bot, L)
			if L.z > z - 1 then return bot.lane * 0.4, z + 8 end
			return nil
		end
	end
	return G
end
