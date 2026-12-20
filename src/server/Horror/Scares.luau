--!strict
--[[
	Sustos montados em volta de um jogador, e não em um canto da loja. Cada função só retorna
	true se alguém viu: é isso que o HorrorDirector conta como susto dado.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(ServerScriptService.AI.Apparition)
local AudioService = require(ServerScriptService.Services.AudioService)
local LightService = require(ServerScriptService.Services.LightService)
local Lights = require(script.Parent.Lights)
local Observers = require(script.Parent.Observers)

local random = Random.new()
local cue = ReplicatedStorage.Remotes.HorrorCue

local Effects = {}

-- Tela preta depois do susto.
local BLACK_SECONDS = 1

local function flat(vector: Vector3): Vector3
	local result = Vector3.new(vector.X, 0, vector.Z)
	return if result.Magnitude > 0.01 then result.Unit else Vector3.zAxis
end

local function getObserver(player: Player): Observers.Observer?
	for _, observer in Observers.get() do
		if observer.Player == player then
			return observer
		end
	end
	return nil
end

-- Chão sob um ponto, e se há espaço livre entre ele e o jogador.
local function isOpen(from: Vector3, direction: Vector3, distance: number): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Um a um: um nil no meio da lista faria o Roblox ignorar o resto dela.
	local ignored: { Instance } = {}
	for _, name in { "Customers", "CarriedBoxes" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignored, folder)
		end
	end
	for _, observer in Observers.get() do
		table.insert(ignored, observer.Player.Character :: Model)
	end
	params.FilterDescendantsInstances = ignored
	return workspace:Raycast(from, direction * distance, params) == nil
end

local function standing(position: Vector3, lookAt: Vector3): CFrame
	local ground = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0))
	local y = if ground then ground.Position.Y else 0
	local feet = Vector3.new(position.X, y, position.Z)
	return CFrame.lookAt(feet, Vector3.new(lookAt.X, y, lookAt.Z))
end

-- O repositor: parado atrás da porta que alguém abriu, de costas. Só a cabeça se vira.
-- Ele não aparece em nenhum outro susto, para não perder a força.
local DOOR_BLACK_SECONDS = 1.2
function Effects.DoorAmbush(context: { Player: Player, Door: Instance }): boolean
	local observer = getObserver(context.Player)
	local anchor = context.Door:FindFirstChild("PromptAnchor")
	if not (observer and anchor and anchor:IsA("BasePart")) then
		return false
	end
	-- Do outro lado, em linha reta através da porta. A dobradiça diz para onde a parede corre.
	local leaf = context.Door:FindFirstChild("Leaf")
	local hinge = leaf and leaf:FindFirstChild("Hinge")
	if not (hinge and hinge:IsA("BasePart")) then
		return false
	end
	local alongWall = hinge.Position - anchor.Position
	local across = if math.abs(alongWall.X) > math.abs(alongWall.Z) then Vector3.zAxis else Vector3.xAxis
	local side = if (observer.Position - anchor.Position):Dot(across) > 0 then -1 else 1
	local position = anchor.Position + across * side * 4.4
	local turnedAway = standing(position, observer.Position) * CFrame.Angles(0, math.pi, 0)
	local creature = Apparition.create("Stocker", turnedAway)
	task.wait(0.8) -- a folha sai da frente, e há tempo de entender o que se vê
	creature:SetAttribute("Noticed", true)
	AudioService.Play("Crack", position + Vector3.new(0, 6, 0))
	Lights.flickerAt(position, 1.2, 40)
	task.wait(0.75)
	-- O susto de verdade é em outro lugar: na tela inteira de quem abriu.
	Apparition.jumpscare(creature, context.Player, DOOR_BLACK_SECONDS)
	task.wait(0.6)
	creature:Destroy()
	return true
end

