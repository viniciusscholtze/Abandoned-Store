--!strict
--[[
	Uma figura parada que some quando é descoberta. Serve para criaturas (ServerStorage/
	Creatures) e para corpos de clientes. Cede a execução até ela sumir.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local AudioService = require(ServerScriptService.Services.AudioService)
local Observers = require(ServerScriptService.Horror.Observers)

export type Options = {
	VanishDistance: number, -- some se alguém chegar a esta distância
	SeenSeconds: number, -- ou depois de ser visto por este tempo
	MaxSeconds: number, -- ou, sem ninguém ver, depois disto
	SeenRange: number?,
	FacesPlayers: boolean?,
	Sound: string?, -- ao sumir depois de vista
	Strength: number?, -- do susto em quem está perto, de 0 a 1
	BlackSeconds: number?, -- com isto, termina em susto de tela inteira para quem a viu de perto
	OnNoticed: (() -> ())?, -- na primeira vez em que alguém a vê
}

local Apparition = {}

local STEP = 0.1
local LUNGE_STOP = 3.6
-- Com o rosto já diante da pessoa, antes de sumir.
local LUNGE_HOLD = 0.3
local SCARE_RANGE = 38
-- Até onde o HorrorEffectsController faz o susto ser sentido, com folga.
local FELT_RANGE = 50
local lastFeltAt = 0
local folder = Instance.new("Folder")
folder.Name = "Creatures"
folder.Parent = workspace

function Apparition.create(creatureId: string, cframe: CFrame): Model
	local creature = (ServerStorage.Creatures:FindFirstChild(creatureId) :: Model):Clone()
	creature:PivotTo(cframe)
	creature.Parent = folder
	return creature
end

-- Quando alguém sentiu um susto pela última vez (os.clock).
function Apparition.getLastFeltAt(): number
	return lastFeltAt
end

-- Susto sentido por quem está perto: som, tranco na câmera e bordas escuras.
function Apparition.scare(position: Vector3, strength: number)
	local _, distance = Observers.nearest(position)
	if distance < FELT_RANGE then
		lastFeltAt = os.clock()
	end
	ReplicatedStorage.Remotes.HorrorCue:FireAllClients("Scare", position, strength)
end

-- Susto de tela inteira, só para uma pessoa (ver JumpscareController). Vai só o nome: o cliente
-- usa a cópia de ReplicatedStorage.CreatureCopies, e o corpo no mapa nem precisa existir.
function Apparition.jumpscareAs(creatureName: string, player: Player, blackSeconds: number)
	lastFeltAt = os.clock()
	ReplicatedStorage.Remotes.HorrorCue:FireClient(player, "Jumpscare", creatureName, blackSeconds)
end

function Apparition.jumpscare(body: Model, player: Player, blackSeconds: number)
	Apparition.jumpscareAs(body.Name, player, blackSeconds)
end

-- O mesmo, pela tela das câmeras: o cliente só o mostra se ainda estiver na câmera index.
function Apparition.jumpscareOnCamera(body: Model, player: Player, blackSeconds: number, index: number)
	lastFeltAt = os.clock()
	ReplicatedStorage.Remotes.HorrorCue:FireClient(player, "CameraJumpscare", body.Name, blackSeconds, index)
end

-- Começa a avançar até quase encostar no ponto dado. O CreatureController faz o movimento.
function Apparition.startLunge(body: Model, target: Vector3, seconds: number)
	local root = body.PrimaryPart :: BasePart
	local goal = Vector3.new(target.X, root.Position.Y, target.Z)
	local toGoal = goal - root.Position
	if toGoal.Magnitude > LUNGE_STOP then
		local stop = goal - toGoal.Unit * LUNGE_STOP
		body:SetAttribute("MoveTo", CFrame.lookAt(stop, goal))
		body:SetAttribute("MoveSeconds", seconds)
		body:SetAttribute("MoveStartedAt", workspace:GetServerTimeNow())
	end
end

-- Avança e espera o fim.
function Apparition.lunge(body: Model, target: Vector3, seconds: number)
	Apparition.startLunge(body, target, seconds)
	task.wait(seconds + LUNGE_HOLD)
end

-- É a cabeça que precisa estar à vista: a raiz das criaturas fica nos pés. No servidor só a raiz
-- anda (os membros são de cada cliente), então a altura do rosto é contada a partir dela.
local function getHead(body: Model): Vector3
	local height = body:GetAttribute("FaceHeight")
	if type(height) == "number" and body.PrimaryPart then
		return body.PrimaryPart.Position + Vector3.new(0, height, 0)
	end
	local head = body:FindFirstChild("Head")
	if head and (head:IsA("Model") or head:IsA("BasePart")) then
		return head:GetPivot().Position
	end
	return (body.PrimaryPart :: BasePart).Position
end
Apparition.getHead = getHead

-- Retorna true se alguém a viu. O corpo continua existindo; quem chamou decide o destino dele.
function Apparition.watch(body: Model, options: Options): boolean
	local root = body.PrimaryPart :: BasePart
	local started, seenFor, wasSeen = os.clock(), 0, false
	while true do
		task.wait(STEP)
		local focus = getHead(body)
		local nearest, distance = Observers.nearest(root.Position)
		if Observers.isSeen(focus, options.SeenRange or 70, { body }) then
			seenFor += STEP
			if not wasSeen then
				wasSeen = true
				body:SetAttribute("Noticed", true)
				if options.OnNoticed then
					options.OnNoticed()
				end
			end
		end
		if options.FacesPlayers and nearest then
			local flat = Vector3.new(nearest.Position.X, root.Position.Y, nearest.Position.Z)
			if (flat - root.Position).Magnitude > 1 then
				root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, flat), 0.25)
			end
		end
		local isFound = wasSeen and (seenFor >= options.SeenSeconds or distance < options.VanishDistance)
		if isFound then
			if options.BlackSeconds and nearest and distance < SCARE_RANGE then
				Apparition.jumpscare(body, nearest.Player, options.BlackSeconds)
				task.wait(0.7)
			elseif distance < SCARE_RANGE then
				Apparition.scare(root.Position, options.Strength or 0.5)
			end
			ReplicatedStorage.Remotes.HorrorCue:FireAllClients("Vanish", root.Position)
			AudioService.Play(options.Sound or "Static", root.Position)
			return true
		elseif os.clock() - started > options.MaxSeconds and (not wasSeen or seenFor > 0) then
			return wasSeen
		end
	end
end

function Apparition.show(creatureId: string, cframe: CFrame, options: Options): boolean
	local creature = Apparition.create(creatureId, cframe)
	local wasSeen = Apparition.watch(creature, options)
	creature:Destroy()
	return wasSeen
end

return Apparition
