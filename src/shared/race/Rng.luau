--!strict
--!native
-- 씨앗이 같으면 누구에게나 같은 순서로 나오는 난수. 코스를 서버와 모든 화면이 따로 지어도 똑같아진다.
local band, bxor, rshift, lshift = bit32.band, bit32.bxor, bit32.rshift, bit32.lshift
local function imul(a: number, b: number): number
	return band(band(a, 0xffff) * b % 4294967296 + lshift(band(rshift(a, 16) * band(b, 0xffff), 0xffff), 16), 0xffffffff)
end
return function(seed: number): () -> number
	local a = band(seed, 0xffffffff)
	return function()
		a = band(a + 0x6d2b79f5, 0xffffffff)
		local t = imul(bxor(a, rshift(a, 15)), bit32.bor(1, a))
		t = bxor(band(t + imul(bxor(t, rshift(t, 7)), bit32.bor(61, t)), 0xffffffff), t)
		return bxor(t, rshift(t, 14)) / 4294967296
	end
end
