--!nonstrict
-- 로블록스 자료형 흉내. 이름과 뜻은 공식 문서를 따른다. 없는 것을 쓰면 바로 오류가 난다.
local T = {}
local create, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local TYPE = {} -- 메타표 → 자료형 이름
T.TYPE = TYPE
local rawtype = type
local function typeOf(v)
	local t = rawtype(v)
	if t == "vector" then return "Vector3" end
	if t == "table" then
		local m = getmetatable(v)
		return m and TYPE[m] or "table"
	end
	return t
end
T.typeof = typeOf
T.type = function(v)
	local t = rawtype(v)
	if t == "table" then
		local m = getmetatable(v)
		if m and TYPE[m] then return "userdata" end
	end
	return t
end
local function want(v, t, what)
	if typeOf(v) ~= t then error(`{what}: {t} 이어야 하는데 {typeOf(v)}`, 3) end
	return v
end
T.want = want

local function class(name)
	local m: any = {}
	TYPE[m] = name
	m.__newindex = function(_, k) error(`{name}.{tostring(k)} 는 바꿀 수 없다`, 2) end
	return m
end
local function get(name, methods, props)
	return function(self, k)
		local p = props[k]
		if p then return p(self) end
		local m = methods[k]
		if m then return m end
		error(`{tostring(k)} is not a valid member of {name}`, 2)
	end
end

-- ── Vector3 (엔진 기본형) ──
local V3 = {}
local vm = {}
function vm.Dot(a, b) return dot(a, b) end
function vm.Cross(a, b) return cross(a, b) end
function vm.Lerp(a, b, t) return a + (b - a) * t end
function vm.FuzzyEq(a, b, e) return mag(a - b) <= (e or 1e-5) end
function vm.Max(a, b) return vector.max(a, b) end
function vm.Min(a, b) return vector.min(a, b) end
function vm.Abs(a) return vector.abs(a) end
function vm.Floor(a) return vector.floor(a) end
function vm.Ceil(a) return vector.ceil(a) end
function vm.Sign(a) return vector.sign(a) end
function vm.Angle(a, b, axis)
	local c = cross(a, b)
	local r = math.atan2(mag(c), dot(a, b))
	return if axis and dot(c, axis) < 0 then -r else r
end
host.vecmeta({
	__index = function(v, k)
		if k == "Magnitude" then return mag(v) end
		if k == "Unit" then return v / mag(v) end
		local m = vm[k]
		if m then return m end
		error(`{tostring(k)} is not a valid member of Vector3`, 2)
	end,
	__tostring = function(v) return `{v.x}, {v.y}, {v.z}` end,
	__namecall = nil,
})
V3.new = function(x, y, z) return create(x or 0, y or 0, z or 0) end
V3.zero, V3.one = create(0, 0, 0), create(1, 1, 1)
V3.xAxis, V3.yAxis, V3.zAxis = create(1, 0, 0), create(0, 1, 0), create(0, 0, 1)
local NORMAL = { Right = V3.xAxis, Left = -V3.xAxis, Top = V3.yAxis, Bottom = -V3.yAxis, Back = V3.zAxis, Front = -V3.zAxis }
V3.FromNormalId = function(e) return NORMAL[e.Name] end
V3.FromAxis = function(e) return V3[string.lower(e.Name) .. "Axis"] end
T.NORMAL = NORMAL
T.Vector3 = V3

-- ── Vector2 ──
local V2, v2 = {}, class("Vector2")
local function vec2(x, y) return setmetatable({ x = x or 0, y = y or 0 }, v2) end
V2.new = vec2
V2.zero, V2.one, V2.xAxis, V2.yAxis = vec2(0, 0), vec2(1, 1), vec2(1, 0), vec2(0, 1)
v2.__index = get("Vector2", {
	Dot = function(a, b) return a.X * b.X + a.Y * b.Y end,
	Lerp = function(a, b, t) return a + (b - a) * t end,
	Max = function(a, b) return vec2(math.max(a.X, b.X), math.max(a.Y, b.Y)) end,
	Min = function(a, b) return vec2(math.min(a.X, b.X), math.min(a.Y, b.Y)) end,
}, {
	X = function(s) return rawget(s, "x") end, Y = function(s) return rawget(s, "y") end,
	Magnitude = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
	Unit = function(s) return s / s.Magnitude end,
})
local function n2(a) return if rawtype(a) == "number" then vec2(a, a) else a end
v2.__add = function(a, b) return vec2(a.x + b.x, a.y + b.y) end
v2.__sub = function(a, b) return vec2(a.x - b.x, a.y - b.y) end
v2.__mul = function(a, b) a, b = n2(a), n2(b) return vec2(a.x * b.x, a.y * b.y) end
v2.__div = function(a, b) a, b = n2(a), n2(b) return vec2(a.x / b.x, a.y / b.y) end
v2.__unm = function(a) return vec2(-a.x, -a.y) end
v2.__eq = function(a, b) return a.x == b.x and a.y == b.y end
v2.__tostring = function(a) return `{a.x}, {a.y}` end
T.Vector2 = V2

