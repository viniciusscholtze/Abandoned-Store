--!strict
--[[
	Ponto de entrada do cliente: define a ordem dos controladores e os inicia.
	Controllers e UI são filhos deste script de propósito. O Roblox copia os itens de
	StarterPlayerScripts um a um, então pastas irmãs podem ainda não existir aqui.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Garante que ReplicatedStorage já replicou antes dos requires.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

-- O Roblox só copia StarterGui para o jogador quando o primeiro personagem nasce.
if not Players.LocalPlayer.Character then
	Players.LocalPlayer.CharacterAdded:Wait()
end

local Lifecycle = require(ReplicatedStorage.Modules.Lifecycle)

local Controllers = script.Controllers

Lifecycle.run({
	{ Name = "SettingsController", Module = require(Controllers.SettingsController) },
	{ Name = "AudioController", Module = require(Controllers.AudioController) },
	{ Name = "CoreGuiController", Module = require(Controllers.CoreGuiController) },
	{ Name = "MovementController", Module = require(Controllers.MovementController) },
	{ Name = "CameraController", Module = require(Controllers.CameraController) },
	{ Name = "DoorController", Module = require(Controllers.DoorController) },
	{ Name = "HudController", Module = require(Controllers.HudController) },
	{ Name = "TaskController", Module = require(Controllers.TaskController) },
	{ Name = "TeamController", Module = require(Controllers.TeamController) },
	{ Name = "CarryPoseController", Module = require(Controllers.CarryPoseController) },
	{ Name = "CarryController", Module = require(Controllers.CarryController) },
	{ Name = "StockVisualController", Module = require(Controllers.StockVisualController) },
	{ Name = "CheckoutVisualController", Module = require(Controllers.CheckoutVisualController) },
	{ Name = "AmbienceController", Module = require(Controllers.AmbienceController) },
	{ Name = "JumpscareController", Module = require(Controllers.JumpscareController) },
	{ Name = "HorrorEffectsController", Module = require(Controllers.HorrorEffectsController) },
	{ Name = "StoryController", Module = require(Controllers.StoryController) },
	{ Name = "NightRuleController", Module = require(Controllers.NightRuleController) },
	{ Name = "CreatureController", Module = require(Controllers.CreatureController) },
	{ Name = "OutdoorsController", Module = require(Controllers.OutdoorsController) },
	{ Name = "HuntController", Module = require(Controllers.HuntController) },
	{ Name = "SurvivalController", Module = require(Controllers.SurvivalController) },
	{ Name = "FuelVisualController", Module = require(Controllers.FuelVisualController) },
	{ Name = "CarController", Module = require(Controllers.CarController) },
	{ Name = "CustomerPresenceController", Module = require(Controllers.CustomerPresenceController) },
	{ Name = "ShadowController", Module = require(Controllers.ShadowController) },
	{ Name = "ModelCheckController", Module = require(Controllers.ModelCheckController) },
	{ Name = "AdminController", Module = require(Controllers.AdminController) },
	{ Name = "PromptSightController", Module = require(Controllers.PromptSightController) },
	{ Name = "InteractionController", Module = require(Controllers.InteractionController) },
	{ Name = "NotificationController", Module = require(Controllers.NotificationController) },
	{ Name = "DocumentController", Module = require(Controllers.DocumentController) },
	{ Name = "KeypadController", Module = require(Controllers.KeypadController) },
	{ Name = "CameraFeedController", Module = require(Controllers.CameraFeedController) },
	{ Name = "EquipmentController", Module = require(Controllers.EquipmentController) },
	{ Name = "ShopController", Module = require(Controllers.ShopController) },
	{ Name = "ResultsController", Module = require(Controllers.ResultsController) },
})
