--!strict
-- Movimento da loja durante o expediente: quando chega um cliente e quantos há ao mesmo tempo.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Tags = require(ReplicatedStorage.Configs.Tags)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Customer = require(ServerScriptService.AI.Customer)
local CustomerRigs = require(ServerScriptService.AI.CustomerRigs)
local NightService = require(ServerScriptService.GameManager.NightService)
local CarService = require(script.Parent.CarService)
local UpgradeService = require(script.Parent.UpgradeService)

local CustomerService = {}

export type Traits = { IsFaceless: boolean, Lines: string, Scale: number? }

local random = Random.new()
local nextTraits: { Traits } = {}
local activeCount = 0
local folder: Folder

local function getSpawnPosition(): Vector3
	local points = CollectionService:GetTagged(Tags.CustomerSpawn)
	return (points[random:NextInteger(1, #points)] :: BasePart).Position
end

local function getLimit(): number
	local limit = CustomerConfig.BaseActive + CustomerConfig.PerPlayer * #Players:GetPlayers()
	return math.min(limit + UpgradeService.GetTeamValue("Advertising"), CustomerConfig.MaxActive)
end

-- Características marcadas para o próximo cliente, se houver. Vale também para os motoristas. Na
-- noite dos sem rosto, são todos (ver RulesConfig).
function CustomerService.TakeTraits(): Traits?
	if RulesConfig.Enabled and NightPlan.get(Story, NightService.GetNight()).Rule == "Faceless" then
		return { IsFaceless = true, Lines = "Faceless", Scale = RulesConfig.Faceless.Scale }
	end
	return table.remove(nextTraits, 1)
end

local function runVisit()
	local car = if random:NextNumber() < CustomerConfig.CarChance then CarService.Arrive("Parking") else nil
	local home = if car then CarService.GetDoor(car) else getSpawnPosition()
	if car then
		CarService.Slam(car)
		CarService.TurnOff(car)
	end
	local traits = CustomerService.TakeTraits()
	local ok, rig = pcall(CustomerRigs.acquire, folder, home, if traits then traits.Scale else nil)
	if not ok then
		if car then
			task.spawn(CarService.Depart, car)
		end
		warn(`[CustomerService] Não foi possível criar um cliente: {rig}`)
		return
	end
	CustomerRigs.setFaceless(rig, traits ~= nil and traits.IsFaceless)
	local visit: Customer.Visit = { Model = rig, Basket = {}, Ticket = nil, Lines = if traits then traits.Lines else nil }
	local finished, err = pcall(Customer.run, visit, if car then home else getSpawnPosition())
	if not finished then
		warn(`[CustomerService] Visita interrompida: {err}`)
		Customer.settle(visit)
	end
	CustomerRigs.setFaceless(rig, false)
	CustomerRigs.release(rig)
	if car then
		CarService.Slam(car)
		task.spawn(CarService.Depart, car)
	end
end

-- O próximo cliente a chegar terá estas características.
function CustomerService.MarkNext(traits: Traits)
	table.insert(nextTraits, traits)
end

function CustomerService.Start()
	if not CustomerConfig.Enabled then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "Customers"
	folder.Parent = workspace
	task.spawn(CustomerRigs.warm)

	while true do
		if NightService.GetPhase() == "Shift" and activeCount < getLimit() then
			activeCount += 1
			task.spawn(function()
				runVisit()
				activeCount -= 1
			end)
		end
		local speed = 1 + CustomerConfig.SpeedPerExtraPlayer * math.max(0, #Players:GetPlayers() - 1)
		task.wait(random:NextNumber(CustomerConfig.SpawnInterval.Min, CustomerConfig.SpawnInterval.Max) / speed)
	end
end

return CustomerService
