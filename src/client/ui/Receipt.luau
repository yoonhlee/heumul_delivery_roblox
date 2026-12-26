--!nonstrict
-- 영수증: 프린터에서 드르륵 밀려 나오고, 마지막에 도장이 쾅 찍힌다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lines, Maps, Level = require(Shared.Lines), require(Shared.Maps), require(Shared.sim.Level)
local UI = require(script.Parent.UI)
local new, V2, U2 = UI.new, Vector2.new, UDim2.new
local Receipt = {}
Receipt.__index = Receipt
local W = 380
local GREY, INK = Color3.fromHex("#6b625a"), Color3.fromHex("#26221f")

function Receipt.new(on)
	local s = UI.screen("Receipt", 20)
	s.Enabled = false
	local self = setmetatable({ g = s, on = on, id = 0 }, Receipt)
	return self
end
local function row(p, i, a, b, bold)
	local f = new("Frame", { Size = U2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = i, Parent = p })
	UI.text(a, 16, { TextColor3 = GREY, Parent = f })
	UI.text(b, 16, { TextColor3 = INK, AnchorPoint = V2(1, 0), Position = UDim2.fromScale(1, 0), Size = U2(1, -96, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = true, bold = if bold == false then nil else 0.35, Parent = f })
	return f
end
local function dash(p, i)
	local f = new("Frame", { Size = U2(1, 0, 0, 13), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = i, Parent = p })
	for k = 0, 27 do new("Frame", { Size = UDim2.fromOffset(7, 2), Position = U2(0, k * 12, 0.5, -1), BackgroundColor3 = Color3.fromHex("#8d847a"), Parent = f }) end
end
function Receipt:show(r, info, no: number, keys)
	self:hide()
	self.id += 1
	local id = self.id
	local g = self.g
	local names = {}
	for i, w in info.who do names[i] = w.name end
	local clip = new("CanvasGroup", { Name = "Clip", AnchorPoint = V2(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(W + 40, 720), BackgroundTransparency = 1, Parent = g })
	UI.scaled(clip, if UI.tall then 1 else 1)
	local hold = new("Frame", { Name = "Hold", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, 700), Size = UDim2.fromOffset(W, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = clip })
	local paper = new("Frame", { Name = "Paper", Size = UDim2.fromOffset(W, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#fffdf6"), Parent = hold }, { UI.pad(24, 22, 24, 24), UI.list("Vertical", 3) })
	-- 위아래 톱니
	for _, y in { 0, 1 } do
		for k = 0, 23 do
			new("Frame", { AnchorPoint = V2(0.5, 0.5), Rotation = 45, Size = UDim2.fromOffset(11.4, 11.4), Position = U2(0, (k + 0.5) * W / 24, y, 0), BackgroundColor3 = Color3.fromHex("#fffdf6"), Parent = hold })
		end
	end
	local lv = Level.of(r.map)
	local h = Instance.new("Frame")
	UI.disp("배달 영수증", 34, { LayoutOrder = 1, TextColor3 = INK, Parent = paper })
	h:Destroy()
	local now = DateTime.now():ToLocalTime()
	local sub = new("Frame", { Size = U2(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = 2, Parent = paper })
	UI.text("흐물택배 " .. lv.def.shop, 14, { TextColor3 = GREY, Parent = sub })
	UI.text(string.format("제 %d호 · %02d:%02d", no, now.Hour, now.Minute), 14, { TextColor3 = GREY, AnchorPoint = V2(1, 0), Position = UDim2.fromScale(1, 0), Parent = sub })
	dash(paper, 3)
	row(paper, 4, "품명", r.combo.name)
	row(paper, 5, "상태", r.state .. (if r.ok then "" else string.format(" (%d%% 지점)", math.floor((r.progress or 0) * 100))))
	row(paper, 6, if r.ok then "걸린 시간" else "버틴 시간", Lines.mmss(r.time))
	if not r.ok then row(paper, 7, "어디서", r.section) end
	row(paper, 8, "난이도", Maps.DIFFS[r.diff].name .. (if (r.streak or 0) > 1 then ` · {r.streak}연속!` else ""))
	if not r.solo then
		row(paper, 9, "뽑은 사람", names[r.puller] or "?")
		if r.most then
			local l = {}
			for _, i in r.most.who do table.insert(l, names[i]) end
			row(paper, 10, "제일 많이 놓친 손", `{table.concat(l, ", ")} ({r.most.n}번)`)
		end
	elseif r.most then
		row(paper, 10, "놓친 횟수", `{r.most.n}번`)
	end
	dash(paper, 11)
	if r.ok then
		local st = new("Frame", { Size = U2(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = 12, Parent = paper }, { UI.list("Horizontal", 6) })
		for i = 1, 3 do UI.text("★", 48, { TextColor3 = if i <= r.stars then Color3.fromHex("#f2a900") else Color3.fromHex("#d9d2c6"), LayoutOrder = i, Parent = st }) end
	else
		local who, why = Lines.culprit(r, names)
		local f = new("Frame", { Size = U2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 12, Parent = paper })
		UI.text("범인", 16, { TextColor3 = GREY, Position = UDim2.fromOffset(0, 18), Parent = f })
		UI.disp(who, if utf8.len(who) > 6 then 28 else 40, { AnchorPoint = V2(1, 0), Position = UDim2.fromScale(1, 0), TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
		if why ~= "" then UI.text(why, 15, { TextColor3 = GREY, Size = U2(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 13, Parent = paper }) end
	end
	UI.text(Lines.oneLiner(r, math.random), 18, { TextColor3 = INK, bold = 0.4, Size = U2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 14, Parent = paper })
	-- 젤리 적립
	self.coin = row(paper, 15, "젤리 적립", "…")
	self.open = true
	if self.got then self:reward(self.got) end -- 영수증보다 먼저 온 적립 소식
	local bar = new("Frame", { Size = U2(1, 0, 0, 64), BackgroundTransparency = 1, LayoutOrder = 16, Parent = paper })
	local x, rnd = 0, Random.new(no * 7 + 3)
	while x < 146 do
		local w = rnd:NextInteger(1, 4)
		new("Frame", { Size = UDim2.fromOffset(w, 36), Position = UDim2.fromOffset(x, 22), BackgroundColor3 = INK, Parent = bar })
		x += w + rnd:NextInteger(1, 4)
	end
	local c = if r.ok then Color3.fromHex("#2c8f57") else UI.RED
	local seal = new("Frame", { Name = "Seal", AnchorPoint = V2(0.5, 0.5), Position = U2(1, -92, 1, -47), Rotation = -9, AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Visible = false, ZIndex = 5, Parent = hold }, { UI.round(9), UI.pad(11, 3, 11, 5) })
	UI.border(seal, 5, c)
	UI.disp(if r.ok then "배달 완료" else "배달 " .. (({ ["break"] = "박살", fall = "추락", ascend = "승천", giveup = "포기" })[r.kind] or "실패"), 33, { TextColor3 = c, Parent = seal })
	local ss = new("UIScale", { Scale = 2.6, Parent = seal })
	-- 단추
	local row2 = new("Frame", { Name = "Btns", AnchorPoint = V2(0.5, 0), Position = U2(0.5, 0, 1, 18), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Visible = false, Parent = hold }, { UI.list("Horizontal", 12) })
	keys = keys or {}
	self.btns = {
		UI.button({ Parent = row2, order = 1, text = "새 물건 뽑기", key = keys[1], w = if keys[1] then 232 else 184, h = 52, size = 23, color = UI.RED, side = Color3.fromHex("#8f1f14"), ink = Color3.new(1, 1, 1), name = "New", click = function() self.on("new") end }),
		UI.button({ Parent = row2, order = 2, text = "같은 물건 다시", key = keys[2], w = if keys[2] then 210 else 184, h = 52, size = 23, name = "Same", click = function() self.on("same") end }),
		UI.button({ Parent = row2, order = 3, text = "동네 바꾸기", w = 150, h = 52, size = 23, name = "MapB", click = function() self.on("map") end }),
		UI.button({ Parent = row2, order = 4, text = "광장으로", w = 124, h = 52, size = 23, name = "Home", click = function() self.on("home") end }),
	}
	clip.Size = UDim2.fromOffset(math.max(W + 40, 760), 720)
	self.note = UI.disp("", 22, { AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 0, -16), TextColor3 = Color3.new(1, 1, 1), out = 4, Parent = hold })
	if UI.tall then
		row2.AutomaticSize = Enum.AutomaticSize.XY
		row2:FindFirstChildOfClass("UIListLayout").Wraps = true
		row2.Size = UDim2.fromOffset(400, 0)
		row2.AutomaticSize = Enum.AutomaticSize.Y
	end
	g.Enabled = true
	self.open = true
	-- 드르륵
	task.spawn(function()
		task.wait()
		if id ~= self.id then return end
		local room = if UI.tall then 150 else 96
		local H = hold.AbsoluteSize.Y / UI.k + 20
		local steps = 13
		for i = 1, steps do
			local y = H - (H + room) * i / steps
			hold.Position = U2(0.5, 0, 1, y)
			if self.on("print", i) then return end
			task.wait(0.07)
			if id ~= self.id then return end
		end
		task.wait(0.22)
		if id ~= self.id then return end
		seal.Visible = true
		UI.tween(ss, 0.13, { Scale = 1 }, "Quad", "In")
		task.wait(0.12)
		self.on("seal")
		task.wait(0.15)
		if id ~= self.id then return end
		row2.Visible = true
		self.ready = true
		if keys.pad then game:GetService("GuiService").SelectedObject = self.btns[1] end
	end)
end
function Receipt:reward(q)
	if not self.open or not self.coin then self.got = q return end
	self.got = nil
	local l = self.coin:GetChildren()
	for _, t in l do
		if t:IsA("TextLabel") and t.AnchorPoint.X == 1 then t.Text = `+{q.coins}개` .. (if q.first then " (첫 배달 보너스!)" else "") end
	end
end
function Receipt:hide()
	self.id += 1
	self.open, self.ready, self.coin = false, false, nil
	self.g.Enabled = false
	self.g:ClearAllChildren()
end
return Receipt
