--!strict
-- Os avisos das criaturas (ver Configs/OmenConfig).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OmenConfig = require(ReplicatedStorage.Configs.OmenConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioService = require(ServerScriptService.Services.AudioService)
local Observers = require(script.Parent.Observers)

local Omens = {}

local CEILING_Y = 14
-- Mais perto que isto a pessoa veria que não há nada ali.
local MIN_DOOR, MAX_DOOR = 5, 45

local random = Random.new()
local armedUntil: { [string]: number } = {}

local function nearestSpot(kind: string, to: Vector3): Vector3?
	local best: Vector3?, bestDistance = nil, math.huge
	for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
		if spot:IsA("BasePart") and spot:GetAttribute("Kind") == kind then
			local distance = Observers.flatDistance(spot.Position, to)
			if distance < bestDistance then
				best, bestDistance = spot.Position + Vector3.new(0, 5, 0), distance
			end
		end
	end
	return best
end

local function nearestDoor(to: Vector3): Vector3?
	local best: Vector3?, bestDistance = nil, MAX_DOOR
	for _, door in CollectionService:GetTagged(Tags.Door) do
		local anchor = door:FindFirstChild("PromptAnchor")
		local isShut = not door:GetAttribute("Open") and not door:GetAttribute("Locked")
		if isShut and not door:HasTag(Tags.CustomerEntrance) and anchor and anchor:IsA("BasePart") then
			local distance = Observers.flatDistance(anchor.Position, to)
			if distance > MIN_DOOR and distance < bestDistance then
				best, bestDistance = anchor.Position, distance
			end
		end
	end
	return best
end

local function findPlace(place: string): Vector3?
	local target = Observers.mostIsolated()
	-- Lá fora quem manda é o OutsideService.
	if not target or target.Position.Z > 0 then
		return nil
	elseif place == "Ceiling" then
		return Vector3.new(target.Position.X, CEILING_Y, target.Position.Z) - target.Look * 6
	elseif place == "Door" then
		return nearestDoor(target.Position)
	end
	return nearestSpot(place, target.Position)
end

-- Toca o aviso e volta logo. Retorna false se não há de onde ele vir.
function Omens.play(creature: string): boolean
	local omen = OmenConfig.Creatures[creature]
	local position = omen and findPlace(omen.Place)
	if not position then
		return false
	end
	armedUntil[creature] = os.clock() + OmenConfig.ArmedSeconds
	task.spawn(function()
		for index = 1, omen.Times do
			if index > 1 then
				task.wait(omen.Interval * random:NextNumber(0.8, 1.2))
			end
			AudioService.Play(omen.Sound, position)
		end
	end)
	return true
end

-- O aviso dela foi ouvido há pouco?
function Omens.isArmed(creature: string?): boolean
	return creature ~= nil and os.clock() < (armedUntil[creature] or 0)
end

local Effects = {}

function Effects.FalseOmen(): boolean
	local names: { string } = {}
	for name in OmenConfig.Creatures do
		table.insert(names, name)
	end
	return Omens.play(names[random:NextInteger(1, #names)])
end

Omens.Effects = Effects

return Omens
