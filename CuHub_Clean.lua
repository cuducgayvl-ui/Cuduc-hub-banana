local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local FIRST_SEA_PLACE_ID = 75616037906915
local MAX_LEVEL_FIRST_SEA = 675
local STATS = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit" }
local CODES = {
	"BETATESTER", "RELEASE", "NEWUPDATE", "THUNDERFRUIT", "SHUTDOWNFIX2",
	"SHUTDOWNFIX1", "PROJECT_REMASTERED", "SORRYFORERROR", "SORRYFORERROR2",
}

local CONFIG = {
	Enabled = true,
	ToolName = "Combat",
	UpdateDelay = 0.1,
	M1Cooldown = 0.1,
	PatrolSpeed = 0.5,
	FarmHeight = 6, -- studs acima do inimigo
	BountyHeight = 4, -- studs acima do jogador
	QuestMode = "Auto",
	ManualQuest = nil,
	IgnoreBossQuests = false,
	AutoStats = false,
	Stats = { Melee = true, Defense = false, Sword = false, Gun = false, ["Blox Fruit"] = false },
	AutoSpin = false,
	AutoFruit = false,
	FruitSpeed = 300, -- studs por segundo
	AutoCodes = false,
	AutoStyles = false,
	AutoPuzzles = false,
	AutoChest = false,
	ChestDelay = 0.5, -- segundos parado em cada baú
	ChestIgnoreTime = 30, -- não volta ao mesmo baú por X segundos
	AutoBounty = false,
	BountyMaxAbove = 70, -- ataca jogadores até este tanto de níveis acima
	BountyTimeout = 30, -- desiste do alvo depois de X segundos
	BountyIgnoreTime = 60, -- não repete o mesmo alvo por X segundos
	BountyFlee = true, -- foge quando a vida fica baixa durante o Auto Bounty
	FleePercent = 30, -- foge abaixo de X% de vida
	RecoverPercent = 80, -- volta quando a vida chegar em X%
	FleeHeight = 10000, -- altura da fuga (studs)
	AutoSwords = false,
	Swords = {},
	Notifications = true,
	AutoPvP = true, -- ativa o PvP junto com o Auto Bounty
	FakeTag = false,
	FakeLevel = "2800",
	FakeBounty = "15M",
	-- Haki / habilidades
	AutoAbilities = false,
	AbilityList = { Geppo = true, Buso = true, FlashStep = true },
	AutoKenBuy = false,
	AutoBuso = true, -- também liga sozinho com o Farm / Bounty ativos
	AutoKen = false,
	-- Skills
	Aimbot = false,
	AimbotRange = 250, -- studs
	AimbotPrediction = 0.1, -- segundos de antecipação do movimento
	AimbotOnlySkill = true, -- só mira enquanto usa skill
	NoCooldown = false,
	FakeMastery = false,
	MasteryValue = 600,
	-- Auto Skills (Auto Bounty)
	AutoSkills = true, -- usa as skills de todas as tools no alvo do Auto Bounty
	SkillHold = 0.4, -- tempo segurando skills Holdable antes de soltar (s)
}

local SWORDS = {
	{ "Katana", 1000 }, { "Cutlass", 1000 }, { "Dual Katana", 12000 }, { "Iron Mace", 25000 },
	{ "Triple Katana", 60000 }, { "Pipe", 100000 }, { "Dual-Headed Blade", 400000 },
	{ "Soul Cane", 750000 }, { "Bisento", 1000000 },
}

local ABILITIES = { { "Geppo", 10000 }, { "Buso", 25000 }, { "FlashStep", 100000 } }
local STAGE_EXP = { 0, 4000, 12000, 24000, 48000, 60000 } -- estágios 0 a 5
local KEN_PRICE, KEN_LEVEL = 750000, 300

local currentQuestKey, startedQuestKey = nil, nil
local currentQuestName, currentEnemyName = nil, nil
local lastQuestTry, lastM1, lastUpdate, combo = 0, 0, 0, 1
local patrolAngle, patrolTween = 0, nil
local fruitTarget, fruitTween, fruitBillboard = nil, nil, nil
local nextSpin, spinBusy, spinStatus = 0, false, "desligado"
local lastStats, lastStyles, lastPuzzle, lastFruitCheck = 0, 0, 0, 0
local codesRunning = false

-- ================= NOTIFICAÇÕES =================
local STYLES = {
	fruit = { "FRUTA", Color3.fromRGB(255, 70, 90) },
	quest = { "QUEST", Color3.fromRGB(60, 170, 255) },
	complete = { "QUEST COMPLETA", Color3.fromRGB(255, 200, 40) },
	level = { "LEVEL UP", Color3.fromRGB(80, 220, 110) },
	bounty = { "BOUNTY", Color3.fromRGB(255, 130, 30) },
	shop = { "LOJA", Color3.fromRGB(180, 110, 255) },
	haki = { "HAKI", Color3.fromRGB(150, 150, 255) },
	ken = { "KEN", Color3.fromRGB(80, 220, 220) },
	farm = { "FARM", Color3.fromRGB(120, 200, 120) },
	stats = { "STATS", Color3.fromRGB(255, 160, 200) },
	chest = { "BAÚ", Color3.fromRGB(230, 190, 90) },
	on = { "LIGADO", Color3.fromRGB(60, 200, 80) },
	off = { "DESLIGADO", Color3.fromRGB(140, 140, 150) },
	info = { "AVISO", Color3.fromRGB(170, 170, 185) },
}

local oldNotify = PlayerGui:FindFirstChild("CuHubNotify")
if oldNotify then oldNotify:Destroy() end

local NotifyGui = Instance.new("ScreenGui")
NotifyGui.Name = "CuHubNotify"
NotifyGui.ResetOnSpawn = false
NotifyGui.DisplayOrder = 50
NotifyGui.Parent = PlayerGui

local Holder = Instance.new("Frame")
Holder.AnchorPoint = Vector2.new(1, 1)
Holder.Position = UDim2.new(1, -12, 1, -12)
Holder.Size = UDim2.new(0, 270, 1, -24)
Holder.BackgroundTransparency = 1
Holder.Parent = NotifyGui

local holderLayout = Instance.new("UIListLayout")
holderLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
holderLayout.SortOrder = Enum.SortOrder.LayoutOrder
holderLayout.Padding = UDim.new(0, 8)
holderLayout.Parent = Holder

local notifyOrder = 0
local function Notify(kind, message, duration)
	if not CONFIG.Notifications then return end
	local style = STYLES[kind] or STYLES.info
	duration = duration or 4
	notifyOrder += 1

	local slot = Instance.new("Frame")
	slot.Size = UDim2.new(1, 0, 0, 64)
	slot.BackgroundTransparency = 1
	slot.LayoutOrder = notifyOrder
	slot.Parent = Holder

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.Position = UDim2.fromScale(1.2, 0)
	card.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	card.ClipsDescendants = true
	card.Parent = slot
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Color = style[2]
	stroke.Thickness = 1.5
	stroke.Parent = card

	local function text(content, y, height, size, color, font)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(14, y)
		label.Size = UDim2.new(1, -24, 0, height)
		label.Text = content
		label.TextSize = size
		label.TextColor3 = color
		label.Font = font
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = card
	end
	text(style[1], 7, 16, 13, style[2], Enum.Font.GothamBlack)
	text(message, 25, 32, 13, Color3.new(1, 1, 1), Enum.Font.GothamMedium)

	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.fromScale(0, 1)
	bar.Size = UDim2.new(1, 0, 0, 3)
	bar.BackgroundColor3 = style[2]
	bar.BorderSizePixel = 0
	bar.Parent = card

	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0, 0) }):Play()
	TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
	task.delay(duration, function()
		if not card.Parent then return end
		local out = TweenService:Create(card, TweenInfo.new(0.25), { Position = UDim2.fromScale(1.2, 0) })
		out:Play()
		out.Completed:Wait()
		slot:Destroy()
	end)
end

-- evita spam: só notifica a mesma chave de novo depois de "cooldown" segundos
local lastNotifyByKey = {}
local function NotifyEvery(key, cooldown, kind, message, duration)
	if os.clock() - (lastNotifyByKey[key] or 0) < cooldown then return end
	lastNotifyByKey[key] = os.clock()
	Notify(kind, message, duration)
end

local QuestsData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Quests"))

