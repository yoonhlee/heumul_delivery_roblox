--!nonstrict
--!native
--!optimize 2
-- 미리 뽑아 둔 메시 자료(tools/models)를 읽는다
local create = vector.create
local M = {}
local D = buffer.create(256)
for i = 1, 64 do buffer.writeu8(D, string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i), i - 1) end
function M.decode(s: string): buffer
	local n = #s
	local pad = if string.sub(s, -2) == "==" then 2 elseif string.sub(s, -1) == "=" then 1 else 0
	local src, out = buffer.fromstring(s), buffer.create(n // 4 * 3)
	local o = 0
	for i = 0, n - 4, 4 do
		local a, b, c, d = buffer.readu8(src, i), buffer.readu8(src, i + 1), buffer.readu8(src, i + 2), buffer.readu8(src, i + 3)
		local v = buffer.readu8(D, a) * 262144 + buffer.readu8(D, b) * 4096 + (if c == 61 then 0 else buffer.readu8(D, c)) * 64 + (if d == 61 then 0 else buffer.readu8(D, d))
		buffer.writeu8(out, o, v // 65536)
		buffer.writeu8(out, o + 1, v // 256 % 256)
		buffer.writeu8(out, o + 2, v % 256)
		o += 3
	end
	local r = buffer.create(o - pad)
	buffer.copy(r, 0, out, 0, o - pad)
	return r
end
local cache = {}
-- { p, n, c(hex 정수), b, w, h(금 차례), t, ts(조각), lo, hi }
function M.get(id: string)
	if cache[id] then return cache[id] end
	local src = script.Parent.models:FindFirstChild(id)
	if not src then return nil end
	local B = M.decode(require(src))
	local ru8, ru16, ri8, rf = buffer.readu8, buffer.readu16, buffer.readi8, buffer.readf32
	local nv, nt = ru16(B, 0), ru16(B, 2)
	local lo, hi = create(rf(B, 4), rf(B, 8), rf(B, 12)), create(rf(B, 16), rf(B, 20), rf(B, 24))
	local e = (hi - lo) / 65535
	local m = { nv = nv, nt = nt, lo = lo, hi = hi, p = table.create(nv), n = table.create(nv), c = table.create(nv), b = table.create(nv), w = table.create(nv), h = table.create(nv), t = table.create(nt), ts = table.create(nt) }
	local o = 28
	for i = 1, nv do
		m.p[i] = lo + create(ru16(B, o), ru16(B, o + 2), ru16(B, o + 4)) * e
		m.n[i] = vector.normalize(create(ri8(B, o + 6), ri8(B, o + 7), ri8(B, o + 8)) + create(1e-6, 0, 0))
		m.c[i] = ru8(B, o + 9) * 65536 + ru8(B, o + 10) * 256 + ru8(B, o + 11)
		m.b[i] = create(ru8(B, o + 12), ru8(B, o + 13), ru8(B, o + 14))
		m.w[i] = create(ru8(B, o + 15), ru8(B, o + 16), ru8(B, o + 17)) / 255
		m.h[i] = ru8(B, o + 19) / 255
		o += 20
	end
	for i = 1, nt do
		m.t[i] = create(ru16(B, o) + 1, ru16(B, o + 2) + 1, ru16(B, o + 4) + 1)
		o += 6
	end
	for i = 1, nt do
		m.ts[i] = ru8(B, o) + 1
		o += 1
	end
	m.nb = ru16(B, o) -- 여기까지가 몸통, 뒤는 털과 눈
	cache[id] = m
	return m
end
function M.color(k: number): Color3 return Color3.fromRGB(k // 65536, k // 256 % 256, k % 256) end
return M
