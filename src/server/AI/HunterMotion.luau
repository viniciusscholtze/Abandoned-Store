--!strict
--[[
	Como o Funcionário anda: sem física, com a raiz ancorada seguindo o caminho calculado pelo
	PathfindingService. Cada cliente suaviza o movimento (CreatureController).

	Para a rota, porta destrancada é passagem; ao chegar a uma fechada, ele a abre e se atrasa.
]]
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Observers = require(ServerScriptService.Horror.Observers)
local AudioService = require(ServerScriptService.Services.AudioService)
local DoorService = require(ServerScriptService.Services.DoorService)

local HunterMotion = {}

local AGENT = { AgentRadius = 1.6, AgentHeight = 7, AgentCanJump = false, WaypointSpacing = 6 }
local ARRIVE_DISTANCE = 2.2
local REPATH_SECONDS, REPATH_DISTANCE = 0.35, 3
local DOOR_REACH, DOOR_HEIGHT = 4, 3
local TURN = 0.35
-- Quando o ponto exato não dá para alcançar (em cima de um balcão), tenta em volta dele.
local NEARBY = { Vector3.zero, Vector3.xAxis * 3.5, -Vector3.xAxis * 3.5, Vector3.zAxis * 3.5, -Vector3.zAxis * 3.5 }

export type Motion = {
	Root: BasePart,
	Path: { Vector3 },
	Goal: Vector3?, -- para onde o caminho atual leva
	PathAt: number,
	IsPathing: boolean,
	IsStuck: boolean, -- não há caminho até o objetivo
	BlockedUntil: number,
}

local doorParams = RaycastParams.new()
doorParams.FilterType = Enum.RaycastFilterType.Include

function HunterMotion.new(root: BasePart): Motion
	return { Root = root, Path = {}, Goal = nil, PathAt = 0, IsPathing = false, IsStuck = false, BlockedUntil = 0 }
end

-- Esquece o caminho; o próximo passo calcula outro.
function HunterMotion.reset(motion: Motion)
	motion.Path, motion.Goal, motion.IsStuck = {}, nil, false
end

function HunterMotion.turn(motion: Motion, toward: Vector3, amount: number)
	local position = motion.Root.Position
	local flat = Vector3.new(toward.X, position.Y, toward.Z)
	if (flat - position).Magnitude > 0.2 then
		motion.Root.CFrame = motion.Root.CFrame:Lerp(CFrame.lookAt(position, flat), amount)
	end
end

local function computePath(motion: Motion, goal: Vector3)
	motion.IsPathing, motion.Goal, motion.PathAt = true, goal, os.clock()
	local path = PathfindingService:CreatePath(AGENT)
	for _, offset in NEARBY do
		local target = Vector3.new(goal.X, math.min(goal.Y, 1), goal.Z) + offset
		local ok = pcall(path.ComputeAsync, path, motion.Root.Position + Vector3.yAxis, target)
		if ok and path.Status == Enum.PathStatus.Success then
			local points = {}
			for index, waypoint in path:GetWaypoints() do
				if index > 1 then
					table.insert(points, waypoint.Position)
				end
			end
			motion.Path, motion.IsStuck, motion.IsPathing = points, false, false
			return
		end
	end
	motion.Path, motion.IsStuck, motion.IsPathing = {}, true, false
end

-- Há uma porta fechada logo à frente? Abre-a, e isso custa um tempo.
local function openDoorAhead(motion: Motion, direction: Vector3): boolean
	doorParams.FilterDescendantsInstances = CollectionService:GetTagged(Tags.Door)
	local origin = motion.Root.Position + Vector3.new(0, DOOR_HEIGHT, 0)
	local hit = workspace:Raycast(origin, direction * DOOR_REACH, doorParams)
	local door: Instance? = hit and hit.Instance
	while door and not door:HasTag(Tags.Door) do
		door = door.Parent
	end
	if not door or door:GetAttribute("Open") or door:GetAttribute("Locked") then
		return false
	end
	if DoorService.SetOpen(door, true) then
		AudioService.Play("Thud", origin)
		motion.BlockedUntil = os.clock() + HuntConfig.DoorSeconds
	end
	return true
end

local function follow(motion: Motion, travel: number)
	local root = motion.Root
	while travel > 0 and #motion.Path > 0 do
		local offset = motion.Path[1] - root.Position
		local distance = offset.Magnitude
		if distance < 0.05 then
			table.remove(motion.Path, 1)
			continue
		end
		local flat = Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude > 0.05 and openDoorAhead(motion, flat.Unit) then
			return
		end
		local step = math.min(travel, distance)
		root.CFrame += offset.Unit * step
		HunterMotion.turn(motion, root.Position + flat, TURN)
		travel -= step
		if step == distance then
			table.remove(motion.Path, 1)
		end
	end
end

-- Dá um passo até o objetivo. Retorna true se já chegou, ou se não há como chegar.
function HunterMotion.walk(motion: Motion, goal: Vector3?, speed: number, dt: number): boolean
	if not goal then
		return false
	elseif Observers.flatDistance(goal, motion.Root.Position) < ARRIVE_DISTANCE then
		return true
	elseif speed == 0 or os.clock() < motion.BlockedUntil then
		return false
	end
	local sincePath = os.clock() - motion.PathAt
	local isOld = motion.Goal == nil or (goal - motion.Goal).Magnitude > REPATH_DISTANCE
	if isOld and not motion.IsPathing and sincePath > REPATH_SECONDS then
		task.spawn(computePath, motion, goal)
	end
	follow(motion, speed * dt)
	return not isOld and not motion.IsPathing and #motion.Path == 0
end

return HunterMotion
