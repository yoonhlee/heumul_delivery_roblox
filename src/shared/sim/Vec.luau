--!strict
--!native
--!optimize 2
-- 벡터와 사원수. 벡터는 엔진 기본형(vector == Vector3)을 그대로 써서 빠르고, 사원수는 (벡터부, w) 두 값으로 다닌다.
-- 이 폴더(sim)는 로블록스 기능을 하나도 쓰지 않는다. 그래서 Studio 없이도 똑같이 돌려 시험할 수 있다.
local create, dot, cross = vector.create, vector.dot, vector.cross
local V = {}

V.zero = vector.zero
V.up = create(0, 1, 0)

function V.clamp(x: number, a: number, b: number): number
	return if x < a then a elseif x > b then b else x
end

function V.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function V.smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function V.wrapPi(a: number): number
	return (a + math.pi) % (math.pi * 2) - math.pi
end

function V.hyp(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

-- 사원수
function V.qAxis(axis: vector, angle: number): (vector, number)
	return axis * math.sin(angle / 2), math.cos(angle / 2)
end

function V.qMul(av: vector, aw: number, bv: vector, bw: number): (vector, number)
	return av * bw + bv * aw + cross(av, bv), aw * bw - dot(av, bv)
end

function V.qRot(qv: vector, qw: number, p: vector): vector
	local t = cross(qv, p) * 2
	return p + t * qw + cross(qv, t)
end

function V.qInv(qv: vector, qw: number): (vector, number)
	return -qv, qw
end

function V.qNorm(qv: vector, qw: number): (vector, number)
	local l = math.sqrt(dot(qv, qv) + qw * qw)
	return qv / l, qw / l
end

-- 세 축(오른쪽, 위, 앞)
function V.qAxes(qv: vector, w: number): (vector, vector, vector)
	local x, y, z = qv.x, qv.y, qv.z
	return create(1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w)),
		create(2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w)),
		create(2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y))
end

-- 상대 회전을 회전축*각도로
function V.qLog(qv: vector, qw: number): vector
	if qw < 0 then
		qv, qw = -qv, -qw
	end
	local s = vector.magnitude(qv)
	if s < 1e-7 then
		return qv * 2
	end
	return qv * (2 * math.atan2(s, qw) / s)
end

function V.qSlerp(av: vector, aw: number, bv: vector, bw: number, t: number): (vector, number)
	local d = dot(av, bv) + aw * bw
	if d < 0 then
		bv, bw, d = -bv, -bw, -d
	end
	if d > 0.9995 then
		return V.qNorm(av + (bv - av) * t, aw + (bw - aw) * t)
	end
	local th = math.acos(d)
	local s = math.sin(th)
	local ka, kb = math.sin((1 - t) * th) / s, math.sin(t * th) / s
	return av * ka + bv * kb, aw * ka + bw * kb
end

-- z → y → x 차례로 돌리는 자세 (물건 가지의 쉬는 자세)
function V.qEuler(r: { number }): (vector, number)
	local zv, zw = V.qAxis(create(0, 0, 1), r[3])
	local yv, yw = V.qAxis(create(0, 1, 0), r[2])
	local xv, xw = V.qAxis(create(1, 0, 0), r[1])
	local v, w = V.qMul(zv, zw, yv, yw)
	return V.qMul(v, w, xv, xw)
end

function V.capLen(v: vector, m: number): vector
	local l = vector.magnitude(v)
	return if l > m then v * (m / l) else v
end

return V
