--!strict
-- 동네마다 다른 빛·하늘·안개·물·흙빛. 숫자만 모아 둔다.
local C, V = Color3.fromHex, vector.create
local DAY = { Brightness = 3, Ambient = C("#6b6870"), OutdoorAmbient = C("#93909a"), EnvironmentDiffuseScale = 0.9, EnvironmentSpecularScale = 0.6, ShadowSoftness = 0.12, ExposureCompensation = 0 }
local L = {
	hill = {
		light = { ClockTime = 14.35, GeographicLatitude = 38, ColorShift_Top = C("#3a2a10") },
		air = { Density = 0.26, Offset = 0.1, Color = C("#cfe2f5"), Decay = C("#8fb3dc"), Glare = 0.2, Haze = 1.1 },
		cc = { Brightness = 0.02, Contrast = 0.09, Saturation = 0.14, TintColor = C("#fff8ee") },
		bloom = { Intensity = 0.35, Size = 26, Threshold = 1.7 }, rays = { Intensity = 0.05, Spread = 0.6 },
		clouds = { Cover = 0.56, Density = 0.5, Color = C("#ffffff") },
		water = { WaterColor = C("#0f7f95"), WaterTransparency = 0.55, WaterReflectance = 0.45, WaterWaveSize = 0.13, WaterWaveSpeed = 9 },
		ground = { Grass = C("#7c9a45"), Rock = C("#a49581"), Sand = C("#e6d3a6"), Ground = C("#8a7452"), LeafyGrass = C("#6d8f3c") },
	},
	snow = {
		light = { ClockTime = 15.6, GeographicLatitude = 40, ColorShift_Top = C("#664008"), Brightness = 3.7, OutdoorAmbient = C("#7a7c90"), Ambient = C("#605f6c"), EnvironmentDiffuseScale = 0.62 },
		air = { Density = 0.28, Offset = 0.08, Color = C("#d3def0"), Decay = C("#8fa9d2"), Glare = 0.2, Haze = 1.3 },
		cc = { Brightness = 0.0, Contrast = 0.09, Saturation = 0.12, TintColor = C("#fffaf5") },
		bloom = { Intensity = 0.35, Size = 28, Threshold = 1.9 }, rays = { Intensity = 0.06, Spread = 0.7 },
		clouds = { Cover = 0.5, Density = 0.4, Color = C("#ffffff") },
		water = { WaterColor = C("#2d6f96"), WaterTransparency = 0.4, WaterReflectance = 0.7, WaterWaveSize = 0.06, WaterWaveSpeed = 6 },
		ground = { Snow = C("#eef4ff"), Rock = C("#7d8494"), Glacier = C("#a9d5ee"), Ice = C("#a9d8f0"), Ground = C("#8b7a68") },
	},
	neon = {
		light = { ClockTime = 0, GeographicLatitude = 20, Brightness = 1.4, Ambient = C("#85768f"), OutdoorAmbient = C("#8b7a94"), EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 1, ColorShift_Top = C("#000000") },
		air = { Density = 0.24, Offset = 0, Color = C("#6a4080"), Decay = C("#3a2458"), Glare = 0, Haze = 1.6 },
		cc = { Brightness = 0.02, Contrast = 0.14, Saturation = 0.18, TintColor = C("#fff4ff") },
		bloom = { Intensity = 0.8, Size = 30, Threshold = 1.1 }, rays = { Intensity = 0, Spread = 0.5 },
		clouds = { Cover = 0.7, Density = 0.6, Color = C("#4b3f6b") },
		water = { WaterColor = C("#1c2440"), WaterTransparency = 0.3, WaterReflectance = 1, WaterWaveSize = 0.05, WaterWaveSpeed = 5 },
		ground = { Asphalt = C("#2b2d38") },
	},
	canyon = {
		light = { ClockTime = 15.1, GeographicLatitude = 8, ColorShift_Top = C("#4a2c0c"), OutdoorAmbient = C("#9a8790") },
		air = { Density = 0.22, Offset = 0.1, Color = C("#ecd2c6"), Decay = C("#c49a90"), Glare = 0.2, Haze = 1.0 },
		cc = { Brightness = 0.01, Contrast = 0.1, Saturation = 0.12, TintColor = C("#fff6ea") },
		bloom = { Intensity = 0.35, Size = 28, Threshold = 1.8 }, rays = { Intensity = 0.07, Spread = 0.7 },
		clouds = { Cover = 0.45, Density = 0.35, Color = C("#fff8f0") },
		water = { WaterColor = C("#1c6f6a"), WaterTransparency = 0.35, WaterReflectance = 0.6, WaterWaveSize = 0.1, WaterWaveSpeed = 12 },
		ground = { Sandstone = C("#b67a58"), Sand = C("#d9b086"), Rock = C("#a5684a"), Limestone = C("#c79470"), Ground = C("#a06a4b"), Grass = C("#8d9a4c") },
	},
	lobby = {
		light = { ClockTime = 14.1, GeographicLatitude = 34, ColorShift_Top = C("#3a2a10") },
		air = { Density = 0.25, Offset = 0.1, Color = C("#d2e6f8"), Decay = C("#93bce6"), Glare = 0.2, Haze = 1.0 },
		cc = { Brightness = 0.02, Contrast = 0.09, Saturation = 0.18, TintColor = C("#fffaf2") },
		bloom = { Intensity = 0.4, Size = 26, Threshold = 1.6 }, rays = { Intensity = 0.05, Spread = 0.6 },
		clouds = { Cover = 0.55, Density = 0.5, Color = C("#ffffff") },
		water = { WaterColor = C("#1597ad"), WaterTransparency = 0.6, WaterReflectance = 0.45, WaterWaveSize = 0.13, WaterWaveSpeed = 9 },
		ground = { Grass = C("#83a84a"), Rock = C("#a89a86"), Sand = C("#f0dfb4"), Ground = C("#957d58"), LeafyGrass = C("#74994a") },
	},
	DAY = DAY,
} :: any
L.race_day, L.race_gold, L.race_dusk = L.hill, L.hill, L.hill
return L
