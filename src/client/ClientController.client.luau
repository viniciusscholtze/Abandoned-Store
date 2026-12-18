--!strict
-- Ponto de entrada do cliente: define a ordem dos controladores e os inicia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Garante que ReplicatedStorage já replicou antes dos requires.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Lifecycle = require(ReplicatedStorage.Modules.Lifecycle)

local Controllers = script.Parent.Controllers

Lifecycle.run({
	{ Name = "CoreGuiController", Module = require(Controllers.CoreGuiController) },
	{ Name = "MovementController", Module = require(Controllers.MovementController) },
	{ Name = "CameraController", Module = require(Controllers.CameraController) },
	{ Name = "DoorController", Module = require(Controllers.DoorController) },
	{ Name = "HudController", Module = require(Controllers.HudController) },
	{ Name = "InteractionController", Module = require(Controllers.InteractionController) },
	{ Name = "NotificationController", Module = require(Controllers.NotificationController) },
	{ Name = "DocumentController", Module = require(Controllers.DocumentController) },
})