-- ── CFrame: 자리 p, 세 축 r(오른쪽) u(위) b(뒤) ──
local CF, cf = {}, class("CFrame")
local function mk(p, r, u, b) return setmetatable({ p = p, r = r, u = u, b = b }, cf) end
local function unitOr(v, d)
	local l = mag(v)
	return if l > 1e-9 then v / l else d
end
local function ortho(c)
	local b = unitOr(c.b, V3.zAxis)
	local r = unitOr(cross(c.u, b), V3.xAxis)
	return mk(c.p, r, cross(b, r), b)
end
local function look(at, to, up)
	local f = to - at
	if mag(f) < 1e-9 then return mk(at, V3.xAxis, V3.yAxis, V3.zAxis) end
	local b = -vector.normalize(f)
	up = up or V3.yAxis
	local r = cross(up, b)
	if mag(r) < 1e-5 then r = if b.y > 0 then V3.xAxis else V3.xAxis end
	r = vector.normalize(r)
	return mk(at, r, cross(b, r), b)
end
local function axis(a, t)
	a = vector.normalize(a)
	local c, s = math.cos(t), math.sin(t)
	local function f(v) return v * c + cross(a, v) * s + a * (dot(a, v) * (1 - c)) end
	return mk(V3.zero, f(V3.xAxis), f(V3.yAxis), f(V3.zAxis))
end
CF.new = function(x, y, z, ...)
	if x == nil then return CF.identity end
	if rawtype(x) == "vector" then
		if y then return look(x, want(y, "Vector3", "CFrame.new")) end
		return mk(x, V3.xAxis, V3.yAxis, V3.zAxis)
	end
	local n = select("#", ...)
	local p = create(want(x, "number", "CFrame.new"), y, z)
	if n == 0 then return mk(p, V3.xAxis, V3.yAxis, V3.zAxis) end
	local a = { ... }
	if n == 4 then
		local qx, qy, qz, qw = a[1], a[2], a[3], a[4]
		local l = math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw)
		qx /= l qy /= l qz /= l qw /= l
		return mk(p, create(1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy + qz * qw), 2 * (qx * qz - qy * qw)), create(2 * (qx * qy - qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz + qx * qw)), create(2 * (qx * qz + qy * qw), 2 * (qy * qz - qx * qw), 1 - 2 * (qx * qx + qy * qy)))
	end
	assert(n == 9, "CFrame.new 인자 수가 이상하다")
	return mk(p, create(a[1], a[4], a[7]), create(a[2], a[5], a[8]), create(a[3], a[6], a[9]))
end
CF.identity = mk(V3.zero, V3.xAxis, V3.yAxis, V3.zAxis)
CF.lookAt = function(a, b, up) return look(a, b, up) end
CF.lookAlong = function(a, d, up) return look(a, a + d, up) end
CF.fromAxisAngle = axis
CF.fromMatrix = function(p, x, y, z) return mk(p, x, y, z or vector.normalize(cross(x, y))) end
CF.Angles = function(x, y, z) return axis(V3.xAxis, x) * axis(V3.yAxis, y) * axis(V3.zAxis, z) end
CF.fromEulerAnglesXYZ = CF.Angles
CF.fromOrientation = function(x, y, z) return axis(V3.yAxis, y) * axis(V3.xAxis, x) * axis(V3.zAxis, z) end
CF.fromEulerAnglesYXZ = CF.fromOrientation
CF.fromRotationBetweenVectors = function(a, b)
	local c = cross(a, b)
	if mag(c) < 1e-6 then return if dot(a, b) > 0 then CF.identity else axis(if math.abs(a.x) < 0.9 then cross(a, V3.xAxis) else cross(a, V3.yAxis), math.pi) end
	return axis(c, vm.Angle(a, b))
