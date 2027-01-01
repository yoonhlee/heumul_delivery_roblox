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
-- 배달 대회: 첫 판은 맑은 낮, 둘째 판은 해 기우는 오후, 결승은 분홍빛 저녁
L.race_day = {
	light = { ClockTime = 14.6, GeographicLatitude = 34, ColorShift_Top = C("#2c2008"), Brightness = 2.45, OutdoorAmbient = C("#8d8d9c"), Ambient = C("#66646e") },
	air = { Density = 0.25, Offset = 0.1, Color = C("#cfe2f5"), Decay = C("#8fb3dc"), Glare = 0.2, Haze = 1.1 },
	cc = { Brightness = 0.0, Contrast = 0.12, Saturation = 0.16, TintColor = C("#fff9f0") },
	bloom = { Intensity = 0.3, Size = 24, Threshold = 1.9 }, rays = { Intensity = 0.05, Spread = 0.6 },
	clouds = { Cover = 0.58, Density = 0.5, Color = C("#ffffff") },
	water = { WaterColor = C("#0d5f80"), WaterTransparency = 0.45, WaterReflectance = 0.5, WaterWaveSize = 0.16, WaterWaveSpeed = 10 },
	ground = L.hill.ground,
}
L.race_gold = {
	light = { ClockTime = 16.9, GeographicLatitude = 28, ColorShift_Top = C("#7a4410"), Brightness = 2.7, OutdoorAmbient = C("#8d7f8c"), Ambient = C("#6c5f68") },
	air = { Density = 0.3, Offset = 0.12, Color = C("#f7dcc0"), Decay = C("#eaa98a"), Glare = 0.5, Haze = 1.9 },
	cc = { Brightness = 0.0, Contrast = 0.12, Saturation = 0.14, TintColor = C("#fff0dc") },
	bloom = { Intensity = 0.4, Size = 28, Threshold = 1.8 }, rays = { Intensity = 0.1, Spread = 0.8 },
	clouds = { Cover = 0.6, Density = 0.5, Color = C("#ffe9d2") },
	water = { WaterColor = C("#0e5866"), WaterTransparency = 0.42, WaterReflectance = 0.65, WaterWaveSize = 0.14, WaterWaveSpeed = 9 },
	ground = L.hill.ground,
}
L.race_dusk = {
	light = { ClockTime = 17.72, GeographicLatitude = 24, ColorShift_Top = C("#8a3a3a"), Brightness = 2.2, OutdoorAmbient = C("#8c7ca8"), Ambient = C("#6a5c86"), EnvironmentDiffuseScale = 0.7 },
	air = { Density = 0.32, Offset = 0.1, Color = C("#eab0c0"), Decay = C("#9a6bb0"), Glare = 0.6, Haze = 2.1 },
	cc = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.16, TintColor = C("#ffeaf4") },
	bloom = { Intensity = 0.55, Size = 30, Threshold = 1.5 }, rays = { Intensity = 0.1, Spread = 0.9 },
	clouds = { Cover = 0.62, Density = 0.55, Color = C("#f7c3cf") },
	water = { WaterColor = C("#1b4f74"), WaterTransparency = 0.4, WaterReflectance = 0.75, WaterWaveSize = 0.12, WaterWaveSpeed = 8 },
	ground = L.hill.ground,
}
return L
