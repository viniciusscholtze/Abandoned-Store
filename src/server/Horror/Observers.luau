--!strict
-- Onde os jogadores de pé estão e o que podem estar vendo. Quem caiu ou se escondeu não conta.
-- Usa o corpo, que em primeira pessoa
-- acompanha a câmera.
local Players = game:GetService("Players")

export type Observer = { Player: Player, Position: Vector3, Look: Vector3 }

local Observers = {}

local HALF_VIEW = math.cos(math.rad(62))
local EYE = Vector3.new(0, 1.5, 0)

function Observers.get(): { Observer }
	local result = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local isUp = player:GetAttribute("State") == "Active" and not player:GetAttribute("Hidden")
		if isUp and root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			table.insert(result, { Player = player, Position = root.Position, Look = root.CFrame.LookVector })
		end
	end
	return result
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end
Observers.flatDistance = flatDistance

function Observers.nearest(position: Vector3): (Observer?, number)
	local best: Observer?, distance = nil, math.huge
	for _, observer in Observers.get() do
		local current = flatDistance(observer.Position, position)
		if current < distance then
			best, distance = observer, current
		end
	end
	return best, distance
end

-- Vidros e barreiras invisíveis não escondem nada: o raio segue através deles.
local MAX_TRANSPARENT = 4
function Observers.hasClearView(eye: Vector3, toTarget: Vector3, ignore: { Instance }): boolean
	local through = RaycastParams.new()
	through.FilterType = Enum.RaycastFilterType.Exclude
	through.FilterDescendantsInstances = ignore
	for _ = 0, MAX_TRANSPARENT do
		local hit = workspace:Raycast(eye, toTarget, through)
		if not hit then
			return true
		elseif hit.Instance.Transparency < 0.5 then
			return false
		end
		through:AddToFilter(hit.Instance)
	end
	return false
end

-- Algum jogador está virado para lá, perto o bastante e sem parede no meio?
function Observers.isSeen(position: Vector3, maxDistance: number, ignore: { Instance }?): boolean
	local excluded = table.clone(ignore or {})
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(excluded, player.Character)
		end
	end
	for _, observer in Observers.get() do
		local eye = observer.Position + EYE
		local toTarget = position - eye
		if toTarget.Magnitude < maxDistance and toTarget.Unit:Dot(observer.Look) > HALF_VIEW then
			if Observers.hasClearView(eye, toTarget, excluded) then
				return true
			end
		end
	end
	return false
end

-- O jogador mais longe dos colegas, e a que distância está do mais próximo deles.
function Observers.mostIsolated(): (Observer?, number)
	local observers = Observers.get()
	local best: Observer?, isolation = nil, -1
	for _, observer in observers do
		local closest = math.huge
		for _, other in observers do
			if other ~= observer then
				closest = math.min(closest, flatDistance(observer.Position, other.Position))
			end
		end
		if closest > isolation then
			best, isolation = observer, closest
		end
	end
	return best, isolation
end

return Observers
