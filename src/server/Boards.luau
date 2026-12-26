--!nonstrict
-- 광장의 순위판. 1분마다 새로 적는다.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Data, Matches = require(script.Parent.Data), require(script.Parent.Matches)
local RS = game:GetService("ReplicatedStorage")
local Maps = require(RS:WaitForChild("Shared").Maps)
local Boards = {}
local names = {}

local function nameOf(id: number): string
	if names[id] then return names[id] end
	local p = Players:GetPlayerByUserId(id)
	if p then names[id] = p.DisplayName return p.DisplayName end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
	names[id] = if ok then n else "이름 모를 배달원"
	return names[id]
end

local function write(kind: string, rows)
	for _, b in CollectionService:GetTagged("Board") do
		if b:GetAttribute("Kind") ~= kind then continue end
		local gui = b:FindFirstChildWhichIsA("SurfaceGui", true)
		if not gui then continue end
		for i = 1, 10 do
			local row = gui:FindFirstChild("Row" .. i, true)
			if row then
				local r = rows[i]
				row.Who.Text = if r then r[1] else "—"
				row.Val.Text = if r then r[2] else ""
			end
		end
	end
end

local function top(store, unit: string)
	local rows = {}
	local ok, pages = pcall(function() return store:GetSortedAsync(false, 10) end)
	if not ok then return nil end
	for _, e in pages:GetCurrentPage() do table.insert(rows, { nameOf(tonumber(e.key) or 0), `{e.value}{unit}` }) end
	return rows
end
function Boards.refresh()
	-- 순위 저장소를 못 쓰면 지금 서버에 있는 사람들로 채운다
	local function here(key, unit)
		local l = {}
		for _, p in Players:GetPlayers() do
			local d = Data.get(p)
			if d and d[key] > 0 then table.insert(l, { p.DisplayName, d[key] }) end
		end
		table.sort(l, function(a, b) return a[2] > b[2] end)
		for _, r in l do r[2] = `{r[2]}{unit}` end
		return l
	end
	local a = Data.rankTotal and top(Data.rankTotal, "건")
	local b = Data.rankStreak and top(Data.rankStreak, "연속")
	write("total", if a and #a > 0 then a else here("total", "건"))
	write("streak", if b and #b > 0 then b else here("best", "연속"))
end
function Boards.live()
	local rows = {}
	Matches.each(function(m)
		local n = {}
		for _, w in m.who do
			if w.p then table.insert(n, w.p.DisplayName) end
		end
		if #n > 0 then table.insert(rows, { table.concat(n, " · "), Maps.byId[m.map].name }) end
	end)
	write("live", rows)
end
function Boards.start()
	Matches.onChange = Boards.live
	Boards.live()
	task.spawn(function()
		while true do
			Boards.refresh()
			task.wait(60)
		end
	end)
end
return Boards
