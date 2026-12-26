--!strict
-- 소리 두 개를 로블록스에 올리고 받은 번호를 적는다 (README '소리 켜기').
--   sound/heumul_sfx.ogg   → SFX
--   sound/heumul_music.ogg → MUSIC
-- 0 이면 로블록스에 원래 들어 있는 소리 몇 개로 대신하고, 음악은 나오지 않는다.
return {
	SFX = 0,
	MUSIC = 0,
	SPEAK = true, -- 물건 이름을 로블록스 음성(AudioTextToSpeech)으로 부른다. false 면 녹음된 목소리를 쓴다
}
