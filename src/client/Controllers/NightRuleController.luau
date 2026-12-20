--!strict
--[[
	O que este jogador sente ao quebrar a regra da noite (ver RuleService): a barra, as bordas que se
	fecham e os sussurros. Só aqui se sabe para onde a câmera olha, então é aqui que se mede quanto ele
	encarou um cliente sem rosto; o servidor confere e dá o susto.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local AudioController = require(script.Parent.AudioController)
local HorrorEffectsController = require(script.Parent.HorrorEffectsController)
local StoryController = require(script.Parent.StoryController)

local NightRuleController = {}

local WHISPER_AT, WHISPER_REST = 0.3, 2.5
-- Depois de um susto, um tempo para desviar o olhar.
local REST_SECONDS = 4

local localPlayer = Players.LocalPlayer
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function getRule(): string?
	if not RulesConfig.Enabled or sessionState:GetAttribute("Phase") ~= "Shift" then
		return nil
	end
	return NightPlan.get(Story, (sessionState:GetAttribute("Night") or 1) :: number).Rule
end

-- O cliente sem rosto que está sendo encarado, se houver.
local function getStared(): Model?
	local folder = workspace:FindFirstChild("Customers")
	if not folder or localPlayer:GetAttribute("State") ~= "Active" then
		return nil
	end
	local view = workspace.CurrentCamera.CFrame
	params.FilterDescendantsInstances = { folder, localPlayer.Character :: Instance }
	for _, model in folder:GetChildren() do
		local head = model:FindFirstChild("Head")
		if not (model:IsA("Model") and model:GetAttribute("Faceless") and head and head:IsA("BasePart")) then
			continue
		end
		local offset = head.Position - view.Position
		local distance = offset.Magnitude
		if distance > RulesConfig.Faceless.Range then
			continue
		end
		local angle = math.deg(math.acos(math.clamp(offset.Unit:Dot(view.LookVector), -1, 1)))
		local size = math.deg(math.atan2(head.Size.Y / 2, distance))
		if angle < size + RulesConfig.Faceless.LookAngle and not workspace:Raycast(view.Position, offset, params) then
			return model
		end
	end
	return nil
end

function NightRuleController.Start()
	local stare, restUntil, whisperAt = 0, 0, 0
	local shown = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local rule = getRule()
		local level = 0
		if rule == "Faceless" then
			local stared = if os.clock() > restUntil then getStared() else nil
			local config = RulesConfig.Faceless
			stare = math.clamp(stare + (if stared then dt / config.Seconds else -dt / config.RecoverSeconds), 0, 1)
			if stare == 1 and stared then
				stare, restUntil = 0, os.clock() + REST_SECONDS
				ReplicatedStorage.Remotes.StareRequest:FireServer(stared)
			end
			level = stare
		else
			stare = 0
			if rule == "Silence" then
				level = (localPlayer:GetAttribute("RuleMeter") or 0) :: number
			end
		end
		if level > WHISPER_AT and level > shown and os.clock() > whisperAt then
			whisperAt = os.clock() + WHISPER_REST
			AudioController.play("Whisper")
		end
		if level ~= shown then
			shown = level
			StoryController.SetMeter(level)
			HorrorEffectsController.SetPressure(level)
		end
	end)
end

return NightRuleController