local function Fmt(n)
	return (tostring(math.floor(tonumber(n) or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function GetValue(name, default)
	local v = LocalPlayer:FindFirstChild(name)
	return v and v.Value or default
end

local function GetBeli()
	local data = LocalPlayer:FindFirstChild("Data")
	local second = data and data:FindFirstChild("SecondData")
	local beli = second and second:FindFirstChild("Beli")
	return beli and beli.Value or 0
end

local function GetRoot()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return char:FindFirstChild("HumanoidRootPart"), char, hum
end

-- lista todas as tools (personagem + mochila)
local function GetTools()
	local tools = {}
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	for _, container in ipairs({ LocalPlayer.Character, backpack }) do
		if container then
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") then table.insert(tools, tool) end
			end
		end
	end
	return tools
end

-- ================= QUESTS =================
local function GetQuestList()
	local list = {}
	local maxLevel = game.PlaceId == FIRST_SEA_PLACE_ID and MAX_LEVEL_FIRST_SEA or math.huge
	for group, quests in pairs(QuestsData) do
		if type(quests) == "table" and group ~= "BartiloQuest" then
			for index, quest in ipairs(quests) do
				if quest.LevelReq and quest.Task and quest.LevelReq <= maxLevel then
					local enemy, count = next(quest.Task)
					table.insert(list, {
						Group = group, Index = index, Enemy = enemy, Count = count,
						LevelReq = quest.LevelReq, IsBoss = count == 1,
					})
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.LevelReq ~= b.LevelReq then return a.LevelReq < b.LevelReq end
		return a.Group < b.Group
	end)
	return list
end

local function GetBestQuest()
	local level, best = GetValue("Level", 1), nil
	for _, q in ipairs(GetQuestList()) do
		if level >= q.LevelReq and not (CONFIG.IgnoreBossQuests and q.IsBoss) then
			best = q
		end
	end
	return best
end

local function ResetQuest()
	currentQuestKey, startedQuestKey = nil, nil
end

-- só pede a quest de novo quando o servidor avisa que acabou
task.spawn(function()
	local questEvent = Remotes:WaitForChild("QuestEvent", 10)
	if questEvent then
		questEvent.OnClientEvent:Connect(function(action, data)
			if action == "Start" and data then
				Notify("quest", ("%s: derrote %s x%s"):format(tostring(data.Name), tostring(data.Mob), tostring(data.Need)))
			elseif action == "Complete" then
				Notify("complete", "Recompensa recebida!", 5)
			elseif action == "Abandon" then
				Notify("quest", "Quest abandonada", 3)
			end
			if action == "Complete" or action == "Abandon" then
				startedQuestKey = nil
			end
		end)
	end
end)

local function StartQuest(quest)
	local key = quest.Group .. ":" .. quest.Index
	if key ~= currentQuestKey then
		currentQuestKey = key
		currentQuestName, currentEnemyName = quest.Group, quest.Enemy
		Notify("farm", ("Farmando %s (Lv %d)"):format(quest.Enemy, quest.LevelReq), 3)
	end
	if startedQuestKey == key or os.clock() - lastQuestTry < 2 then return end
	lastQuestTry = os.clock()
	local remote = Remotes:FindFirstChild("QuestRequest")
	if not remote then return end
	task.spawn(function()
		local ok, result = pcall(remote.InvokeServer, remote, "StartQuest", { Table = quest.Group, Number = quest.Index })
		if ok and result == "Accepted" then
			startedQuestKey = key
		elseif ok and result == "LevelTooLow" then
			NotifyEvery("questlow", 10, "info", "Nível baixo para a quest " .. quest.Group, 3)
		end
	end)
end

-- ================= COMBATE =================
local function EquipTool()
	local _, char, hum = GetRoot()
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if not char or not backpack then return nil end
	local wanted = string.lower(CONFIG.ToolName)
	for _, container in ipairs({ char, backpack }) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and string.find(string.lower(tool.Name), wanted, 1, true) then
				if container == backpack then hum:EquipTool(tool) end
				return tool
			end
		end
	end
	NotifyEvery("notool", 15, "info", "Tool '" .. CONFIG.ToolName .. "' não encontrada", 3)
	return nil
end

local function Attack(tool)
	local remote = tool and tool:FindFirstChild("Remote")
	if not remote or not remote:IsA("RemoteEvent") then return end
	if os.clock() - lastM1 < CONFIG.M1Cooldown then return end
	lastM1 = os.clock()
	remote:FireServer(combo)
	combo = combo % 5 + 1
end

local function FindEnemy(name, root)
	local enemies = workspace:FindFirstChild("Enemies")
	if not enemies then return nil end
	local best, bestRank, bestDist = nil, math.huge, math.huge
	for _, enemy in ipairs(enemies:GetChildren()) do
		local hum = enemy:FindFirstChildOfClass("Humanoid")
		local part = enemy:FindFirstChild("HumanoidRootPart")
		if hum and part and hum.Health > 0 and string.find(enemy.Name, name, 1, true) then
			local rank = enemy.Name == name and 1 or 2
			local dist = (root.Position - part.Position).Magnitude
			if rank < bestRank or (rank == bestRank and dist < bestDist) then
				best, bestRank, bestDist = enemy, rank, dist
			end
		end
	end
	return best
end

local function GetSpawnPosition(name)
	local origin = workspace:FindFirstChild("_WorldOrigin")
	local spawns = origin and origin:FindFirstChild("EnemySpawns")
	if not spawns then return nil end
	local fallback
	for _, obj in ipairs(spawns:GetDescendants()) do
		if obj:IsA("BasePart") or obj:IsA("Attachment") then
			local pos = obj:IsA("Attachment") and obj.WorldPosition or obj.Position
			if obj.Name == name then return pos end
			if string.find(string.lower(obj.Name), string.lower(name), 1, true) then fallback = pos end
		end
	end
	return fallback
end

local function StopPatrol()
	if patrolTween then
		patrolTween:Cancel()
		patrolTween = nil
	end
end

local function Patrol(root, enemyName)
	if patrolTween and patrolTween.PlaybackState == Enum.PlaybackState.Playing then return end
	NotifyEvery("patrol", 20, "farm", "Procurando " .. enemyName .. "...", 3)
	local center = GetSpawnPosition(enemyName) or root.Position
	patrolAngle = (patrolAngle + 1.5) % (math.pi * 2)
	local offset = Vector3.new(math.cos(patrolAngle) * 15, 5, math.sin(patrolAngle) * 15)
	patrolTween = TweenService:Create(root, TweenInfo.new(CONFIG.PatrolSpeed, Enum.EasingStyle.Linear), { CFrame = CFrame.new(center + offset) })
	patrolTween:Play()
end

local function Farm(root)
	local quest = CONFIG.QuestMode == "Manual" and CONFIG.ManualQuest or GetBestQuest()
	if not quest then return end
	StartQuest(quest)
	local tool = EquipTool()
	local target = FindEnemy(quest.Enemy, root)
	if not target then
		Patrol(root, quest.Enemy)
		return
	end
	StopPatrol()
	local targetRoot = target.HumanoidRootPart
	local above = targetRoot.Position + Vector3.new(0, CONFIG.FarmHeight, 0)
	root.CFrame = CFrame.lookAt(above, targetRoot.Position)
	root.AssemblyLinearVelocity = Vector3.zero
	Attack(tool)
end

-- ================= AUTO FRUTA (ToolTip = "Devil Fruit") =================
local function IsHeld(tool)
	local parent = tool.Parent
	while parent and parent ~= workspace do
		if parent:FindFirstChildOfClass("Humanoid") then return true end
		parent = parent.Parent
	end
	return false
end

local function FindFruit(root)
	local best, bestPart, bestDist = nil, nil, math.huge
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Tool") and obj.ToolTip == "Devil Fruit" and not IsHeld(obj) then
			local part = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
			if part and part:IsA("BasePart") then
				local dist = (root.Position - part.Position).Magnitude
				if dist < bestDist then best, bestPart, bestDist = obj, part, dist end
			end
		end
	end
	return best, bestPart, bestDist
end

local function ClearFruit()
	if fruitTween then fruitTween:Cancel() end
	if fruitBillboard then fruitBillboard:Destroy() end
	fruitTarget, fruitTween, fruitBillboard = nil, nil, nil
end

-- retorna true enquanto houver fruta (o farm pausa)
local function AutoFruit(root)
	if os.clock() - lastFruitCheck < 0.5 then return fruitTarget ~= nil end
	lastFruitCheck = os.clock()

	local tool, part, dist = FindFruit(root)
	if not tool then
		if fruitTarget then Notify("fruit", "Fruta coletada ou sumiu. Voltando ao farm", 3) end
		ClearFruit()
		return false
	end

	if tool ~= fruitTarget then
		ClearFruit()
		fruitTarget = tool
		Notify("fruit", tool.Name .. " spawnou! Indo buscar...", 6)

		fruitBillboard = Instance.new("BillboardGui")
		fruitBillboard.Size = UDim2.fromOffset(200, 60)
		fruitBillboard.StudsOffset = Vector3.new(0, 3, 0)
		fruitBillboard.AlwaysOnTop = true
		fruitBillboard.Adornee = part
		fruitBillboard.Parent = PlayerGui

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(255, 50, 50)
		label.TextStrokeTransparency = 0
		label.Font = Enum.Font.GothamBold
		label.TextSize = 16
		label.Parent = fruitBillboard
	end

	fruitBillboard.Label.Text = tool.Name .. "\nDistância: " .. math.floor(dist) .. " studs"

	StopPatrol()
	if not fruitTween or fruitTween.PlaybackState ~= Enum.PlaybackState.Playing then
		local duration = math.max(dist / CONFIG.FruitSpeed, 0.1)
		fruitTween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = part.CFrame })
		fruitTween:Play()
	end
	return true
end

-- ================= AUTO CHEST (Workspace.Chests) =================
local chestTarget, chestArrived, chestCount = nil, 0, 0
local chestVisited = setmetatable({}, { __mode = "k" })