end
local function rot(c, v) return c.r * v.x + c.u * v.y + c.b * v.z end
local function unrot(c, v) return create(dot(c.r, v), dot(c.u, v), dot(c.b, v)) end
cf.__mul = function(a, b)
	if rawtype(b) == "vector" then return a.p + a.r * b.x + a.u * b.y + a.b * b.z end
	return mk(a.p + rot(a, b.p), rot(a, b.r), rot(a, b.u), rot(a, b.b))
end
cf.__add = function(a, v) return mk(a.p + v, a.r, a.u, a.b) end
cf.__sub = function(a, v) return mk(a.p - v, a.r, a.u, a.b) end
cf.__eq = function(a, b) return a.p == b.p and a.r == b.r and a.u == b.u and a.b == b.b end
cf.__tostring = function(c) return `{c.p.x}, {c.p.y}, {c.p.z}, {c.r.x}, {c.u.x}, {c.b.x}, {c.r.y}, {c.u.y}, {c.b.y}, {c.r.z}, {c.u.z}, {c.b.z}` end
local function inv(c)
	local r, u, b = create(c.r.x, c.u.x, c.b.x), create(c.r.y, c.u.y, c.b.y), create(c.r.z, c.u.z, c.b.z)
	return mk(-(r * c.p.x + u * c.p.y + b * c.p.z), r, u, b)
end
local function quat(c)
	local r, u, b = c.r, c.u, c.b
	local t = r.x + u.y + b.z
	if t > 0 then
		local s = math.sqrt(t + 1) * 2
		return (u.z - b.y) / s, (b.x - r.z) / s, (r.y - u.x) / s, s / 4
	elseif r.x > u.y and r.x > b.z then
		local s = math.sqrt(1 + r.x - u.y - b.z) * 2
		return s / 4, (u.x + r.y) / s, (b.x + r.z) / s, (u.z - b.y) / s
	elseif u.y > b.z then
		local s = math.sqrt(1 + u.y - r.x - b.z) * 2
		return (u.x + r.y) / s, s / 4, (b.y + u.z) / s, (b.x - r.z) / s
	end
	local s = math.sqrt(1 + b.z - r.x - u.y) * 2
	return (b.x + r.z) / s, (b.y + u.z) / s, s / 4, (r.y - u.x) / s
end
T.quat = quat
local function axisAngle(c)
	local x, y, z, w = quat(c)
	if w < 0 then x, y, z, w = -x, -y, -z, -w end
	local l = math.sqrt(x * x + y * y + z * z)
	if l < 1e-9 then return V3.xAxis, 0 end
	return create(x / l, y / l, z / l), 2 * math.atan2(l, w)
end
cf.__index = get("CFrame", {
	Inverse = inv,
	Lerp = function(a, b, t)
		local ax, an = axisAngle(mk(V3.zero, unrot(a, b.r), unrot(a, b.u), unrot(a, b.b)))
		local q = mk(a.p + (b.p - a.p) * t, a.r, a.u, a.b)
		return if an < 1e-6 then q else q * axis(ax, an * t)
	end,
	Orthonormalize = ortho,
	ToWorldSpace = function(a, b) return a * b end,
	ToObjectSpace = function(a, b) return inv(a) * b end,
	PointToWorldSpace = function(a, v) return a * v end,
	PointToObjectSpace = function(a, v) return unrot(a, v - a.p) end,
	VectorToWorldSpace = rot,
	VectorToObjectSpace = unrot,
	GetComponents = function(c) return c.p.x, c.p.y, c.p.z, c.r.x, c.u.x, c.b.x, c.r.y, c.u.y, c.b.y, c.r.z, c.u.z, c.b.z end,
	ToAxisAngle = axisAngle,
	ToOrientation = function(c) return math.asin(math.clamp(-c.b.y, -1, 1)), math.atan2(c.b.x, c.b.z), math.atan2(c.r.y, c.u.y) end,
	ToEulerAnglesYXZ = function(c) return math.asin(math.clamp(-c.b.y, -1, 1)), math.atan2(c.b.x, c.b.z), math.atan2(c.r.y, c.u.y) end,
	ToEulerAnglesXYZ = function(c) return math.atan2(-c.b.y, c.b.z), math.asin(math.clamp(c.b.x, -1, 1)), math.atan2(-c.u.x, c.r.x) end,
	FuzzyEq = function(a, b, e) e = e or 1e-5 return mag(a.p - b.p) <= e and mag(a.r - b.r) <= e and mag(a.u - b.u) <= e end,
	AngleBetween = function(a, b) local _, t = axisAngle(inv(a) * b) return t end,
}, {
	Position = function(c) return rawget(c, "p") end,
	Rotation = function(c) return mk(V3.zero, c.r, c.u, c.b) end,
	X = function(c) return c.p.x end, Y = function(c) return c.p.y end, Z = function(c) return c.p.z end,
	LookVector = function(c) return -rawget(c, "b") end, RightVector = function(c) return rawget(c, "r") end, UpVector = function(c) return rawget(c, "u") end,
	XVector = function(c) return rawget(c, "r") end, YVector = function(c) return rawget(c, "u") end, ZVector = function(c) return rawget(c, "b") end,
})
T.CFrame = CF
T.ortho = ortho

