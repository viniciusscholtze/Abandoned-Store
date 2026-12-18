--!strict
-- Iluminação por zona. Os interruptores usam SetZone, e os eventos de terror usarão também.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local InteractionService = require(script.Parent.InteractionService)

local LightService = {}

local UNLIT_COLOR = Color3.fromRGB(96, 100, 100)

local zoneIsOn: { [string]: boolean } = {}

local function getZone(instance: Instance): string
	return tostring(instance:GetAttribute("Zone"))
end

local function applyToFixture(fixture: Instance, isOn: boolean)
	if not fixture:IsA("BasePart") then
		return
	end
	-- Guarda a cor acesa antes da primeira mudança.
	local litColor = fixture:GetAttribute("LitColor")
	if typeof(litColor) ~= "Color3" then
		litColor = fixture.Color
		fixture:SetAttribute("LitColor", litColor)
	end
	fixture.Material = if isOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
	fixture.Color = if isOn then litColor :: Color3 else UNLIT_COLOR
	for _, descendant in fixture:GetDescendants() do
		if descendant:IsA("Light") then
			descendant.Enabled = isOn
		end
	end
end

function LightService.IsZoneOn(zone: string): boolean
	return zoneIsOn[zone] ~= false
end

function LightService.SetZone(zone: string, isOn: boolean)
	zoneIsOn[zone] = isOn
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		if getZone(fixture) == zone then
			applyToFixture(fixture, isOn)
		end
	end
	-- Mais de um interruptor pode controlar a mesma zona.
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == "LightSwitch" and getZone(target) == zone then
			InteractionService.Refresh(target)
		end
	end
end

function LightService.Init()
	InteractionService.RegisterHandler("LightSwitch", {
		GetActionText = function(switch)
			return Text.get(if LightService.IsZoneOn(getZone(switch)) then "action.lightOff" else "action.lightOn")
		end,
		GetObjectText = function(switch)
			return Text.get("object.lightSwitch", { zone = Text.get("zone." .. getZone(switch)) })
		end,
		Interact = function(_player, switch)
			local zone = getZone(switch)
			LightService.SetZone(zone, not LightService.IsZoneOn(zone))
		end,
	})
end

return LightService
