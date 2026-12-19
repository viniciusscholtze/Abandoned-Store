--!strict
--[[
	Leva um personagem do servidor até um ponto com PathfindingService.
	Cede a execução até chegar. Se não conseguir andando, posiciona o personagem no destino:
	uma loja com um cliente "teletransportado" é melhor do que uma fila parada para sempre.
]]
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")

local Navigator = {}

local AGENT = {
	AgentRadius = 1.6,
	AgentHeight = 5,
	AgentCanJump = false,
	WaypointSpacing = 6,
}
local ARRIVE_DISTANCE = 1
-- Menor que AgentRadius: passar longe do ponto corta a quina e raspa no obstáculo.
local PASS_DISTANCE = 1
-- Sem avançar STALL_DISTANCE em STALL_SECONDS, está preso em algo: recalcula o caminho.
local STALL_SECONDS = 0.6
local STALL_DISTANCE = 0.5
local MAX_ATTEMPTS = 3

local function getFlatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Anda em linha reta até o ponto. Retorna false se ficar preso.
local function walkStraight(humanoid: Humanoid, root: BasePart, target: Vector3, tolerance: number): boolean
	local checkedAt, checkedPosition = os.clock(), root.Position
	humanoid:MoveTo(target)
	while getFlatDistance(root.Position, target) > tolerance do
		if os.clock() - checkedAt > STALL_SECONDS then
			if getFlatDistance(root.Position, checkedPosition) < STALL_DISTANCE then
				return false
			end
			checkedAt, checkedPosition = os.clock(), root.Position
		end
		task.wait(0.05)
	end
	return true
end

local function follow(humanoid: Humanoid, root: BasePart, target: Vector3): boolean
	local path = PathfindingService:CreatePath(AGENT)
	local ok = pcall(path.ComputeAsync, path, root.Position, target)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return false
	end
	local waypoints = path:GetWaypoints()
	for index = 2, #waypoints do
		local tolerance = if index == #waypoints then ARRIVE_DISTANCE else PASS_DISTANCE
		if not walkStraight(humanoid, root, waypoints[index].Position, tolerance) then
			return false
		end
	end
	return true
end

function Navigator.walkTo(model: Model, target: Vector3)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	for _ = 1, MAX_ATTEMPTS do
		if getFlatDistance(root.Position, target) <= ARRIVE_DISTANCE or follow(humanoid, root, target) then
			humanoid:MoveTo(root.Position)
			return
		end
		task.wait(0.2)
	end
	if RunService:IsStudio() then
		warn(`[Navigator] {model.Name} não chegou a {target} andando a partir de {root.Position}; reposicionado`)
	end
	model:PivotTo(CFrame.new(target.X, root.Position.Y, target.Z) * root.CFrame.Rotation)
end

function Navigator.face(model: Model, direction: Vector3)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude > 0.01 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	end
end

return Navigator
