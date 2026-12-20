--!strict
-- Aparelhos da loja a conferir, uma vez por noite cada um: trabalho Inspect da tarefa InspectOwn.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)
local TaskService = require(script.Parent.TaskService)

local InspectionService = {}

-- A partir daqui alguns mostradores marcam o que não deveriam.
local STRANGE_NIGHT, STRANGE_CHANCE = 3, 0.3

local random = Random.new()
local checked: { [Instance]: boolean } = {}

function InspectionService.Init()
	InteractionService.RegisterHandler("Gauge", {
		IsAvailable = function(target)
			return not checked[target]
		end,
		GetActionText = function()
			return Text.get("action.inspect")
		end,
		GetObjectText = function(target)
			return Text.get(tostring(target:GetAttribute("LabelKey")))
		end,
		Interact = function(player, target)
			checked[target] = true
			AudioService.Play("Scan", (target:FindFirstChild("PromptAnchor") :: BasePart).Position)
			TaskService.Report(player, "Inspect", 1)
			local isStrange = NightService.GetNight() >= STRANGE_NIGHT and random:NextNumber() < STRANGE_CHANCE
			ReplicatedStorage.Remotes.Notify:FireClient(player, if isStrange then "notify.gauge.strange" else "notify.gauge.normal")
		end,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			table.clear(checked)
			for _, target in CollectionService:GetTagged(Tags.Interactable) do
				if target:GetAttribute("InteractionType") == "Gauge" then
					InteractionService.Refresh(target)
				end
			end
		end
	end)
end

return InspectionService
