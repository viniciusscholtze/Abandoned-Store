--!strict
-- O que o Funcionário vê e ouve. Alcances em Configs/HuntConfig.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Noise = require(ServerScriptService.Horror.Noise)
local Observers = require(ServerScriptService.Horror.Observers)
local SurvivalService = require(ServerScriptService.Services.SurvivalService)

local HunterSenses = {}

-- Altura dos olhos da criatura e da cabeça de um jogador, a partir da raiz de cada um.
local EYE = Vector3.new(0, 7, 0)
local HEAD = Vector3.new(0, 1.5, 0)
local SIGHT_DOT = math.cos(math.rad(HuntConfig.SightAngle))
HunterSenses.EYE = EYE

export type Attention = {
	Target: Player?,
	IsFollowing: boolean, -- já o persegue: não o perde por ele sair do cone de visão
	Witnessed: Player?, -- viu esta pessoa entrar no armário
}

function HunterSenses.getRoot(player: Player?): BasePart?
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function isPrey(player: Player): boolean
	return SurvivalService.IsActive(player) and not SurvivalService.IsProtected(player)
end

-- Pessoas não tapam a visão.
local function getPeople(): { Instance }
	local people: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(people, player.Character)
		end
	end
	for _, name in { "Customers", "CarriedBoxes", "Creatures" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(people, folder)
		end
	end
	return people
end

-- Nenhuma parede entre os olhos da criatura e o jogador.
function HunterSenses.hasClearView(body: BasePart, target: BasePart): boolean
	local eye = body.Position + EYE
	return Observers.hasClearView(eye, target.Position + HEAD - eye, getPeople())
end

local function canSee(body: BasePart, player: Player, root: BasePart, attention: Attention): boolean
	if player:GetAttribute("Hidden") then
		return attention.Witnessed == player
	end
	local offset = root.Position - body.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude > HuntConfig.SightRange then
		return false
	end
	local isFollowing = attention.IsFollowing and attention.Target == player
	if not isFollowing and flat.Magnitude > HuntConfig.CloseRange then
		if flat.Unit:Dot(body.CFrame.LookVector) < SIGHT_DOT then
			return false
		end
	end
	return HunterSenses.hasClearView(body, root)
end

-- O alvo atual, se ainda o vê; senão, o mais próximo entre os que vê.
function HunterSenses.look(body: BasePart, attention: Attention): (Player?, number)
	local best: Player?, bestDistance = nil, math.huge
	for _, player in Players:GetPlayers() do
		local root = HunterSenses.getRoot(player)
		if root and isPrey(player) and canSee(body, player, root, attention) then
			local distance = Observers.flatDistance(root.Position, body.Position)
			if player == attention.Target then
				return player, distance
			elseif distance < bestDistance then
				best, bestDistance = player, distance
			end
		end
	end
	return best, bestDistance
end

-- Alguém correndo por perto, ou o último barulho emitido.
function HunterSenses.listen(body: BasePart): Vector3?
	for _, player in Players:GetPlayers() do
		local root = HunterSenses.getRoot(player)
		if root and isPrey(player) and not player:GetAttribute("Hidden") then
			local velocity = root.AssemblyLinearVelocity
			local isSprinting = Vector2.new(velocity.X, velocity.Z).Magnitude > HuntConfig.SprintSpeed
			if isSprinting and Observers.flatDistance(root.Position, body.Position) < HuntConfig.SprintNoise then
				return root.Position
			end
		end
	end
	return Noise.hear(body.Position)
end

-- Onde o alvo está agora; nil se ele caiu ou se escondeu sem ser visto.
function HunterSenses.locate(attention: Attention): Vector3?
	local player = attention.Target
	local root = HunterSenses.getRoot(player)
	if not (player and root) or not SurvivalService.IsActive(player) then
		return nil
	end
	if player:GetAttribute("Hidden") and attention.Witnessed ~= player then
		return nil
	end
	return root.Position
end

return HunterSenses
