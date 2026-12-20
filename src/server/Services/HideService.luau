--!strict
--[[
	Armários em que cabe uma pessoa. Quem entra fica ancorado lá dentro, olhando pelas frestas, e
	tem o atributo Hidden; o armário guarda quem está nele em OccupantId.

	Esconder-se só funciona longe dos olhos da criatura: ela decide isso ao ouvir Entered.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SurvivalConfig = require(ReplicatedStorage.Configs.SurvivalConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)
local InventoryService = require(script.Parent.InventoryService)

local HideService = {
	-- (player: Player)
	Entered = Signal.new(),
}

local EXIT_DISTANCE = 3.4

type Stay = { Spot: Instance }
local stays: { [Player]: Stay } = {}

local function getInside(spot: Instance): BasePart
	return spot:FindFirstChild("Inside") :: BasePart
end

local function getRoot(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function free(player: Player): Instance?
	local stay = stays[player]
	if not stay then
		return nil
	end
	stays[player] = nil
	stay.Spot:SetAttribute("OccupantId", nil)
	player:SetAttribute("Hidden", nil)
	InteractionService.Refresh(stay.Spot)
	return stay.Spot
end

function HideService.Leave(player: Player)
	local spot = free(player)
	local root = getRoot(player)
	if spot and root then
		local inside = getInside(spot)
		AudioService.Play("Locker", inside.Position)
		root.CFrame = inside.CFrame * CFrame.new(0, 0, -EXIT_DISTANCE)
		root.Anchored = false
		root:SetNetworkOwner(player)
	end
end

local function enter(player: Player, spot: Instance)
	local root = getRoot(player)
	if not root then
		return
	end
	-- Antes de marcar como escondido, para quem persegue ainda saber se estava vendo.
	HideService.Entered:Fire(player)
	InventoryService.ReturnAll(player)
	local stay = { Spot = spot }
	stays[player] = stay
	spot:SetAttribute("OccupantId", player.UserId)
	player:SetAttribute("Hidden", true)
	root.Anchored = true
	root.CFrame = getInside(spot).CFrame
	AudioService.Play("Locker", root.Position)
	task.delay(SurvivalConfig.HideSeconds, function()
		if stays[player] == stay then
			HideService.Leave(player)
			ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.hide.air")
		end
	end)
end

function HideService.Init()
	InteractionService.RegisterHandler("Hide", {
		GetActionText = function(spot)
			return Text.get(if spot:GetAttribute("OccupantId") then "action.unhide" else "action.hide")
		end,
		GetObjectText = function(spot)
			return Text.get(if spot:GetAttribute("OccupantId") then "object.hideSpotBusy" else "object.hideSpot")
		end,
		Interact = function(player, spot)
			local occupantId = spot:GetAttribute("OccupantId")
			if occupantId == player.UserId then
				HideService.Leave(player)
			elseif occupantId then
				ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.hide.busy")
			else
				enter(player, spot)
			end
		end,
	})
end

function HideService.Start()
	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function()
			free(player)
		end)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		free(player)
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return HideService
