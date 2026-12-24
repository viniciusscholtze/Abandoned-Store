--!strict
-- Ponto de entrada do servidor: define a ordem dos serviços e os inicia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Lifecycle = require(ReplicatedStorage.Modules.Lifecycle)

local Services = ServerScriptService.Services
local GameManager = ServerScriptService.GameManager

Lifecycle.run({
	{ Name = "GameService", Module = require(GameManager.GameService) },
	{ Name = "PlayerDataService", Module = require(Services.PlayerDataService) },
	{ Name = "NightService", Module = require(GameManager.NightService) },
	{ Name = "InteractionService", Module = require(Services.InteractionService) },
	{ Name = "DoorService", Module = require(Services.DoorService) },
	{ Name = "LightService", Module = require(Services.LightService) },
	{ Name = "DockService", Module = require(Services.DockService) },
	{ Name = "CarService", Module = require(Services.CarService) },
	{ Name = "InvestigationService", Module = require(Services.InvestigationService) },
	{ Name = "TaskService", Module = require(Services.TaskService) },
	{ Name = "PowerService", Module = require(Services.PowerService) },
	{ Name = "ProductModelService", Module = require(Services.ProductModelService) },
	{ Name = "ProductService", Module = require(Services.ProductService) },
	{ Name = "InventoryService", Module = require(Services.InventoryService) },
	{ Name = "SurvivalService", Module = require(Services.SurvivalService) },
	{ Name = "HideService", Module = require(Services.HideService) },
	{ Name = "RadioService", Module = require(Services.RadioService) },
	{ Name = "RestockService", Module = require(Services.RestockService) },
	{ Name = "AdminService", Module = require(Services.AdminService) },
	{ Name = "CheckoutService", Module = require(Services.CheckoutService) },
	{ Name = "CleaningService", Module = require(Services.CleaningService) },
	{ Name = "EquipmentService", Module = require(Services.EquipmentService) },
	{ Name = "InspectionService", Module = require(Services.InspectionService) },
	{ Name = "ShopService", Module = require(Services.ShopService) },
	{ Name = "RewardService", Module = require(Services.RewardService) },
	{ Name = "CreatureBuilder", Module = require(ServerScriptService.AI.CreatureBuilder) },
	{ Name = "CustomerService", Module = require(Services.CustomerService) },
	{ Name = "FuelService", Module = require(Services.FuelService) },
	{ Name = "HuntService", Module = require(ServerScriptService.Horror.HuntService) },
	{ Name = "RuleService", Module = require(ServerScriptService.Horror.RuleService) },
	{ Name = "CorridorService", Module = require(ServerScriptService.Horror.CorridorService) },
	{ Name = "ImpostorService", Module = require(ServerScriptService.Horror.ImpostorService) },
	{ Name = "StoryService", Module = require(GameManager.StoryService) },
	{ Name = "CameraFeed", Module = require(ServerScriptService.Horror.CameraFeed) },
	{ Name = "OutsideService", Module = require(ServerScriptService.Horror.OutsideService) },
	{ Name = "HorrorDirector", Module = require(ServerScriptService.Horror.HorrorDirector) },
})
