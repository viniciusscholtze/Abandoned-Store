--!strict
--[[
	Câmeras de segurança. Quem usa o painel vê a loja pelos pontos com a tag CameraSpot; o vídeo em
	si é do CameraFeedController. Aqui se decide quando a imagem mostra alguém que não está lá: um
	corpo com o atributo ViewerId, que só o espectador enxerga, e só pela câmera.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HorrorConfig = require(ReplicatedStorage.Configs.HorrorConfig)
local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local Text = require(ReplicatedStorage.Modules.Text)
local Apparition = require(ServerScriptService.AI.Apparition)
local AudioService = require(ServerScriptService.Services.AudioService)
local InteractionService = require(ServerScriptService.Services.InteractionService)
local LightService = require(ServerScriptService.Services.LightService)
local NightService = require(ServerScriptService.GameManager.NightService)
local TaskService = require(ServerScriptService.Services.TaskService)
local HuntService = require(script.Parent.HuntService)

local CameraFeed = {}

-- A cada troca de câmera. Depois de uma visita, ninguém vê outra por um tempo.
local GHOST_CHANCE, GHOST_REST = 0.22, 75
local SCARE_CHANCE = 0.5
local GHOST_DISTANCE, CLOSE_DISTANCE = 15, 5.5
local CREATURES = { "Watcher", "Manager", "Stocker" }

local random = Random.new()
local limiter = RateLimiter.new(0.25)
local console: Instance? = nil
local restUntil: { [Player]: number } = {}
-- Câmeras que cada um já viu nesta noite, para a tarefa PatrolOwn.
local watched: { [Player]: { [number]: boolean } } = {}

local function isNearConsole(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local anchor = console and console:FindFirstChild("PromptAnchor")
	if not (root and root:IsA("BasePart") and anchor and anchor:IsA("BasePart")) then
		return false
	end
	local reach = InteractionConfig.Types.CameraConsole.MaxDistance + InteractionConfig.DistanceTolerance
	return player:GetAttribute("State") == "Active" and (root.Position - anchor.Position).Magnitude <= reach
end

-- No chão diante da câmera, a tantos studs, virado para ela.
local function standBefore(spot: BasePart, distance: number): CFrame
	local look = spot.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z).Unit
	local at = spot.Position + flat * distance
	local feet = Vector3.new(at.X, if at.Z > 8.5 then -0.3 else 0, at.Z)
	return CFrame.lookAt(feet, Vector3.new(spot.Position.X, feet.Y, spot.Position.Z))
end

local function haunt(player: Player, spot: BasePart)
	restUntil[player] = os.clock() + GHOST_REST
	local name = CREATURES[random:NextInteger(1, #CREATURES)]
	local body = Apparition.create(name, standBefore(spot, GHOST_DISTANCE))
	body:SetAttribute("CameraOnly", true)
	body:SetAttribute("ViewerId", player.UserId)
	task.wait(random:NextNumber(2.2, 3.4))
	-- A imagem falha, e quando volta ele está junto da lente.
	ReplicatedStorage.Remotes.HorrorCue:FireClient(player, "FeedStatic", 0.35)
	AudioService.PlayTo(player, "Static")
	body:PivotTo(standBefore(spot, CLOSE_DISTANCE))
	task.wait(1.1)
	if random:NextNumber() < SCARE_CHANCE and isNearConsole(player) then
		Apparition.jumpscare(body, player, 0.9)
		task.wait(1)
	end
	ReplicatedStorage.Remotes.HorrorCue:FireClient(player, "FeedStatic", 0.5)
	body:Destroy()
end

local function countPatrol(player: Player, index: number)
	local seen = watched[player] or {}
	watched[player] = seen
	if seen[index] then
		return
	end
	seen[index] = true
	local count = 0
	for _ in seen do
		count += 1
	end
	if count == #CollectionService:GetTagged(Tags.CameraSpot) then
		TaskService.Report(player, "Patrol", 1)
	end
end

local function onWatch(player: Player, index: unknown)
	if type(index) ~= "number" or not limiter:Allow(player.UserId) or not isNearConsole(player) then
		return
	end
	local spot: BasePart? = nil
	for _, candidate in CollectionService:GetTagged(Tags.CameraSpot) do
		if candidate:IsA("BasePart") and candidate:GetAttribute("Order") == index then
			spot = candidate
		end
	end
	if spot then
		countPatrol(player, index)
	end
	local isRested = os.clock() > (restUntil[player] or 0)
	if spot and isRested and HorrorConfig.Enabled and not HuntService.IsNear() then
		if random:NextNumber() < GHOST_CHANCE then
			haunt(player, spot)
		end
	end
end

function CameraFeed.Init()
	InteractionService.RegisterHandler("CameraConsole", {
		IsAvailable = function(target)
			console = target
			return LightService.HasPower()
		end,
		GetActionText = function()
			return Text.get("action.watchCameras")
		end,
		GetObjectText = function()
			return Text.get("object.cameraConsole")
		end,
		Interact = function(player)
			ReplicatedStorage.Remotes.OpenCameras:FireClient(player)
		end,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			table.clear(watched)
		end
	end)
	LightService.PowerChanged:Connect(function()
		if console then
			InteractionService.Refresh(console)
		end
	end)
end

function CameraFeed.Start()
	ReplicatedStorage.Remotes.CameraRequest.OnServerEvent:Connect(onWatch)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:Clear(player.UserId)
		restUntil[player], watched[player] = nil, nil
	end)
end

return CameraFeed
