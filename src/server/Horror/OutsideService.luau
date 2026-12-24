--!strict
--[[
	O medo de sair: sons, postes que se apagam, vultos e o Vigia. Os tempos estão em OutsideConfig.
	Cada saída da loja é uma Excursion, que recomeça quando todos voltam para dentro.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local OutsideConfig = require(ReplicatedStorage.Configs.OutsideConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(ServerScriptService.AI.Apparition)
local HunterMotion = require(ServerScriptService.AI.HunterMotion)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local LightService = require(ServerScriptService.Services.LightService)
local HuntService = require(script.Parent.HuntService)
local Observers = require(script.Parent.Observers)

type Range = { read Min: number, read Max: number }
type Excursion = {
	Seconds: number, -- há quanto tempo há alguém lá fora
	Empty: number, -- há quanto tempo não há ninguém
	NextSound: number,
	NextLamp: number,
	NextRunner: number,
	NextBeat: number,
	Stalker: Model?,
	Motion: HunterMotion.Motion?,
	Lamps: { BasePart }, -- postes apagados
	Watched: number, -- por quanto tempo o Vigia foi encarado
}

local OutsideService = {}

local STEP = 0.1
local SIGHT = 120
-- Dentro da loja: X de -32 a 32 e Z negativo. Dos lados só se anda até SIDE_Z; além dele, passar de
-- WALL_X é estar no depósito, que é mais largo.
local WALL_X, FRONT_Z, SIDE_Z = 33, 1, -40
local ENTRANCE = CFrame.new(-13, 3.2, -7)
local DARK = "Station"
local LAST_REACH = 4
-- Ouvidos às costas de quem está lá fora, alguns longe e outros perto demais.
local FAR_SOUNDS = { "DistantScream", "Howl", "MetalBoom" }
local NEAR_SOUNDS = { "Whisper", "Breath", "HunterStep", "BoneCrack" }

local random = Random.new()
local excursion: Excursion? = nil
local hasBeenWarned: { [Player]: boolean } = {}
-- Corpos que já entraram na loja: quem acabou de nascer, lá fora, ainda não saiu de lugar nenhum.
local hasEntered: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function between(range: Range): number
	return random:NextNumber(range.Min, range.Max)
end

function OutsideService.IsActive(): boolean
	return excursion ~= nil and excursion.Stalker ~= nil
end

function OutsideService.IsOutside(position: Vector3): boolean
	return position.Z > FRONT_Z or (math.abs(position.X) > WALL_X and position.Z > SIDE_Z)
end

-- Quem está lá fora e mais longe da porta.
local function findPrey(): Observers.Observer?
	local best: Observers.Observer?, bestDistance = nil, -1
	for _, observer in Observers.get() do
		local distance = Observers.flatDistance(observer.Position, ENTRANCE.Position)
		local body = observer.Player.Character :: Model
		local isOutside = OutsideService.IsOutside(observer.Position)
		hasEntered[body] = hasEntered[body] or not isOutside
		if isOutside and hasEntered[body] and distance > bestDistance then
			best, bestDistance = observer, distance
		end
	end
	return best
end

local function behind(prey: Observers.Observer, distance: number): Vector3
	local look = Vector3.new(prey.Look.X, 0, prey.Look.Z)
	local turn = CFrame.Angles(0, random:NextNumber(-0.9, 0.9), 0)
	return prey.Position - (turn * (if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis)) * distance
end

local function playSound(prey: Observers.Observer, seconds: number)
	-- Com o tempo, os sons chegam mais perto.
	local isNear = random:NextNumber() < math.clamp(seconds / 22, 0.15, 0.75)
	local names = if isNear then NEAR_SOUNDS else FAR_SOUNDS
	AudioService.PlayTo(prey.Player, names[random:NextInteger(1, #names)], behind(prey, if isNear then 7 else 45))
end

-- O poste aceso mais longe da pessoa se apaga: a escuridão vem se fechando.
local function breakLamp(current: Excursion, prey: Observers.Observer)
	local best: BasePart?, bestDistance = nil, -1
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		if fixture:IsA("BasePart") and fixture:GetAttribute("Zone") == "Parking" and fixture:GetAttribute("Lit") then
			local distance = Observers.flatDistance(fixture.Position, prey.Position)
			if distance > bestDistance then
				best, bestDistance = fixture, distance
			end
		end
	end
	if best then
		table.insert(current.Lamps, best)
		LightService.SetBroken(best, true)
		AudioService.Play("BulbBuzz", best.Position)
		AudioService.Play("LightSwitch", best.Position - Vector3.new(0, 14, 0))
	end
end

-- Alguém atravessa correndo entre a pessoa e o escuro, e some.
local function sendRunner(prey: Observers.Observer)
	local look = Vector3.new(prey.Look.X, 0, prey.Look.Z).Unit
	local right = look:Cross(Vector3.yAxis)
	local side = if random:NextNumber() < 0.5 then 1 else -1
	local ahead = prey.Position + look * random:NextNumber(17, 26)
	local floor = Vector3.new(ahead.X, -0.3, ahead.Z)
	local from, to = floor + right * side * 24, floor - right * side * 24
	if from.Z < 12 or to.Z < 12 then
		return -- passaria por dentro da loja
	end
	local seconds = (to - from).Magnitude / OutsideConfig.RunnerSpeed
	local body = Apparition.create("Watcher", CFrame.lookAt(from, to))
	body:SetAttribute("MoveTo", CFrame.lookAt(to, to + (to - from)))
	body:SetAttribute("MoveSeconds", seconds)
	body:SetAttribute("MoveStartedAt", workspace:GetServerTimeNow())
	AudioService.Play("Scuttle", ahead)
	task.delay(seconds, function()
		body:Destroy()
	end)
end

local function findDarkSpot(prey: Observers.Observer): Vector3?
	local options: { Vector3 } = {}
	for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
		if spot:IsA("BasePart") and spot:GetAttribute("Kind") == "Watcher" then
			local distance = Observers.flatDistance(spot.Position, prey.Position)
			local range = OutsideConfig.AppearDistance
			local isHidden = not Observers.isSeen(spot.Position + Vector3.new(0, 7, 0), SIGHT)
			if distance > range.Min and distance < range.Max and isHidden then
				table.insert(options, spot.Position)
			end
		end
	end
	return if #options > 0 then options[random:NextInteger(1, #options)] else nil
end

local function appear(current: Excursion, prey: Observers.Observer)
	local spot = findDarkSpot(prey)
	if not spot then
		return
	end
	local body = Apparition.create("Watcher", CFrame.lookAt(spot, Vector3.new(prey.Position.X, spot.Y, prey.Position.Z)))
	current.Stalker = body
	current.Motion = HunterMotion.new(body.PrimaryPart :: BasePart)
	current.NextBeat = current.Seconds + between(OutsideConfig.BeatInterval)
	AudioService.PlayTo(prey.Player, "Whisper", behind(prey, 5))
	if not hasBeenWarned[prey.Player] then
		hasBeenWarned[prey.Player] = true
		ReplicatedStorage.Remotes.Notify:FireClient(prey.Player, "notify.outside.warning")
	end
	if RunService:IsStudio() then
		print(`[OutsideService] o Vigia surgiu a {math.round(Observers.flatDistance(spot, prey.Position))} studs`)
	end
end

-- A luz cai e ele corre. Volta com ele mais perto.
local function beat(current: Excursion, prey: Observers.Observer)
	local motion = current.Motion :: HunterMotion.Motion
	local seconds = between(OutsideConfig.BeatSeconds)
	local hadLight = LightService.HasPower() and LightService.IsZoneOn(DARK)
	AudioService.Play("PowerDown")
	LightService.SetZone(DARK, false)
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local dt = task.wait(STEP)
		local now = findPrey()
		if not now then
			break -- entrou na loja
		end
		prey = now
		if Observers.flatDistance(motion.Root.Position, prey.Position) > OutsideConfig.CatchDistance + 1.5 then
			HunterMotion.walk(motion, prey.Position, OutsideConfig.BeatDistance / seconds, dt)
		end
	end
	HunterMotion.turn(motion, prey.Position, 1)
	AudioService.PlayTo(prey.Player, "HunterStep", motion.Root.Position)
	if hadLight then
		LightService.SetZone(DARK, true)
	end
end

-- Todos entraram: ele não espera na porta.
local function vanish(current: Excursion)
	if current.Stalker then
		current.Stalker:Destroy()
		current.Stalker, current.Motion = nil, nil
	end
end

-- Volta tudo ao normal e esquece a saída.
local function finish(current: Excursion)
	vanish(current)
	for _, lamp in current.Lamps do
		LightService.SetBroken(lamp, false)
	end
	excursion = nil
end

local function catch(current: Excursion, prey: Observers.Observer)
	if RunService:IsStudio() then
		print(`[OutsideService] o Vigia pegou {prey.Player.Name} após {math.round(current.Seconds)} s lá fora, {math.round(current.Watched)} deles encarando`)
	end
	Apparition.jumpscare(current.Stalker :: Model, prey.Player, OutsideConfig.BlackSeconds)
	InventoryService.ReturnAll(prey.Player)
	-- Com a tela já preta, a pessoa volta para dentro.
	task.wait(2.2)
	finish(current)
	local character = prey.Player.Character
	if character and prey.Player:GetAttribute("State") == "Active" then
		character:PivotTo(ENTRANCE)
	end
	ReplicatedStorage.Remotes.Notify:FireClient(prey.Player, "notify.outside.caught")
	task.wait(OutsideConfig.CooldownSeconds)
end

local function stalk(current: Excursion, prey: Observers.Observer, dt: number)
	local body, motion = current.Stalker :: Model, current.Motion :: HunterMotion.Motion
	local distance = Observers.flatDistance(motion.Root.Position, prey.Position)
	if distance < OutsideConfig.CatchDistance then
		catch(current, prey)
	elseif current.Seconds > current.NextBeat and distance < OutsideConfig.CatchDistance + LAST_REACH then
		-- Já estava a um braço de distância quando a luz caiu: desta vez ela não volta a tempo.
		local hadLight = LightService.HasPower() and LightService.IsZoneOn(DARK)
		AudioService.Play("PowerDown")
		LightService.SetZone(DARK, false)
		task.wait(0.4)
		if hadLight then
			task.delay(3, LightService.SetZone, DARK, true)
		end
		-- Quem alcançou a porta nesse meio-tempo escapou.
		local still = findPrey()
		if still then
			catch(current, still)
		end
	elseif current.Seconds > current.NextBeat then
		beat(current, prey)
		current.NextBeat = current.Seconds + between(OutsideConfig.BeatInterval)
	elseif Observers.isSeen(Apparition.getHead(body), SIGHT, { body }) then
		current.Watched += dt
		HunterMotion.walk(motion, prey.Position, OutsideConfig.WatchedSpeed, dt)
		HunterMotion.turn(motion, prey.Position, 1)
	else
		HunterMotion.walk(motion, prey.Position, OutsideConfig.Speed, dt)
		HunterMotion.turn(motion, prey.Position, 1)
	end
end

local function haunt(current: Excursion, prey: Observers.Observer, dt: number)
	current.Seconds += dt
	current.Empty = 0
	local seconds = current.Seconds
	if seconds > current.NextSound then
		current.NextSound = seconds + between(OutsideConfig.SoundInterval)
		playSound(prey, seconds)
	end
	if seconds > current.NextLamp then
		current.NextLamp = seconds + between(OutsideConfig.LampInterval)
		breakLamp(current, prey)
	end
	if seconds > current.NextRunner then
		current.NextRunner = seconds + between(OutsideConfig.RunnerInterval)
		sendRunner(prey)
	end
	if current.Stalker then
		stalk(current, prey, dt)
	elseif seconds > OutsideConfig.StalkerAfter then
		appear(current, prey)
	end
end

local function newExcursion(): Excursion
	return {
		Seconds = 0,
		Empty = 0,
		NextSound = OutsideConfig.SoundsAfter,
		NextLamp = OutsideConfig.LampsAfter,
		NextRunner = OutsideConfig.RunnerAfter,
		NextBeat = 0,
		Stalker = nil,
		Motion = nil,
		Lamps = {},
		Watched = 0,
	}
end

local function isQuietTime(): boolean
	local phase = NightService.GetPhase()
	return phase == nil or phase == "Results" or HuntService.IsNear()
end

function OutsideService.Start()
	while OutsideConfig.Enabled do
		local dt = task.wait(STEP)
		local isQuiet = isQuietTime()
		local prey = if isQuiet then nil else findPrey()
		if prey then
			local current: Excursion = excursion or newExcursion()
			excursion = current
			local ok, problem = pcall(haunt, current, prey, dt)
			if not ok then
				warn(`[OutsideService] {problem}`)
				finish(current)
			end
			continue
		end
		local current = excursion
		if current then
			vanish(current)
			current.Empty += dt
			if isQuiet or current.Empty > OutsideConfig.LeaveSeconds then
				finish(current)
			end
		end
	end
end

return OutsideService
