--!strict
--[[
	Estado das portas. O servidor decide e publica o atributo "Open"; cada cliente anima
	a folha localmente (DoorController). Ao fim do movimento o servidor aplica a posição
	final, para que colisão e linha de visão também fiquem corretas do seu lado.

	As portas se fecham sozinhas. A da frente (tag CustomerEntrance) fica como a deixarem.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local CollisionGroups = require(script.Parent.Parent.GameManager.CollisionGroups)
local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)

local DoorService = {
	-- (player: Player, door: Instance)
	OpenedByPlayer = Signal.new(),
}

-- Tempo mínimo aberta, e a que distância um jogador impede a porta de bater nele.
local OPEN_SECONDS = 2.5
local CLOSE_CHECK_INTERVAL = 0.4
local CLEAR_DISTANCE = 6.5

local moving: { [Instance]: boolean } = {}
local closing: { [Instance]: boolean } = {}

local function isSomeoneNear(door: Instance): boolean
	local anchor = door:FindFirstChild("PromptAnchor") :: BasePart
	for _, part in workspace:GetPartBoundsInRadius(anchor.Position, CLEAR_DISTANCE) do
		if part.CollisionGroup == CollisionGroups.Players then
			return true
		end
	end
	return false
end

local function setup(door: Instance)
	for _, leaf in DoorMotion.getLeaves(door) do
		leaf:SetAttribute("ClosedPivot", leaf:GetPivot())
		for _, part in leaf:GetDescendants() do
			if part:IsA("BasePart") then
				part.CollisionGroup = CollisionGroups.Doors
			end
		end
	end
end

-- Fecha a porta depois que os jogadores se afastarem dela. Clientes a atravessam.
local function closeWhenClear(door: Instance)
	if closing[door] then
		return
	end
	closing[door] = true
	task.delay(OPEN_SECONDS, function()
		while door:GetAttribute("Open") do
			if not isSomeoneNear(door) then
				DoorService.SetOpen(door, false)
			end
			task.wait(CLOSE_CHECK_INTERVAL)
		end
		closing[door] = nil
	end)
end

-- Retorna false se a porta ainda estiver em movimento ou já estiver no estado pedido.
function DoorService.SetOpen(door: Instance, isOpen: boolean): boolean
	if moving[door] or (door:GetAttribute("Open") == true) == isOpen then
		return false
	end
	moving[door] = true
	door:SetAttribute("Open", isOpen)
	AudioService.Play("DoorOpen", (door:FindFirstChild("PromptAnchor") :: BasePart).Position)
	InteractionService.Refresh(door)
	if isOpen and not door:HasTag(Tags.CustomerEntrance) then
		closeWhenClear(door)
	end

	task.delay(InteractionConfig.DoorSwingDuration, function()
		moving[door] = nil
		for _, leaf in DoorMotion.getLeaves(door) do
			DoorMotion.pose(leaf, if isOpen then 1 else 0)
		end
	end)
	return true
end

-- Espera até a porta estar aberta, abrindo-a se preciso. Cede a execução.
function DoorService.EnsureOpen(door: Instance)
	while door:GetAttribute("Open") ~= true or moving[door] do
		DoorService.SetOpen(door, true)
		task.wait(0.1)
	end
end

function DoorService.Init()
	InteractionService.RegisterHandler("Door", {
		GetActionText = function(door)
			if door:GetAttribute("Locked") then
				return Text.get("action.tryOpen")
			end
			return Text.get(if door:GetAttribute("Open") then "action.close" else "action.open")
		end,
		GetObjectText = function(door)
			return Text.get(tostring(door:GetAttribute("LabelKey")))
		end,
		Interact = function(player, door)
			if door:GetAttribute("Locked") then
				ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.doorLocked")
				return
			end
			local isOpening = not door:GetAttribute("Open")
			if DoorService.SetOpen(door, isOpening) and isOpening then
				DoorService.OpenedByPlayer:Fire(player, door)
			end
		end,
	})

	CollectionService:GetInstanceAddedSignal(Tags.Door):Connect(setup)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		setup(door)
	end
end

return DoorService
