--!strict
--[[
	Documentos, a senha da sala lacrada e o teclado que a abre.

	A senha muda a cada servidor. Quatro pedaços de papel ficam escondidos em pontos sorteados; o
	que a equipe achar aparece em SessionState.Code1 a Code4, e só isso: os clientes nunca recebem a
	senha inteira antes da hora. Publica também SessionState.SealedOpen.

	InvestigationRequest (cliente -> servidor): "Code" com o número digitado. Tipo, distância e
	frequência são conferidos aqui.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Documents = require(ReplicatedStorage.Configs.Documents)
local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Journal = require(ReplicatedStorage.Modules.Journal)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(script.Parent.AudioService)
local DoorService = require(script.Parent.DoorService)
local EconomyService = require(script.Parent.EconomyService)
local InteractionService = require(script.Parent.InteractionService)

local InvestigationService = {
	-- (player: Player), na primeira vez em que alguém entra na sala lacrada
	SealedEntered = Signal.new(),
}

local TRY_SECONDS = 1.5
-- A sala lacrada: X de 18 a 32, Z de -34 a -26.
local SEALED_MIN, SEALED_MAX = Vector3.new(19.5, -5, -34), Vector3.new(32, 14, -26)

local sessionState = ReplicatedStorage.SessionState
local Remotes = ReplicatedStorage.Remotes
local random = Random.new()
local limiter = RateLimiter.new(TRY_SECONDS)
local code: { number } = {}
local keypad: Instance? = nil
local isOpen = false

local function notifyAll(textKey: string, values: { [string]: any }?)
	Remotes.Notify:FireAllClients(textKey, values)
end

local function isPresent(target: Instance): boolean
	local document = Documents[tostring(target:GetAttribute("DocumentId"))]
	return document ~= nil and NightService.GetNight() >= (document.MinNight or 1)
end

-- O papel só aparece na noite dele. Os que são parte de um móvel ficam sempre à vista.
local function updatePapers()
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == "Document" and target:IsA("BasePart") then
			local document = Documents[tostring(target:GetAttribute("DocumentId"))]
			if document and document.MinNight then
				target.Transparency = if isPresent(target) then 0 else 1
			end
			InteractionService.Refresh(target)
		end
	end
end

local function read(player: Player, target: Instance)
	local documentId = tostring(target:GetAttribute("DocumentId"))
	local found = Journal.decode(player:GetAttribute("Clues"))
	local isNew = not found[documentId]
	if isNew then
		found[documentId] = true
		player:SetAttribute("Clues", Journal.encode(found))
		EconomyService.AddMoney(player, EconomyConfig.ClueReward)
	end
	Remotes.ShowDocument:FireClient(player, documentId, isNew)
end

-- Espalha os quatro papéis da senha por pontos diferentes do mapa.
local function hideScraps()
	local spots = CollectionService:GetTagged(Tags.ScrapSpot)
	random:Shuffle(spots)
	assert(#spots >= Journal.CODE_LENGTH, "faltam pontos para os papéis da senha")
	local folder = Instance.new("Folder")
	folder.Name = "Scraps"
	folder.Parent = workspace
	for index = 1, Journal.CODE_LENGTH do
		local spot = spots[index] :: BasePart
		local paper = Instance.new("Part")
		paper.Name = "Scrap"
		paper.Size = Vector3.new(0.9, 0.04, 0.6)
		paper.CFrame = spot.CFrame * CFrame.Angles(0, random:NextNumber(-0.6, 0.6), 0)
		paper.Color = Color3.fromRGB(186, 174, 138)
		paper.Material = Enum.Material.SmoothPlastic
		paper.Anchored, paper.CanCollide, paper.CastShadow = true, false, false
		paper:SetAttribute("InteractionType", "Scrap")
		paper:SetAttribute("Position", index)
		paper:AddTag(Tags.Interactable)
		paper.Parent = folder
	end
end

local function takeScrap(player: Player, paper: Instance)
	local index = paper:GetAttribute("Position") :: number
	sessionState:SetAttribute("Code" .. index, code[index])
	AudioService.Play("Restock", (paper :: BasePart).Position)
	paper:Destroy()
	notifyAll("notify.scrap", { name = player.DisplayName, position = index, digit = code[index] })
end

local function openSealed(isByCode: boolean)
	if isOpen then
		return
	end
	isOpen = true
	sessionState:SetAttribute("SealedOpen", true)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		if door.Name == "Sealed" then
			door:SetAttribute("Locked", false)
			InteractionService.Refresh(door)
			AudioService.Play("DoorCreak", (door:FindFirstChild("PromptAnchor") :: BasePart).Position)
			DoorService.SetOpen(door, true)
			-- Deixou de ser parede para as rotas (ver Kit.door): ninguém fica a salvo lá dentro.
			for _, part in door:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "PromptAnchor" then
					local modifier = Instance.new("PathfindingModifier")
					modifier.PassThrough = true
					modifier.Parent = part
				end
			end
		end
	end
	if keypad then
		InteractionService.Refresh(keypad)
	end
	if not isByCode then
		return
	end
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("HasOpenedSealed") then
			player:SetAttribute("HasOpenedSealed", true)
			EconomyService.AddMoney(player, EconomyConfig.SealedReward)
		end
	end
	notifyAll("notify.sealed.open")
end

local function isNearKeypad(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local anchor = keypad and keypad:FindFirstChild("PromptAnchor")
	if not (root and root:IsA("BasePart") and anchor and anchor:IsA("BasePart")) then
		return false
	end
	local reach = InteractionConfig.Types.Keypad.MaxDistance + InteractionConfig.DistanceTolerance
	return (root.Position - anchor.Position).Magnitude <= reach
end

local function tryCode(player: Player, value: unknown)
	if type(value) ~= "string" or #value ~= Journal.CODE_LENGTH or isOpen then
		return
	elseif player:GetAttribute("State") ~= "Active" or not isNearKeypad(player) then
		return
	elseif not limiter:Allow(player.UserId) then
		return
	end
	local anchor = (keypad :: Instance):FindFirstChild("PromptAnchor") :: BasePart
	if value == table.concat(code) then
		AudioService.Play("Scan", anchor.Position)
		openSealed(true)
	else
		AudioService.Play("Static", anchor.Position)
		Remotes.Notify:FireClient(player, "notify.sealed.wrong")
	end
end

-- Os nomes de quem está jogando, na escala que já estava pronta lá dentro.
local function writeRoster()
	local board = workspace:FindFirstChild("Roster", true)
	local gui = board and board:FindFirstChild("Label")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if not label then
		return
	end
	local lines = { Text.get("sealed.roster") }
	local players = Players:GetPlayers()
	for index = 1, GameConfig.MaxPlayers do
		local player = players[index]
		table.insert(lines, `{index}. {if player then player.DisplayName else "—"}`)
	end
	label.Text = table.concat(lines, "\n")
end

function InvestigationService.IsInSealed(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end
	local at = root.Position
	return at.X > SEALED_MIN.X and at.X < SEALED_MAX.X and at.Z > SEALED_MIN.Z and at.Z < SEALED_MAX.Z
end

local function watchEntrance()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			if isOpen and InvestigationService.IsInSealed(player) then
				InvestigationService.SealedEntered:Fire(player)
				return
			end
		end
	end
end

-- Abre a sala sem senha e sem recompensa (ver CorridorService).
function InvestigationService.ForceOpen()
	openSealed(false)
end

-- Só para os testes: a senha deste servidor.
function InvestigationService.GetCode(): string
	return table.concat(code)
end

function InvestigationService.Init()
	code = Journal.createCode(function(low, high)
		return random:NextInteger(low, high)
	end)
	sessionState:SetAttribute("SealedOpen", false)
	InteractionService.RegisterHandler("Document", {
		IsAvailable = isPresent,
		GetActionText = function()
			return Text.get("action.read")
		end,
		GetObjectText = function(target)
			return Text.get(tostring(target:GetAttribute("LabelKey")))
		end,
		Interact = read,
	})
	InteractionService.RegisterHandler("Scrap", {
		GetActionText = function()
			return Text.get("action.collect")
		end,
		GetObjectText = function()
			return Text.get("object.scrap")
		end,
		Interact = takeScrap,
	})
	InteractionService.RegisterHandler("Keypad", {
		IsAvailable = function(target)
			keypad = target
			return not isOpen
		end,
		GetActionText = function()
			return Text.get("action.typeCode")
		end,
		GetObjectText = function()
			return Text.get("object.keypad")
		end,
		Interact = function(player)
			Remotes.OpenKeypad:FireClient(player)
		end,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			updatePapers()
		end
	end)
end

function InvestigationService.Start()
	hideScraps()
	updatePapers()
	Remotes.InvestigationRequest.OnServerEvent:Connect(function(player: Player, kind: unknown, value: unknown)
		if kind == "Code" then
			tryCode(player, value)
		end
	end)
	Players.PlayerAdded:Connect(writeRoster)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:Clear(player.UserId)
		task.defer(writeRoster)
	end)
	writeRoster()
	watchEntrance()
end

return InvestigationService
