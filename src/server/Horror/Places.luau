--!strict
-- Onde pôr uma criatura em volta de alguém: contas comuns aos sustos (Scares, Crawls, ManagerScares).
local Players = game:GetService("Players")

local Observers = require(script.Parent.Observers)

local Places = {}

function Places.flat(vector: Vector3): Vector3
	local result = Vector3.new(vector.X, 0, vector.Z)
	return if result.Magnitude > 0.01 then result.Unit else Vector3.zAxis
end
local flat = Places.flat

-- nil se a pessoa saiu, caiu ou se escondeu.
function Places.getObserver(player: Player): Observers.Observer?
	for _, observer in Observers.get() do
		if observer.Player == player then
			return observer
		end
	end
	return nil
end

-- Se há espaço livre a partir de um ponto. Pessoas não contam.
function Places.isOpen(from: Vector3, direction: Vector3, distance: number): boolean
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
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	return workspace:Raycast(from, direction * distance, params) == nil
end
local isOpen = Places.isOpen

-- De pé no chão sob um ponto, virado para lookAt.
function Places.standing(position: Vector3, lookAt: Vector3): CFrame
	local ground = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0))
	local y = if ground then ground.Position.Y else 0
	local feet = Vector3.new(position.X, y, position.Z)
	return CFrame.lookAt(feet, Vector3.new(lookAt.X, y, lookAt.Z))
end

-- Um lugar livre às costas de alguém: o mais longe que couber, ou um pouco para o lado.
local BEHIND_DISTANCES, BEHIND_ANGLES = { 8, 6, 4.5 }, { 0, 25, -25, 45, -45 }
function Places.findBehind(observer: Observers.Observer): Vector3?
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

-- Bem na frente, de longe o bastante para caber na tela dos pés à cabeça, se houver espaço.
local AHEAD_DISTANCES = { 14, 11, 8, 5.5 }
function Places.findAhead(observer: Observers.Observer): Vector3?
	for _, distance in AHEAD_DISTANCES do
		if isOpen(observer.Position, flat(observer.Look), distance + 1) then
			return observer.Position + flat(observer.Look) * distance
		end
	end
	return nil
end

return Places
