--!strict
-- Controla o movimento da loja: quando chega um cliente e quantos há ao mesmo tempo.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Customer = require(ServerScriptService.AI.Customer)
local CustomerRigs = require(ServerScriptService.AI.CustomerRigs)

local CustomerService = {}

local random = Random.new()
local activeCount = 0
local folder: Folder

local function getSpawnPosition(): Vector3
	local points = CollectionService:GetTagged(Tags.CustomerSpawn)
	return (points[random:NextInteger(1, #points)] :: BasePart).Position
end

local function getLimit(): number
	local limit = CustomerConfig.BaseActive + CustomerConfig.PerPlayer * #Players:GetPlayers()
	return math.min(limit, CustomerConfig.MaxActive)
end

local function runVisit()
	local ok, rig = pcall(CustomerRigs.acquire, folder, getSpawnPosition())
	if not ok then
		warn(`[CustomerService] Não foi possível criar um cliente: {rig}`)
		return
	end
	local visit: Customer.Visit = { Model = rig, Basket = {}, Ticket = nil }
	local finished, err = pcall(Customer.run, visit, getSpawnPosition())
	if not finished then
		warn(`[CustomerService] Visita interrompida: {err}`)
		Customer.settle(visit)
	end
	CustomerRigs.release(rig)
end

function CustomerService.Start()
	if not CustomerConfig.Enabled then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "Customers"
	folder.Parent = workspace

	task.wait(CustomerConfig.FirstSpawnDelay)
	while true do
		if activeCount < getLimit() and #Players:GetPlayers() > 0 then
			activeCount += 1
			task.spawn(function()
				runVisit()
				activeCount -= 1
			end)
		end
		task.wait(random:NextNumber(CustomerConfig.SpawnInterval.Min, CustomerConfig.SpawnInterval.Max))
	end
end

return CustomerService