-- ── Color3 ──
local C3, c3 = {}, class("Color3")
local function rgb(r, g, b) return setmetatable({ r = r or 0, g = g or 0, b = b or 0 }, c3) end
C3.new = rgb
C3.fromRGB = function(r, g, b) return rgb((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
C3.fromHex = function(h)
	h = string.gsub(h, "#", "")
	local n = tonumber(h, 16)
	assert(#h == 6 and n, "Color3.fromHex: 이상한 색 " .. h)
	return rgb((n // 65536) / 255, (n // 256 % 256) / 255, (n % 256) / 255)
end
C3.fromHSV = function(h, s, v)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	i %= 6
	if i == 0 then return rgb(v, t, p) elseif i == 1 then return rgb(q, v, p) elseif i == 2 then return rgb(p, v, t) elseif i == 3 then return rgb(p, q, v) elseif i == 4 then return rgb(t, p, v) end
	return rgb(v, p, q)
end
local function hsv(c)
	local mx, mn = math.max(c.r, c.g, c.b), math.min(c.r, c.g, c.b)
	local d, h = mx - mn, 0
	if d > 0 then
		if mx == c.r then h = ((c.g - c.b) / d) % 6 elseif mx == c.g then h = (c.b - c.r) / d + 2 else h = (c.r - c.g) / d + 4 end
	end
	return h / 6, if mx > 0 then d / mx else 0, mx
end
C3.toHSV = hsv
c3.__index = get("Color3", {
	Lerp = function(a, b, t) return rgb(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t) end,
	ToHSV = hsv,
	ToHex = function(c) return string.format("%02x%02x%02x", math.round(c.r * 255), math.round(c.g * 255), math.round(c.b * 255)) end,
}, { R = function(c) return rawget(c, "r") end, G = function(c) return rawget(c, "g") end, B = function(c) return rawget(c, "b") end })
c3.__eq = function(a, b) return a.r == b.r and a.g == b.g and a.b == b.b end
c3.__tostring = function(c) return `{c.r}, {c.g}, {c.b}` end
T.Color3 = C3

-- 값 하나를 담는 간단한 자료형들
local function simple(name, fields, methods)
	local m = class(name)
	local props = {}
	for _, f in fields do props[f] = function(s) return rawget(s, "_" .. f) end end
	m.__index = get(name, methods or {}, props)
	m.__eq = function(a, b)
		for _, f in fields do
			if rawget(a, "_" .. f) ~= rawget(b, "_" .. f) then return false end
		end
		return true
	end
	m.__tostring = function(s)
		local o = {}
		for _, f in fields do table.insert(o, tostring(rawget(s, "_" .. f))) end
		return table.concat(o, ", ")
	end
	return m, function(...)
		local o, a = {}, { ... }
		for i, f in fields do o["_" .. f] = a[i] end
		return setmetatable(o, m)
	end
end
local ud, udim = simple("UDim", { "Scale", "Offset" })
ud.__add = function(a, b) return udim(a.Scale + b.Scale, a.Offset + b.Offset) end
ud.__sub = function(a, b) return udim(a.Scale - b.Scale, a.Offset - b.Offset) end
T.UDim = { new = function(s, o) return udim(s or 0, o or 0) end }
local u2, udim2 = simple("UDim2", { "X", "Y" }, { Lerp = function(a, b, t) return T.UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t, a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t) end })
u2.__index = (function(old) return function(s, k) if k == "Width" then k = "X" elseif k == "Height" then k = "Y" end return old(s, k) end end)(u2.__index)
u2.__add = function(a, b) return udim2(a.X + b.X, a.Y + b.Y) end
u2.__sub = function(a, b) return udim2(a.X - b.X, a.Y - b.Y) end
T.UDim2 = {
	new = function(a, b, c, d)
		if typeOf(a) == "UDim" then return udim2(a, b) end
		return udim2(udim(a or 0, b or 0), udim(c or 0, d or 0))
	end,
	fromScale = function(x, y) return udim2(udim(x or 0, 0), udim(y or 0, 0)) end,
	fromOffset = function(x, y) return udim2(udim(0, x or 0), udim(0, y or 0)) end,
}
local _, nr = simple("NumberRange", { "Min", "Max" })
T.NumberRange = { new = function(a, b) return nr(a, b or a) end }
local _, nsk = simple("NumberSequenceKeypoint", { "Time", "Value", "Envelope" })
T.NumberSequenceKeypoint = { new = function(t, v, e) return nsk(t, v, e or 0) end }
local _, ns = simple("NumberSequence", { "Keypoints" })
local function seq(name, mkSeq, kp, kt)
	return function(a, b)
		if typeOf(a) == "table" then
			assert(#a >= 2 and a[1].Time == 0 and a[#a].Time == 1, name .. ": 처음은 0, 끝은 1 이어야 한다")
			for _, k in a do want(k, kt, name) end
			return mkSeq(a)
		end
		return mkSeq({ kp(0, a), kp(1, if b == nil then a else b) })
	end
end
T.NumberSequence = { new = seq("NumberSequence", ns, T.NumberSequenceKeypoint.new, "NumberSequenceKeypoint") }
local _, csk = simple("ColorSequenceKeypoint", { "Time", "Value" })
T.ColorSequenceKeypoint = { new = csk }
local _, cs = simple("ColorSequence", { "Keypoints" })
T.ColorSequence = { new = seq("ColorSequence", cs, csk, "ColorSequenceKeypoint") }
local _, rect = simple("Rect", { "Min", "Max" })
T.Rect = { new = function(a, b, c, d) if typeOf(a) == "Vector2" then return rect(a, b) end return rect(vec2(a, b), vec2(c, d)) end }
local _, r3 = simple("Region3", { "Min", "Max" }, { ExpandToGrid = function(s, g)
	return T.Region3.new(vector.floor(s.Min / g) * g, vector.ceil(s.Max / g) * g)
end })
T.Region3 = { new = r3 }
local _, tw = simple("TweenInfo", { "Time", "EasingStyle", "EasingDirection", "RepeatCount", "Reverses", "DelayTime" })
T.TweenInfo = { new = function(t, s, d, r, v, y) return tw(t or 1, s or T.Enum.EasingStyle.Quad, d or T.Enum.EasingDirection.Out, r or 0, v or false, y or 0) end }
local _, font = simple("Font", { "Family", "Weight", "Style" })
local function fnt(f, w, s) return font(f, w or T.Enum.FontWeight.Regular, s or T.Enum.FontStyle.Normal) end
T.Font = { new = fnt, fromEnum = function(e) return fnt("rbxasset://fonts/families/" .. e.Name .. ".json") end, fromName = function(n, w, s) return fnt("rbxasset://fonts/families/" .. n .. ".json", w, s) end, fromId = function(i, w, s) return fnt("rbxassetid://" .. i, w, s) end }
local _, phys = simple("PhysicalProperties", { "Density", "Friction", "Elasticity", "FrictionWeight", "ElasticityWeight" })
T.PhysicalProperties = { new = function(d, f, e, a, b) return phys(d, f or 0.3, e or 0.5, a or 1, b or 1) end }
local _, content = simple("Content", { "Uri", "Object", "SourceType" })
T.Content = {
	none = content(nil, nil, "None"),
	fromUri = function(u) return content(want(u, "string", "Content.fromUri"), nil, "Uri") end,
	fromObject = function(o) return content(nil, o, "Object") end,
	fromAssetId = function(i) return content("rbxassetid://" .. tostring(i), nil, "Uri") end,
}
T.contentOpaque = function(o) return content(nil, o, "Opaque") end
T.BrickColor = { new = function(n) error("BrickColor 는 쓰지 말자: " .. tostring(n), 2) end }
local _, ray = simple("RaycastResult", { "Instance", "Position", "Normal", "Material", "Distance" })
T.rayResult = ray

-- 값을 바꿀 수 있는 매개변수 묶음
local function params(name, def)
	local m: any = {}
	TYPE[m] = name
	m.__index = function(_, k) error(`{tostring(k)} is not a valid member of {name}`, 2) end
	m.__newindex = m.__index
	return { new = function()
		local o = table.clone(def())
		if name == "RaycastParams" or name == "OverlapParams" then o.AddToFilter = function(s, x) for _, i in if typeOf(x) == "table" then x else { x } do table.insert(s.FilterDescendantsInstances, i) end end end
		return setmetatable(o, m)
	end }
end
T.RaycastParams = params("RaycastParams", function() return { FilterDescendantsInstances = {}, FilterType = T.Enum.RaycastFilterType.Exclude, IgnoreWater = false, CollisionGroup = "Default", RespectCanCollide = false, BruteForceAllSlow = false } end)
T.OverlapParams = params("OverlapParams", function() return { FilterDescendantsInstances = {}, FilterType = T.Enum.RaycastFilterType.Exclude, MaxParts = 0, CollisionGroup = "Default", RespectCanCollide = false, Tolerance = 0 } end)

-- ── Random ──
local rnd = class("Random")
rnd.__index = get("Random", {
	NextNumber = function(s, a, b)
		s.st.v = s.st.v * 48271 % 2147483647
		local u = s.st.v / 2147483647
		return if a then a + (b - a) * u else u
	end,
	NextInteger = function(s, a, b) return math.min(b, a + math.floor(s:NextNumber() * (b - a + 1))) end,
	NextUnitVector = function(s)
		local z, a = s:NextNumber(-1, 1), s:NextNumber(0, math.pi * 2)
		local r = math.sqrt(1 - z * z)
		return create(r * math.cos(a), r * math.sin(a), z)
	end,
	Shuffle = function(s, t) for i = #t, 2, -1 do local j = s:NextInteger(1, i) t[i], t[j] = t[j], t[i] end end,
	Clone = function(s) return setmetatable({ st = { v = s.st.v } }, rnd) end,
}, { st = function(s) return rawget(s, "st") end })
local seeds = 7
T.Random = { new = function(seed)
	seeds += 101
	return setmetatable({ st = { v = math.floor(math.abs(seed or seeds) * 7919 + 12345) % 2147483646 + 1 } }, rnd)
end }

-- ── Enum: api.json 에 있는 것만 ──
local function enums(list)
	local item, etype, root = class("EnumItem"), class("Enum"), class("Enums")
	item.__index = function(s, k)
		if k == "Name" then return rawget(s, "_n") elseif k == "Value" then return rawget(s, "_v") elseif k == "EnumType" then return rawget(s, "_t") end
		error(`{tostring(k)} is not a valid member of EnumItem`, 2)
	end
	item.__tostring = function(s) return `Enum.{rawget(s, "_t")._n}.{rawget(s, "_n")}` end
	etype.__index = function(s, k)
		if k == "GetEnumItems" then return function() local o = {} for _, v in rawget(s, "_i") do table.insert(o, v) end return o end end
		if k == "FromName" then return function(_, n) return rawget(s, "_i")[n] end end
		if k == "_n" then return nil end
		local v = rawget(s, "_i")[k]
		if v then return v end
		error(`{tostring(k)} is not a valid member of "Enum.{rawget(s, "_n")}"`, 2)
	end
	etype.__tostring = function(s) return rawget(s, "_n") end
	local all = {}
	for n, items in list do
		local e = setmetatable({ _n = n, _i = {} }, etype)
		for k, v in items do e._i[k] = setmetatable({ _n = k, _v = v, _t = e }, item) end
		all[n] = e
	end
	root.__index = function(_, k)
		local e = all[k]
		if e then return e end
		error(`{tostring(k)} is not a valid member of "Enum"`, 2)
	end
	T.Enum = setmetatable({}, root)
	T.enums = all
end
T.setEnums = enums

local function dtime(u)
	local o = { UnixTimestamp = u, UnixTimestampMillis = u * 1000 }
	local function parts() local d = os.date("!*t", u) return { Year = d.year, Month = d.month, Day = d.day, Hour = d.hour, Minute = d.min, Second = d.sec, Millisecond = 0 } end
	function o.ToLocalTime() u += 0 return parts() end
	function o.ToUniversalTime() return parts() end
	return o
end
T.DateTime = { now = function() return dtime(math.floor(1.79e9 + host.now())) end, fromUnixTimestamp = dtime }
return T
