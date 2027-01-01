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

-- 배달 대회
Config.Match = {
	SIZE = 20, -- 한 대회의 인원. 이만큼 모이면 바로 시작한다 (2~20)
	WAIT = 20, -- 다 안 모여도 이만큼(초) 기다렸으면 시작한다
	BOTS = true, -- 빈자리를 컴퓨터 선수로 채운다. false 면 모인 사람끼리만 달린다
	MIN = 4, -- BOTS 가 false 일 때 시작할 수 있는 가장 적은 인원
	MAX = 3, -- 한 서버에서 동시에 열리는 대회 수
}
-- 장면 길이(초): 코스 소개, 출발선, 셋 둘 하나
Config.INTRO, Config.GRID, Config.COUNT = 7.2, 2.6, 2.9

-- 배지: 크리에이터 대시보드에서 만든 뒤 번호를 적으면 켜진다 (0 = 끔)
Config.BADGES = {
	first = 0, -- 첫 대회
	pass = 0, -- 첫 라운드 통과
	final = 0, -- 결승 진출
	king = 0, -- 배달왕
	king10 = 0, -- 배달왕 열 번
}

-- 한글 글꼴: 스튜디오 글꼴 고르기에서 마음에 드는 글꼴의 번호를 적으면 쓴다 (0 = 기본)
Config.FONT_DISPLAY = 0
Config.FONT_BODY = 0

-- 젤리(돈): 나가떨어진 라운드마다, 그리고 우승하면
Config.COIN_ROUND = { 5, 15, 30 } -- 1·2라운드 탈락, 결승 진출
Config.COIN_KING = 100

Config.DATASTORE = "Heumul_v1"
return Config
