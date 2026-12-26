--!strict
-- 범인은 위에서부터 맞는 걸로 정한다.
-- slips: {{t, p}} 시간순, holding: 실패 순간 잡고 있던 사람 번호들
local C = {}

function C.find(kind: string, failT: number, slips: { any }, holding: { number }): { who: { number }, why: string }
	if kind == "giveup" then
		return { who = {}, why = "giveup" }
	end
	local last = slips[#slips]
	if last and (kind == "ascend" or failT - last.t <= 2.5) then
		local who = { last.p }
		-- 거의 동시에 (0.25초 안) 놓쳤으면 공동 범인
		for i = #slips - 1, 1, -1 do
			if last.t - slips[i].t <= 0.25 and not table.find(who, slips[i].p) then
				table.insert(who, slips[i].p)
			end
		end
		table.sort(who)
		return { who = who, why = "slip" }
	end
	if #holding > 0 then
		local who = table.clone(holding)
		table.sort(who)
		return { who = who, why = "holding" }
	end
	return { who = {}, why = "gravity" }
end

function C.grade(hp: number): (number, string)
	if hp >= 70 then return 3, "멀쩡함" elseif hp >= 35 then return 2, "금 감" elseif hp > 0 then return 1, "박살 직전" end
	return 0, "박살"
end

return C
