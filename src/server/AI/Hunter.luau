--!strict
--[[
	Conduta do Funcionário, e de quem vem no lugar dele (Guest). Data/HunterBrain decide o estado; aqui cada estado vira ação, com os
	sentidos de HunterSenses, as pernas de HunterMotion e os números de Configs/HuntConfig.

	Publica no corpo, para os clientes, os atributos State e TargetId (de quem ele persegue).
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(script.Parent.Apparition)
local HunterMotion = require(script.Parent.HunterMotion)
local HunterSenses = require(script.Parent.HunterSenses)
local CreatureLooks = require(ServerScriptService.Data.CreatureLooks)
local HunterBrain = require(ServerScriptService.Data.HunterBrain)
local NightService = require(ServerScriptService.GameManager.NightService)
local Lights = require(ServerScriptService.Horror.Lights)
local Observers = require(ServerScriptService.Horror.Observers)
local AudioService = require(ServerScriptService.Services.AudioService)
local HideService = require(ServerScriptService.Services.HideService)
local RadioService = require(ServerScriptService.Services.RadioService)
local SurvivalService = require(ServerScriptService.Services.SurvivalService)

type Hunter = {
	Body: Model,
	Root: BasePart,
	Brain: HunterBrain.Brain<Vector3>,
	Motion: HunterMotion.Motion,
	Attention: HunterSenses.Attention,
	SearchCenter: Vector3?,
	ArrivedAt: number?, -- quando chegou ao ponto da busca
	NextFlicker: number,
}

-- Quem caça no lugar do Funcionário. Shirt: a cor da roupa com que foi visto.
export type Guest = { CreatureId: string, Shirt: Color3? }

local Hunter = {}

local STEP = 1 / 15
local SENSE_EVERY = 2 -- passos entre uma olhada e outra
local EYE = HunterSenses.EYE
local LOOK_SECONDS = 1.3
local STRIKE_BLACK_SECONDS = 0.7
local FLICKER_SECONDS, FLICKER_RADIUS = 5, 17
local LEAVE_SECONDS = 9
-- Patrulha: longe do ponto atual, e de preferência perto de alguém, mas não em cima.
local PATROL_MIN, PREY_MIN, PREY_MAX, PREY_CHANCE = 8, 10, 38, 0.65

local random = Random.new()
local flatDistance = Observers.flatDistance

local function pick<T>(items: { T }): T
	return items[random:NextInteger(1, #items)]
end

local function getPatrolPoints(): { Vector3 }
	local points = {}
	for _, point in CollectionService:GetTagged(Tags.PatrolPoint) do
		if point:IsA("BasePart") and point:IsDescendantOf(workspace) then
			table.insert(points, point.Position)
		end
	end
	return points
end

-- O ponto mais longe de quem está de pé; sem ninguém de pé, o mais longe de onde se está.
local function getFarthestPoint(from: Vector3): Vector3
	local best, bestDistance = from, -1
	for _, point in getPatrolPoints() do
		local _, distance = Observers.nearest(point)
		if distance == math.huge then
			distance = flatDistance(point, from)
		end
		if distance > bestDistance then
			best, bestDistance = point, distance
		end
	end
	return best
end

local function pickPatrolPoint(from: Vector3): Vector3
	local points, nearPrey = {}, {}
	for _, point in getPatrolPoints() do
		if flatDistance(point, from) > PATROL_MIN then
			table.insert(points, point)
			local _, distance = Observers.nearest(point)
			if distance > PREY_MIN and distance < PREY_MAX then
				table.insert(nearPrey, point)
			end
		end
	end
	return pick(if #nearPrey > 0 and random:NextNumber() < PREY_CHANCE then nearPrey else points)
end

local function strike(hunter: Hunter)
	local player = hunter.Attention.Target
	local root = HunterSenses.getRoot(player)
	if not (player and root) then
		return
	end
	if player:GetAttribute("Hidden") then
		HideService.Leave(player)
	end
	HunterMotion.turn(hunter.Motion, root.Position, 1)
	AudioService.Play("Growl", hunter.Root.Position + EYE)
	Apparition.scare(hunter.Root.Position, 1)
	Apparition.startLunge(hunter.Body, root.Position, HuntConfig.AttackSeconds * 0.8)
end

-- Acertou se a pessoa não saiu do alcance durante o avanço.
local function finishStrike(hunter: Hunter)
	local landed = hunter.Body:GetAttribute("MoveTo")
	if typeof(landed) == "CFrame" then
		hunter.Root.CFrame = landed
	end
	hunter.Body:SetAttribute("MoveTo", nil)
	HunterMotion.reset(hunter.Motion)
	local player = hunter.Attention.Target
	local root = HunterSenses.getRoot(player)
	if not (player and root) or flatDistance(root.Position, hunter.Root.Position) > HuntConfig.AttackReach then
		return
	end
	if HunterSenses.hasClearView(hunter.Root, root) and SurvivalService.Down(player) then
		HunterBrain.satisfy(hunter.Brain, HuntConfig)
		Apparition.jumpscare(hunter.Body, player, STRIKE_BLACK_SECONDS)
		hunter.Attention.Target = nil
	end
end

-- Nas noites avançadas, ao começar uma busca, às vezes confere o armário ao lado.
local function checkLockers(hunter: Hunter, center: Vector3)
	if NightService.GetNight() < HuntConfig.OpensLockersFromNight then
		return
	end
	for _, player in Players:GetPlayers() do
		local root = HunterSenses.getRoot(player)
		if root and player:GetAttribute("Hidden") and flatDistance(root.Position, center) < HuntConfig.SearchRadius then
			if random:NextNumber() < HuntConfig.OpensLockerChance then
				hunter.Attention.Witnessed = player
				return
			end
		end
	end
end

-- Chegou ao ponto da busca: olha em volta e segue para outro ali perto.
local function keepSearching(hunter: Hunter)
	local now = os.clock()
	local arrivedAt = hunter.ArrivedAt
	if not arrivedAt then
		arrivedAt = now
		hunter.ArrivedAt = now
		RadioService.BreakNear(hunter.Root.Position)
	end
	local waited = now - (arrivedAt :: number)
	hunter.Root.CFrame *= CFrame.Angles(0, math.cos(waited * 5) * 0.12, 0)
	if waited < LOOK_SECONDS then
		return
	end
	hunter.ArrivedAt = nil
	local center = hunter.SearchCenter or hunter.Root.Position
	local options: { Vector3 } = {}
	for _, point in getPatrolPoints() do
		if flatDistance(point, center) < HuntConfig.SearchRadius and flatDistance(point, hunter.Root.Position) > 4 then
			table.insert(options, point)
		end
	end
	if #options > 0 then
		hunter.Brain.Goal = options[random:NextInteger(1, #options)]
	end
end

local function onStateChanged(hunter: Hunter, previous: HunterBrain.State)
	local brain, attention = hunter.Brain, hunter.Attention
	local state = brain.State
	local here = hunter.Root.Position
	attention.IsFollowing = state == "Chase" or state == "Attack"
	hunter.ArrivedAt = nil
	if state == "Detect" then
		HunterMotion.reset(hunter.Motion)
		AudioService.Play("Crack", here + EYE)
	elseif state == "Chase" and previous == "Detect" then
		AudioService.Play("HunterScream", here + EYE)
	elseif state == "Attack" then
		strike(hunter)
	elseif state == "Search" then
		attention.Target, attention.Witnessed = nil, nil
		local center: Vector3 = brain.Goal or here
		hunter.SearchCenter = center
		checkLockers(hunter, center)
	elseif state == "Patrol" then
		attention.Target = nil
		brain.Goal = pickPatrolPoint(here)
	elseif state == "Return" then
		attention.Target, attention.Witnessed = nil, nil
		brain.Goal = if brain.Blind > 0 then getFarthestPoint(here) else pickPatrolPoint(here)
	end
	hunter.Body:SetAttribute("State", state)
	local target = attention.Target
	hunter.Body:SetAttribute("TargetId", if attention.IsFollowing and target then target.UserId else nil)
end

local function attack(hunter: Hunter, dt: number)
	if hunter.Brain.Time + dt >= HuntConfig.AttackSeconds then
		finishStrike(hunter)
	end
	local senses: HunterBrain.Senses<Vector3> = {
		CanSee = false,
		Distance = 0,
		Target = HunterSenses.locate(hunter.Attention),
		Noise = nil,
		HasArrived = false,
	}
	if HunterBrain.step(hunter.Brain, HuntConfig, senses, dt) then
		onStateChanged(hunter, "Attack")
	end
end

local function update(hunter: Hunter, shouldSense: boolean, dt: number)
	local brain, attention = hunter.Brain, hunter.Attention
	local state = brain.State
	if state == "Attack" then
		attack(hunter, dt)
		return
	end
	local hasArrived = HunterMotion.walk(hunter.Motion, brain.Goal, HuntConfig.Speed[state] or 0, dt)
	local position = HunterSenses.locate(attention)
	if state == "Detect" and position then
		HunterMotion.turn(hunter.Motion, position, 0.25)
	elseif state == "Search" and hasArrived then
		keepSearching(hunter)
	end
	if not shouldSense then
		return
	end
	local seen, distance = HunterSenses.look(hunter.Root, attention)
	if seen and brain.Blind == 0 then
		attention.Target = seen
	end
	local senses: HunterBrain.Senses<Vector3> = {
		CanSee = seen ~= nil,
		Distance = distance,
		Target = HunterSenses.locate(attention),
		Noise = HunterSenses.listen(hunter.Root),
		HasArrived = hasArrived,
	}
	if HunterBrain.step(brain, HuntConfig, senses, dt * SENSE_EVERY) then
		onStateChanged(hunter, state)
	end
end

-- O tempo acabou: vai embora e some assim que ninguém estiver olhando.
local function leave(hunter: Hunter)
	local goal = getFarthestPoint(hunter.Root.Position)
	hunter.Body:SetAttribute("State", "Return")
	hunter.Body:SetAttribute("TargetId", nil)
	hunter.Body:SetAttribute("MoveTo", nil)
	local deadline = os.clock() + LEAVE_SECONDS
	while os.clock() < deadline and Observers.isSeen(hunter.Root.Position + EYE, 90, { hunter.Body }) do
		if HunterMotion.walk(hunter.Motion, goal, HuntConfig.Speed.Return, task.wait(STEP)) then
			break
		end
	end
	ReplicatedStorage.Remotes.HorrorCue:FireAllClients("Vanish", hunter.Root.Position)
	AudioService.Play("Static", hunter.Root.Position)
end

-- Troca a cor da roupa do modelo (a do tronco, em CreatureLooks) por outra.
local function dye(body: Model, creatureId: string, shirt: Color3)
	local look = CreatureLooks[creatureId]
	local original = look and look.Colors.Torso:lower()
	for _, part in body:GetDescendants() do
		if part:IsA("BasePart") and part.Color:ToHex():lower() == original then
			part.Color = shirt
		end
	end
end

--[[
	Solta a criatura longe de todos e a conduz por tantos segundos, ou até shouldStop. Cede a
	execução até ela sumir.
]]
function Hunter.run(seconds: number, shouldStop: () -> boolean, guest: Guest?)
	local creatureId = if guest then guest.CreatureId else HuntConfig.CreatureId
	local start = getFarthestPoint(Vector3.zero)
	local body = Apparition.create(creatureId, CFrame.new(start.X, start.Y - 0.1, start.Z))
	if guest and guest.Shirt then
		dye(body, creatureId, guest.Shirt)
	end
	local root = body.PrimaryPart :: BasePart
	local brain: HunterBrain.Brain<Vector3> = HunterBrain.new() :: any
	local hunter: Hunter = {
		Body = body,
		Root = root,
		Brain = brain,
		Motion = HunterMotion.new(root),
		Attention = { Target = nil, IsFollowing = false, Witnessed = nil },
		SearchCenter = nil,
		ArrivedAt = nil,
		NextFlicker = os.clock() + 2,
	}
	body:SetAttribute("State", "Idle")
	local disconnect = HideService.Entered:Connect(function(player: Player)
		local attention = hunter.Attention
		if attention.IsFollowing and attention.Target == player and hunter.Brain.Unseen < 0.6 then
			attention.Witnessed = player
		end
	end)
	local deadline = os.clock() + seconds
	local steps = 0
	while os.clock() < deadline and not shouldStop() do
		local dt = math.min(task.wait(STEP), 0.2)
		steps += 1
		local ok, problem = pcall(update, hunter, steps % SENSE_EVERY == 0, dt)
		if not ok then
			warn(`[Hunter] Passo interrompido: {problem}`)
			break
		end
		if os.clock() > hunter.NextFlicker then
			hunter.NextFlicker = os.clock() + FLICKER_SECONDS
			Lights.flickerAt(root.Position, 1.1, FLICKER_RADIUS)
		end
	end
	disconnect()
	if not shouldStop() then
		leave(hunter)
	end
	body:Destroy()
end

return Hunter
