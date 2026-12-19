--!strict
--[[
	Falta de energia. Apaga a loja, para os caixas e acende as luzes de emergência até alguém
	religar o quadro no corredor técnico, ou até BlackoutSeconds.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HorrorConfig = require(ReplicatedStorage.Configs.HorrorConfig)
local Text = require(ReplicatedStorage.Modules.Text)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)
local LightService = require(script.Parent.LightService)
local TaskService = require(script.Parent.TaskService)

local PowerService = {}

local breaker: Instance? = nil
local outage = 0 -- número do apagão atual, para o religamento automático não afetar o seguinte

function PowerService.Restore()
	if not LightService.HasPower() then
		AudioService.Play("PowerUp")
		LightService.SetPower(true)
		ReplicatedStorage.Remotes.Notify:FireAllClients("notify.powerBack")
	end
end

function PowerService.Cut()
	if not LightService.HasPower() then
		return
	end
	outage += 1
	local current = outage
	AudioService.Play("PowerDown")
	LightService.SetPower(false)
	ReplicatedStorage.Remotes.Notify:FireAllClients("notify.powerOut")
	task.delay(HorrorConfig.BlackoutSeconds, function()
		if outage == current then
			PowerService.Restore()
		end
	end)
end

function PowerService.Init()
	InteractionService.RegisterHandler("Breaker", {
		IsAvailable = function(target)
			breaker = target
			return not LightService.HasPower()
		end,
		GetActionText = function()
			return Text.get("action.restorePower")
		end,
		GetObjectText = function()
			return Text.get("object.breaker")
		end,
		Interact = function(player, target)
			local anchor = target:FindFirstChild("PromptAnchor") :: BasePart
			AudioService.Play("Breaker", anchor.Position)
			TaskService.Report(player, "Repair", 1)
			PowerService.Restore()
		end,
	})
	LightService.PowerChanged:Connect(function()
		if breaker then
			InteractionService.Refresh(breaker)
		end
	end)
end

return PowerService
