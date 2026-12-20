--!strict
--[[
	O corredor 7 (ver Configs/CorridorConfig e Story). No encerramento das noites dele, a passagem da
	sala lacrada se abre e o corredor é posto no mapa, debaixo da loja; no fim da noite, some.

	Lá dentro há uma fila de costas e, no balcão do fundo, o que se foi buscar. Mexer nele junta a
	fila em uma criatura só, que vem apagando as luzes. Quem ela alcança acorda na sala lacrada.

	Publica Player.InCorridor. Enquanto está aberto, o HorrorDirector e a caçada descansam.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local CorridorConfig = require(ReplicatedStorage.Configs.CorridorConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Journal = require(ReplicatedStorage.Modules.Journal)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local Apparition = require(ServerScriptService.AI.Apparition)
local CustomerRigs = require(ServerScriptService.AI.CustomerRigs)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local InteractionService = require(ServerScriptService.Services.InteractionService)
local InvestigationService = require(ServerScriptService.Services.InvestigationService)

local CorridorService = {
	-- (player: Player, goal: string), quando alguém volta depois de mexer no balcão
	Escaped = Signal.new(),
}

local CLUE = "LastShift"
local END_Z = CorridorConfig.StartZ - CorridorConfig.SegmentLength * CorridorConfig.Segments
local INSIDE = CFrame.new(CorridorConfig.X, CorridorConfig.Y + 3.2, CorridorConfig.StartZ - 5)
-- Na sala lacrada, de costas para a passagem.
local OUTSIDE = CFrame.new(23, 3.2, -29.5)
local BLINK_SECONDS = 0.7
local STEP = 0.1

local cue = ReplicatedStorage.Remotes.HorrorCue
local passage: Model? = nil
local corridor: Model? = nil
local people: { Model } = {}
local goal: string? = nil
local isTaken = false
-- Muda a cada abertura e fechamento, para o que ficou esperando perceber que acabou.
local session = 0

local function notifyAll(textKey: string)
	ReplicatedStorage.Remotes.Notify:FireAllClients(textKey)
end

function CorridorService.IsOpen(): boolean
	return corridor ~= nil
end

local function getInside(): { Player }
	local inside = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InCorridor") then
			table.insert(inside, player)
		end
	end
	return inside
end

local function getRoot(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- A tela se fecha por um instante enquanto a pessoa muda de lugar.
local function move(player: Player, target: CFrame, isInside: boolean)
	cue:FireClient(player, "Blink", BLINK_SECONDS)
	pcall(player.RequestStreamAroundAsync, player, target.Position, 2)
	task.wait(BLINK_SECONDS / 2)
	local character = player.Character
	if character then
		character:PivotTo(target)
	end
	player:SetAttribute("InCorridor", if isInside then true else nil)
end

local function setPassage(isVisible: boolean)
	local model = passage
	if not model then
		return
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "PromptAnchor" then
			part.Transparency = if isVisible then 0 else 1
		end
	end
	InteractionService.Refresh(model)
end

local function releasePeople()
	for _, rig in people do
		(rig.PrimaryPart :: BasePart).Anchored = false
		CustomerRigs.setFaceless(rig, false)
		CustomerRigs.release(rig)
	end
	table.clear(people)
end

-- Clientes de costas, esperando a vez no balcão.
local function formQueue(current: number)
	for index = 1, CorridorConfig.QueuePeople do
		local z = END_Z + 9 + index * CorridorConfig.QueueSpacing
		local ok, rig = pcall(CustomerRigs.acquire, workspace, Vector3.new(CorridorConfig.X, CorridorConfig.Y, z), nil)
		if not ok then
			continue
		end
		table.insert(people, rig)
		CustomerRigs.setFaceless(rig, true)
		local root = rig.PrimaryPart :: BasePart
		root.CFrame = CFrame.new(root.Position)
		root.Anchored = true
		if session ~= current or isTaken then
			releasePeople()
			return
		end
	end
end

-- Nomes de quem está jogando nas etiquetas, com a letra deles.
local function writeTags(model: Model)
	local players = Players:GetPlayers()
	local index = 0
	for _, part in model:GetChildren() do
		local gui = part.Name == "NameTag" and part:FindFirstChild("Label")
		local label = gui and gui:FindFirstChildOfClass("TextLabel")
		if label and #players > 0 then
			index += 1
			label.Text = players[(index - 1) % #players + 1].DisplayName
		end
	end
end

local function close()
	session += 1
	for _, player in getInside() do
		task.spawn(move, player, OUTSIDE, false)
	end
	releasePeople()
	setPassage(false)
	local model = corridor
	corridor, goal, isTaken = nil, nil, false
	if model then
		-- Depois que todos saíram de cima dele.
		task.delay(BLINK_SECONDS * 2 + 2, function()
			model:Destroy()
		end)
	end
end

local function open(kind: string)
	close()
	session += 1
	local model = ServerStorage.Corridor:Clone() :: Model
	for _, child in model:GetChildren() do
		if child:GetAttribute("Goal") and child:GetAttribute("Goal") ~= kind then
			child:Destroy()
		end
	end
	writeTags(model)
	model.Parent = workspace
	corridor, goal = model, kind
	InvestigationService.ForceOpen()
	setPassage(true)
	AudioService.Play("MetalBoom", OUTSIDE.Position)
	notifyAll("notify.corridor.open")
	task.spawn(formQueue, session)
end

-- Apaga as lâmpadas que a criatura já deixou para trás.
local function darken(model: Model, z: number)
	for _, lamp in model:GetChildren() do
		if lamp.Name == "Lamp" and lamp:IsA("BasePart") and lamp.Position.Z < z and lamp.Material == Enum.Material.Neon then
			lamp.Material = Enum.Material.SmoothPlastic
			lamp.Color = Color3.fromRGB(40, 40, 40)
			local light = lamp:FindFirstChildWhichIsA("Light", true)
			if light then
				light.Enabled = false
			end
			AudioService.Play("LightSwitch", lamp.Position)
		end
	end
end

local function catch(body: Model, player: Player)
	player:SetAttribute("InCorridor", nil)
	Apparition.jumpscare(body, player, CorridorConfig.BlackSeconds)
	task.wait(CorridorConfig.BlackSeconds)
	local character = player.Character
	if character then
		character:PivotTo(OUTSIDE)
	end
	ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.corridor.caught")
end

-- A Fila vem do fundo até a porta, sem parar. Cede a execução.
local function chase(current: number, model: Model)
	task.wait(CorridorConfig.ChaseDelay)
	if session ~= current then
		return
	end
	local from = CFrame.new(CorridorConfig.X, CorridorConfig.Y, END_Z + 3) * CFrame.Angles(0, math.pi, 0)
	local distance = CorridorConfig.StartZ - 4 - from.Position.Z
	local body = Apparition.create("Queue", from)
	local startedAt, seconds = workspace:GetServerTimeNow(), distance / CorridorConfig.ChaseSpeed
	AudioService.Play("ScreamQueue", from.Position + Vector3.new(0, 6, 0))
	body:SetAttribute("MoveTo", from + Vector3.new(0, 0, distance))
	body:SetAttribute("MoveSeconds", seconds)
	body:SetAttribute("MoveStartedAt", startedAt)
	local nextSound = 0
	while session == current do
		local progress = (workspace:GetServerTimeNow() - startedAt) / seconds
		local z = from.Position.Z + distance * math.min(progress, 1)
		darken(model, z)
		if os.clock() > nextSound then
			nextSound = os.clock() + 1.1
			AudioService.Play("Scuttle", Vector3.new(CorridorConfig.X, CorridorConfig.Y + 5, z))
		end
		for _, player in getInside() do
			local root = getRoot(player)
			if root and root.Position.Z - z < CorridorConfig.CatchDistance then
				task.spawn(catch, body, player)
			end
		end
		if progress >= 1 then
			break
		end
		task.wait(STEP)
	end
	-- O corpo ainda é copiado pelo susto de quem foi alcançado por último.
	task.wait(1)
	body:Destroy()
	if session == current then
		setPassage(false)
		notifyAll("notify.corridor.closed")
	end
end

local function take(player: Player)
	local model = corridor
	if not model or isTaken then
		return
	end
	isTaken = true
	releasePeople()
	AudioService.Play("Breaker", Vector3.new(CorridorConfig.X, CorridorConfig.Y + 4, END_Z + 4))
	AudioService.Play("BoneCrack", Vector3.new(CorridorConfig.X, CorridorConfig.Y + 6, END_Z + 4))
	for _, inside in getInside() do
		if goal == "Book" then
			local clues = Journal.decode(inside:GetAttribute("Clues"))
			clues[CLUE] = true
			inside:SetAttribute("Clues", Journal.encode(clues))
		end
		ReplicatedStorage.Remotes.Notify:FireClient(inside, if goal == "Book" then "notify.corridor.book" else "notify.corridor.switch")
	end
	task.spawn(chase, session, model)
end

local function leave(player: Player)
	local taken = if isTaken then goal else nil
	if not player:GetAttribute("InCorridor") then
		return
	end
	move(player, OUTSIDE, false)
	if taken then
		EconomyService.AddMoney(player, CorridorConfig.EscapeReward)
		CorridorService.Escaped:Fire(player, taken)
		ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.corridor.escaped")
	end
end

function CorridorService.Init()
	InteractionService.RegisterHandler("Passage", {
		IsAvailable = function(target)
			passage = target :: Model
			return corridor ~= nil and not isTaken
		end,
		GetActionText = function()
			return Text.get("action.enter")
		end,
		GetObjectText = function()
			return Text.get("object.passage")
		end,
		Interact = function(player)
			move(player, INSIDE, true)
		end,
	})
	InteractionService.RegisterHandler("CorridorExit", {
		GetActionText = function()
			return Text.get("action.leave")
		end,
		GetObjectText = function()
			return Text.get("object.corridorExit")
		end,
		Interact = leave,
	})
	InteractionService.RegisterHandler("CorridorGoal", {
		IsAvailable = function()
			return not isTaken
		end,
		GetActionText = function(target)
			return Text.get("action.corridor." .. tostring(target:GetAttribute("Goal")))
		end,
		GetObjectText = function(target)
			return Text.get("object.corridor." .. tostring(target:GetAttribute("Goal")))
		end,
		Interact = take,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		local plan = NightPlan.get(Story, NightService.GetNight())
		if phase == "Closing" and plan.Corridor then
			open(plan.Corridor)
		elseif corridor then
			close()
		end
	end)
end

function CorridorService.Start()
	setPassage(false)
end

return CorridorService
