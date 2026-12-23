--!strict
--[[
	Quem não deveria estar ali.

	Criaturas (modelos em ServerStorage/Creatures), cada uma em seu lugar:
	  Manager  - o gerente, atrás da mesa do escritório, alto demais para a sala
	  Cargo    - algo dobrado entre as caixas do caminhão, quando a doca abre
	  Stocker  - um repositor de braços compridos, só atrás de portas (ver Scares.DoorAmbush)
	O Watcher fica do lado de fora (ver OutsideService).
	Nesta etapa elas só aparecem e somem; a perseguição é da Etapa 6.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ImpostorConfig = require(ReplicatedStorage.Configs.ImpostorConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(ServerScriptService.AI.Apparition)
local CustomerRigs = require(ServerScriptService.AI.CustomerRigs)
local AudioService = require(ServerScriptService.Services.AudioService)
local CustomerService = require(ServerScriptService.Services.CustomerService)
local DockService = require(ServerScriptService.Services.DockService)
local LightService = require(ServerScriptService.Services.LightService)
local Lights = require(script.Parent.Lights)
local Observers = require(script.Parent.Observers)

local random = Random.new()

local Effects = {}

-- Um ponto do tipo pedido, a uma distância boa dos jogadores e, se der, fora da vista.
local function pickSpot(kind: string, minDistance: number, maxDistance: number): BasePart?
	local hidden: { BasePart }, visible: { BasePart } = {}, {}
	for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
		if spot:IsA("BasePart") and spot:GetAttribute("Kind") == kind then
			local _, distance = Observers.nearest(spot.Position)
			if distance >= minDistance and distance <= maxDistance then
				local head = spot.Position + Vector3.new(0, 5, 0)
				table.insert(if Observers.isSeen(head, 90) then visible else hidden, spot)
			end
		end
	end
	local options = if #hidden > 0 then hidden else visible
	return if #options > 0 then options[random:NextInteger(1, #options)] else nil
end

local function findSpot(kind: string): BasePart
	for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
		if spot:GetAttribute("Kind") == kind then
			return spot :: BasePart
		end
	end
	error(`Lugar inexistente no mapa: {kind}`)
end

-- A sala escurece e o telefone toca. Quem for ver encontra o gerente atrás da mesa.
function Effects.ManagerInOffice(): boolean
	local spot = pickSpot("Manager", 18, 80)
	if not spot or not LightService.HasPower() then
		return false
	end
	LightService.SetZone("Office", false)
	local manager = Apparition.create("Manager", spot.CFrame)
	local isRinging = true
	task.spawn(function()
		for _ = 1, 5 do
			if not isRinging then
				return
			end
			AudioService.Play("Phone", spot.Position)
			task.wait(6)
		end
	end)
	local wasSeen = Apparition.watch(manager, {
		VanishDistance = 11,
		SeenSeconds = 0.5,
		MaxSeconds = 30,
		Sound = "MetalBoom",
		BlackSeconds = 1.2,
		OnNoticed = function()
			isRinging = false
			AudioService.Play("Growl", spot.Position)
		end,
	})
	isRinging = false
	manager:Destroy()
	LightService.SetZone("Office", true)
	if wasSeen then
		Lights.flickerAt(spot.Position, 1.5)
	end
	return wasSeen
end

-- Chegou um pedido, a doca abre, e há algo no fundo do caminhão.
function Effects.CargoThing(): boolean
	local spot = findSpot("Cargo")
	local wasSeen = false
	local hasOpened = DockService.Use(2.2, 0.45, function()
		wasSeen = Apparition.show("Cargo", spot.CFrame, {
			VanishDistance = 12,
			SeenSeconds = 0.8,
			MaxSeconds = 25,
			Sound = "Growl",
			BlackSeconds = 1,
		})
	end)
	return hasOpened and wasSeen
end

-- Um cliente sem rosto em uma área de funcionários.
function Effects.ForbiddenVisitor(): boolean
	local spot = pickSpot("Forbidden", 12, 60)
	if not spot then
		return false
	end
	local rig = CustomerRigs.acquire(workspace, spot.Position)
	local root = rig.PrimaryPart :: BasePart
	CustomerRigs.setFaceless(rig, true)
	root.Anchored = true
	root.CFrame = spot.CFrame.Rotation + root.Position
	local wasSeen = Apparition.watch(rig, {
		VanishDistance = 9,
		SeenSeconds = 2.5,
		MaxSeconds = 22,
		Strength = 0.7,
		FacesPlayers = random:NextNumber() < 0.5,
	})
	root.Anchored = false
	rig:SetAttribute("Noticed", nil)
	CustomerRigs.setFaceless(rig, false)
	CustomerRigs.release(rig)
	return wasSeen
end

function Effects.FacelessCustomer(): boolean
	CustomerService.MarkNext({
		IsFaceless = true,
		Lines = "Faceless",
		Scale = 1,
		IsImpostor = ImpostorConfig.Enabled,
		Tells = { "Faceless" },
	})
	return true
end

function Effects.ImpossibleRequest(): boolean
	CustomerService.MarkNext({ IsFaceless = false, Lines = "Strange" })
	return true
end

return { Effects = Effects }
