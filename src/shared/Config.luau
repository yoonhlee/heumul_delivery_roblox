--!strict
-- 주인이 손볼 만한 값은 전부 여기에 모아 둔다.
local Config = {}

-- 시뮬레이션은 미터, 화면은 스터드. 1미터 = 4스터드
Config.SCALE = 4

-- 배달 동네가 놓인 자리 (스터드). 로비는 원점
Config.ORIGIN = {
	Lobby = vector.zero,
	hill = vector.create(3200, 0, 0),
	snow = vector.create(0, 0, 3200),
	neon = vector.create(-3200, 0, 0),
	canyon = vector.create(0, 0, -3200),
}

-- 배지: 크리에이터 대시보드에서 만든 뒤 번호를 적으면 켜진다 (0 = 끔)
Config.BADGES = {
	first = 0, -- 첫 배달
	duo = 0, -- 둘이서 첫 배달
	fire = 0, -- 불맛 배달
	perfect = 0, -- 별 셋
	streak = 0, -- 5연속 배달
	allmaps = 0, -- 네 동네 모두 배달
}

-- 한글 글꼴: 스튜디오 글꼴 고르기에서 마음에 드는 글꼴의 번호를 적으면 쓴다 (0 = 기본)
Config.FONT_DISPLAY = 0
Config.FONT_BODY = 0

-- 젤리(돈): 별 하나마다 × 난이도, 둘이 하면 1.5배
Config.COIN_STAR = 5
Config.COIN_DIFF = { 1, 1.5, 2.2, 3 }
Config.COIN_DUO = 1.5
Config.COIN_FAIL = 2 -- 그래도 애썼으니까 (10초 넘게 버텼을 때)

Config.DUO_BOOTHS = 3
Config.DATASTORE = "Heumul_v1"
return Config
