--!strict
--!native
--!optimize 2
-- 그림용 잡음: 원본 웹 게임과 한 자리까지 같은 값이 나온다. 그래서 바위와 나무가 원본과 같은 자리에 선다.
local floor, abs, min = math.floor, math.abs, math.min
local bxor, rshift = bit32.bxor, bit32.rshift
local N = {}
local M32 = 4294967296
-- 32비트 곱셈의 아래쪽 (b 는 양수)
local function imul(a: number, b: number): number
	local al = a % 65536
	return ((a - al) / 65536 * b % 65536 * 65536 + al * b) % M32
end
local function h2(i: number, j: number): number
	local n = (imul(i % M32, 374761393) + imul(j % M32, 668265263)) % M32
	n = imul(bxor(n, rshift(n, 13)), 1274126177)
	return bxor(n, rshift(n, 16)) / M32
end
local function vn(x: number, y: number): number
	local i, j = floor(x), floor(y)
	local u, v = x - i, y - j
	u = u * u * u * (u * (u * 6 - 15) + 10)
	v = v * v * v * (v * (v * 6 - 15) + 10)
	local a, b, c, d = h2(i, j), h2(i + 1, j), h2(i, j + 1), h2(i + 1, j + 1)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
end
N.h2, N.vn = h2, vn
function N.fbm(x: number, y: number, o: number): number
	local s, a, n = 0, 0.5, 0
	for _ = 1, o do
		s += a * vn(x, y)
		n += a
		a *= 0.5
		x, y = x * 1.6 - y * 1.2 + 13.7, x * 1.2 + y * 1.6 + 7.3
	end
	return s / n
end
-- 산줄기: 날 선 능선과 갈라지는 골
function N.ridged(x: number, y: number, o: number): number
	local s, a, w = 0, 0.5, 1
	for _ = 1, o do
		local r = 1 - abs(vn(x, y) * 2 - 1)
		r *= r
		s += r * a * w
		w = min(1, r * 1.6)
		a *= 0.5
		x, y = x * 1.6 - y * 1.2 + 31.1, x * 1.2 + y * 1.6 + 17.9
	end
	return s
end
-- 원본의 난수
function N.mulberry(a: number): () -> number
	local bor = bit32.bor
	local function mul(x: number, y: number): number
		local xl = x % 65536
		return (((x - xl) / 65536 * (y % 65536) + xl * ((y - y % 65536) / 65536)) % 65536 * 65536 + xl * (y % 65536)) % M32
	end
	a %= M32
	return function()
		a = (a + 0x6D2B79F5) % M32
		local t = mul(bxor(a, rshift(a, 15)), bor(1, a))
		t = bxor((t + mul(bxor(t, rshift(t, 7)), bor(61, t))) % M32, t)
		return bxor(t, rshift(t, 14)) / M32
	end
end
return N
