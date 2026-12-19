--!strict
--[[
	Quem não deveria estar ali.

	Criaturas (modelos em ServerStorage/Creatures), cada uma em seu lugar:
	  Manager  - o gerente, atrás da mesa do escritório, alto demais para a sala
	  Cargo    - algo dobrado entre as caixas do caminhão, quando a doca abre
	  Stocker  - um repositor de braços compridos, de costas, arrumando
	  Crawler  - atravessa o teto do corredor técnico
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

local function showWatcher(seenSeconds: number): boolean
	local spot = pickSpot("Watcher", 25, 130)
	if not spot then
		return false
	end
	Apparition.show("Watcher", spot.CFrame, {
		VanishDistance = 22,
		SeenSeconds = seenSeconds,
		MaxSeconds = 45,
		SeenRange = 130,
		FacesPlayers = true,
	})
	return true
end

function Effects.Watcher(): boolean
	return showWatcher(5)
end

-- A única aparição da primeira noite: rápida, longe, e talvez não fosse nada.
function Effects.FirstGlimpse(): boolean
	return showWatcher(2)
end

function Effects.StockerSeen(): boolean
	local spot = pickSpot("Stocker", 22, 75)
	if not spot then
		return false
	end
	Apparition.show("Stocker", spot.CFrame, {
		VanishDistance = 13,
		SeenSeconds = 3.5,
		MaxSeconds = 50,
		Sound = "Crack",
		OnNoticed = function()
			AudioService.Play("Breath", spot.Position)
		end,
	})
	Lights.flickerAt(spot.Position, 1.2)
	return true
end

-- A sala escurece e o telefone toca. Quem for ver encontra o gerente atrás da mesa.
function Effects.ManagerInOffice(): boolean
	local spot = pickSpot("Manager", 20, 110)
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
		SeenSeconds = 2.6,
		MaxSeconds = 60,
		Sound = "MetalBoom",
		OnNoticed = function()
			isRinging = false
			AudioService.Play("Growl", spot.Position)
		end,
	})
	isRinging = false
	manager:Destroy()
	if wasSeen then
		LightService.SetZone("Office", true)
		Lights.flickerAt(spot.Position, 1.5)
	end
	return true
end

-- A doca abre sem nenhum pedido, e há algo no fundo do caminhão.
function Effects.CargoThing(): boolean
	local _, distance = Observers.nearest(DockService.GetPosition())
	if distance > 90 then
		return false
	end
	local spot = findSpot("Cargo")
	return DockService.Use(3, 0.45, function()
		Apparition.show("Cargo", spot.CFrame, {
			VanishDistance = 9,
			SeenSeconds = 2.8,
			MaxSeconds = 22,
			Sound = "Growl",
		})
	end)
end

-- Corre pelo teto do corredor técnico quando alguém está nele.
local CRAWL_SECONDS = 3.4
local function findInCorridor(): Observers.Observer?
	for _, observer in Observers.get() do
		if observer.Position.Z < -72 and observer.Position.Z > -82 then
			return observer
		end
	end
	return nil
end

function Effects.CeilingCrawler(): boolean
	local target = findInCorridor()
	if not target then
		return false
	end
	local from, to = findSpot("CrawlStart").Position, findSpot("CrawlEnd").Position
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
	Lights.flickerAt(target.Position, CRAWL_SECONDS, 60)
	task.wait(CRAWL_SECONDS)
	crawler:Destroy()
	return true
end

-- Um cliente sem rosto em uma área de funcionários.
function Effects.ForbiddenVisitor(): boolean
	local spot = pickSpot("Forbidden", 20, 80)
	if not spot then
		return false
	end
	local rig = CustomerRigs.acquire(workspace, spot.Position)
	local root = rig.PrimaryPart :: BasePart
	CustomerRigs.setFaceless(rig, true)
	root.Anchored = true
	root.CFrame = spot.CFrame.Rotation + root.Position
	Apparition.watch(rig, {
		VanishDistance = 12,
		SeenSeconds = 4,
		MaxSeconds = 60,
		FacesPlayers = random:NextNumber() < 0.5,
	})
	root.Anchored = false
	rig:SetAttribute("Noticed", nil)
	CustomerRigs.setFaceless(rig, false)
	CustomerRigs.release(rig)
	return true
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
