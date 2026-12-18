--!strict
--[[
	Estado das portas. O servidor decide e publica o atributo "Open"; cada cliente anima
	a folha localmente (DoorController). Ao fim do movimento o servidor aplica a posição
	final, para que colisão e linha de visão também fiquem corretas do seu lado.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local Text = require(ReplicatedStorage.Modules.Text)
local InteractionService = require(script.Parent.InteractionService)

local DoorService = {}

local moving: { [Instance]: boolean } = {}

local function setup(door: Instance)
	for _, leaf in DoorMotion.getLeaves(door) do
		leaf:SetAttribute("ClosedPivot", leaf:GetPivot())
	end
end

-- Retorna false se a porta ainda estiver em movimento ou já estiver no estado pedido.
function DoorService.SetOpen(door: Instance, isOpen: boolean): boolean
	if moving[door] or (door:GetAttribute("Open") == true) == isOpen then
		return false
	end
	moving[door] = true
	door:SetAttribute("Open", isOpen)
	InteractionService.Refresh(door)

	task.delay(InteractionConfig.DoorSwingDuration, function()
		moving[door] = nil
		for _, leaf in DoorMotion.getLeaves(door) do
			DoorMotion.pose(leaf, if isOpen then 1 else 0)
		end
	end)
	return true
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
			DoorService.SetOpen(door, not door:GetAttribute("Open"))
		end,
	})

	CollectionService:GetInstanceAddedSignal(Tags.Door):Connect(setup)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		setup(door)
	end
end

return DoorService
