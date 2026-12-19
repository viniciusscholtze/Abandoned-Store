--!strict
--[[
	Quem não deveria estar ali.

	Criaturas (modelos em ServerStorage/Creatures), cada uma em seu lugar:
	  Manager  - o gerente, atrás da mesa do escritório, alto demais para a sala
	  Cargo    - algo dobrado entre as caixas do caminhão, quando a doca abre
	  Stocker  - um repositor de braços compridos, de costas, arrumando
	  Crawler  - atravessa o teto por cima de quem está nos corredores
	  Watcher  - parado sob o poste do estacionamento
	Nesta etapa elas só aparecem e somem; a perseguição é da Etapa 6.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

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

function Effects.Watcher(): boolean
	local spot = pickSpot("Watcher", 22, 90)
	if not spot then
		return false
	end
	return Apparition.show("Watcher", spot.CFrame, {
		VanishDistance = 18,
		SeenSeconds = 3,
		MaxSeconds = 30,
		SeenRange = 100,
		FacesPlayers = true,
	})
end

function Effects.StockerSeen(): boolean
	local spot = pickSpot("Stocker", 11, 45)
	if not spot then
		return false
	end
	local wasSeen = Apparition.show("Stocker", spot.CFrame, {
		VanishDistance = 10,
		SeenSeconds = 1.8,
		MaxSeconds = 22,
		Sound = "Crack",
		Strength = 1,
		Lunges = true,
	})
	Lights.flickerAt(spot.Position, 1.2)
	return wasSeen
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
		for _ = 1, 8 do
			if not isRinging then
				return
			end
			AudioService.Play("Phone", spot.Position)
			task.wait(6)
		end
	end)
	local wasSeen = Apparition.watch(manager, {
		VanishDistance = 11,
		SeenSeconds = 1.6,
		MaxSeconds = 45,
		Sound = "MetalBoom",
		Strength = 1,
		Lunges = true,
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
			SeenSeconds = 2.4,
			MaxSeconds = 25,
			Sound = "Growl",
			Strength = 1,
			Lunges = true,
		})
	end)
	return hasOpened and wasSeen
end

-- Corre pelo teto: ao longo do corredor técnico ou sobre o corredor da loja em que alguém está.
local CRAWL_SECONDS = 2.6
local CEILING_Y = 13.9

local function getCrawlPath(observer: Observers.Observer): (Vector3?, Vector3?)
	local position = observer.Position
	if position.Z < -34 and position.Z > -42 then
		return findSpot("CrawlStart").Position, findSpot("CrawlEnd").Position
	elseif position.Z < -2 and position.Z > -34 and position.X < 6 then
		local x, best = position.X, math.huge
		for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
			if spot:IsA("BasePart") and spot:GetAttribute("Kind") == "AisleCrawl" then
				local offset = math.abs(spot.Position.X - position.X)
				if offset < best then
					x, best = spot.Position.X, offset
				end
			end
		end
		return Vector3.new(x, CEILING_Y, -33), Vector3.new(x, CEILING_Y, -1)
	end
	return nil, nil
end

function Effects.CeilingCrawler(): boolean
	for _, target in Observers.get() do
		local from, to = getCrawlPath(target)
		if not (from and to) then
			continue
		end
		-- Vem de frente para quem está olhando.
		if (to - target.Position):Dot(target.Look) > 0 then
			from, to = to, from
		end
		local direction = CFrame.lookAt(from, to)
		local crawler = Apparition.create("Crawler", direction)
		crawler:SetAttribute("MoveTo", direction.Rotation + to)
		crawler:SetAttribute("MoveSeconds", CRAWL_SECONDS)
		crawler:SetAttribute("MoveStartedAt", workspace:GetServerTimeNow())
		AudioService.Play("Skitter", target.Position + Vector3.new(0, 9, 0))
		Lights.flickerAt(target.Position, CRAWL_SECONDS, 50)
		task.wait(CRAWL_SECONDS * 0.45)
		Apparition.scare(target.Position, 0.8)
		task.wait(CRAWL_SECONDS * 0.55)
		crawler:Destroy()
		return true
	end
	return false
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
		MaxSeconds = 35,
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
	CustomerService.MarkNext({ IsFaceless = true, Lines = "Faceless" })
	return true
end

function Effects.ImpossibleRequest(): boolean
	CustomerService.MarkNext({ IsFaceless = false, Lines = "Strange" })
	return true
end

return { Effects = Effects }
