--!strict
--[[
	Rádios que atraem a criatura. Cada um toca uma vez por noite: quando ela chega, quebra-o.
	Publica em cada rádio o atributo State: Ready, Playing ou Broken.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(ServerScriptService.GameManager.NightService)
local Noise = require(ServerScriptService.Horror.Noise)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)

local RadioService = {}

-- Duração do som RadioVoices.
local PLAY_SECONDS = 12
local BREAK_DISTANCE = 6

local function getRadios(): { Instance }
	local radios = {}
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == "Radio" then
			table.insert(radios, target)
		end
	end
	return radios
end

local function getPosition(radio: Instance): Vector3
	return (radio:FindFirstChild("PromptAnchor") :: BasePart).Position
end

local function setState(radio: Instance, state: string)
	radio:SetAttribute("State", state)
	InteractionService.Refresh(radio)
end

local function play(radio: Instance)
	local position = getPosition(radio)
	setState(radio, "Playing")
	AudioService.Play("RadioVoices", position)
	local deadline = os.clock() + PLAY_SECONDS
	while radio:GetAttribute("State") == "Playing" and os.clock() < deadline do
		Noise.emit(position, HuntConfig.RadioNoise)
		task.wait(0.5)
	end
	if radio:GetAttribute("State") == "Playing" then
		setState(radio, "Broken")
	end
end

-- A criatura chegou aqui. Retorna true se havia um rádio tocando.
function RadioService.BreakNear(position: Vector3): boolean
	for _, radio in getRadios() do
		local offset = getPosition(radio) - position
		if radio:GetAttribute("State") == "Playing" and Vector2.new(offset.X, offset.Z).Magnitude < BREAK_DISTANCE then
			setState(radio, "Broken")
			AudioService.Play("Static", getPosition(radio))
			AudioService.Play("Thud", getPosition(radio))
			return true
		end
	end
	return false
end

function RadioService.Init()
	InteractionService.RegisterHandler("Radio", {
		IsAvailable = function(radio)
			return radio:GetAttribute("State") ~= "Playing"
		end,
		GetActionText = function()
			return Text.get("action.radioOn")
		end,
		GetObjectText = function()
			return Text.get("object.radio")
		end,
		Interact = function(player, radio)
			if radio:GetAttribute("State") == "Broken" then
				ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.radio.broken")
			else
				task.spawn(play, radio)
			end
		end,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			for _, radio in getRadios() do
				setState(radio, "Ready")
			end
		end
	end)
end

return RadioService