-- Um lugar livre às costas de alguém: o mais longe que couber, ou um pouco para o lado.
local BEHIND_DISTANCES, BEHIND_ANGLES = { 8, 6, 4.5 }, { 0, 25, -25, 45, -45 }
local function findBehind(observer: Observers.Observer): Vector3?
	for _, distance in BEHIND_DISTANCES do
		for _, angle in BEHIND_ANGLES do
			local direction = CFrame.Angles(0, math.rad(angle), 0) * -flat(observer.Look)
			if isOpen(observer.Position, direction, distance + 1.2) then
				return observer.Position + direction * distance
			end
		end
	end
	return nil
end

-- Algo chega por trás de quem está sozinho, e espera a pessoa se virar.
local BEHIND_SECONDS, FOLLOW_DISTANCE = 13, 10
function Effects.BehindYou(): boolean
	local target, isolation = Observers.mostIsolated()
	local place = target and findBehind(target)
	if not (target and place) or isolation < 12 then
		return false
	end
	local creature = Apparition.create("Watcher", standing(place, target.Position))
	local root = creature.PrimaryPart :: BasePart
	AudioService.PlayTo(target.Player, "Breath", root.Position + Vector3.new(0, 5, 0))
	local deadline = os.clock() + BEHIND_SECONDS
	local nextBreath = os.clock() + 4
	while os.clock() < deadline do
		task.wait(0.1)
		local observer = getObserver(target.Player)
		if not observer then
			break
		end
		local toCreature = root.Position - observer.Position
		if flat(toCreature):Dot(flat(observer.Look)) > 0.6 then
			creature:SetAttribute("Noticed", true)
			Apparition.jumpscare(creature, observer.Player, BLACK_SECONDS)
			task.wait(0.8)
			creature:Destroy()
			Lights.flickerAt(observer.Position, 1)
			return true
		end
		-- Continua logo atrás se a pessoa andar.
		if Observers.flatDistance(root.Position, observer.Position) > FOLLOW_DISTANCE then
			local following = findBehind(observer)
			if following then
				root.CFrame = standing(following, observer.Position)
			end
		end
		if os.clock() > nextBreath then
			nextBreath += 4
			AudioService.PlayTo(target.Player, "Breath", root.Position + Vector3.new(0, 5, 0))
		end
	end
	creature:Destroy()
	return false
end

-- A luz falha, e quando volta há algo bem na frente de quem está sozinho.
local FACE_CREATURES = { "Watcher", "Manager" }
-- De longe o bastante para caber na tela dos pés à cabeça, se houver espaço.
local FACE_DISTANCES = { 14, 11, 8, 5.5 }
local function findAhead(observer: Observers.Observer): Vector3?
	for _, distance in FACE_DISTANCES do
		if isOpen(observer.Position, flat(observer.Look), distance + 1) then
			return observer.Position + flat(observer.Look) * distance
		end
	end
	return nil
end

