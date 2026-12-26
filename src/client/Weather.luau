--!nonstrict
-- 날씨: 카메라를 따라다니는 상자 안에서 내리는 눈·비·흙먼지·꽃잎
local W = {}
local part, em, now
local NS, NR = NumberSequence.new, NumberRange.new
local K = NumberSequenceKeypoint.new
local S = 4
local fade = NS({ K(0, 1), K(0.12, 0.1), K(0.85, 0.15), K(1, 1) })
local KIND = {
	snow = { box = { 26, 13, 26 }, rate = 320, life = { 4, 6 }, v = Vector3.new(0.5, -1.15, 0.35), size = NS({ K(0, 0.34, 0.12), K(1, 0.34, 0.12) }), color = "#ffffff", tex = "rbxasset://textures/particles/sparkles_main.dds", drift = 0.35 },
	rain = { box = { 22, 12, 22 }, rate = 620, life = { 0.55, 0.8 }, v = Vector3.new(-0.9, -13, 0.5), size = NS(0.5, 0.1), squash = 2.6, color = "#b9c4e6", tex = "rbxasset://textures/particles/sparkles_main.dds", t = NS({ K(0, 1), K(0.15, 0.62), K(0.8, 0.62), K(1, 1) }) },
	dust = { box = { 30, 10, 30 }, rate = 70, life = { 4, 6 }, v = Vector3.new(1.5, 0.12, 0.35), size = NS({ K(0, 0.2, 0.08), K(1, 0.2, 0.08) }), color = "#f0d2a8", tex = "rbxasset://textures/particles/sparkles_main.dds", drift = 0.5 },
}
function W.set(kind)
	if now == kind then return end
	now = kind
	if part then
		part:Destroy()
		part, em = nil, nil
	end
	local k = KIND[kind]
	if not k then return end
	part = Instance.new("Part")
	part.Name = "Weather"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(k.box[1], k.box[2], k.box[3]) * S
	em = Instance.new("ParticleEmitter")
	em.Texture, em.Color = k.tex, ColorSequence.new(Color3.fromHex(k.color))
	em.Shape, em.ShapeStyle, em.ShapeInOut = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.ParticleEmitterShapeInOut.Outward
	em.Rate, em.Lifetime = k.rate, NR(k.life[1], k.life[2])
	em.Size, em.Transparency = k.size, k.t or fade
	em.EmissionDirection = Enum.NormalId.Bottom
	em.Speed, em.SpreadAngle = NR(k.v.Magnitude * S * 0.9, k.v.Magnitude * S * 1.1), if k.drift then Vector2.new(k.drift * 60, k.drift * 60) else Vector2.new(1, 1)
	em.LightInfluence, em.LightEmission = if kind == "rain" then 0.5 else 1, 0
	if k.squash then
		em.Squash = NS(k.squash)
		em.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	em.Parent = part
	part.Parent = workspace
	W.turn = CFrame.fromMatrix(Vector3.zero, k.v.Unit:Cross(Vector3.xAxis).Unit, -k.v.Unit)
end
-- p: 카메라 자리, z1: 이 선(창고 문)보다 남쪽에는 내리지 않는다
function W.step(p: Vector3, z1: number?)
	if not part then return end
	local s = part.Size
	local z = p.Z
	if z1 then z = math.min(z, z1 - s.Z / 2 - 2) end
	part.CFrame = CFrame.new(p.X, p.Y + s.Y * 0.12, z) * W.turn
end
return W
