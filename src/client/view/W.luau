--!nonstrict
--!native
-- 미터 세계(물리)와 스터드 세계(화면)를 잇는 도구
local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").sim.Vec)
local W = { S = 4, O = Vector3.zero }
local mag = vector.magnitude
function W.pos(p): Vector3 return W.O + Vector3.new(p.x * 4, p.y * 4, p.z * 4) end
function W.vec(p): Vector3 return Vector3.new(p.x * 4, p.y * 4, p.z * 4) end
function W.back(p: Vector3) return vector.create((p.X - W.O.X) / 4, (p.Y - W.O.Y) / 4, (p.Z - W.O.Z) / 4) end
function W.cf(p, qv, qw): CFrame return CFrame.new(W.O.X + p.x * 4, W.O.Y + p.y * 4, W.O.Z + p.z * 4, qv.x, qv.y, qv.z, qw) end
-- 틱마다 이전 자리를 적어 두고 그 사이를 부드럽게 잇는다
function W.keep(b) b.pp, b.pqv, b.pqw = b.pos + (b.ox or vector.zero), b.qv, b.qw end
function W.lerp(b, a: number)
	local pos = b.pos + (b.ox or vector.zero)
	local qv, qw = b.qv, b.qw
	if b.oqv then qv, qw = V.qMul(b.oqv, b.oqw, qv, qw) end
	local p0 = b.pp
	if not p0 or mag(p0 - pos) > 1.2 then return pos, qv, qw end
	local v, w = V.qSlerp(b.pqv, b.pqw, qv, qw, a)
	return p0 + (pos - p0) * a, v, w
end
-- 한꺼번에 옮기기
local parts, cfs = {}, {}
function W.move(p: BasePart, cf: CFrame)
	parts[#parts + 1] = p
	cfs[#cfs + 1] = cf
end
function W.flush()
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(cfs)
	end
end
function W.part(parent, size: Vector3, color, mat: string?, o)
	o = o or {}
	local p = Instance.new(o.class or "Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size = size
	p.Color = if typeof(color) == "Color3" then color else Color3.fromHex(color)
	p.Material = Enum.Material[mat or "SmoothPlastic"]
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if o.shape then p.Shape = Enum.PartType[o.shape] end
	if o.t then p.Transparency = o.t end
	if o.refl then p.Reflectance = o.refl end
	if o.noshadow then p.CastShadow = false end
	if o.name then p.Name = o.name end
	if o.cf then p.CFrame = o.cf end
	p.Parent = parent
	return p
end
return W