function Effects.InYourFace(): boolean
	local target = Observers.mostIsolated()
	-- Sem espaço, nem começa: a luz não pode piscar à toa.
	if not target or not findAhead(target) then
		return false
	end
	Lights.flickerAt(target.Position, 0.8)
	AudioService.PlayTo(target.Player, "Growl", target.Position)
	task.wait(0.5)
	local observer = getObserver(target.Player)
	local position = observer and findAhead(observer)
	if not (observer and position) then
		return false
	end
	local name = FACE_CREATURES[random:NextInteger(1, #FACE_CREATURES)]
	local creature = Apparition.create(name, standing(position, observer.Position))
	task.wait(0.15)
	creature:SetAttribute("Noticed", true)
	task.wait(0.35)
	Apparition.jumpscare(creature, observer.Player, BLACK_SECONDS)
	task.wait(0.8)
	creature:Destroy()
	return true
end

-- Um rosto colado ao vidro, do lado de fora.
function Effects.WindowKnock(): boolean
	local spot: BasePart?, best = nil, 34
	for _, candidate in CollectionService:GetTagged(Tags.HorrorSpot) do
		if candidate:IsA("BasePart") and candidate:GetAttribute("Kind") == "Window" then
			local observer, distance = Observers.nearest(candidate.Position)
			-- Só funciona com quem está do lado de dentro.
			if observer and observer.Position.Z < -2 and observer.Position.Z > -34 and distance < best then
				spot, best = candidate, distance
			end
		end
	end
	if not spot then
		return false
	end
	local position = spot.Position + Vector3.new(0, 5, -1)
	task.spawn(function()
		for _ = 1, 3 do
			AudioService.Play("GlassTap", position)
			task.wait(2.4)
		end
	end)
	local wasSeen = Apparition.show("Watcher", spot.CFrame, {
		VanishDistance = 9,
		SeenSeconds = 1.3,
		MaxSeconds = 10,
		SeenRange = 45,
		FacesPlayers = true,
		Strength = 0.4,
		Sound = "GlassTap",
	})
	if not wasSeen then
		return false
	end
	-- Sumiu do vidro. A loja apaga, e ele já está do lado de dentro.
	local victim = Observers.nearest(spot.Position)
	if not victim or not LightService.HasPower() then
		return true
	end
	task.wait(1.6)
	LightService.SetZone("Sales", false)
	AudioService.Play("PowerDown")
	task.wait(1.3)
	local observer = getObserver(victim.Player)
	if observer then
		local place = findAhead(observer) or observer.Position + flat(observer.Look) * 4
		local creature = Apparition.create("Watcher", standing(place, observer.Position))
		Apparition.jumpscare(creature, observer.Player, BLACK_SECONDS)
		task.wait(2)
		creature:Destroy()
	end
	LightService.SetZone("Sales", true)
	return true
end

-- Na sala lacrada, alguém de avental aparece entre a pessoa e a única saída.
local SEALED_GUEST = CFrame.new(20.6, 0, -28.6) * CFrame.Angles(0, math.rad(-90), 0)
function Effects.SealedGuest(context: { Player: Player }): boolean
	AudioService.Play("BoneCrack", SEALED_GUEST.Position + Vector3.new(0, 6, 0))
	AudioService.PlayTo(context.Player, "Breath", SEALED_GUEST.Position)
	return Apparition.show("Employee", SEALED_GUEST, {
		VanishDistance = 3,
		SeenSeconds = 0.8,
		MaxSeconds = 14,
		SeenRange = 20,
		FacesPlayers = true,
		BlackSeconds = 1.2,
	})
end

-- As luzes se apagam uma a uma na direção do jogador.
local CHASE_STEP = 0.2
function Effects.LightsChase(): boolean
	local target = Observers.mostIsolated()
	if not target or target.Position.Z > 0 or not LightService.HasPower() then
		return false
	end
	local fixtures: { BasePart } = {}
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		if fixture:IsA("BasePart") and fixture:GetAttribute("Lit") and fixture.Position.Z < 0 then
			if Observers.flatDistance(fixture.Position, target.Position) < 48 then
				table.insert(fixtures, fixture)
			end
		end
	end
	if #fixtures < 4 then
		return false
	end
	table.sort(fixtures, function(a: BasePart, b: BasePart)
		return Observers.flatDistance(a.Position, target.Position) > Observers.flatDistance(b.Position, target.Position)
	end)
	cue:FireAllClients("LightsChase", fixtures, CHASE_STEP)
	for index, fixture in fixtures do
		if index % 2 == 0 then
			AudioService.Play("LightSwitch", fixture.Position)
		end
		task.wait(CHASE_STEP)
	end
	local observer = getObserver(target.Player)
	local position = observer and findAhead(observer)
	if observer and position then
		-- No escuro, algo na frente.
		local creature = Apparition.create("Manager", standing(position, observer.Position))
		task.wait(0.5)
		creature:SetAttribute("Noticed", true)
		AudioService.Play("BoneCrack", position + Vector3.new(0, 8, 0))
		task.wait(0.7)
		Apparition.jumpscare(creature, observer.Player, BLACK_SECONDS)
		task.wait(0.8)
		creature:Destroy()
	else
		AudioService.PlayTo(target.Player, "Growl", target.Position)
		task.wait(1)
	end
	return true
end

return { Effects = Effects }
