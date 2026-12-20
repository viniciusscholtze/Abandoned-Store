--!strict
--[[
	Quem não deveria estar ali.

	Criaturas (modelos em ServerStorage/Creatures), cada uma em seu lugar:
	  Manager  - o gerente, atrás da mesa do escritório, alto demais para a sala
	  Cargo    - algo dobrado entre as caixas do caminhão, quando a doca abre
	  Stocker  - um repositor de braços compridos, só atrás de portas (ver Scares.DoorAmbush)
	  Crawler  - passa pelo teto e cai pendurado diante de quem está nos corredores
	O Watcher fica do lado de fora (ver OutsideService).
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
		SeenSeconds = 1.6,
		MaxSeconds = 30,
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

-- Passa pelo teto na escuridão, some, e cai pendurado diante do rosto de quem está embaixo.
local DROP_DISTANCE, DROP_HEIGHT, DROP_SECONDS, HANG_SECONDS = 4.5, 7, 0.16, 0.6
local EYE = Vector3.new(0, 1.6, 0)
local CRAWL_BLACK_SECONDS = 0.8

-- De cabeça para baixo, com o rosto na altura dos olhos e virado para a pessoa.
local function getHangingPose(crawler: Model, observer: Observers.Observer): CFrame
	local root = crawler.PrimaryPart :: BasePart
	local head = crawler:FindFirstChild("Head")
	local face = head and head:FindFirstChild("Head")
	local eye = observer.Position + EYE
	local look = Vector3.new(observer.Look.X, 0, observer.Look.Z).Unit
	local at = CFrame.lookAt(eye + look * DROP_DISTANCE, eye) * CFrame.Angles(0, 0, math.pi)
	if face and face:IsA("BasePart") then
		return at * face.CFrame:ToObjectSpace(root.CFrame)
	end
	return CFrame.lookAt(at.Position, eye)
end

-- Apaga a zona em que a pessoa está. Retorna a função que a acende de novo.
local function darken(position: Vector3): () -> ()
	local zone = if position.Z < -34 then "Corridor" else "Sales"
	if not LightService.HasPower() or not LightService.IsZoneOn(zone) then
		return function() end
	end
	LightService.SetZone(zone, false)
	return function()
		LightService.SetZone(zone, true)
	end
end

function Effects.CeilingCrawler(): boolean
	for _, target in Observers.get() do
		local from, to = getCrawlPath(target)
		if not (from and to) then
			continue
		end
		-- Vem pelas costas: primeiro só se ouve.
		if (to - target.Position):Dot(target.Look) < 0 then
			from, to = to, from
		end
		local direction = CFrame.lookAt(from, to)
		local crawler = Apparition.create("Crawler", direction)
		crawler:SetAttribute("MoveTo", direction.Rotation + to)
		crawler:SetAttribute("MoveSeconds", CRAWL_SECONDS)
		crawler:SetAttribute("MoveStartedAt", workspace:GetServerTimeNow())
		AudioService.Play("Skitter", target.Position + Vector3.new(0, 9, 0))
		AudioService.Play("PowerDown")
		local relight = darken(target.Position)
		task.wait(CRAWL_SECONDS + 0.5)

		local observer: Observers.Observer? = nil
		for _, current in Observers.get() do
			observer = if current.Player == target.Player then current else observer
		end
		if not observer then
			crawler:Destroy()
			relight()
			return false
		end
		local hanging = getHangingPose(crawler, observer)
		local root = crawler.PrimaryPart :: BasePart
		root.CFrame = hanging + Vector3.new(0, DROP_HEIGHT, 0)
		crawler:SetAttribute("MoveTo", hanging)
		crawler:SetAttribute("MoveSeconds", DROP_SECONDS)
		crawler:SetAttribute("MoveStartedAt", workspace:GetServerTimeNow())
		AudioService.Play("Crack", hanging.Position)
		task.wait(DROP_SECONDS + HANG_SECONDS)
		Apparition.jumpscare(crawler, observer.Player, CRAWL_BLACK_SECONDS)
		task.wait(0.6)
		crawler:Destroy()
		relight()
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
	CustomerService.MarkNext({ IsFaceless = true, Lines = "Faceless" })
	return true
end

function Effects.ImpossibleRequest(): boolean
	CustomerService.MarkNext({ IsFaceless = false, Lines = "Strange" })
	return true
end

return { Effects = Effects }
