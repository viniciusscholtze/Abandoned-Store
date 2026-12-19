--!strict
--[[
	Carros dos clientes. O servidor escolhe a vaga e publica a rota nos atributos do carro
	(Route, StallX, StallZ, StartedAt); o CarController de cada cliente faz o movimento (ver CarPath).
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local CarPath = require(ReplicatedStorage.Modules.CarPath)
local CollisionGroups = require(script.Parent.Parent.GameManager.CollisionGroups)
local AudioService = require(script.Parent.AudioService)

export type Car = { Model: Model, Stall: BasePart }
export type StallKind = "Parking" | "Pump"

local CarService = {}

local random = Random.new()
local folder: Folder
local isTaken: { [Instance]: boolean } = {}
local carCount = 0

local function findFreeStall(kind: StallKind): BasePart?
	local free = {}
	for _, stall in CollectionService:GetTagged(Tags.ParkingStall) do
		if stall:GetAttribute("Kind") == kind and not isTaken[stall] then
			table.insert(free, stall)
		end
	end
	return if #free > 0 then free[random:NextInteger(1, #free)] :: BasePart else nil
end

local function setSolid(car: Car, isSolid: boolean)
	for _, part in car.Model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" then
			part.CanCollide = isSolid
		end
	end
end

local function place(car: Car, pose: CarPath.Pose)
	car.Model:PivotTo(CFrame.new(pose.X, car.Stall.Position.Y, pose.Z) * CFrame.Angles(0, pose.Heading, 0))
end

local function drive(car: Car, route: CarPath.Route)
	local stall = car.Stall.Position
	local seconds = CarPath.getDuration(route, stall.Z)
	setSolid(car, false)
	car.Model:SetAttribute("StallX", stall.X)
	car.Model:SetAttribute("StallZ", stall.Z)
	car.Model:SetAttribute("StartedAt", workspace:GetServerTimeNow())
	car.Model:SetAttribute("Route", route)
	task.wait(seconds)
	place(car, CarPath.getPose(route, stall.X, stall.Z, seconds))
	car.Model:SetAttribute("Route", nil)
end

local function setLights(car: Car, isOn: boolean)
	for _, descendant in car.Model:GetDescendants() do
		if descendant:IsA("Light") then
			descendant.Enabled = isOn
		elseif descendant.Name == "Lamp" and descendant:IsA("BasePart") then
			descendant.Material = if isOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- Cede a execução até o carro parar. Retorna nil se não houver vaga ou bomba livre.
function CarService.Arrive(kind: StallKind): Car?
	local stall = if carCount < CustomerConfig.MaxCars then findFreeStall(kind) else nil
	if not stall then
		return nil
	end
	isTaken[stall] = true
	carCount += 1
	local models = ServerStorage.Vehicles:GetChildren()
	local model = models[random:NextInteger(1, #models)]:Clone() :: Model
	local color = Color3.fromHex(CustomerConfig.CarColors[random:NextInteger(1, #CustomerConfig.CarColors)])
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			-- Um cliente esbarrando no próprio carro subiria nele.
			part.CollisionGroup = CollisionGroups.Cars
			if part.Name == "Paint" then
				part.Color = color
			end
		end
	end
	local car: Car = { Model = model, Stall = stall }
	place(car, CarPath.getPose("Arrive", stall.Position.X, stall.Position.Z, 0))
	model.Parent = folder
	setLights(car, true)
	drive(car, "Arrive")
	setSolid(car, true)
	return car
end

function CarService.TurnOff(car: Car)
	setLights(car, false)
end

-- Onde o motorista desce e volta a entrar.
function CarService.GetDoor(car: Car): Vector3
	return car.Stall.Position + Vector3.new(-5.3, 0, 0)
end

function CarService.Slam(car: Car)
	AudioService.Play("CarDoor", CarService.GetDoor(car))
end

function CarService.Depart(car: Car)
	setLights(car, true)
	drive(car, "Leave")
	isTaken[car.Stall] = nil
	carCount -= 1
	car.Model:Destroy()
end

function CarService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Cars"
	folder.Parent = workspace
end

return CarService
