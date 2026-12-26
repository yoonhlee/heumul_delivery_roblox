--!nonstrict
-- 우리 게임이 쓰는 서비스와 클래스의 동작 흉내
return function(T, I, sched, geo)
	local M, DEF, SET, GET = I.M, I.DEF, I.SET, I.GET
	local Enum = T.Enum
	local V3, CF, C3, U2, UD, V2 = T.Vector3, T.CFrame, T.Color3, T.UDim2, T.UDim, T.Vector2
	local create, mag, dot = vector.create, vector.magnitude, vector.dot
	local typeOf = T.typeof
	local function S(o) return rawget(o, "_") end
	local function realm(o) return S(o).r end
	local log = {} -- 소리·저장 같은 것의 기록
	local X: any = { log = log }

	-- ── 기본값 ──
	DEF.Instance = { Archivable = true }
	DEF.BasePart = { Size = create(4, 1.2, 2), Color = C3.fromRGB(163, 162, 165), Material = Enum.Material.Plastic, CanCollide = true, CanTouch = true, CanQuery = true, CastShadow = true, CollisionGroup = "Default", EnableFluidForces = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }
	DEF.Part = { Shape = Enum.PartType.Block }
	DEF.Model = { Scale = 1, LevelOfDetail = Enum.ModelLevelOfDetail.Automatic }
	DEF.Humanoid = { WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2, Health = 100, MaxHealth = 100, HipHeight = 2, AutoRotate = true, UseJumpPower = true, RigType = Enum.HumanoidRigType.R15, FloorMaterial = Enum.Material.Air }
	DEF.GuiObject = { BackgroundColor3 = C3.fromRGB(163, 162, 165), BorderSizePixel = 1, BorderColor3 = C3.fromRGB(27, 42, 53), Visible = true, ZIndex = 1, Interactable = true, SizeConstraint = Enum.SizeConstraint.RelativeXY }
	DEF.GuiButton = { AutoButtonColor = true, Active = true }
	DEF.TextLabel = { Text = "Label", TextColor3 = C3.new(0, 0, 0), TextSize = 14, TextStrokeTransparency = 1, TextStrokeColor3 = C3.new(0, 0, 0), LineHeight = 1, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, FontFace = T.Font.fromName("SourceSansPro"), MaxVisibleGraphemes = -1, TextTruncate = Enum.TextTruncate.None }
	DEF.TextButton = table.clone(DEF.TextLabel)
	DEF.TextButton.Text = "Button"
	DEF.TextBox = table.clone(DEF.TextLabel)
	DEF.TextBox.TextEditable = true
	DEF.TextBox.ClearTextOnFocus = true
	DEF.ImageLabel = { ImageColor3 = C3.new(1, 1, 1), ScaleType = Enum.ScaleType.Stretch }
	DEF.ImageButton = DEF.ImageLabel
	DEF.SpawnLocation = { Enabled = true, Neutral = true, Duration = 10, AllowTeamChangeOnTouch = false }
	DEF.LayerCollector = { Enabled = true, ResetOnSpawn = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
	DEF.ScreenGui = { DisplayOrder = 0, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }
	DEF.SurfaceGui = { PixelsPerStud = 50, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = V2.new(800, 600), Brightness = 1, LightInfluence = 0, Face = Enum.NormalId.Front, MaxDistance = 0, Active = true }
	DEF.BillboardGui = { MaxDistance = math.huge, Size = U2.new(), Brightness = 1, Active = true }
	DEF.UIStroke = { Color = C3.new(0, 0, 0), Thickness = 1, Enabled = true, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }
	DEF.UICorner = { CornerRadius = UD.new(0, 8) }
	DEF.UIGradient = { Color = T.ColorSequence.new(C3.new(1, 1, 1)), Transparency = T.NumberSequence.new(0), Enabled = true }
	DEF.UIScale = { Scale = 1 }
	DEF.UIListLayout = { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder }
	DEF.UIGridStyleLayout = { SortOrder = Enum.SortOrder.LayoutOrder }
	DEF.UIGridLayout = { CellSize = U2.fromOffset(100, 100), CellPadding = U2.fromOffset(5, 5) }
	DEF.UIAspectRatioConstraint = { AspectRatio = 1, AspectType = Enum.AspectType.FitWithinMaxSize, DominantAxis = Enum.DominantAxis.Width }
	DEF.UISizeConstraint = { MaxSize = V2.new(math.huge, math.huge) }
	DEF.UITextSizeConstraint = { MaxTextSize = 100, MinTextSize = 1 }
	DEF.ScrollingFrame = { CanvasSize = U2.fromScale(0, 2), ScrollBarThickness = 12, ScrollingEnabled = true, ScrollBarImageColor3 = C3.new(0, 0, 0) }
	DEF.CanvasGroup = { GroupColor3 = C3.new(1, 1, 1), GroupTransparency = 0 }
	DEF.ViewportFrame = { Ambient = C3.fromRGB(200, 200, 200), LightColor = C3.fromRGB(140, 140, 140), LightDirection = create(-1, -1, -1), ImageColor3 = C3.new(1, 1, 1) }
	DEF.Camera = { FieldOfView = 70, CameraType = Enum.CameraType.Custom, CFrame = CF.new(0, 20, 20) }
	DEF.Light = { Brightness = 1, Enabled = true }
	DEF.PointLight = { Range = 8 }
	DEF.SpotLight = { Range = 16, Angle = 90, Face = Enum.NormalId.Front }
	DEF.SurfaceLight = DEF.SpotLight
	DEF.Sound = { Volume = 0.5, PlaybackSpeed = 1, RollOffMaxDistance = 10000, RollOffMinDistance = 10, RollOffMode = Enum.RollOffMode.Inverse, PlaybackRegion = T.NumberRange.new(0, 60000), LoopRegion = T.NumberRange.new(0, 60000), TimeLength = 60, IsLoaded = true }
	DEF.SoundGroup = { Volume = 0.5 }
	DEF.ParticleEmitter = { Rate = 20, Enabled = true, Lifetime = T.NumberRange.new(5, 10), Speed = T.NumberRange.new(5), Size = T.NumberSequence.new(1), Transparency = T.NumberSequence.new(0), Color = T.ColorSequence.new(C3.new(1, 1, 1)), Texture = "rbxasset://textures/particles/sparkles_main.dds", LightInfluence = 1, Brightness = 1, EmissionDirection = Enum.NormalId.Top, TimeScale = 1, ShapePartial = 1, Squash = T.NumberSequence.new(0), Orientation = Enum.ParticleOrientation.FacingCamera }
	DEF.Beam = { Width0 = 1, Width1 = 1, Color = T.ColorSequence.new(C3.new(1, 1, 1)), Transparency = T.NumberSequence.new(0.5), Segments = 10, Enabled = true, Brightness = 1, TextureLength = 1, TextureSpeed = 1, LightEmission = 0, LightInfluence = 0 }
	DEF.Trail = { Lifetime = 2, Enabled = true, Color = T.ColorSequence.new(C3.new(1, 1, 1)), Transparency = T.NumberSequence.new(0.5), WidthScale = T.NumberSequence.new(1), MaxLength = 0, MinLength = 0.1, Brightness = 1, LightInfluence = 0 }
	DEF.Highlight = { FillColor = C3.new(1, 0, 0), FillTransparency = 0.5, OutlineColor = C3.new(1, 1, 1), Enabled = true }
	DEF.Atmosphere = { Density = 0.395, Color = C3.fromRGB(199, 170, 107), Decay = C3.fromRGB(92, 60, 13) }
	DEF.Clouds = { Cover = 0.5, Density = 0.7, Enabled = true }
	DEF.Sky = { SunAngularSize = 21, MoonAngularSize = 11, StarCount = 3000, CelestialBodiesShown = true }
	DEF.PostEffect = { Enabled = true }
	DEF.BloomEffect = { Intensity = 1, Size = 24, Threshold = 2 }
	DEF.SunRaysEffect = { Intensity = 0.25, Spread = 1 }
	DEF.ColorCorrectionEffect = { TintColor = C3.new(1, 1, 1) }
	DEF.BlurEffect = { Size = 24 }
	DEF.DepthOfFieldEffect = { FarIntensity = 0.75, NearIntensity = 0.75, FocusDistance = 0.05, InFocusRadius = 10 }
	DEF.Lighting = { Ambient = C3.fromRGB(70, 70, 70), OutdoorAmbient = C3.fromRGB(70, 70, 70), Brightness = 3, ClockTime = 14.5, GeographicLatitude = 0, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, ExposureCompensation = 0, FogEnd = 100000, FogStart = 0, FogColor = C3.fromRGB(192, 192, 192), GlobalShadows = true, ShadowSoftness = 0.2, TimeOfDay = "14:30:00" }
	DEF.Terrain = { WaterColor = C3.fromRGB(12, 84, 91), WaterReflectance = 1, WaterTransparency = 0.3, WaterWaveSize = 0.15, WaterWaveSpeed = 10 }
	DEF.Workspace = { Gravity = 196.2, StreamingEnabled = false, DistributedGameTime = 0 }
	DEF.Player = { CameraMaxZoomDistance = 128, CameraMinZoomDistance = 0.5, DisplayName = "", CanLoadCharacterAppearance = true }
	DEF.Players = { CharacterAutoLoads = true, RespawnTime = 5, MaxPlayers = 12 }
	DEF.StarterGui = { ShowDevelopmentGui = true }
	DEF.StarterPlayer = { CharacterWalkSpeed = 16, CharacterJumpHeight = 7.2, CharacterJumpPower = 50 }
	DEF.UserInputService = { MouseIconEnabled = true, MouseBehavior = Enum.MouseBehavior.Default }
	DEF.ProximityPrompt = { ActionText = "Interact", ObjectText = "", HoldDuration = 0, MaxActivationDistance = 10, Enabled = true, RequiresLineOfSight = true, KeyboardKeyCode = Enum.KeyCode.E, GamepadKeyCode = Enum.KeyCode.ButtonX, ClickablePrompt = true, Style = Enum.ProximityPromptStyle.Default }
	DEF.ValueBase = {}
	DEF.SurfaceAppearance = { Color = C3.new(1, 1, 1) }
	DEF.Attachment = { Visible = false }
	DEF.Decal = { Color3 = C3.new(1, 1, 1), ZIndex = 1 }
	DEF.Texture = { StudsPerTileU = 2, StudsPerTileV = 2 }
	DEF.EditableImage = {}
	DEF.AudioTextToSpeech = { Volume = 1, Speed = 1, PlaybackSpeed = 1 }

	-- ── 부품 ──
	SET.BasePart = {
		init = function(o, s) s.p.CFrame = CF.identity end,
		CFrame = function(o, s, v)
			s.p.CFrame = v
			I.mark(o, 2)
			if s.par then geo.update(s.r, o) end
			I.changed(o, "CFrame")
		end,
		Size = function(o, s, v)
			s.p.Size = vector.max(v, create(0.001, 0.001, 0.001))
			I.mark(o, 2)
			if s.par then geo.update(s.r, o) end
			I.changed(o, "Size")
		end,
		Position = function(o, s, v) o.CFrame = o.CFrame.Rotation + v end,
		Orientation = function(o, s, v) o.CFrame = CF.fromOrientation(math.rad(v.x), math.rad(v.y), math.rad(v.z)) + o.CFrame.p end,
		BrickColor = function() error("BrickColor 대신 Color 를 쓰자", 3) end,
	}
	GET.BasePart = {
		Position = function(o, s) return s.p.CFrame.p end,
		Orientation = function(o, s) local x, y, z = s.p.CFrame:ToOrientation() return create(math.deg(x), math.deg(y), math.deg(z)) end,
		AssemblyLinearVelocity = function(o, s) return s.vel or V3.zero end,
		AssemblyRootPart = function(o) return o end,
	}
	SET.BasePart.AssemblyLinearVelocity = function(o, s, v) s.vel = v if s.r.onVel then s.r.onVel(o, v) end end
	SET.Attachment = { WorldPosition = function(o, s, v) o.CFrame = CF.new(s.par.CFrame:PointToObjectSpace(v)) end, WorldCFrame = function(o, s, v) o.CFrame = s.par.CFrame:ToObjectSpace(v) end, Position = function(o, s, v) o.CFrame = o.CFrame.Rotation + v end }
	GET.Attachment = {
		WorldCFrame = function(o, s) return if s.par then s.par.CFrame * o.CFrame else o.CFrame end,
		WorldPosition = function(o, s) return (if s.par then s.par.CFrame * o.CFrame else o.CFrame).Position end,
		Position = function(o, s) return o.CFrame.Position end,
	}
	M.BasePart = {
		GetPartsInPart = nil,
		SetNetworkOwner = function() end,
		GetMass = function(o) return o.Size.x * o.Size.y * o.Size.z * 0.7 end,
		ApplyImpulse = function(o, v) o.AssemblyLinearVelocity += v / o:GetMass() end,
	}
	local function parts(o)
		local l = {}
		I.walk(o, function(d) if S(d).f.isa.BasePart then table.insert(l, d) end end)
		return l
	end
	local function pivot(o)
		local s = S(o)
		if s.f.isa.BasePart then return s.p.CFrame * (s.p.PivotOffset or CF.identity) end
		local pp = s.p.PrimaryPart
		if pp then return pp.CFrame end
		if s.wp then return s.wp end
		local lo, hi
		for _, p in parts(o) do
			local a, b = geo.cellsOf(p)
			lo, hi = if lo then vector.min(lo, a) else a, if hi then vector.max(hi, b) else b
		end
		return CF.new(if lo then (lo + hi) / 2 else V3.zero)
	end
	M.PVInstance = {
		GetPivot = pivot,
		PivotTo = function(o, cf)
			T.want(cf, "CFrame", "PivotTo")
			local a = cf * pivot(o):Inverse()
			for _, p in parts(o) do p.CFrame = a * p.CFrame end
			if S(o).wp then S(o).wp = cf end
			if S(o).r.onPivot then S(o).r.onPivot(o) end
		end,
	}
	SET.Model = { WorldPivot = function(o, s, v) s.wp = v end }
	GET.Model = { WorldPivot = pivot }
	M.Model = {
		GetExtentsSize = function(o)
			local lo, hi
			for _, p in parts(o) do local a, b = geo.cellsOf(p) lo, hi = if lo then vector.min(lo, a) else a, if hi then vector.max(hi, b) else b end
			return hi - lo
		end,
		GetBoundingBox = function(o)
			local lo, hi
			for _, p in parts(o) do local a, b = geo.cellsOf(p) lo, hi = if lo then vector.min(lo, a) else a, if hi then vector.max(hi, b) else b end
			return CF.new((lo + hi) / 2), hi - lo
		end,
		GetScale = function(o) return S(o).p.Scale or 1 end,
		ScaleTo = function(o, k)
			local s = S(o)
			local r = k / (s.p.Scale or 1)
			local pv = pivot(o)
			for _, p in parts(o) do
				local l = pv:ToObjectSpace(p.CFrame)
				p.Size *= r
				p.CFrame = pv * (l.Rotation + l.Position * r)
			end
			s.p.Scale = k
		end,
	}

	-- ── 세계 ──
	M.WorldRoot = {
		Raycast = function(o, a, d, prm)
			T.want(a, "Vector3", "Raycast") T.want(d, "Vector3", "Raycast")
			local i, p, n, l = geo.ray(realm(o), a, d, prm)
			if i then return T.rayResult(i, p, n, i.Material, l) end
			return nil
		end,
		GetPartBoundsInBox = function(o, cf, size, prm) return geo.inBox(realm(o), cf, size, prm) end,
		GetPartBoundsInRadius = function(o, p, r, prm) return geo.inBox(realm(o), CF.new(p), create(r, r, r) * 2, prm) end,
		BulkMoveTo = function(o, list, cfs, mode)
			assert(#list == #cfs, "BulkMoveTo: 길이가 다르다")
			for i, p in list do
				local s = S(p)
				local c = cfs[i]
				if s.p.CFrame ~= c then
					T.want(c, "CFrame", "BulkMoveTo")
					if c.p.x ~= c.p.x then error("BulkMoveTo: NaN") end
					s.p.CFrame = c
					I.mark(p, 2)
				end
			end
		end,
	}
	M.Lighting = { GetSunDirection = function(o) -- tools/viewer/sky.js 의 sunDir 와 같은 식
		local t, a = o.ClockTime / 24 * math.pi * 2 - math.pi / 2, math.rad(o.GeographicLatitude)
		local x, y = math.cos(t), math.sin(t)
		return T.Vector3.new(x, y * math.cos(a), y * math.sin(a))
	end }
	M.Workspace = { GetServerTimeNow = function() return 1.79e9 + sched.now end, GetRealPhysicsFPS = function() return 60 end }
	local MATID = {}
	do -- 뷰어와 약속한 지형 재료 번호
		local names = { "Water", "Grass", "Sand", "Rock", "Snow", "Ground", "Sandstone", "Asphalt", "Concrete", "Mud", "LeafyGrass", "Limestone", "Slate", "Ice", "Glacier", "Pavement", "Cobblestone", "Basalt", "Brick", "WoodPlanks", "Salt", "CrackedLava" }
		for i, n in names do MATID[n] = i end
		X.terrainMaterials = names
	end
	local function matId(m) if m.Name == "Air" then return 0 end return MATID[m.Name] or error(`지형에 쓸 수 없는 재료 {m.Name}`, 3) end
	local terr = host.terrain
	SET.Terrain = {}
	M.Terrain = {
		FillBlock = function(o, cf, size, m) terr.block(cf.p, cf.r, cf.u, cf.b, size * 0.5, matId(m)) end,
		FillBall = function(o, c, r, m) terr.ball(c, r, matId(m)) end,
		FillCylinder = function(o, cf, h, r, m)
			for i = 0, 5 do terr.block(cf.p, cf.r * math.cos(i * math.pi / 6) + cf.b * math.sin(i * math.pi / 6), cf.u, cf.b * math.cos(i * math.pi / 6) - cf.r * math.sin(i * math.pi / 6), create(r * 0.97, h / 2, r * 0.26), matId(m)) end
		end,
		FillWedge = function(o, cf, size, m) error("FillWedge 는 아직") end,
		Clear = function() terr.clear() end,
		SetMaterialColor = function(o, m, c)
			matId(m)
			local s = S(o)
			s.x = s.x or {}
			s.x[m.Name] = c
			I.mark(o, 2)
		end,
		GetMaterialColor = function(o, m) return (S(o).x or {})[m.Name] or C3.new(0.5, 0.5, 0.5) end,
		WriteVoxels = function(o, reg, res, mat, occ)
			assert(res == 4, "해상도는 4")
			local a, b = reg.Min / 4, reg.Max / 4
			local nx, ny, nz = b.x - a.x, b.y - a.y, b.z - a.z
			assert(nx % 1 == 0 and ny % 1 == 0 and nz % 1 == 0, "Region3 이 격자에 맞지 않는다")
			assert(#mat == nx and #mat[1] == ny and #mat[1][1] == nz, `WriteVoxels: 크기가 다르다 {nx}x{ny}x{nz} / {#mat}x{#mat[1]}x{#mat[1][1]}`)
			assert(nx * ny * nz <= 4194304, "Region 이 너무 크다")
			for x = 1, nx do for y = 1, ny do for z = 1, nz do terr.set(a.x + x - 1, a.y + y - 1, a.z + z - 1, matId(mat[x][y][z]), occ[x][y][z]) end end end
		end,
		WriteVoxelChannels = function(o, reg, res, ch)
			assert(res == 4, "해상도는 4")
			local a, b = reg.Min / 4, reg.Max / 4
			local nx, ny, nz = b.x - a.x, b.y - a.y, b.z - a.z
			assert(nx % 1 == 0 and ny % 1 == 0 and nz % 1 == 0, "Region3 이 격자에 맞지 않는다")
			for k in ch do assert(k == "SolidMaterial" or k == "SolidOccupancy" or k == "LiquidOccupancy", "모르는 채널 " .. k) end
			local SM, SO, LO = ch.SolidMaterial, ch.SolidOccupancy, ch.LiquidOccupancy
			assert(#SM == nx and #SM[1] == ny and #SM[1][1] == nz and #SO == nx, "WriteVoxelChannels: 크기가 다르다")
			for x = 1, nx do for y = 1, ny do for z = 1, nz do
				terr.set2(a.x + x - 1, a.y + y - 1, a.z + z - 1, matId(SM[x][y][z]), SO[x][y][z], if LO then LO[x][y][z] else 0)
			end end end
		end,
		WorldToCell = function(o, p) return vector.floor(p / 4) end,
	}

	-- ── 도구 서비스 ──
	M.Debris = { AddItem = function(o, i, t) sched.delay(realm(o), t or 10, function() i:Destroy() end) end }
	M.HttpService = {
		JSONEncode = function(_, v) return host.json(v) end,
		JSONDecode = function(_, v) return host.unjson(v) end,
		GenerateGUID = function(_, w) X.guid = (X.guid or 0) + 1 return string.format("%08x-0000-4000-8000-%012x", X.guid * 7919, X.guid) end,
	}
	M.GuiService = {
		GetGuiInset = function() return V2.new(0, 58), V2.new(0, 0) end,
		IsTenFootInterface = function() return false end,
	}
	GET.GuiService = { TopbarInset = function(o) local v = realm(o).view return T.Rect.new(180, 0, v.w - 20, 58) end, ReducedMotionEnabled = function() return false end }
	M.StarterGui = { SetCoreGuiEnabled = function(o, t, on) T.want(t, "EnumItem", "SetCoreGuiEnabled") end, SetCore = function(o, k, v) end, GetCore = function() return nil end }
	M.BadgeService = { AwardBadgeAsync = function(o, u, b) table.insert(log, { "badge", b }) return true end, UserHasBadgeAsync = function() return false end, AwardBadge = nil }
	M.SocialService = { CanSendGameInviteAsync = function() return true end, PromptGameInvite = function(o, p) table.insert(log, { "invite", p.Name }) end }
	M.ContentProvider = { PreloadAsync = function(o, l) sched.wait(realm(o), 0.1) end }
	M.PolicyService = {}
	M.HapticService = { SetMotor = function() end, IsVibrationSupported = function() return false end }
	M.TextService = {
		GetTextSize = function(o, s, size, f, frame) return V2.new(utf8.len(s) * size * 0.6, size) end,
	}
	M.PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end }
	M.LocalizationService = {}
	M.MarketplaceService = { PromptProductPurchase = function() end, GetProductInfo = function() return {} end }
	SET.MarketplaceService = {}
	M.ServiceProvider = {
		GetService = function(o, n)
			local f = I.classInfo(n)
			if not f.isa[n] or not table.find(f.tags, "Service") then error(`'{n}' is not a valid Service name`, 2) end
			for _, c in S(o).ch do if S(c).c == n then return c end end
			local q = I.raw(realm(o), n)
			S(q).par = o
			table.insert(S(o).ch, q)
			return q
		end,
	}
	M.DataModel = {
		BindToClose = function(o, f) realm(o).onClose = realm(o).onClose or {} table.insert(realm(o).onClose, f) end,
		IsLoaded = function() return true end,
	}
	DEF.DataModel = { PlaceId = 0, GameId = 0, JobId = "emu", PrivateServerId = "", CreatorId = 0 }
	SET.DataModel = {}

	-- ── 태그 ──
	local function bag(r, t)
		r.tags[t] = r.tags[t] or { set = {}, add = I.signal(r, t), rem = I.signal(r, t) }
		return r.tags[t]
	end
	function X.tagEvent(r) return function(o, t, on)
		local b = bag(r, t)
		if on and not b.set[o] then b.set[o] = true I.fire(b.add, o) elseif not on and b.set[o] then b.set[o] = nil I.fire(b.rem, o) end
	end end
	M.CollectionService = {
		GetTagged = function(o, t) local l = {} for i in bag(realm(o), t).set do table.insert(l, i) end table.sort(l, function(a, b) return S(a).id < S(b).id end) return l end,
		GetInstanceAddedSignal = function(o, t) return bag(realm(o), t).add end,
		GetInstanceRemovedSignal = function(o, t) return bag(realm(o), t).rem end,
		HasTag = function(o, i, t) return i:HasTag(t) end,
		AddTag = function(o, i, t) i:AddTag(t) end,
	}

	-- ── 시간 ──
	M.RunService = {
		IsServer = function(o) return realm(o).server end,
		IsClient = function(o) return not realm(o).server end,
		IsStudio = function() return X.studio end,
		IsRunning = function() return true end,
		BindToRenderStep = function(o, n, pr, f) realm(o).binds[n] = { p = pr, f = f } end,
		UnbindFromRenderStep = function(o, n) realm(o).binds[n] = nil end,
	}
	-- 이징
	local function bounce(t) local n, d = 7.5625, 2.75 if t < 1 / d then return n * t * t elseif t < 2 / d then t -= 1.5 / d return n * t * t + 0.75 elseif t < 2.5 / d then t -= 2.25 / d return n * t * t + 0.9375 end t -= 2.625 / d return n * t * t + 0.984375 end
	local IN = {
		Linear = function(t) return t end, Quad = function(t) return t * t end, Cubic = function(t) return t ^ 3 end, Quart = function(t) return t ^ 4 end, Quint = function(t) return t ^ 5 end,
		Sine = function(t) return 1 - math.cos(t * math.pi / 2) end, Exponential = function(t) return if t <= 0 then 0 else 2 ^ (10 * t - 10) end, Circular = function(t) return 1 - math.sqrt(1 - t * t) end,
		Back = function(t) return 2.70158 * t ^ 3 - 1.70158 * t * t end, Bounce = function(t) return 1 - bounce(1 - t) end,
		Elastic = function(t) return if t <= 0 then 0 elseif t >= 1 then 1 else -2 ^ (10 * t - 10) * math.sin((t * 10 - 10.75) * 2 * math.pi / 3) end,
	}
	local function ease(t, s, d)
		local f = IN[s.Name]
		if d.Name == "In" then return f(t) elseif d.Name == "Out" then return 1 - f(1 - t) end
		return if t < 0.5 then f(t * 2) / 2 else 1 - f(2 - t * 2) / 2
	end
	local function mix(a, b, t)
		local k = typeOf(a)
		if k == "number" or k == "Vector3" then return a + (b - a) * t end
		if k == "boolean" or k == "EnumItem" then return if t >= 1 then b else a end
		if k == "UDim" then return UD.new(a.Scale + (b.Scale - a.Scale) * t, a.Offset + (b.Offset - a.Offset) * t) end
		return a:Lerp(b, t)
	end
	M.TweenService = {
		GetValue = function(o, a, s, d) return ease(a, s, d) end,
		Create = function(o, i, info, goal)
			T.want(i, "Instance", "TweenService:Create") T.want(info, "TweenInfo", "TweenService:Create")
			local tw = I.raw(realm(o), "Tween")
			local s = S(tw)
			for k, v in goal do
				if not S(i).f.p[k] then error(`TweenService: {S(i).c} 에 {k} 가 없다`, 2) end
				if typeOf(i[k]) ~= typeOf(v) then error(`TweenService: {k} 는 {typeOf(i[k])} 인데 {typeOf(v)}`, 2) end
			end
			s.i, s.info, s.goal = i, info, goal
			return tw
		end,
	}
	GET.Tween = { PlaybackState = function(o, s) return Enum.PlaybackState[s.st or "Begin"] end }
	M.TweenBase = {
		Play = function(o)
			local s = S(o)
			local r = s.r
			for q in r.tweens do -- 같은 속성을 건드리던 것은 멈춘다
				local z = S(q)
				if q ~= o and z.i == s.i then for k in s.goal do if z.goal[k] ~= nil then r.tweens[q] = nil z.st = "Cancelled" I.event(q, "Completed", Enum.PlaybackState.Cancelled) break end end end
			end
			s.from = {}
			for k in s.goal do s.from[k] = s.i[k] end
			s.t, s.st = -s.info.DelayTime, "Playing"
			r.tweens[o] = true
		end,
		Cancel = function(o) local s = S(o) if s.st == "Playing" then s.r.tweens[o] = nil s.st = "Cancelled" I.event(o, "Completed", Enum.PlaybackState.Cancelled) end end,
		Pause = function(o) S(o).r.tweens[o] = nil S(o).st = "Paused" end,
	}
	function X.tweens(r, dt)
		for o in table.clone(r.tweens) do
			local s = S(o)
			if S(s.i).dead then r.tweens[o] = nil continue end
			s.t += dt
			local inf = s.info
			local one = inf.Time * (if inf.Reverses then 2 else 1)
			local total = if inf.RepeatCount < 0 then math.huge else one * (inf.RepeatCount + 1)
			if s.t < 0 then continue end
			local fin = s.t >= total
			local q = if fin then one else s.t % one
			local k = if inf.Reverses and q > inf.Time then 2 - q / inf.Time else (if inf.Time <= 0 then 1 else math.min(1, q / inf.Time))
			local e = ease(k, inf.EasingStyle, inf.EasingDirection)
			for p, v in s.goal do s.i[p] = if fin and not inf.Reverses then v else mix(s.from[p], v, e) end
			if fin then
				r.tweens[o] = nil
				s.st = "Completed"
				I.event(o, "Completed", Enum.PlaybackState.Completed)
			end
		end
	end

	-- ── 소리: 재생 기록만 남긴다 ──
	SET.Sound = {}
	GET.Sound = { IsPlaying = function(o, s) return s.playing == true end, TimePosition = function(o, s) return if s.t0 then sched.now - s.t0 else 0 end }
	M.Sound = {
		Play = function(o)
			local s = S(o)
			s.playing, s.t0 = true, sched.now
			table.insert(log, { "sound", s.r.name, o.Name, math.round(sched.now * 100) / 100 })
			if not o.Looped then
				local len = if o.PlaybackRegionsEnabled then o.PlaybackRegion.Max - o.PlaybackRegion.Min else 2
				local t0 = s.t0
				sched.delay(s.r, len / math.max(0.05, o.PlaybackSpeed), function() if s.playing and s.t0 == t0 then s.playing = false I.event(o, "Ended", "") end end)
			end
		end,
		Stop = function(o) S(o).playing = false end,
		Pause = function(o) S(o).playing = false end,
		Resume = function(o) S(o).playing = true end,
	}
	M.SoundService = { PlayLocalSound = function(o, s) s:Play() end }
	M.AudioTextToSpeech = { Play = function(o) table.insert(log, { "tts", o.Text }) end, LoadAsync = function() return Enum.AssetFetchStatus.Success end, Unload = function() end, Pause = function() end }

	-- ── 반짝이 ──
	M.ParticleEmitter = {
		Emit = function(o, n)
			local s = S(o)
			s.emit = (s.emit or 0) + (n or 16)
			I.mark(o, 2)
		end,
		Clear = function(o) S(o).clear = true I.mark(o, 2) end,
	}

	-- ── 저장소 ──
	local disk = {}
	X.disk = disk
	local function kv(o, k)
		local s = S(o)
		disk[s.key] = disk[s.key] or {}
		if type(k) ~= "string" or #k == 0 or #k > 50 then error(`DataStore 키가 이상하다: {tostring(k)}`, 3) end
		return disk[s.key]
	end
	local function saveable(v, path)
		local t = typeOf(v)
		if t == "table" then
			local n, arr = 0, #v
			for k, q in v do
				n += 1
				if type(k) ~= "string" and type(k) ~= "number" then error("DataStore: 키 형식 " .. type(k)) end
				if arr > 0 and type(k) == "string" then error(`DataStore: 섞인 표 {path}`) end
				saveable(q, path .. "." .. k)
			end
			if arr > 0 and n ~= arr then error(`DataStore: 구멍 난 배열 {path}`) end
		elseif t ~= "number" and t ~= "string" and t ~= "boolean" then
			error(`DataStore: 저장할 수 없는 값 {path} ({t})`)
		end
	end
	local function clone(v) return if type(v) == "table" then host.unjson(host.json(v)) else v end
	M.DataStoreService = {
		GetDataStore = function(o, n) local d = I.raw(realm(o), "DataStore") S(d).key = n return d end,
		GetOrderedDataStore = function(o, n) local d = I.raw(realm(o), "OrderedDataStore") S(d).key = "ordered/" .. n return d end,
		GetRequestBudgetForRequestType = function() return 60 end,
	}
	local function lag(o) if X.storeFail then sched.wait(realm(o), 0.2) error("DataStore 흉내 오류 (일부러)") end sched.wait(realm(o), 0.12) end
	M.GlobalDataStore = {
		GetAsync = function(o, k) local d = kv(o, k) lag(o) return clone(d[k]) end,
		SetAsync = function(o, k, v) local d = kv(o, k) saveable(v, k) lag(o) d[k] = clone(v) end,
		UpdateAsync = function(o, k, f)
			local d = kv(o, k)
			lag(o)
			local v = f(clone(d[k]))
			if v ~= nil then saveable(v, k) d[k] = clone(v) end
			return v
		end,
		IncrementAsync = function(o, k, n) local d = kv(o, k) lag(o) d[k] = (d[k] or 0) + (n or 1) return d[k] end,
		RemoveAsync = function(o, k) kv(o, k)[k] = nil end,
	}
	M.OrderedDataStore = {
		GetSortedAsync = function(o, asc, size)
			local s = S(o)
			lag(o)
			assert(size <= 100)
			local l = {}
			for k, v in disk[s.key] or {} do
				assert(type(v) == "number" and v % 1 == 0, "OrderedDataStore 는 정수만")
				table.insert(l, { key = k, value = v })
			end
			table.sort(l, function(a, b) if asc then return a.value < b.value else return a.value > b.value end end)
			local p = I.raw(s.r, "DataStorePages")
			S(p).page = table.move(l, 1, math.min(size, #l), 1, {})
			return p
		end,
	}
	M.Pages = { GetCurrentPage = function(o) return S(o).page end, AdvanceToNextPageAsync = function() end }
	GET.Pages = { IsFinished = function() return true end }

	-- ── 그물 ──
	local function pack(v, map, depth)
		local t = typeOf(v)
		if t == "table" then
			if depth > 20 then error("RemoteEvent: 표가 자기를 가리킨다") end
			local o, n, arr = {}, 0, #v
			for k, q in v do
				n += 1
				if arr > 0 and type(k) ~= "number" then error("RemoteEvent: 숫자와 이름 키가 섞인 표를 보냈다") end
				o[k] = pack(q, map, depth + 1)
			end
			if arr > 0 and n ~= arr then error("RemoteEvent: 구멍 난 배열을 보냈다") end
			if arr == 0 and n > 0 then for k in v do if type(k) ~= "string" then error(`RemoteEvent: {typeOf(k)} 키 (배열이 아닌 숫자 키는 문자열로 바뀐다)`) end end end
			return o
		elseif t == "function" or t == "thread" then
			error("RemoteEvent: 함수는 보낼 수 없다")
		elseif t == "Instance" then
			return { __ref = v }
		elseif t == "buffer" then
			local b = buffer.create(buffer.len(v))
			buffer.copy(b, 0, v)
			return b
		end
		return v
	end
	local function unpack(v, map)
		if type(v) == "table" and getmetatable(v) == nil then
			if v.__ref then return map(v.__ref) end
			local o = {}
			for k, q in v do o[k] = unpack(q, map) end
			return o
		end
		return v
	end
	local function bytes(v)
		local t = typeOf(v)
		if t == "number" then return 9 elseif t == "string" then return #v + 2 elseif t == "buffer" then return buffer.len(v) + 3 elseif t == "Vector3" then return 13 elseif t == "CFrame" then return 19 elseif t == "boolean" or t == "nil" then return 1 elseif t == "table" then
			local n = 2
			for k, q in v do n += (if type(k) == "string" then #k + 2 else 0) + bytes(q) end
			return n
		end
		return 8
	end
	X.net = { lat = 0.04, jitter = 0, loss = 0, out = 0, inn = 0, big = 0 }
	local rng = T.Random.new(5)
	X.pipe = {} -- {t, f}
	local last = {}
	local function send(unreliable, dir, f)
		local n = X.net
		if unreliable and rng:NextNumber() < n.loss then return end
		local t = sched.now + n.lat + rng:NextNumber() * n.jitter
		if not unreliable then -- 순서 지키기
			t = math.max(t, last[dir] or 0)
			last[dir] = t
		end
		X.seq = (X.seq or 0) + 1
		table.insert(X.pipe, { t = t, q = X.seq, f = f })
	end
	X.send = send
	local function remote(unrel)
		local function check(...)
			local n = 0
			for i = 1, select("#", ...) do n += bytes((select(i, ...))) end
			if unrel and n > 1000 then error(`UnreliableRemoteEvent: {n} 바이트 (한도 1000)`, 3) end
			X.net.big = math.max(X.net.big, n)
			return n
		end
		local function toClient(o, plr, ...)
			local a = table.pack(...)
			for i = 1, a.n do a[i] = pack(a[i], nil, 0) end
			local cr = S(plr).client
			if not cr then return end
			X.net.out += check(...)
			send(unrel, cr, function()
				local c = cr.map[o]
				if not c then return end
				for i = 1, a.n do a[i] = unpack(a[i], function(r) return cr.map[r] end) end
				I.event(c, "OnClientEvent", table.unpack(a, 1, a.n))
			end)
		end
		return {
			FireClient = function(o, plr, ...) assert(realm(o).server, "FireClient 는 서버에서만") T.want(plr, "Instance", "FireClient") toClient(o, plr, ...) end,
			FireAllClients = function(o, ...) for _, p in realm(o).game:GetService("Players"):GetPlayers() do toClient(o, p, ...) end end,
			FireServer = function(o, ...)
				local r = realm(o)
				assert(not r.server, "FireServer 는 클라이언트에서만")
				local a = table.pack(...)
				X.net.inn += check(...)
				for i = 1, a.n do a[i] = pack(a[i], nil, 0) end
				local so = r.back[o] or error("서버에 없는 RemoteEvent", 2)
				send(unrel, S(so).r.name .. r.name, function()
					for i = 1, a.n do a[i] = unpack(a[i], function(q) return r.back[q] end) end
					if r.gone then return end
					I.event(so, "OnServerEvent", r.back[r.player], table.unpack(a, 1, a.n))
				end)
			end,
		}
	end
	M.RemoteEvent = remote(false)
	M.UnreliableRemoteEvent = remote(true)
	M.RemoteFunction = {
		InvokeServer = function(o, ...)
			local r = realm(o)
			local a = table.pack(...)
			for i = 1, a.n do a[i] = pack(a[i], nil, 0) end
			local so = r.back[o] or error("서버에 없는 RemoteFunction", 2)
			local th = coroutine.running()
			send(false, "s" .. r.name, function()
				for i = 1, a.n do a[i] = unpack(a[i], function(q) return r.back[q] end) end
				local f = S(so).p.OnServerInvoke
				assert(f, "OnServerInvoke 가 없다")
				sched.spawn(S(so).r, function()
					local z = table.pack(f(r.back[r.player], table.unpack(a, 1, a.n)))
					for i = 1, z.n do z[i] = pack(z[i], nil, 0) end
					send(false, r, function()
						for i = 1, z.n do z[i] = unpack(z[i], function(q) return r.map[q] end) end
						sched.resume(r, th, table.unpack(z, 1, z.n))
					end)
				end)
			end)
			return coroutine.yield()
		end,
	}
	M.BindableEvent = { Fire = function(o, ...) I.event(o, "Event", ...) end }
	function X.pump()
		table.sort(X.pipe, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.q < b.q end)
		while X.pipe[1] and X.pipe[1].t <= sched.now + 1e-9 do
			local m = table.remove(X.pipe, 1)
			m.f()
			sched.flush()
		end
	end

	-- ── 만드는 메시 ──
	local EM: any = {}
	M.EditableMesh = EM
	local BASE = 4294967296
	local function mesh(o) local s = S(o) if s.gone then error("이미 없앤 EditableMesh", 3) end return s.mesh end
	local function newMesh(r, fixed)
		local o = I.raw(r, "EditableMesh")
		S(o).mesh = { v = {}, n = {}, c = {}, a = {}, t = {}, f = {}, rev = 0, fixed = fixed }
		r.meshes = (r.meshes or 0) + 1
		return o
	end
	local function touch(m) m.rev += 1 end
	local function id(i, k) return BASE * k + i end
	local function idx(q, k, m, what) local i = q - BASE * k if not m[i] then error(`EditableMesh: {what} 번호가 이상하다 ({q})`, 3) end return i end
	function EM.AddVertex(o, p) local m = mesh(o) assert(not m.fixed, "고정 크기 메시에는 더할 수 없다") T.want(p, "Vector3", "AddVertex") table.insert(m.v, p) assert(#m.v <= 60000, "정점 6만 한도") return id(#m.v, 1) end
	function EM.AddNormal(o, p) local m = mesh(o) table.insert(m.n, p or false) return id(#m.n, 2) end
	function EM.AddColor(o, c, a) local m = mesh(o) T.want(c, "Color3", "AddColor") table.insert(m.c, c) m.a[#m.c] = a return id(#m.c, 3) end
	function EM.AddUV(o, u) local m = mesh(o) T.want(u, "Vector2", "AddUV") table.insert(m.t, u) return id(#m.t, 4) end
	function EM.AddTriangle(o, a, b, c)
		local m = mesh(o)
		a, b, c = idx(a, 1, m.v, "정점"), idx(b, 1, m.v, "정점"), idx(c, 1, m.v, "정점")
		if a == b or b == c or a == c then error("AddTriangle: 같은 정점", 2) end
		table.insert(m.f, { a, b, c })
		assert(#m.f <= 20000, "삼각형 2만 한도")
		touch(m)
		return id(#m.f, 5)
	end
	local function face(k, key, tag)
		return function(o, f, l)
			local m = mesh(o)
			local q = m.f[idx(f, 5, m.f, "면")]
			assert(#l == 3, "세 개여야 한다")
			q[key] = { idx(l[1], tag, m[k], k), idx(l[2], tag, m[k], k), idx(l[3], tag, m[k], k) }
			touch(m)
		end
	end
	EM.SetFaceNormals = face("n", "n", 2)
	EM.SetFaceColors = face("c", "c", 3)
	EM.SetFaceUVs = face("t", "u", 4)
	function EM.SetPosition(o, i, p) local m = mesh(o) m.v[idx(i, 1, m.v, "정점")] = T.want(p, "Vector3", "SetPosition") touch(m) end
	function EM.SetNormal(o, i, p) local m = mesh(o) m.n[idx(i, 2, m.n, "노멀")] = T.want(p, "Vector3", "SetNormal") touch(m) end
	function EM.SetColor(o, i, c) local m = mesh(o) m.c[idx(i, 3, m.c, "색")] = c touch(m) end
	function EM.GetPosition(o, i) local m = mesh(o) return m.v[idx(i, 1, m.v, "정점")] end
	function EM.GetVertices(o) local r = {} for i in mesh(o).v do table.insert(r, id(i, 1)) end return r end
	function EM.GetNormals(o) local r = {} for i in mesh(o).n do table.insert(r, id(i, 2)) end return r end
	function EM.BatchSetValues(o, ids, vals)
		local m = mesh(o)
		assert(#ids == #vals, "BatchSetValues: 길이가 다르다")
		if #ids == 0 then return end
		local k = math.floor(ids[1] / BASE)
		local t = ({ m.v, m.n, m.c, m.t })[k]
		for i, q in ids do
			local j = q - BASE * k
			if not t[j] then error("BatchSetValues: 번호") end
			local v = vals[i]
			if v ~= v then error("BatchSetValues: NaN") end
			t[j] = v
		end
		touch(m)
	end
	function EM.Destroy(o) local s = S(o) if not s.gone then s.gone = true s.r.meshes -= 1 end end
	function X.meshOut(m) -- 뷰어용: 위치3 노멀3 색4 uv2 (f32), 색인 u32
		-- 노멀이 없으면 면 노멀을 평균해서 만든다
		local auto = {}
		for _, f in m.f do
			local a, b, c = m.v[f[1]], m.v[f[2]], m.v[f[3]]
			local n = vector.cross(b - a, c - a)
			for i = 1, 3 do auto[f[i]] = (auto[f[i]] or V3.zero) + n end
		end
		local key, out, tri = {}, {}, {}
		for _, f in m.f do
			for i = 1, 3 do
				local v, n, c, u = f[i], f.n and f.n[i] or 0, f.c and f.c[i] or 0, f.u and f.u[i] or 0
				local k = `{v}/{n}/{c}/{u}`
				local j = key[k]
				if not j then
					table.insert(out, { v, n, c, u })
					j = #out
					key[k] = j
				end
				table.insert(tri, j)
			end
		end
		local b = buffer.create(#out * 48)
		for i, q in out do
			local p = (i - 1) * 48
			local v = m.v[q[1]]
			local n = q[2] > 0 and m.n[q[2]]
			if not n then local g = auto[q[1]] n = if mag(g) > 1e-9 then vector.normalize(g) else V3.yAxis end
			local c = if q[3] > 0 then m.c[q[3]] else nil
			buffer.writef32(b, p, v.x) buffer.writef32(b, p + 4, v.y) buffer.writef32(b, p + 8, v.z)
			buffer.writef32(b, p + 12, n.x) buffer.writef32(b, p + 16, n.y) buffer.writef32(b, p + 20, n.z)
			buffer.writef32(b, p + 24, if c then c.r else 1) buffer.writef32(b, p + 28, if c then c.g else 1) buffer.writef32(b, p + 32, if c then c.b else 1) buffer.writef32(b, p + 36, if q[3] > 0 then m.a[q[3]] else 1)
			local u = q[4] > 0 and m.t[q[4]]
			buffer.writef32(b, p + 40, if u then u.X else 0) buffer.writef32(b, p + 44, if u then u.Y else 0)
		end
		local t = buffer.create(#tri * 4)
		for i, j in tri do buffer.writeu32(t, (i - 1) * 4, j - 1) end
		return host.b64(b), host.b64(t)
	end
	local baked = 0
	X.meshes = {} -- 번호 → 메시 자료
	M.AssetService = {
		CreateEditableMesh = function(o, opt) if X.noMesh then error("EditableMesh/EditableImage APIs are not enabled for this experience") end return newMesh(realm(o), false) end,
		CreateDataModelContentAsync = function(o, content)
			if X.noMesh then error("Mesh API 꺼짐") end
			assert(content.Object, "CreateDataModelContentAsync: Content.fromObject 이어야 한다")
			sched.wait(realm(o), 0)
			local src = mesh(content.Object)
			baked += 1
			X.meshes[baked] = { v = table.clone(src.v), n = table.clone(src.n), c = table.clone(src.c), a = table.clone(src.a), t = table.clone(src.t), f = table.clone(src.f), rev = 1 }
			return Enum.CreateContentResult.Success, T.contentOpaque({ baked = baked })
		end,
		CreateMeshPartAsync = function(o, content, opt)
			if X.noMesh then error("Mesh API 꺼짐") end
			sched.wait(realm(o), 0)
			for k in opt or {} do assert(k == "CollisionFidelity" or k == "RenderFidelity" or k == "FluidFidelity", "CreateMeshPartAsync 옵션 " .. k) end
			local p = I.raw(realm(o), "MeshPart")
			S(p).p.CFrame = CF.identity
			local m
			if S(p) and content.Object and rawget(content.Object, "baked") then m = X.meshes[content.Object.baked] S(p).x = { mesh = content.Object.baked } else
				m = mesh(content.Object)
				X.live = X.live or {}
				baked += 1
				X.meshes[baked] = m
				S(p).x = { mesh = baked, live = true }
			end
			-- 실제로는 메시가 제 상자 가운데로 옮겨진다: 부품 크기 = 메시 크기
			local lo, hi = m.v[1], m.v[1]
			for _, v in m.v do lo, hi = vector.min(lo, v), vector.max(hi, v) end
			S(p).x.c, S(p).x.s = (lo + hi) / 2, hi - lo
			S(p).p.Size = hi - lo
			S(p).p.MeshSize = hi - lo
			return p
		end,
	}
	GET.MeshPart = { MeshSize = function(o, s) return s.x and s.x.s or V3.one end }
	SET.MeshPart = { init = function(o, s) SET.BasePart.init(o, s) end }

	-- ── 플레이어·캐릭터 ──
	M.Players = {
		GetPlayers = function(o) local l = {} for _, c in S(o).ch do if S(c).c == "Player" then table.insert(l, c) end end return l end,
		GetPlayerByUserId = function(o, u) for _, c in S(o).ch do if S(c).c == "Player" and c.UserId == u then return c end end return nil end,
		GetPlayerFromCharacter = function(o, c) for _, p in S(o).ch do if S(p).c == "Player" and p.Character == c and c then return p end end return nil end,
		GetNameFromUserIdAsync = function(o, u) sched.wait(realm(o), 0.1) return "Player" .. u end,
		GetUserThumbnailAsync = function(o, u) sched.wait(realm(o), 0.1) return "rbxthumb://type=AvatarHeadShot&id=" .. u .. "&w=150&h=150", true end,
		GetHumanoidDescriptionFromUserIdAsync = function(o, u) sched.wait(realm(o), 0.1) error("HumanoidDescription 흉내 없음") end,
		CreateHumanoidModelFromUserIdAsync = function(o, u) sched.wait(realm(o), 0.1) error("흉내 없음") end,
	}
	GET.Players = { LocalPlayer = function(o, s) return s.r.player end, NumPlayers = function(o) return #o:GetPlayers() end }
	M.Player = {
		LoadCharacterAsync = function(o) assert(realm(o).server) sched.wait(realm(o), 0) X.spawnCharacter(o) end,
		RequestStreamAroundAsync = function(o) assert(realm(o).server) sched.wait(realm(o), 0.15) end,
		Kick = function(o, msg) table.insert(log, { "kick", msg }) X.leave(o) end,
		GetNetworkPing = function() return X.net.lat * 2 end,
		GetJoinData = function() return {} end,
		IsFriendsWithAsync = function() return false end,
		GetMouse = function() error("GetMouse 대신 UserInputService") end,
		Move = function() end,
	}
	M.Humanoid = {
		GetState = function(o) return Enum.HumanoidStateType[S(o).state or "Running"] end,
		ChangeState = function(o, st) S(o).want = st.Name end,
		SetStateEnabled = function() end,
		Move = function(o, d) S(o).mv = d end,
		MoveTo = function(o, p) S(o).to = p end,
		GetAppliedDescription = function(o) return nil end,
		GetAccessories = function(o) local l = {} for _, c in S(o).par:GetChildren() do if c:IsA("Accessory") then table.insert(l, c) end end return l end,
	}
	GET.Humanoid = { MoveDirection = function(o, s) return s.dir or V3.zero end, RootPart = function(o, s) return s.par and s.par:FindFirstChild("HumanoidRootPart") end, FloorMaterial = function(o, s) return if s.air then Enum.Material.Air else Enum.Material.Plastic end }
	SET.Humanoid = { Jump = function(o, s, v) s.jump = v end }
	M.Animator = { LoadAnimation = function(o) return I.raw(realm(o), "AnimationTrack") end }
	M.AnimationTrack = { Play = function() end, Stop = function() end, AdjustSpeed = function() end }

	-- ── 입력 ──
	M.UserInputService = {
		IsKeyDown = function(o, k) return realm(o).keys[k.Name] == true end,
		IsMouseButtonPressed = function(o, k) return realm(o).keys[k.Name] == true end,
		GetMouseLocation = function(o) return realm(o).mouse end,
		GetMouseDelta = function(o) return realm(o).mdelta or V2.zero end,
		GetLastInputType = function(o) return realm(o).lastInput or Enum.UserInputType.Keyboard end,
		GetConnectedGamepads = function(o) return if realm(o).device == "gamepad" then { Enum.UserInputType.Gamepad1 } else {} end,
		GetGamepadState = function(o)
			local l = {}
			local r = realm(o)
			for k, p in r.sticks or {} do
				local q = I.raw(r, "InputObject")
				S(q).p = { KeyCode = Enum.KeyCode[k], Position = p, UserInputType = Enum.UserInputType.Gamepad1 }
				table.insert(l, q)
			end
			return l
		end,
		IsGamepadButtonDown = function(o, g, k) return realm(o).keys[k.Name] == true end,
		GetFocusedTextBox = function() return nil end,
		GetStringForKeyCode = function(o, k) return k.Name end,
	}
	GET.UserInputService = {
		TouchEnabled = function(o) return realm(o).device == "touch" end,
		KeyboardEnabled = function(o) return realm(o).device ~= "touch" end,
		MouseEnabled = function(o) return realm(o).device ~= "touch" end,
		GamepadEnabled = function(o) return realm(o).device == "gamepad" end,
		PreferredInput = function(o) return Enum.PreferredInput[({ touch = "Touch", gamepad = "Gamepad" })[realm(o).device] or "KeyboardAndMouse"] end,
	}
	M.ContextActionService = {
		BindAction = function(o, n, f, touch, ...) realm(o).actions[n] = { f = f, k = { ... } } end,
		BindActionAtPriority = function(o, n, f, touch, pr, ...) realm(o).actions[n] = { f = f, k = { ... }, pr = pr } end,
		UnbindAction = function(o, n) realm(o).actions[n] = nil end,
	}
	GET.Camera = { ViewportSize = function(o, s) local v = s.r.view return if v then V2.new(v.w, v.h) else V2.new(1, 1) end, NearPlaneZ = function() return -0.1 end }
	local function proj(o, p)
		local s = S(o)
		local v = s.r.view
		local q = o.CFrame:PointToObjectSpace(p)
		local f = v.h / 2 / math.tan(math.rad(o.FieldOfView) / 2)
		local z = math.max(1e-3, -q.z)
		local x, y = v.w / 2 + q.x / z * f, v.h / 2 - q.y / z * f
		return create(x, y, -q.z), -q.z > 0 and x > 0 and y > 0 and x < v.w and y < v.h
	end
	M.Camera = {
		WorldToViewportPoint = proj,
		WorldToScreenPoint = function(o, p) local q, on = proj(o, p) return create(q.x, q.y - 58, q.z), on end,
		ViewportPointToRay = function(o, x, y)
			local v = realm(o).view
			local f = v.h / 2 / math.tan(math.rad(o.FieldOfView) / 2)
			local c = o.CFrame
			return { Origin = c.p, Direction = vector.normalize(c.r * ((x - v.w / 2) / f) - c.u * ((y - v.h / 2) / f) - c.b) }
		end,
	}
	M.PlayerGui = { GetGuiObjectsAtPosition = function() return {} end, SetTopbarTransparency = nil }
	M.TextChatService = {}
	M.TeleportService = {}
	M.LogService = {}
	return X
end