local function FindChest(root)
	local folder = workspace:FindFirstChild("Chests")
	if not folder then return nil end
	local best, bestDist = nil, math.huge
	for _, part in ipairs(folder:GetDescendants()) do
		-- ignora parts invisíveis (baú já coletado) e os visitados há pouco
		if part:IsA("BasePart") and part.Transparency < 1 and (chestVisited[part] or 0) <= os.clock() then
			local dist = (root.Position - part.Position).Magnitude
			if dist < bestDist then best, bestDist = part, dist end
		end
	end
	return best
end

-- retorna true enquanto houver baú para pegar (o farm pausa)
local function AutoChest(root)
	if chestTarget and (not chestTarget:IsDescendantOf(workspace) or os.clock() - chestArrived >= CONFIG.ChestDelay) then
		chestVisited[chestTarget] = os.clock() + CONFIG.ChestIgnoreTime
		chestTarget = nil
	end
	if not chestTarget then
		chestTarget = FindChest(root)
		if not chestTarget then
			NotifyEvery("nochest", 30, "chest", "Nenhum baú disponível. Voltando ao farm", 3)
			return false
		end
		chestArrived = os.clock()
		chestCount += 1
		NotifyEvery("chest", 4, "chest", "Baús visitados: " .. chestCount, 2)
	end
	StopPatrol()
	root.CFrame = chestTarget.CFrame + Vector3.new(0, 1, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- ================= AUTO STATS =================
local function AutoStats()
	if os.clock() - lastStats < 2 then return end
	lastStats = os.clock()
	local points = GetValue("AvailablePoints", 0)
	if points <= 0 then return end

	local level = GetValue("Level", 1)
	local maxStat = math.max(750, level)
	local selected = {}
	for _, name in ipairs(STATS) do
		if CONFIG.Stats[name] and GetValue(name, 1) < maxStat then
			table.insert(selected, name)
		end
	end
	if #selected == 0 then
		NotifyEvery("nostat", 30, "stats", "Nenhum stat selecionado (ou já no máximo)", 3)
		return
	end

	local remote = Remotes:FindFirstChild("RequestAddStat")
	if not remote then return end
	-- divide os pontos entre os stats marcados
	local share = math.floor(points / #selected)
	local extra = points % #selected
	for i, name in ipairs(selected) do
		local amount = share + (i <= extra and 1 or 0)
		if amount > 0 then
			remote:FireServer(name, amount)
			Notify("stats", ("+%d pontos em %s"):format(amount, name), 3)
		end
	end
end

-- ================= AUTO GIRAR FRUTA =================
local function AutoSpin()
	if spinBusy or os.clock() < nextSpin then return end
	local remote = Remotes:FindFirstChild("BFRandom")
	if not remote then return end
	spinBusy = true
	task.spawn(function()
		local wait = 10
		local ok, info = pcall(remote.InvokeServer, remote, "Info")
		if ok and type(info) == "table" and info.Status == "Success" then
			if info.Cooldown > 0 then
				spinStatus = "espera " .. info.Time
				wait = math.min(info.Cooldown, 30)
			elseif CONFIG.AutoSpin then
				local bought, result = pcall(remote.InvokeServer, remote, "Buy")
				local status = bought and type(result) == "table" and result.Status
				if status == "Success" then
					spinStatus = "girou"
					Notify("fruit", "Fruta girada com sucesso!", 5)
				elseif status == "NoMoney" then
					spinStatus = "sem Beli (custa $" .. info.Cost .. ")"
					wait = 60
					NotifyEvery("spinmoney", 60, "fruit", "Sem Beli para girar (custa $" .. info.Cost .. ")", 4)
				else
					spinStatus = "tentando de novo"
				end
			end
		end
		nextSpin = os.clock() + wait
		spinBusy = false
	end)
end

-- ================= CÓDIGOS / ESTILOS / PUZZLES =================
local function CallRemote(remote, ...)
	if not remote then return false end
	if remote:IsA("RemoteFunction") then
		return pcall(remote.InvokeServer, remote, ...)
	elseif remote:IsA("RemoteEvent") then
		return pcall(remote.FireServer, remote, ...)
	end
	return false
end

local function RedeemCodes()
	if codesRunning then return end
	local remote = Remotes:FindFirstChild("CODES")
	if not remote then
		Notify("info", "Remote CODES não encontrado")
		return
	end
	codesRunning = true
	Notify("shop", "Resgatando códigos...", 3)
	task.spawn(function()
		local redeemed = 0
		for _, code in ipairs(CODES) do
			if not CONFIG.AutoCodes then break end
			local ok, success, reason = pcall(remote.InvokeServer, remote, "redeemcode", code)
			if ok and success then
				redeemed += 1
				Notify("shop", "Código resgatado: " .. code)
			elseif ok and reason ~= "ALREADY_REDEEMED" then
				Notify("info", code .. ": " .. tostring(reason), 3)
			end
			task.wait(1.2) -- o servidor tem cooldown de 1s
		end
		Notify("shop", ("Códigos finalizados (%d novos)"):format(redeemed), 4)
		codesRunning = false
	end)
end

local function AutoStyles()
	if os.clock() - lastStyles < 10 then return end
	lastStyles = os.clock()
	task.spawn(function()
		for _, style in ipairs({ "Black Leg", "Water Kung Fu", "Electric", "Bisento" }) do
			local ok, result = CallRemote(Remotes:FindFirstChild("BuyFightingStyle"), style)
			if ok and result == true then Notify("shop", "Estilo comprado: " .. style, 5) end
		end
	end)
end

local function AutoPuzzles()
	if os.clock() - lastPuzzle < 5 then return end
	lastPuzzle = os.clock()
	task.spawn(CallRemote, Remotes:FindFirstChild("PuzzleInteract"))
end

-- ================= AUTO BOUNTY =================
local bountyTarget, bountyStarted = nil, 0
local bountyIgnore = {}

local function GetPlayerLevel(player)
	local level = player:FindFirstChild("Level")
	return level and level.Value or nil
end

local function IsValidTarget(player)
	if player == LocalPlayer or player.Parent ~= Players then return false end
	if (bountyIgnore[player] or 0) > os.clock() then return false end
	if player:GetAttribute("PvPOff") == true then return false end
	local marines = LocalPlayer.Team and LocalPlayer.Team.Name == "Marines"
	if marines and player.Team == LocalPlayer.Team then return false end
	local level = GetPlayerLevel(player)
	if not level or level > GetValue("Level", 1) + CONFIG.BountyMaxAbove then return false end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not char:FindFirstChild("HumanoidRootPart") then return false end
	return not char:FindFirstChildOfClass("ForceField")
end

local function FindBountyTarget(root)
	local best, bestDist = nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		if IsValidTarget(player) then
			local dist = (root.Position - player.Character.HumanoidRootPart.Position).Magnitude
			if dist < bestDist then best, bestDist = player, dist end
		end
	end
	return best
end

local function DropBountyTarget(reason)
	if bountyTarget then
		if reason then Notify("bounty", bountyTarget.Name .. ": " .. reason, 3) end
		bountyIgnore[bountyTarget] = os.clock() + CONFIG.BountyIgnoreTime
		bountyTarget = nil
	end
end

local lastPvP = 0
local function EnablePvP()
	if LocalPlayer:GetAttribute("PvPOff") ~= true or os.clock() - lastPvP < 8 then return end
	lastPvP = os.clock()
	local remote = Remotes:FindFirstChild("COMBAT")
	if not remote then return end
	task.spawn(function()
		-- "DisablePvp" desliga o PvPOff, ou seja, LIGA o PvP
		local ok, accepted = pcall(remote.InvokeServer, remote, "DisablePvp")
		if ok and accepted then Notify("bounty", "Ativando PvP...") end
	end)
end

-- ================= AUTO SKILLS (todas as tools, pelo Remote de cada skill) =================
local skillsBusy = false
local skillConfigCache = setmetatable({}, { __mode = "k" }) -- [tool] = config do SkillSetup
local skillNextUse = setmetatable({}, { __mode = "k" }) -- [tool] = { [tecla] = os.clock() liberado }

local function GetToolSkillConfig(tool)
	local cached = skillConfigCache[tool]
	if cached then return cached end
	local setup = tool:FindFirstChild("SkillSetup")
	if not setup or not setup:IsA("ModuleScript") then return nil end
	local ok, config = pcall(require, setup)
	if not ok or type(config) ~= "table" or type(config.Skills) ~= "table" then return nil end
	skillConfigCache[tool] = config
	return config
end

-- pula skills que dependem de lógica de movimento/forma do SkillController
local function SkillSupported(data)
	if type(data) ~= "table" then return false end
	if data.Flight or data.SuperhumanDash or data.DragonTalonDash or data.DashDragon then return false end
	if type(data.Dash) == "table" and data.Dash.Enabled == true then return false end
	if data.RequireTransformation == true then return false end
	return true
end

local function GetSkillRemote(tool, data)
	local remote = data.Remote or tool:FindFirstChild("RemoteEvent")
	if remote and remote:IsA("RemoteEvent") then return remote end
	return nil
end

local function SkillReady(tool, key, data)
	if not SkillSupported(data) or not GetSkillRemote(tool, data) then return false end
	local own = skillNextUse[tool]
	if own and (own[key] or 0) > os.clock() then return false end
	local cd = tool:GetAttribute("Cooldown_" .. key)
	if cd and tick() < cd then return false end
	local mastery = tool:FindFirstChild("Mastery")
	if mastery and mastery.Value < (data.RequiredMastery or 0) then return false end
	local energy = LocalPlayer:FindFirstChild("Energy")
	if energy and energy.Value < (data.EnergyCost or 0) then return false end
	return true
end

local function GetReadySkills(tool, config)
	local order, seen = {}, {}
	for _, key in ipairs(config.SkillOrder or {}) do
		if config.Skills[key] and not seen[key] then
			seen[key] = true
			table.insert(order, key)
		end
	end
	local rest = {}
	for key in pairs(config.Skills) do
		if not seen[key] then table.insert(rest, key) end
	end
	table.sort(rest)
	for _, key in ipairs(rest) do table.insert(order, key) end

	local ready = {}
	for _, key in ipairs(order) do
		if SkillReady(tool, key, config.Skills[key]) then table.insert(ready, key) end
	end
	return ready
end

local function GetAimInfo(root, char, targetRoot)
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local handPos = hand and hand.Position or root.Position
	local aim = targetRoot.Position + targetRoot.AssemblyLinearVelocity * CONFIG.AimbotPrediction
	local dir = aim - handPos
	if dir.Magnitude < 0.01 then dir = root.CFrame.LookVector end
	return dir.Unit, handPos, aim
end

-- dispara uma skill pelo Remote dela (imita o que o SkillController envia)
local function FireSkill(tool, key, data, targetPlayer)
	local remote = GetSkillRemote(tool, data)
	local root, char = GetRoot()
	if not remote or not root then return end
	local targetRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not targetRoot then return end

	local id = data.Identifier or key
	local sendLook = data.SendLook == true or data.SendMouse == true
	local look, handPos, aim = GetAimInfo(root, char, targetRoot)
	root.CFrame = CFrame.lookAt(root.Position, Vector3.new(aim.X, root.Position.Y, aim.Z))

	local actionTime = tonumber(data.ActionTime) or 0

	if data.Holdable then
		local mode = data.RemoteMode or "Release"
		local holdTime = math.min(CONFIG.SkillHold, tonumber(data.MaxHoldTime) or CONFIG.SkillHold)
		if mode == "Start" or mode == "Both" then
			if sendLook then remote:FireServer(id, true, look, handPos) else remote:FireServer(id, true, nil, handPos) end
		end
		local started = os.clock()
		while os.clock() - started < holdTime do
			if not bountyTarget or not targetRoot.Parent then break end
			if sendLook then
				look, handPos = GetAimInfo(root, char, targetRoot)
				remote:FireServer(id, "update", look)
			end
			task.wait(0.03)
		end
		look, handPos = GetAimInfo(root, char, targetRoot)
		if data.UseCancelHold then
			remote:FireServer("CancelHold", sendLook and look or nil)
		elseif mode == "Release" or mode == "Both" then
			if sendLook then remote:FireServer(id, false, look, handPos) else remote:FireServer(id, false, nil, handPos) end
		end
	else
		if sendLook then remote:FireServer(id, look, handPos) else remote:FireServer(id, nil, handPos) end
	end

	skillNextUse[tool] = skillNextUse[tool] or {}
	skillNextUse[tool][key] = os.clock() + actionTime + math.max(tonumber(data.Cooldown) or 1, 0.5)
	task.wait(math.clamp(actionTime, 0.15, 1.5))
end

-- percorre todas as tools: equipa, mira no alvo e usa as skills prontas
local function UseSkills()
	if skillsBusy then return end
	skillsBusy = true
	task.spawn(function()
		local ok, err = pcall(function()
			for _, tool in ipairs(GetTools()) do
				if not CONFIG.AutoSkills or not bountyTarget then break end
				local config = GetToolSkillConfig(tool)
				if config then
					local ready = GetReadySkills(tool, config)
					if #ready > 0 then
						local _, char, hum = GetRoot()
						if not hum then break end
						if tool.Parent ~= char then
							hum:EquipTool(tool)
							task.wait(0.2)
						end
						for _, key in ipairs(ready) do
							if not CONFIG.AutoSkills or not bountyTarget or not GetRoot() then break end
							if tool.Parent == LocalPlayer.Character then
								FireSkill(tool, key, config.Skills[key], bountyTarget)
							end
						end
					end
				end
			end
		end)
		if not ok then warn("[AutoSkills]", err) end
		skillsBusy = false
	end)
end

-- retorna true enquanto houver alvo (o farm pausa)
local function AutoBounty(root)
	if LocalPlayer:GetAttribute("PvPOff") == true then
		NotifyEvery("pvpoff", 20, "bounty", "PvP desligado, esperando ativar", 3)
		return false
	end
	if bountyTarget then
		local hum = bountyTarget.Character and bountyTarget.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then
			Notify("bounty", bountyTarget.Name .. " foi derrotado")
			DropBountyTarget()
		elseif os.clock() - bountyStarted > CONFIG.BountyTimeout then
			DropBountyTarget("tempo esgotado, trocando de alvo")
		elseif not IsValidTarget(bountyTarget) then
			DropBountyTarget("alvo inválido, trocando de alvo")
		end
	end
	if not bountyTarget then
		bountyTarget = FindBountyTarget(root)
		if not bountyTarget then
			NotifyEvery("notarget", 30, "bounty", "Nenhum alvo disponível", 3)
			return false
		end
		bountyStarted = os.clock()
		Notify("bounty", ("Alvo: %s (Lv %d)"):format(bountyTarget.Name, GetPlayerLevel(bountyTarget)))
	end
	StopPatrol()
	local targetRoot = bountyTarget.Character.HumanoidRootPart
	local position = targetRoot.Position + Vector3.new(0, CONFIG.BountyHeight, 0)
	root.CFrame = CFrame.lookAt(position, targetRoot.Position)
	root.AssemblyLinearVelocity = Vector3.zero

	-- skills de todas as tools; enquanto usa skills o M1 fica pausado
	if CONFIG.AutoSkills and not skillsBusy then UseSkills() end
	if not skillsBusy then Attack(EquipTool()) end
	return true
end

-- ================= FUGIR COM VIDA BAIXA =================
local fleeing, fleePos, fleeReturn = false, nil, nil

-- retorna true enquanto estiver fugindo (o resto do loop pausa)
local function HandleFlee(root, hum)
	if not hum or hum.MaxHealth <= 0 then return false end
	local ratio = hum.Health / hum.MaxHealth
	local percent = math.floor(ratio * 100)

	if not fleeing then
		if not (CONFIG.AutoBounty and CONFIG.BountyFlee) or ratio >= CONFIG.FleePercent / 100 then
			return false
		end
		fleeing = true
		fleeReturn = root.CFrame
		fleePos = Vector3.new(root.Position.X, CONFIG.FleeHeight, root.Position.Z)
		DropBountyTarget()
		StopPatrol()
		Notify("bounty", ("Vida em %d%%! Fugindo para %s studs"):format(percent, Fmt(CONFIG.FleeHeight)), 4)
	elseif ratio >= CONFIG.RecoverPercent / 100 then
		fleeing = false
		root.CFrame = fleeReturn
		root.AssemblyLinearVelocity = Vector3.zero
		Notify("bounty", ("Vida recuperada (%d%%). Voltando ao bounty"):format(percent), 4)
		return false
	end

	root.CFrame = CFrame.new(fleePos)
	root.AssemblyLinearVelocity = Vector3.zero
	NotifyEvery("fleeinfo", 10, "bounty", ("Recuperando vida: %d%% / %d%%"):format(percent, CONFIG.RecoverPercent), 2)
	return true
end

Players.PlayerRemoving:Connect(function(player)
	bountyIgnore[player] = nil
	if bountyTarget == player then bountyTarget = nil end
end)

-- ================= AUTO COMPRAR ESPADAS =================
local swordOwned, swordBusy, lastSword = {}, false, 0

-- compra uma por vez, da mais barata para a mais cara
local function AutoSwords()
	if swordBusy or os.clock() - lastSword < 3 then return end
	lastSword = os.clock()
	local remote = Remotes:FindFirstChild("SwordDealerRequest")
	if not remote then return end
	for _, sword in ipairs(SWORDS) do
		local name, price = sword[1], sword[2]
		if CONFIG.Swords[name] and not swordOwned[name] and GetBeli() >= price then
			swordBusy = true
			task.spawn(function()
				local ok, result = pcall(remote.InvokeServer, remote, "Buy", name)
				local status = ok and type(result) == "table" and result.Status
				if status == "Success" then
					swordOwned[name] = true
					Notify("shop", name .. " comprada por $" .. Fmt(price), 5)
				elseif status == "Already" then
					swordOwned[name] = true
					Notify("shop", "Você já tem " .. name, 3)
				end
				swordBusy = false
			end)
			return
		end
	end
end

-- ================= HABILIDADES / HAKI =================
local abilityBusy, lastAbility, lastKenBuy = false, 0, 0
local lastBuso, lastKen, kenPausedUntil = 0, 0, 0

-- compra Geppo / Buso / FlashStep (uma por vez, da mais barata)
local function AutoAbilities()
	if abilityBusy or os.clock() - lastAbility < 3 then return end
	lastAbility = os.clock()
	local remote = Remotes:FindFirstChild("AbilityTeacherRequest")
	if not remote then return end
	for _, a in ipairs(ABILITIES) do
		local name, price = a[1], a[2]
		local owned = LocalPlayer:FindFirstChild("Has" .. name)
		if CONFIG.AbilityList[name] and not (owned and owned.Value) and GetBeli() >= price then
			abilityBusy = true
			Notify("shop", ("Comprando %s ($%s)..."):format(name, Fmt(price)), 2)
			task.spawn(function()
				local ok, result = pcall(remote.InvokeServer, remote, "Buy", name)
				local status = ok and type(result) == "table" and result.Status
				if status == "Success" then
					Notify("shop", name .. " comprada por $" .. Fmt(price), 5)
				elseif status == "Already" then
					Notify("shop", "Você já tem " .. name, 3)
				elseif status == "NoMoney" then
					Notify("shop", "Sem Beli para " .. name, 3)
				elseif status then
					Notify("info", name .. ": " .. tostring(status), 3)
				end
				abilityBusy = false
			end)
			return
		end
	end
end

-- compra o Ken (Observation): nível 300 + Saber Expert morto + 750k
local function AutoKenBuy()
	if os.clock() - lastKenBuy < 5 then return end
	lastKenBuy = os.clock()
	if LocalPlayer:GetAttribute("KenUnlocked") == true then return end
	if GetValue("Level", 1) < KEN_LEVEL then
		NotifyEvery("kenlevel", 60, "ken", "Ken: precisa do nível " .. KEN_LEVEL, 3)
		return
	end
	if LocalPlayer:GetAttribute("KilledSaberExpert") ~= true then
		NotifyEvery("kensaber", 60, "ken", "Ken: mate o Saber Expert primeiro", 3)
		return
	end
	if GetBeli() < KEN_PRICE then
		NotifyEvery("kenmoney", 60, "ken", "Ken: faltam $" .. Fmt(KEN_PRICE - GetBeli()), 3)
		return
	end
	local remote = Remotes:FindFirstChild("COMMMMMM")
	if not remote then return end
	task.spawn(function()
		local ok, result = pcall(remote.InvokeServer, remote, "KenTalk", "Buy")
		if ok and result == 0 then Notify("ken", "Ken (Observation) comprado!", 5) end
	end)
end

-- liga o Buso sempre que estiver desligado
local function AutoBuso()
	if os.clock() - lastBuso < 1.5 then return end
	local has = LocalPlayer:FindFirstChild("HasBuso")
	if not (has and has.Value) then return end
	local buso = LocalPlayer:FindFirstChild("Buso")
	if buso and buso.Value then return end
	if not GetRoot() then return end
	lastBuso = os.clock()
	local remote = Remotes:FindFirstChild("EquipBuso")
	if remote then remote:FireServer() end
end

-- liga o Ken sempre que estiver desligado (respeita o tempo de quebra e a raid)
task.spawn(function()
	local remote = Remotes:WaitForChild("DisableKen", 10)
	if remote then
		remote.OnClientEvent:Connect(function(seconds)
			seconds = tonumber(seconds) or 5
			kenPausedUntil = os.clock() + seconds + 0.5
			if seconds > 0 then Notify("ken", ("Ken quebrado! Volta em %ds"):format(math.ceil(seconds)), 3) end
		end)
	end
end)

local function AutoKen()
	if os.clock() < kenPausedUntil or os.clock() - lastKen < 1.5 then return end
	if LocalPlayer:GetAttribute("KenUnlocked") ~= true then return end
	if LocalPlayer:GetAttribute("KenActive") == true then return end
	if LocalPlayer:GetAttribute("KenRaidDisabled") == true then
		NotifyEvery("kenraid", 30, "ken", "Ken desativado dentro da raid", 3)
		return
	end
	if not GetRoot() then return end
	lastKen = os.clock()
	local remote = Remotes:FindFirstChild("CommE")
	if remote then remote:FireServer("Ken", true) end
end

-- texto com todas as informações de Haki
local function GetHakiText()
	local function val(name) local v = LocalPlayer:FindFirstChild(name); return v and v.Value or nil end
	local function yes(v) return v and "SIM" or "NÃO" end

	local exp = val("HakiExp") or 0
	local stage = 0
	for i = #STAGE_EXP, 1, -1 do
		if exp >= STAGE_EXP[i] then stage = i - 1 break end
	end
	local nextExp = STAGE_EXP[stage + 2]
	local visual = val("BusoVisual")
	local visualText = (visual == nil or visual < 0) and "auto" or tostring(visual)
	local color = LocalPlayer:GetAttribute("BusoColor")
	local data = LocalPlayer:FindFirstChild("Data")
	local race = data and data:FindFirstChild("Race")

	local kenExp = val("InstinctExp") or 0
	return table.concat({
		"== BUSO ==",
		("Haki Exp: %s%s"):format(Fmt(exp), nextExp and (" / " .. Fmt(nextExp)) or " (MAX)"),
		("Estágio liberado: %d/5 | Visual: %s"):format(stage, visualText),
		("Buso ativo: %s | Cor: %s"):format(yes(val("Buso")), (color and color ~= "") and tostring(color) or "nenhuma"),
		("Resistência: %d%%"):format(math.floor((1 - (val("BusoResistance") or 1)) * 100 + 0.5)),
		"",
		"== HABILIDADES ==",
		("Geppo: %s | Buso: %s | FlashStep: %s"):format(yes(val("HasGeppo")), yes(val("HasBuso")), yes(val("HasFlashStep"))),
		"",
		"== KEN (OBSERVAÇÃO) ==",
		("Comprado: %s | Ativo: %s"):format(yes(LocalPlayer:GetAttribute("KenUnlocked")), yes(LocalPlayer:GetAttribute("KenActive"))),
		("Saber Expert morto: %s"):format(yes(LocalPlayer:GetAttribute("KilledSaberExpert"))),
		("Ken Exp: %s / 5,000"):format(Fmt(kenExp)),
		("Esquivas: %s / %s"):format(tostring(val("InstinctDodges") or 0), tostring(val("InstinctMaxDodges") or 0)),
		("Alcance da visão: %d studs"):format(math.floor(val("VisionRadius") or 0)),
		"",
		("Raça: %s | Beli: $%s"):format(race and race.Value or "?", Fmt(GetBeli())),
	}, "\n")
end

-- observa um valor do jogador mesmo que ele ainda não exista
local function WatchValue(name, callback)
	task.spawn(function()
		local obj = LocalPlayer:WaitForChild(name, 60)
		if obj then callback(obj) end
	end)
end

-- notificações de estado (Buso, Ken, habilidades, Haki Exp)
WatchValue("Buso", function(v)
	v.Changed:Connect(function(on)
		Notify("haki", on and "Buso ativado" or "Buso desativado", 2)
	end)
end)

for _, a in ipairs(ABILITIES) do
	local name = a[1]
	WatchValue("Has" .. name, function(v)
		v.Changed:Connect(function(on)
			if on then Notify("haki", "Habilidade liberada: " .. name, 4) end
		end)
	end)
end

do
	local function stageOf(exp)
		local stage = 0
		for i = #STAGE_EXP, 1, -1 do
			if exp >= STAGE_EXP[i] then stage = i - 1 break end
		end
		return stage
	end
	WatchValue("HakiExp", function(v)
		local lastStage = stageOf(v.Value)
		v.Changed:Connect(function(exp)
			local stage = stageOf(exp)
			if stage > lastStage then Notify("haki", ("Buso chegou no estágio %d/5!"):format(stage), 5) end
			lastStage = stage
		end)
	end)
	WatchValue("InstinctExp", function(v)
		local lastTick = math.floor(v.Value / 100)
		v.Changed:Connect(function(exp)
			local tick = math.floor(exp / 100)
			if tick > lastTick then Notify("ken", ("Ken Exp: %s / 5,000"):format(Fmt(exp)), 3) end
			lastTick = tick
		end)
	end)
end

local lastKenActive = LocalPlayer:GetAttribute("KenActive")
LocalPlayer:GetAttributeChangedSignal("KenActive"):Connect(function()
	local active = LocalPlayer:GetAttribute("KenActive") == true
	if active ~= (lastKenActive == true) then
		Notify("ken", active and "Ken ativado" or "Ken desativado", 2)
	end
	lastKenActive = active
end)
LocalPlayer:GetAttributeChangedSignal("KenUnlocked"):Connect(function()
	if LocalPlayer:GetAttribute("KenUnlocked") == true then Notify("ken", "Ken desbloqueado!", 5) end
end)
LocalPlayer:GetAttributeChangedSignal("KilledSaberExpert"):Connect(function()
	if LocalPlayer:GetAttribute("KilledSaberExpert") == true then Notify("ken", "Saber Expert derrotado!", 4) end
end)

-- ================= AIMBOT / SKILLS (MAESTRIA E COOLDOWN LOCAIS) =================
local aimTarget = nil
local savedShiftLock, shiftLockForced = nil, false
local originalMastery = setmetatable({}, { __mode = "k" })

local function SkillActive()
	return LocalPlayer:GetAttribute("HoldingSkill") == true
		or LocalPlayer:GetAttribute("GlobalSkillBusy") == true
		or LocalPlayer:GetAttribute("CurrentSkill") ~= nil
end

-- ----- sem cooldown: apaga os atributos Cooldown_<tecla> que o SkillController lê
local function ClearCooldowns()
	for _, tool in ipairs(GetTools()) do
		for name in pairs(tool:GetAttributes()) do
			if string.sub(name, 1, 9) == "Cooldown_" then
				tool:SetAttribute(name, nil)
			end
		end
	end
end

-- ----- maestria local: muda o valor Mastery da tool (libera as skills e mostra no menu)
local function ApplyMastery()
	local value = CONFIG.MasteryValue
	for _, tool in ipairs(GetTools()) do
		local m = tool:FindFirstChild("Mastery")
		if m and (m:IsA("NumberValue") or m:IsA("IntValue")) and m.Value ~= value then
			if originalMastery[tool] == nil then originalMastery[tool] = m.Value end
			m.Value = value
		end
	end
end

local function RestoreMastery()
	for tool, original in pairs(originalMastery) do
		local m = tool.Parent and tool:FindFirstChild("Mastery")
		if m then m.Value = original end
	end
	table.clear(originalMastery)
end

-- ----- aimbot
local function IsAimable(player, root)
	if player == LocalPlayer or player.Parent ~= Players then return false end
	if player:GetAttribute("PvPOff") == true then return false end
	local marines = LocalPlayer.Team and LocalPlayer.Team.Name == "Marines"
	if marines and player.Team == LocalPlayer.Team then return false end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local part = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not part then return false end
	return (part.Position - root.Position).Magnitude <= CONFIG.AimbotRange
end

local function FindAimTarget(root)
	-- prioriza o alvo do Auto Bounty
	if bountyTarget and IsAimable(bountyTarget, root) then return bountyTarget end
	local best, bestDist = nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		if IsAimable(player, root) then
			local dist = (player.Character.HumanoidRootPart.Position - root.Position).Magnitude
			if dist < bestDist then best, bestDist = player, dist end
		end
	end
	return best
end

-- com o ShiftLock "verde" ligado o SkillController mira no centro da câmera
local function SetShiftLock(on)
	if on then
		if not shiftLockForced then
			savedShiftLock = LocalPlayer:GetAttribute("GreenShiftLock")
			shiftLockForced = true
		end
		LocalPlayer:SetAttribute("GreenShiftLock", true)
	elseif shiftLockForced then
		shiftLockForced = false
		LocalPlayer:SetAttribute("GreenShiftLock", savedShiftLock)
	end
end

local function StopAim()
	SetShiftLock(false)
	if aimTarget then
		aimTarget = nil
		NotifyEvery("aimlost", 3, "farm", "Aimbot: sem alvo", 2)
	end
end

RunService:BindToRenderStep("AutoFarmAimbot", Enum.RenderPriority.Camera.Value + 2, function()
	if not CONFIG.Aimbot then
		if shiftLockForced then SetShiftLock(false) end
		aimTarget = nil
		return
	end
	local cam = workspace.CurrentCamera
	local root = GetRoot()
	if not cam or not root or (CONFIG.AimbotOnlySkill and not SkillActive()) then
		if shiftLockForced then SetShiftLock(false) end
		aimTarget = nil
		return
	end
	local target = FindAimTarget(root)
	if not target then
		StopAim()
		return
	end
	if target ~= aimTarget then
		aimTarget = target
		NotifyEvery("aimtarget", 2, "bounty", "Aimbot: mirando em " .. target.Name, 2)
	end
	local part = target.Character.HumanoidRootPart
	local position = part.Position + part.AssemblyLinearVelocity * CONFIG.AimbotPrediction
	SetShiftLock(true)
	cam.CFrame = CFrame.lookAt(cam.CFrame.Position, position)
end)

-- ================= CREW =================
local function CrewAction(action, data)
	local remote = Remotes:FindFirstChild("CrewRemote")
	if not remote then
		Notify("info", "CrewRemote não encontrado")
		return
	end
	remote:FireServer(action, data)
end

local function CreateCrew(name, logo)
	local length = utf8.len(name) or 0
	if not LocalPlayer.Team or LocalPlayer.Team.Name ~= "Pirates" then
		Notify("info", "Só Pirates podem criar crew")
	elseif GetValue("Level", 1) < 300 then
		Notify("info", "É preciso nível 300")
	elseif length < 6 or length > 12 then
		Notify("info", "O nome precisa de 6 a 12 caracteres")
	else
		CrewAction("CREATE", { Name = name, Logo = logo ~= "" and logo or nil })
		Notify("info", "Pedido de crew enviado: " .. name)
	end
end

task.spawn(function()
	local update = Remotes:WaitForChild("CrewUpdate", 10)
	if update then
		update.OnClientEvent:Connect(function(action)
			if action == "CREATED" then
				Notify("complete", "Crew criada!")
			elseif action == "INVITE" then
				Notify("info", "Você recebeu um convite de crew", 6)
			end
		end)
	end
end)

-- ================= LEVEL / BOUNTY FAKE (visual, só você vê) =================
local fakeGui
local function UpdateFakeTag()
	if fakeGui then
		fakeGui:Destroy()
		fakeGui = nil
	end
	local char = LocalPlayer.Character
	local head = char and char:FindFirstChild("Head")
	if not CONFIG.FakeTag or not head then return end

	fakeGui = Instance.new("BillboardGui")
	fakeGui.Name = "FakeTag"
	fakeGui.Adornee = head
	fakeGui.Size = UDim2.fromOffset(200, 44)
	fakeGui.StudsOffset = Vector3.new(0, 3.5, 0)
	fakeGui.AlwaysOnTop = true
	fakeGui.ResetOnSpawn = false
	fakeGui.Parent = PlayerGui

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = ("Lv. %s\nBounty: %s (fake)"):format(CONFIG.FakeLevel, CONFIG.FakeBounty)
	label.TextColor3 = Color3.fromRGB(255, 200, 40)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 15
	label.Parent = fakeGui
end

LocalPlayer.CharacterAdded:Connect(function(char)
	fleeing = false
	Notify("info", "Personagem respawnou", 2)
	if char:WaitForChild("Head", 10) then UpdateFakeTag() end
end)

-- ================= LEVEL UP / BOUNTY GANHO =================
task.spawn(function()
	local level = LocalPlayer:WaitForChild("Level", 30)
	if not level then return end
	local previous = level.Value
	level.Changed:Connect(function(value)
		if value > previous then Notify("level", "Você chegou ao nível " .. value) end
		previous = value
	end)
end)

for _, attribute in ipairs({ "Bounty", "Honor" }) do
	local previous = LocalPlayer:GetAttribute(attribute)
	LocalPlayer:GetAttributeChangedSignal(attribute):Connect(function()
		local value = LocalPlayer:GetAttribute(attribute)
		if previous and value and value > previous then
			Notify("bounty", ("+%s %s (total %s)"):format(Fmt(value - previous), attribute, Fmt(value)))
		end
		previous = value
	end)
end

-- Beli ganho (avisa a cada ganho relevante)
task.spawn(function()
	local previous = GetBeli()
	while true do
		task.wait(5)
		local current = GetBeli()
		if current - previous >= 1000 then
			NotifyEvery("beli", 10, "shop", ("+$%s Beli (total $%s)"):format(Fmt(current - previous), Fmt(current)), 3)
		end
		previous = current
	end
end)

-- ================= LOOP PRINCIPAL =================
RunService.Heartbeat:Connect(function()
	if os.clock() - lastUpdate < CONFIG.UpdateDelay then return end
	lastUpdate = os.clock()

	-- funcionam mesmo com o farm desligado
	if CONFIG.AutoStats then AutoStats() end
	if CONFIG.AutoSpin then AutoSpin() end
	if CONFIG.AutoStyles then AutoStyles() end
	if CONFIG.AutoPuzzles then AutoPuzzles() end

	if CONFIG.AutoSwords then AutoSwords() end
	if CONFIG.AutoBounty and CONFIG.AutoPvP then EnablePvP() end

	if CONFIG.AutoAbilities then AutoAbilities() end
	if CONFIG.AutoKenBuy then AutoKenBuy() end
	-- Buso liga sozinho com o Farm ou o Bounty ativos
	if CONFIG.AutoBuso or CONFIG.Enabled or CONFIG.AutoBounty then AutoBuso() end
	if CONFIG.AutoKen then AutoKen() end
	if CONFIG.NoCooldown then ClearCooldowns() end
	if CONFIG.FakeMastery then ApplyMastery() end

	local root, _, hum = GetRoot()
	if not root then return end
	if HandleFlee(root, hum) then return end
	if CONFIG.AutoFruit and AutoFruit(root) then return end
	if CONFIG.AutoBounty and AutoBounty(root) then return end
	if CONFIG.AutoChest and AutoChest(root) then return end
	if CONFIG.Enabled then Farm(root) end
end)

-- ================= INTERFACE =================
-- CuHub UI (style inspired by KhaiHub - pink accent)
local ACCENT   = Color3.fromRGB(255, 105, 180) -- Hot Pink
local GREEN    = Color3.fromRGB(46, 204, 113)
local GRAY     = Color3.fromRGB(45, 45, 55)
local BLUE     = ACCENT
local ORANGE   = Color3.fromRGB(255, 160, 50)
local BG_DARK  = Color3.fromRGB(20, 20, 28)
local BG_TITLE = Color3.fromRGB(30, 25, 40)
local BG_SIDE  = Color3.fromRGB(28, 25, 38)
local TEXT_MAIN = Color3.fromRGB(255, 255, 255)
local TEXT_DIM  = Color3.fromRGB(200, 200, 220)

local old = PlayerGui:FindFirstChild("CuHubMenu")
if old then old:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CuHubMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local function New(className, parent, props)
	local obj = Instance.new(className)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	if obj:IsA("GuiButton") or obj:IsA("TextBox") or className == "Frame" then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = obj
	end
	return obj
end

local function MakeDraggable(handle, target)
	local dragInput, dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput, dragStart, startPos = input, input.Position, target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragInput = nil end
			end)
		end
	end)
	game:GetService("UserInputService").InputChanged:Connect(function(input)
		if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

-- Open Button
local OpenButton = New("TextButton", ScreenGui, {
	Size = UDim2.fromOffset(58, 58),
	Position = UDim2.fromOffset(18, 110),
	Text = "CU",
	BackgroundColor3 = ACCENT,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBlack,
	TextSize = 18,
})
do
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(255, 160, 210)
	s.Thickness = 1.8
	s.Parent = OpenButton
end

-- Main Window
local Main = New("Frame", ScreenGui, {
	Size = UDim2.new(0, 520, 0, 420),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = BG_DARK,
	Visible = false,
	Active = true,
})
do
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(80, 50, 90)
	s.Thickness = 1.5
	s.Parent = Main
end

-- Title Bar
local Title = New("TextLabel", Main, {
	Size = UDim2.new(1, 0, 0, 44),
	Text = "CuHub  |  Blox Fruits",
	BackgroundColor3 = BG_TITLE,
	TextColor3 = ACCENT,
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	Active = true,
})
do
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(255, 105, 180)
	s.Thickness = 1
	s.Transparency = 0.6
	s.Parent = Title
end

local Close = New("TextButton", Main, {
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.new(1, -44, 0, 0),
	Text = "✕",
	BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(255, 90, 110),
	Font = Enum.Font.GothamBold,
	TextSize = 20,
})

-- Sidebar
local Sidebar = New("ScrollingFrame", Main, {
	Size = UDim2.new(0, 130, 1, -54),
	Position = UDim2.fromOffset(8, 50),
	BackgroundColor3 = BG_SIDE,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
New("UIListLayout", Sidebar, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
New("UIPadding", Sidebar, { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) })

local Body, order = nil, 0
local pages = {}

local function SelectPage(name)
	for pageName, page in pairs(pages) do
		page.Frame.Visible = pageName == name
		page.Button.BackgroundColor3 = pageName == name and ACCENT or Color3.fromRGB(40, 35, 50)
		page.Button.TextColor3 = pageName == name and Color3.new(1, 1, 1) or TEXT_DIM
	end
end

-- Create Tab
local function Page(name)
	local count = #Sidebar:GetChildren()
	local button = New("TextButton", Sidebar, {
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = count,
		Text = name,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.fromRGB(40, 35, 50),
		TextColor3 = TEXT_DIM,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
	})
	Body = New("ScrollingFrame", Main, {
		Size = UDim2.new(1, -150, 1, -54),
		Position = UDim2.fromOffset(144, 50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	})
	New("UIListLayout", Body, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	New("UIPadding", Body, { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) })
	pages[name] = { Frame = Body, Button = button }
	button.Activated:Connect(function() SelectPage(name) end)
end

local function Row(className, height, props)
	order += 1
	local base = {
		Size = UDim2.new(1, -6, 0, height),
		LayoutOrder = order,
		BackgroundColor3 = GRAY,
		BorderSizePixel = 0,
		TextColor3 = TEXT_MAIN,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
	}
	for k, v in pairs(props) do base[k] = v end
	return New(className, Body, base)
end

-- todo toggle avisa quando é ligado/desligado
local function Toggle(label, getter, setter)
	local button = Row("TextButton", 30, { Text = "" })
	local cleanLabel = label:gsub("^%s+", "")
	local function refresh()
		button.Text = label .. ": " .. (getter() and "ON" or "OFF")
		button.BackgroundColor3 = getter() and GREEN or Color3.fromRGB(50, 45, 60)
	end
	button.Activated:Connect(function()
		setter(not getter())
		refresh()
		local on = getter()
		Notify(on and "on" or "off", cleanLabel, 2)
	end)
	refresh()
	return button
end

local function ConfigToggle(label, key, onChange)
	return Toggle(label, function() return CONFIG[key] end, function(value)
		CONFIG[key] = value
		if onChange then onChange(value) end
	end)
end

Page("Principal")
local Status = Row("TextLabel", 100, { Text = "", Font = Enum.Font.Gotham })


Page("Auto Farm")
ConfigToggle("Farm", "Enabled", function(on)
	ResetQuest()
	if not on then StopPatrol() end
end)

local ModeButton = Row("TextButton", 30, { Text = "Modo: AUTO (melhor quest)", BackgroundColor3 = BLUE })

ConfigToggle("Ignorar Boss", "IgnoreBossQuests", ResetQuest)

order += 1
local QuestScroll = New("ScrollingFrame", Body, {
	Size = UDim2.new(1, -8, 0, 130), LayoutOrder = order, BackgroundColor3 = Color3.fromRGB(35, 35, 35),
	BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
})
New("UIListLayout", QuestScroll, { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder })

local function RefreshQuestList()
	for _, child in ipairs(QuestScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	local level = GetValue("Level", 1)
	for i, q in ipairs(GetQuestList()) do
		local unlocked = level >= q.LevelReq
		local button = New("TextButton", QuestScroll, {
			Size = UDim2.new(1, -8, 0, 26), LayoutOrder = i, BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = q.IsBoss and Color3.fromRGB(80, 40, 40) or Color3.fromRGB(50, 50, 50),
			TextColor3 = unlocked and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 150),
			Text = ("  %s (Lv %d) - %s x%d%s"):format(q.Group, q.LevelReq, q.Enemy, q.Count, unlocked and "" or " [LOCK]"),
		})
		button.Activated:Connect(function()
			if GetValue("Level", 1) < q.LevelReq then
				Notify("info", "Nível " .. q.LevelReq .. " necessário", 3)
				return
			end
			CONFIG.ManualQuest = q
			ResetQuest()
			ModeButton.Text = "Modo: MANUAL (" .. q.Group .. ")"
			Notify("farm", "Quest manual: " .. q.Group, 3)
		end)
	end
end

ModeButton.Activated:Connect(function()
	local manual = CONFIG.QuestMode == "Auto"
	CONFIG.QuestMode = manual and "Manual" or "Auto"
	CONFIG.ManualQuest = nil
	QuestScroll.Visible = manual
	ModeButton.Text = manual and "Modo: MANUAL (escolha abaixo)" or "Modo: AUTO (melhor quest)"
	ModeButton.BackgroundColor3 = manual and ORANGE or BLUE
	if manual then RefreshQuestList() end
	ResetQuest()
	Notify("farm", manual and "Modo manual: escolha uma quest" or "Modo automático (melhor quest)", 3)
end)

local ToolBox = Row("TextBox", 30, { Text = CONFIG.ToolName, PlaceholderText = "Nome da Tool (ex: Combat)", ClearTextOnFocus = false })
ToolBox.FocusLost:Connect(function()
	if ToolBox.Text ~= "" then
		CONFIG.ToolName = ToolBox.Text
		Notify("farm", "Tool definida: " .. ToolBox.Text, 3)
	end
end)

Page("Baús")
ConfigToggle("Auto Chest", "AutoChest", function(on)
	chestTarget = nil
	chestCount = 0
	table.clear(chestVisited)
	if on and not workspace:FindFirstChild("Chests") then
		Notify("info", "Pasta Workspace.Chests não encontrada")
	end
end)

Page("Stats")
ConfigToggle("Auto Stats", "AutoStats")
for _, name in ipairs(STATS) do
	Toggle("   Pontos em " .. name,
		function() return CONFIG.Stats[name] end,
		function(value) CONFIG.Stats[name] = value end)
end

Page("Fruta")
ConfigToggle("Auto Girar Fruta", "AutoSpin", function(on)
	nextSpin = 0
	spinStatus = on and "verificando" or "desligado"
end)

ConfigToggle("Auto Pegar Fruta", "AutoFruit", function(on)
	if not on then ClearFruit() end
end)

Page("Bounty")
ConfigToggle("Auto Bounty", "AutoBounty", function(on)
	if not on then bountyTarget = nil end
end)

ConfigToggle("Auto Ativar PvP", "AutoPvP")
ConfigToggle("Auto Skills (todas as tools)", "AutoSkills")
local SkillHoldBox = Row("TextBox", 30, { Text = tostring(CONFIG.SkillHold), PlaceholderText = "Tempo segurando skill (s)", ClearTextOnFocus = false })
SkillHoldBox.FocusLost:Connect(function()
	local n = tonumber(SkillHoldBox.Text)
	if n and n >= 0 and n <= 5 then
		CONFIG.SkillHold = n
		Notify("bounty", "Tempo segurando skill: " .. n .. "s", 3)
	else
		Notify("info", "Use um valor entre 0 e 5", 3)
	end
	SkillHoldBox.Text = tostring(CONFIG.SkillHold)
end)
ConfigToggle("Fugir com vida baixa", "BountyFlee")
local FleeBox = Row("TextBox", 30, { Text = tostring(CONFIG.FleePercent), PlaceholderText = "Fugir abaixo de (% de vida)", ClearTextOnFocus = false })
FleeBox.FocusLost:Connect(function()
	local n = tonumber(FleeBox.Text)
	if n and n >= 1 and n < CONFIG.RecoverPercent then
		CONFIG.FleePercent = math.floor(n)
		Notify("bounty", "Foge abaixo de " .. CONFIG.FleePercent .. "% de vida", 3)
	else
		Notify("info", "Use um valor menor que " .. CONFIG.RecoverPercent, 3)
	end
	FleeBox.Text = tostring(CONFIG.FleePercent)
end)
local RecoverBox = Row("TextBox", 30, { Text = tostring(CONFIG.RecoverPercent), PlaceholderText = "Voltar quando chegar em (% de vida)", ClearTextOnFocus = false })
RecoverBox.FocusLost:Connect(function()
	local n = tonumber(RecoverBox.Text)
	if n and n > CONFIG.FleePercent and n <= 100 then
		CONFIG.RecoverPercent = math.floor(n)
		Notify("bounty", "Volta com " .. CONFIG.RecoverPercent .. "% de vida", 3)
	else
		Notify("info", "Use um valor entre " .. CONFIG.FleePercent + 1 .. " e 100", 3)
	end
	RecoverBox.Text = tostring(CONFIG.RecoverPercent)
end)

Page("Loja")
ConfigToggle("Auto Comprar Espadas", "AutoSwords")
for _, sword in ipairs(SWORDS) do
	local name = sword[1]
	Toggle(("   %s ($%s)"):format(name, Fmt(sword[2])),
		function() return CONFIG.Swords[name] == true end,
		function(value) CONFIG.Swords[name] = value end)
end

ConfigToggle("Estilos", "AutoStyles")

Page("Haki")
ConfigToggle("Auto Comprar Habilidades", "AutoAbilities")
for _, a in ipairs(ABILITIES) do
	local name = a[1]
	Toggle(("   %s ($%s)"):format(name, Fmt(a[2])),
		function() return CONFIG.AbilityList[name] == true end,
		function(value) CONFIG.AbilityList[name] = value end)
end
ConfigToggle("Auto Comprar Ken ($750k)", "AutoKenBuy")
ConfigToggle("Auto Ativar Buso", "AutoBuso")
ConfigToggle("Auto Ativar Ken", "AutoKen")
local HakiInfo = Row("TextLabel", 330, {
	Text = "", Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
})
task.spawn(function()
	while ScreenGui.Parent do
		HakiInfo.Text = GetHakiText()
		task.wait(1)
	end
end)

Page("Skills")
ConfigToggle("Aimbot (mira no player)", "Aimbot", function(on)
	if not on then
		SetShiftLock(false)
		aimTarget = nil
	end
end)
ConfigToggle("   Só ao usar skill", "AimbotOnlySkill")
local AimRangeBox = Row("TextBox", 30, { Text = tostring(CONFIG.AimbotRange), PlaceholderText = "Alcance do aimbot (studs)", ClearTextOnFocus = false })
AimRangeBox.FocusLost:Connect(function()
	local n = tonumber(AimRangeBox.Text)
	if n and n > 0 then
		CONFIG.AimbotRange = n
		Notify("farm", "Alcance do aimbot: " .. n .. " studs", 3)
	else
		AimRangeBox.Text = tostring(CONFIG.AimbotRange)
	end
end)
ConfigToggle("Sem Cooldown", "NoCooldown")
ConfigToggle("Maestria local (libera skills)", "FakeMastery", function(on)
	if on then
		Notify("haki", "Maestria local: " .. CONFIG.MasteryValue, 3)
	else
		RestoreMastery()
	end
end)
local MasteryBox = Row("TextBox", 30, { Text = tostring(CONFIG.MasteryValue), PlaceholderText = "Maestria (0 a 600)", ClearTextOnFocus = false })
MasteryBox.FocusLost:Connect(function()
	local n = tonumber(MasteryBox.Text)
	if n then
		CONFIG.MasteryValue = math.clamp(math.floor(n), 0, 600)
		MasteryBox.Text = tostring(CONFIG.MasteryValue)
		Notify("haki", "Maestria definida: " .. CONFIG.MasteryValue, 3)
	else
		MasteryBox.Text = tostring(CONFIG.MasteryValue)
	end
end)

Page("Códigos")
ConfigToggle("Auto Resgatar Códigos", "AutoCodes", function(on)
	if on then RedeemCodes() end
end)

Page("Crew")
local CrewName = Row("TextBox", 30, { Text = "", PlaceholderText = "Nome da crew (6 a 12)", ClearTextOnFocus = false })
local CrewLogo = Row("TextBox", 30, { Text = "", PlaceholderText = "ID do logo (opcional)", ClearTextOnFocus = false })
Row("TextButton", 30, { Text = "Criar Crew", BackgroundColor3 = BLUE }).Activated:Connect(function()
	CreateCrew(CrewName.Text, CrewLogo.Text)
end)
local CrewPlayer = Row("TextBox", 30, { Text = "", PlaceholderText = "Nome do jogador", ClearTextOnFocus = false })
Row("TextButton", 30, { Text = "Convidar", BackgroundColor3 = BLUE }).Activated:Connect(function()
	if CrewPlayer.Text ~= "" then
		CrewAction("INVITE", { Name = CrewPlayer.Text })
		Notify("info", "Convite enviado: " .. CrewPlayer.Text, 3)
	end
end)

Page("Visual")
Row("TextLabel", 30, { Text = "Fake: só aparece na sua tela" })
local FakeLevelBox = Row("TextBox", 30, { Text = CONFIG.FakeLevel, PlaceholderText = "Level fake", ClearTextOnFocus = false })
local FakeBountyBox = Row("TextBox", 30, { Text = CONFIG.FakeBounty, PlaceholderText = "Bounty fake", ClearTextOnFocus = false })
ConfigToggle("Mostrar Level/Bounty Fake", "FakeTag", UpdateFakeTag)
FakeLevelBox.FocusLost:Connect(function()
	CONFIG.FakeLevel = FakeLevelBox.Text
	UpdateFakeTag()
	Notify("info", "Level fake: " .. FakeLevelBox.Text, 3)
end)
FakeBountyBox.FocusLost:Connect(function()
	CONFIG.FakeBounty = FakeBountyBox.Text
	UpdateFakeTag()
	Notify("info", "Bounty fake: " .. FakeBountyBox.Text, 3)
end)

Page("Config")
ConfigToggle("Notificações", "Notifications")
ConfigToggle("Puzzles", "AutoPuzzles")
local RemoteBox = Row("TextBox", 30, { Text = "", PlaceholderText = "Nome do Remote (ex: ClaimReward)" })
local RemoteButton = Row("TextButton", 30, { Text = "Chamar Remote", BackgroundColor3 = BLUE })
RemoteButton.Activated:Connect(function()
	if RemoteBox.Text == "" then return end
	local remote = Remotes:FindFirstChild(RemoteBox.Text, true)
	if remote then
		task.spawn(CallRemote, remote)
		Notify("info", "Remote chamado: " .. RemoteBox.Text, 3)
	else
		Notify("info", "Remote não encontrado", 3)
	end
end)

SelectPage("Principal")

MakeDraggable(OpenButton, OpenButton)
MakeDraggable(Title, Main)

OpenButton.Activated:Connect(function()
	Main.Visible = not Main.Visible
	if Main.Visible and QuestScroll.Visible then RefreshQuestList() end
end)
Close.Activated:Connect(function() Main.Visible = false end)

task.spawn(function()
	while ScreenGui.Parent do
		Status.Text = ("Level: %d\nQuest: %s\nInimigo: %s\nPontos livres: %d\nGiro: %s"):format(
			GetValue("Level", 1), currentQuestName or "Nenhuma", currentEnemyName or "Nenhum",
			GetValue("AvailablePoints", 0), spinStatus)
		task.wait(1)
	end
end)

Notify("info", "CuHub loaded!", 5)
