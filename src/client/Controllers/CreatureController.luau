--!strict
--[[
	Anima as criaturas. O servidor só põe a raiz no lugar; cada cliente calcula os membros em
	relação a ela: respiração lenta, tremores curtos e, quando notada (atributo Noticed), a
	cabeça se vira. Com MoveTo, a raiz inteira se desloca (ver Horror/Visitors).

	O Funcionário e os esculpidos de corpo inteiro andam: o servidor move a raiz aos passos, e aqui
	ela é suavizada e as pernas acompanham a velocidade. Nos que caçam (atributo Hunts), o atributo State muda a
	postura (ver AI/Hunter); os outros têm ossos, movidos pelo CreatureRig.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioController = require(script.Parent.AudioController)
local CreatureRig = require(script.Parent.CreatureRig)
local SpiderLegs = require(script.Parent.SpiderLegs)

local CreatureController = {}

type Limb = { Model: Model, Offset: CFrame, Phase: number }
-- Só do que anda: onde é mostrado, a que velocidade e em que ponto da passada.
type Gait = { Shown: CFrame, Speed: number, Stride: number }
type Creature = { Root: BasePart, Limbs: { Limb }, NoticedAt: number?, IsFaceLit: boolean?, Gait: Gait?, Rig: CreatureRig.Rig?, Spider: SpiderLegs.Legs? }

local creatures: { [Model]: Creature } = {}

-- Quanto a cabeça gira ao notar alguém, em graus. O repositor está de costas.
local HEAD_TURN = { Stocker = 165, Manager = 0, Watcher = 0 } :: { [string]: number }

-- No avanço o rosto (atributo FaceHeight) desce até os olhos do jogador; sem isso, de perto só
-- se veria o peito.
local EYE_HEIGHT = 5.3

local function bind(instance: Instance)
	local model = instance :: Model
	if creatures[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local root = model:WaitForChild("Root", 5)
	if not (root and root:IsA("BasePart")) then
		return
	end
	local limbs = {}
	local spider = SpiderLegs.new(model)
	for index, child in model:GetChildren() do
		if child:IsA("Model") and not (spider and child.Name:find("^SpiderLeg")) then
			table.insert(limbs, {
				Model = child,
				Offset = root.CFrame:ToObjectSpace(child:GetPivot()),
				Phase = index * 1.7,
			})
		end
	end
	local rig = CreatureRig.new(model)
	local gait = if rig or model:GetAttribute("Hunts") then { Shown = root.CFrame, Speed = 0, Stride = 0 } else nil
	creatures[model] = { Root = root, Limbs = limbs, NoticedAt = nil, Gait = gait, Rig = rig, Spider = spider }
end

local function getRoot(model: Model, creature: Creature): CFrame
	local target = model:GetAttribute("MoveTo")
	if typeof(target) ~= "CFrame" then
		return creature.Root.CFrame
	end
	local elapsed = workspace:GetServerTimeNow() - (model:GetAttribute("MoveStartedAt") :: number)
	local progress = math.clamp(elapsed / (model:GetAttribute("MoveSeconds") :: number), 0, 1)
	-- A Fila anda de pé até o fim: não se abaixa para ninguém.
	local isStooping = model.Name ~= "Queue"
	local above = ((model:GetAttribute("FaceHeight") or 0) :: number) - EYE_HEIGHT
	-- A Carga é baixa e salta: o rosto sobe até os olhos.
	local reach = if model.Name == "Cargo" then above else math.max(0, above)
	local stoop = if not isStooping then 0 else reach * math.min(1, progress * 1.5)
	return creature.Root.CFrame:Lerp(target, progress) - Vector3.new(0, stoop, 0)
end

-- Uma luz fraca diante do rosto; sem ela, quem avança contra a luz vira só uma silhueta.
local function lightFace(creature: Creature)
	creature.IsFaceLit = true
	for _, limb in creature.Limbs do
		local pivot = limb.Model.PrimaryPart
		if limb.Model.Name == "Head" and pivot then
			local attachment = Instance.new("Attachment")
			attachment.Position = Vector3.new(0, 0.6, -3)
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(214, 226, 196)
			light.Brightness, light.Range, light.Shadows = 1.4, 6, false
			light.Parent = attachment
			attachment.Parent = pivot
		end
	end
end

local function getPose(name: string, limb: string, time: number, sinceNoticed: number, isMoving: boolean): CFrame
	if isMoving and name == "Queue" then
		-- A Fila: pernas em passadas longas, cada cabeça para um lado e os braços tateando à frente.
		if limb:find("Head") then
			return CFrame.Angles(math.sin(time * 7) * 0.25, math.sin(time * 5) * 0.4, math.sin(time * 31) * 0.1)
		elseif limb:find("Leg") then
			return CFrame.Angles(math.sin(time * 11) * 0.7 * (if limb:find("Left") then 1 else -1), 0, 0)
		elseif limb:find("Arm") then
			return CFrame.Angles(0.5 + math.sin(time * 13) * 0.45, 0, 0)
		end
		return CFrame.Angles(math.sin(time * 11) * 0.06, 0, math.sin(time * 5.5) * 0.09)
	elseif isMoving and name ~= "Crawler" then
		-- Avanço: braços abertos e erguidos, rosto voltado para a pessoa.
		if limb == "Head" then
			return CFrame.Angles(0.1, 0, math.sin(time * 50) * 0.12)
		elseif limb:find("Leg") then
			return CFrame.new()
		elseif limb ~= "Body" then
			return CFrame.Angles(1.35 + math.sin(time * 40) * 0.1, 0, 0)
		end
		return CFrame.Angles(-0.12, 0, 0)
	elseif isMoving then
		-- Patas alternadas, rápidas.
		local swing = math.sin(time * 22) * (if limb:find("Arm") then 0.55 else 0.08)
		return CFrame.Angles(swing, math.cos(time * 22) * 0.2, 0)
	end
	local breath = math.sin(time * 1.1) * 0.025
	-- Um tremor curto de vez em quando.
	local twitch = if math.sin(time * 0.9) > 0.96 then math.sin(time * 55) * 0.09 else 0
	if limb:find("Head") then
		local turned = math.clamp(sinceNoticed / 1.4, 0, 1)
		local turn = math.rad(HEAD_TURN[name] or 0) * turned * turned
		return CFrame.Angles(breath * 2, turn, math.sin(time * 0.6) * 0.06 + twitch + turned * 0.3)
	elseif limb == "Body" then
		return CFrame.Angles(breath, 0, 0)
	end
	local reach = if sinceNoticed > 0 then math.min(sinceNoticed * 0.35, 0.7) else 0
	return CFrame.Angles(breath * 3 + twitch + reach, 0, breath * 2)
end

-- Quão rápido vai de onde está até MoveTo.
local function getMoveSpeed(model: Model, creature: Creature): number
	local target = model:GetAttribute("MoveTo") :: CFrame
	local seconds = math.max(model:GetAttribute("MoveSeconds") :: number, 0.05)
	local isOver = workspace:GetServerTimeNow() > (model:GetAttribute("MoveStartedAt") :: number) + seconds
	return if isOver then 0 else (target.Position - creature.Root.Position).Magnitude / seconds
end

local SMOOTHING = 14
local RIG_RANGE = 150 -- mais longe que isto, os ossos ficam parados
local STRIDE_PER_STUD = 0.75 -- radianos da passada por stud andado
local LEAN = { Chase = 0.3, Return = 0.12, Search = 0.1 } :: { [string]: number }

-- Aproxima o que se vê da raiz do servidor e mede a velocidade para as pernas.
local function advance(gait: Gait, root: BasePart, dt: number, isQuiet: boolean): CFrame
	local before = gait.Shown.Position
	gait.Shown = gait.Shown:Lerp(root.CFrame, 1 - math.exp(-SMOOTHING * dt))
	local moved = (gait.Shown.Position - before).Magnitude
	if moved > 12 then
		gait.Shown = root.CFrame -- apareceu em outro lugar: não desliza até lá
		moved = 0
	end
	gait.Speed += (moved / math.max(dt, 0.001) - gait.Speed) * math.min(1, dt * 10)
	local stride = gait.Stride + moved * STRIDE_PER_STUD
	-- Cada meia volta é um pé no chão. O Vigia desliza, sem som.
	if not isQuiet and math.floor(stride / math.pi) > math.floor(gait.Stride / math.pi) then
		AudioController.play("HunterStep", gait.Shown.Position)
	end
	gait.Stride = stride
	return gait.Shown
end

local function getWalkPose(name: string, limb: string, gait: Gait, state: string, time: number): CFrame
	local effort = math.clamp(gait.Speed / HuntConfig.Speed.Chase, 0, 1)
	local side = if limb:find("Left") then 1 else -1
	local swing = math.sin(gait.Stride) * side
	local lean = -(LEAN[state] or 0) * effort
	if limb:find("Leg") then
		return CFrame.Angles(swing * (0.25 + effort * 0.6) * math.min(1, gait.Speed), 0, 0)
	elseif limb:find("Arm") then
		-- Perseguindo, os braços se estendem para a frente.
		local reach = if state == "Chase" then 1.25 + math.sin(time * 17) * 0.08 else 0.05
		return CFrame.Angles(reach - swing * 0.35 * math.min(1, gait.Speed) + lean, 0, 0)
	elseif limb == "Head" and name == "Impostor" then
		-- Sempre reta e para a frente: ele imita gente, e só treme.
		return CFrame.Angles(-lean * 0.8, 0, if state == "Detect" then math.sin(time * 45) * 0.06 else 0)
	elseif limb == "Head" then
		if state == "Detect" then
			-- A cabeça tomba de lado, aos trancos.
			return CFrame.Angles(0, 0, 0.75 + math.sin(time * 45) * 0.05)
		end
		local scan = if state == "Search" or state == "Idle" then math.sin(time * 2.6) * 0.8 else 0
		return CFrame.Angles(-lean * 0.6, scan, math.sin(time * 1.3) * 0.12)
	end
	return CFrame.Angles(lean, 0, math.sin(gait.Stride) * 0.04)
end

local lastUpdate = os.clock()
local function update()
	local now = os.clock()
	local dt = now - lastUpdate
	lastUpdate = now
	for model, creature in creatures do
		if not model.Parent then
			creatures[model] = nil
			continue
		end
		if model:GetAttribute("Noticed") and not creature.NoticedAt then
			creature.NoticedAt = now
		end
		local isMoving = model:GetAttribute("MoveTo") ~= nil
		if isMoving and not creature.IsFaceLit and model:GetAttribute("FaceHeight") then
			lightFace(creature)
		end
		local gait = creature.Gait
		local root = if gait and not isMoving then advance(gait, creature.Root, dt, model.Name == "Watcher") else getRoot(model, creature)
		if gait and isMoving then
			gait.Shown = creature.Root.CFrame
		end
		local rig = creature.Rig
		if rig and gait then
			local isNear = (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < RIG_RANGE
			if isNear then
				CreatureRig.update(rig, if isMoving then getMoveSpeed(model, creature) else gait.Speed, dt, now - (creature.NoticedAt or now))
			end
			for _, limb in creature.Limbs do
				limb.Model:PivotTo(root * limb.Offset)
				if limb.Model.Name == "Head" then
					CreatureRig.followHead(rig, limb.Model)
				end
			end
			if creature.Spider then
				SpiderLegs.update(creature.Spider, root, dt)
			end
			continue
		end
		local sinceNoticed = now - (creature.NoticedAt or now)
		for _, limb in creature.Limbs do
			local pose = if gait and not isMoving
				then getWalkPose(model.Name, limb.Model.Name, gait, tostring(model:GetAttribute("State")), now)
				else getPose(model.Name, limb.Model.Name, now + limb.Phase, sinceNoticed, isMoving)
			limb.Model:PivotTo(root * limb.Offset * pose)
		end
	end
end

function CreatureController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.Creature):Connect(bind)
	for _, instance in CollectionService:GetTagged(Tags.Creature) do
		bind(instance)
	end
	RunService.PreRender:Connect(update)
end

return CreatureController
