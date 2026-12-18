--!strict
-- Ponto de entrada do servidor: define a ordem dos serviços e os inicia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Lifecycle = require(ReplicatedStorage.Modules.Lifecycle)

local Services = ServerScriptService.Services
local GameManager = ServerScriptService.GameManager

Lifecycle.run({
	{ Name = "GameService", Module = require(GameManager.GameService) },
	{ Name = "InteractionService", Module = require(Services.InteractionService) },
	{ Name = "DoorService", Module = require(Services.DoorService) },
	{ Name = "LightService", Module = require(Services.LightService) },
	{ Name = "InvestigationService", Module = require(Services.InvestigationService) },
})
