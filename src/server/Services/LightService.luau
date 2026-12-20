--!strict
--[[
	Iluminação por zona. Uma luminária acende se a zona está ligada (interruptor) e há energia;
	a zona Emergency é o contrário: só acende sem energia.

	Publica SessionState.Power e, em cada luminária, o atributo Lit, para onde os clientes
	voltam depois de uma luz piscar.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HorrorConfig = require(ReplicatedStorage.Configs.HorrorConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(script.Parent.Parent.GameManager.NightService)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)

local LightService = {
	-- (isOn: boolean)
	PowerChanged = Signal.new(),
}

local UNLIT_COLOR = Color3.fromRGB(96, 100, 100)
local EMERGENCY = "Emergency"
-- Zonas do lado de fora, que não escurecem no encerramento.
local OUTDOORS = { Parking = true, Entrance = true, Station = true, Yard = true, [EMERGENCY] = true }

local sessionState = ReplicatedStorage.SessionState
local zoneIsOn: { [string]: boolean } = {}
local hasPower = true
local level = 1

local function getZone(instance: Instance): string
	return tostring(instance:GetAttribute("Zone"))
end

local function applyToFixture(fixture: Instance)
	if not fixture:IsA("BasePart") then
		return
	end
	local zone = getZone(fixture)
	local isOn = if zone == EMERGENCY then not hasPower else hasPower and zoneIsOn[zone] ~= false
	isOn = isOn and not fixture:GetAttribute("Broken")
	-- Guarda a cor acesa antes da primeira mudança.
	local litColor = fixture:GetAttribute("LitColor")
	if typeof(litColor) ~= "Color3" then
		litColor = fixture.Color
		fixture:SetAttribute("LitColor", litColor)
	end
	local zoneLevel = if OUTDOORS[zone] then 1 else level
	fixture:SetAttribute("Lit", isOn)
	fixture.Material = if isOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
	fixture.Color = if isOn then (litColor :: Color3):Lerp(UNLIT_COLOR, (1 - zoneLevel) * 0.6) else UNLIT_COLOR
	for _, descendant in fixture:GetDescendants() do
		if descendant:IsA("Light") then
			local brightness = descendant:GetAttribute("FullBrightness") or descendant.Brightness
			descendant:SetAttribute("FullBrightness", brightness)
			descendant.Brightness = (brightness :: number) * zoneLevel
			descendant.Enabled = isOn
		end
	end
end

local function applyAll()
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		applyToFixture(fixture)
	end
end

function LightService.IsZoneOn(zone: string): boolean
	return zoneIsOn[zone] ~= false
end

function LightService.SetZone(zone: string, isOn: boolean)
	zoneIsOn[zone] = isOn
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		if getZone(fixture) == zone then
			applyToFixture(fixture)
		end
	end
	-- Mais de um interruptor pode controlar a mesma zona.
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == "LightSwitch" and getZone(target) == zone then
			InteractionService.Refresh(target)
		end
	end
end

-- Apaga uma única luminária, qualquer que seja o estado da zona dela.
function LightService.SetBroken(fixture: Instance, isBroken: boolean)
	fixture:SetAttribute("Broken", if isBroken then true else nil)
	applyToFixture(fixture)
end

function LightService.HasPower(): boolean
	return hasPower
end

function LightService.SetPower(isOn: boolean)
	if hasPower == isOn then
		return
	end
	hasPower = isOn
	sessionState:SetAttribute("Power", isOn)
	applyAll()
	LightService.PowerChanged:Fire(isOn)
end

-- Brilho das luzes internas, de 0 a 1.
function LightService.SetLevel(value: number)
	if level ~= value then
		level = value
		applyAll()
	end
end

function LightService.Init()
	sessionState:SetAttribute("Power", true)
	InteractionService.RegisterHandler("LightSwitch", {
		GetActionText = function(switch)
			return Text.get(if LightService.IsZoneOn(getZone(switch)) then "action.lightOff" else "action.lightOn")
		end,
		GetObjectText = function(switch)
			return Text.get("object.lightSwitch", { zone = Text.get("zone." .. getZone(switch)) })
		end,
		Interact = function(player, switch)
			AudioService.Play("LightSwitch", (switch :: BasePart).Position)
			if not hasPower then
				ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.noPower")
				return
			end
			local zone = getZone(switch)
			LightService.SetZone(zone, not LightService.IsZoneOn(zone))
		end,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		LightService.SetLevel(if HorrorConfig.Enabled then HorrorConfig.LightLevel[phase] else 1)
	end)
	applyAll()
end

return LightService
