--!strict
--[[
	O medo de sair: enquanto alguém está fora da loja, o Vigia se aproxima, e só quando não está
	sendo visto. Quem o deixa chegar leva um susto e acorda na entrada. Números em OutsideConfig.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OutsideConfig = require(ReplicatedStorage.Configs.OutsideConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(ServerScriptService.AI.Apparition)
local HunterMotion = require(ServerScriptService.AI.HunterMotion)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local HuntService = require(script.Parent.HuntService)
local Lights = require(script.Parent.Lights)
local Observers = require(script.Parent.Observers)

type Stalker = { Body: Model, Motion: HunterMotion.Motion, NextSign: number, EmptySince: number? }

local OutsideService = {}

local STEP = 0.1
local SIGHT = 120
-- Dentro da loja: X de -32 a 32 e Z negativo.
local WALL_X, FRONT_Z = 33, 1
local ENTRANCE = CFrame.new(-13, 3.2, -7)
local SIGN_SECONDS = 5
local NEAR_DISTANCE = 22

local random = Random.new()
local stalker: Stalker? = nil
local hasBeenWarned: { [Player]: boolean } = {}

function OutsideService.IsActive(): boolean
	return stalker ~= nil
end

local function isOutside(position: Vector3): boolean
	return position.Z > FRONT_Z or math.abs(position.X) > WALL_X
end

-- Quem está lá fora e mais longe da porta.
local function findPrey(): Observers.Observer?
	local best: Observers.Observer?, bestDistance = nil, -1
	for _, observer in Observers.get() do
		local distance = Observers.flatDistance(observer.Position, ENTRANCE.Position)
		if isOutside(observer.Position) and distance > bestDistance then
			best, bestDistance = observer, distance
		end
	end
	return best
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

local function appear(prey: Observers.Observer)
	local spot = findDarkSpot(prey)
	if not spot then
		return
	end
	local body = Apparition.create("Watcher", CFrame.lookAt(spot, Vector3.new(prey.Position.X, spot.Y, prey.Position.Z)))
	stalker = {
		Body = body,
		Motion = HunterMotion.new(body.PrimaryPart :: BasePart),
		NextSign = os.clock() + 1,
		EmptySince = nil,
	}
	AudioService.PlayTo(prey.Player, "Whisper", spot)
	if not hasBeenWarned[prey.Player] then
		hasBeenWarned[prey.Player] = true
		ReplicatedStorage.Remotes.Notify:FireClient(prey.Player, "notify.outside.warning")
	end
end

local function vanish()
	if stalker then
		stalker.Body:Destroy()
		stalker = nil
	end
end

local function catch(current: Stalker, prey: Observers.Observer)
	Apparition.jumpscare(current.Body, prey.Player, OutsideConfig.BlackSeconds)
	InventoryService.ReturnAll(prey.Player)
	-- Com a tela já preta, a pessoa volta para dentro.
	task.wait(1)
	vanish()
	local character = prey.Player.Character
	if character and prey.Player:GetAttribute("State") == "Active" then
		character:PivotTo(ENTRANCE)
	end
	ReplicatedStorage.Remotes.Notify:FireClient(prey.Player, "notify.outside.caught")
	task.wait(OutsideConfig.CooldownSeconds)
end

local function stalk(current: Stalker, prey: Observers.Observer, dt: number)
	local root = current.Motion.Root
	if Observers.isSeen(Apparition.getHead(current.Body), SIGHT, { current.Body }) then
		return
	end
	HunterMotion.walk(current.Motion, prey.Position, OutsideConfig.Speed, dt)
	HunterMotion.turn(current.Motion, prey.Position, 1)
	local distance = Observers.flatDistance(root.Position, prey.Position)
	if distance < OutsideConfig.CatchDistance then
		catch(current, prey)
	elseif distance < NEAR_DISTANCE and os.clock() > current.NextSign then
		-- Perto, ele se denuncia: a luz falha e ouve-se algo.
		current.NextSign = os.clock() + SIGN_SECONDS
		Lights.flickerAt(prey.Position, 0.8, 30)
		AudioService.PlayTo(prey.Player, if random:NextNumber() < 0.5 then "Breath" else "HunterStep", root.Position)
	end
end

local function isQuietTime(): boolean
	local phase = NightService.GetPhase()
	return phase == nil or phase == "Results" or HuntService.IsNear()
end

function OutsideService.Start()
	local outsideSince: number? = nil
	while OutsideConfig.Enabled do
		local dt = task.wait(STEP)
		local prey = if isQuietTime() then nil else findPrey()
		local current = stalker
		if prey then
			outsideSince = outsideSince or os.clock()
			if current then
				current.EmptySince = nil
				stalk(current, prey, dt)
			elseif os.clock() - (outsideSince :: number) > OutsideConfig.AppearSeconds then
				appear(prey)
			end
		else
			outsideSince = nil
			if current then
				current.EmptySince = current.EmptySince or os.clock()
				if os.clock() - (current.EmptySince :: number) > OutsideConfig.LeaveSeconds then
					vanish()
				end
			end
		end
	end
end

return OutsideService
