--!strict
-- Movimento da loja durante o expediente: quando chega um cliente, quantos há ao mesmo tempo e quais
-- deles não são gente (ver ImpostorConfig).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local ImpostorConfig = require(ReplicatedStorage.Configs.ImpostorConfig)
local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Tags = require(ReplicatedStorage.Configs.Tags)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Customer = require(ServerScriptService.AI.Customer)
local CustomerRigs = require(ServerScriptService.AI.CustomerRigs)
local ImpostorPlan = require(ServerScriptService.Data.ImpostorPlan)
local NightService = require(ServerScriptService.GameManager.NightService)
local CarService = require(script.Parent.CarService)
local UpgradeService = require(script.Parent.UpgradeService)

local CustomerService = {}

export type Traits = {
	IsFaceless: boolean,
	Lines: string?,
	Scale: number?,
	IsImpostor: boolean?,
	Tells: { string }?,
}

local random = Random.new()
local nextTraits: { Traits } = {}
local activeCount = 0
-- Clientes que já chegaram nesta noite, e quais deles não são gente.
local arrivedCount = 0
local impostors: { [number]: boolean } = {}
local folder: Folder

local function getSpawnPosition(): Vector3
	local points = CollectionService:GetTagged(Tags.CustomerSpawn)
	return (points[random:NextInteger(1, #points)] :: BasePart).Position
end

local function getLimit(): number
	local limit = CustomerConfig.BaseActive + CustomerConfig.PerPlayer * #Players:GetPlayers()
	return math.min(limit + UpgradeService.GetTeamValue("Advertising"), CustomerConfig.MaxActive)
end

-- Na noite dos sem rosto, são todos (ver RulesConfig).
local function isFacelessNight(): boolean
	return RulesConfig.Enabled and NightPlan.get(Story, NightService.GetNight()).Rule == "Faceless"
end

-- Características marcadas para o próximo cliente, se houver. Vale também para os motoristas, menos
-- as de quem não é gente: é no caixa que se descobre.
function CustomerService.TakeTraits(isDriver: boolean?): Traits?
	if isFacelessNight() then
		return { IsFaceless = true, Lines = "Faceless", Scale = RulesConfig.Faceless.Scale }
	end
	for index, traits in nextTraits do
		if not (isDriver and traits.IsImpostor) then
			return table.remove(nextTraits, index)
		end
	end
	return nil
end

local function integer(a: number, b: number): number
	return random:NextInteger(a, b)
end

-- O corpo é sempre o de uma pessoa comum (Scale), sem fantasia.
local function createImpostor(): Traits
	local tells = ImpostorPlan.drawTells(ImpostorConfig, NightService.GetNight(), Customer.hasSpoken(), integer)
	return { IsFaceless = false, Scale = 1, IsImpostor = true, Tells = tells }
end

local function runVisit()
	local car = if random:NextNumber() < CustomerConfig.CarChance then CarService.Arrive("Parking") else nil
	local home = if car then CarService.GetDoor(car) else getSpawnPosition()
	if car then
		CarService.Slam(car)
		CarService.TurnOff(car)
	end
	arrivedCount += 1
	local isPlanned = ImpostorConfig.Enabled and impostors[arrivedCount] == true and not isFacelessNight()
	local traits = if isPlanned then createImpostor() else CustomerService.TakeTraits()
	local tells = if traits then traits.Tells else nil
	local ok, rig = pcall(CustomerRigs.acquire, folder, home, if traits then traits.Scale else nil)
	if not ok then
		if car then
			task.spawn(CarService.Depart, car)
		end
		warn(`[CustomerService] Não foi possível criar um cliente: {rig}`)
		return
	end
	CustomerRigs.setFaceless(rig, traits ~= nil and traits.IsFaceless)
	CustomerRigs.setTells(rig, if tells then table.concat(tells, ",") else nil)
	local visit: Customer.Visit = {
		Model = rig,
		Basket = {},
		Ticket = nil,
		Lines = if traits then traits.Lines else nil,
		IsImpostor = traits ~= nil and traits.IsImpostor == true,
		IsEcho = tells ~= nil and table.find(tells, "Echo") ~= nil,
	}
	if visit.IsImpostor and RunService:IsStudio() then
		print(`[CustomerService] {rig.Name} não é gente: {rig:GetAttribute("Tell")}`)
	end
	local finished, err = pcall(Customer.run, visit, if car then home else getSpawnPosition())
	if not finished then
		warn(`[CustomerService] Visita interrompida: {err}`)
		Customer.settle(visit)
	end
	CustomerRigs.setFaceless(rig, false)
	CustomerRigs.setTells(rig, nil)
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

function CustomerService.Init()
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			arrivedCount = 0
			table.clear(nextTraits)
			impostors = ImpostorPlan.drawArrivals(ImpostorConfig, NightService.GetNight(), integer)
		end
	end)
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
