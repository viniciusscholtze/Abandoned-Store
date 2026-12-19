--!strict
-- Falhas técnicas: luzes, energia e monitores.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioService = require(ServerScriptService.Services.AudioService)
local LightService = require(ServerScriptService.Services.LightService)
local PowerService = require(ServerScriptService.Services.PowerService)
local Observers = require(script.Parent.Observers)

local random = Random.new()
local cue = ReplicatedStorage.Remotes.HorrorCue
local FLICKER_RADIUS = 24
local OUTAGE_ZONES = { "Sales", "Corridor", "Storage", "ColdRoom", "BathroomA", "BathroomB" }

local Lights = {}

local function pickObserver(): Observers.Observer?
	local observers = Observers.get()
	return if #observers > 0 then observers[random:NextInteger(1, #observers)] else nil
end

-- Pisca as luzes em volta de um ponto. O efeito é de cada cliente, que pode reduzi-lo.
function Lights.flickerAt(position: Vector3, seconds: number, radius: number?): boolean
	local fixtures: { BasePart } = {}
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		if fixture:IsA("BasePart") and fixture:GetAttribute("Lit") then
			if Observers.flatDistance(fixture.Position, position) < (radius or FLICKER_RADIUS) then
				table.insert(fixtures, fixture)
			end
		end
	end
	if #fixtures == 0 then
		return false
	end
	cue:FireAllClients("Flicker", fixtures, seconds)
	AudioService.Play("BulbBuzz", fixtures[random:NextInteger(1, #fixtures)].Position)
	return true
end

local Effects = {}

function Effects.LightFlicker(): boolean
	local target = pickObserver()
	return target ~= nil and Lights.flickerAt(target.Position, random:NextNumber(2, 4))
end

-- Uma zona apaga, e alguém precisa ir até o interruptor.
function Effects.ZoneOutage(): boolean
	local target = pickObserver()
	if not target or not LightService.HasPower() then
		return false
	end
	local best: string?, distance = nil, 60
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		local zone = tostring(fixture:GetAttribute("Zone"))
		if fixture:IsA("BasePart") and table.find(OUTAGE_ZONES, zone) and LightService.IsZoneOn(zone) then
			local current = Observers.flatDistance(fixture.Position, target.Position)
			if current < distance then
				best, distance = zone, current
			end
		end
	end
	if not best then
		return false
	end
	Lights.flickerAt(target.Position, 1.6)
	task.wait(1.6)
	AudioService.Play("Breaker", target.Position)
	LightService.SetZone(best, false)
	return true
end

function Effects.Blackout(): boolean
	if not LightService.HasPower() then
		return false
	end
	local target = pickObserver()
	if target then
		Lights.flickerAt(target.Position, 2.5, 60)
		task.wait(2.5)
	end
	PowerService.Cut()
	return true
end

-- Os monitores da segurança mostram um corredor que a loja não tem.
function Effects.MonitorStatic(): boolean
	local screens = CollectionService:GetTagged(Tags.SecurityScreen)
	if #screens == 0 or not LightService.HasPower() then
		return false
	end
	cue:FireAllClients("MonitorStatic", 14)
	AudioService.Play("Static", (screens[1] :: BasePart).Position)
	return true
end

Lights.Effects = Effects

return Lights
