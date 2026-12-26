--!nonstrict
-- 2인 배달 부스. 발판 두 개에 둘이 서면 셋을 세고 떠난다. 먼저 온 사람이 동네와 매운맛을 고른다.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Maps = require(Shared.Maps)
local Data, Matches = require(script.Parent.Data), require(script.Parent.Matches)
local Ev = RS:WaitForChild("Net").Ev

local Portals = {}
local booths = {}
local COUNT = 5

local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function on(pad: BasePart, r: BasePart): boolean
	local q = pad.CFrame:PointToObjectSpace(r.Position)
	return math.abs(q.X) < pad.Size.X / 2 and math.abs(q.Z) < pad.Size.Z / 2 and q.Y > 0 and q.Y < 9
end

local function show(b) -- 부스 위의 글은 속성으로 넘기고, 꾸미는 건 각자 화면이 한다
	local f = b.folder
	f:SetAttribute("N", (if b.who[1] then 1 else 0) + (if b.who[2] then 1 else 0))
	f:SetAttribute("Map", b.map)
	f:SetAttribute("Diff", b.diff)
	f:SetAttribute("Left", if b.count then math.ceil(b.count) else 0)
	f:SetAttribute("A", if b.who[1] then b.who[1].DisplayName else "")
	f:SetAttribute("B", if b.who[2] then b.who[2].DisplayName else "")
end

local function tell(b)
	for i = 1, 2 do
		local p = b.who[i]
		if p then
			local o = b.who[3 - i]
			Ev:FireClient(p, "booth", { on = true, host = b.host == p, map = b.map, diff = b.diff, mate = o and o.DisplayName, count = b.count and math.ceil(b.count) or nil })
		end
	end
end

function Portals.pick(p: Player, map, diff)
	if not Matches.okPick(map, diff) then return end
	for _, b in booths do
		if b.host == p then
			b.map, b.diff = map, diff
			if b.count then b.count = math.max(b.count, 3) end
			show(b)
			tell(b)
			return
		end
	end
end

local function step(dt: number)
	for _, b in booths do
		local dirty = false
		for i = 1, 2 do
			local now = nil
			local cur = b.who[i]
			-- 이미 서 있던 사람을 먼저 본다
			if cur and cur.Parent and not Matches.of[cur] then
				local r = root(cur)
				if r and on(b.pads[i], r) then now = cur end
			end
			if not now then
				for _, p in Players:GetPlayers() do
					local r = root(p)
					if r and b.who[3 - i] ~= p and not Matches.of[p] and Data.get(p) and on(b.pads[i], r) then
						now = p
						break
					end
				end
			end
			if now ~= cur then
				b.who[i] = now
				dirty = true
				if cur and cur.Parent and b.who[3 - i] ~= cur then Ev:FireClient(cur, "booth", { on = false }) end
			end
		end
		if dirty then
			if b.host ~= b.who[1] and b.host ~= b.who[2] or not b.host then b.host = b.who[1] or b.who[2] end
			b.count = if b.who[1] and b.who[2] then COUNT else nil
			show(b)
			tell(b)
		elseif b.count then
			local was = math.ceil(b.count)
			b.count -= dt
			if b.count <= 0 then
				local x, y = b.host, if b.host == b.who[1] then b.who[2] else b.who[1]
				b.who, b.host, b.count = {}, nil, nil
				show(b)
				for _, p in { x, y } do Ev:FireClient(p, "booth", { on = false, go = true }) end
				Matches.duo(x, y, b.map, b.diff)
			elseif math.ceil(b.count) ~= was then
				show(b)
				tell(b)
			end
		end
	end
end

-- 혼자 포탈 가까이에 있는지 (신청서를 낼 때 확인)
function Portals.nearSolo(p: Player): boolean
	local r = root(p)
	if not r then return false end
	for _, z in CollectionService:GetTagged("SoloPortal") do
		if (z.Position - r.Position).Magnitude < 60 then return true end
	end
	return false
end

function Portals.start()
	local function add(folder)
		table.insert(booths, { folder = folder, pads = { folder:WaitForChild("Pad1"), folder:WaitForChild("Pad2") }, who = {}, map = "hill", diff = 2 })
		show(booths[#booths])
	end
	for _, f in CollectionService:GetTagged("DuoBooth") do add(f) end
	CollectionService:GetInstanceAddedSignal("DuoBooth"):Connect(add)
	task.spawn(function()
		while true do step(task.wait(0.1)) end
	end)
end
return Portals
