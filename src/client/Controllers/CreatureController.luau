--!strict
--[[
	Anima as criaturas. O servidor só põe a raiz no lugar; cada cliente calcula os membros em
	relação a ela: respiração lenta, tremores curtos e, quando notada (atributo Noticed), a
	cabeça se vira. Com MoveTo, a raiz inteira se desloca (ver Horror/Visitors).
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Tags = require(ReplicatedStorage.Configs.Tags)

local CreatureController = {}

type Limb = { Model: Model, Offset: CFrame, Phase: number }
type Creature = { Root: BasePart, Limbs: { Limb }, NoticedAt: number?, IsFaceLit: boolean? }

local creatures: { [Model]: Creature } = {}

-- Quanto a cabeça gira ao notar alguém, em graus. O repositor está de costas.
local HEAD_TURN = { Stocker = 165, Manager = 0, Watcher = 0 } :: { [string]: number }

-- Altura do rosto de quem avança. No avanço ele desce até os olhos do jogador; sem isso, de
-- perto só se veria o peito.
local FACE_HEIGHT = { Manager = 11.6, Watcher = 9.2, Stocker = 8 } :: { [string]: number }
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
	for index, child in model:GetChildren() do
		if child:IsA("Model") then
			table.insert(limbs, {
				Model = child,
				Offset = root.CFrame:ToObjectSpace(child:GetPivot()),
				Phase = index * 1.7,
			})
		end
	end
	creatures[model] = { Root = root, Limbs = limbs, NoticedAt = nil }
end

local function getRoot(model: Model, creature: Creature): CFrame
	local target = model:GetAttribute("MoveTo")
	if typeof(target) ~= "CFrame" then
		return creature.Root.CFrame
	end
	local elapsed = workspace:GetServerTimeNow() - (model:GetAttribute("MoveStartedAt") :: number)
	local progress = math.clamp(elapsed / (model:GetAttribute("MoveSeconds") :: number), 0, 1)
	local stoop = math.max(0, (FACE_HEIGHT[model.Name] or 0) - EYE_HEIGHT) * math.min(1, progress * 1.5)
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
	if isMoving and name ~= "Crawler" then
		-- Avanço: braços abertos e erguidos, rosto voltado para a pessoa.
		if limb == "Head" then
			return CFrame.Angles(0.1, 0, math.sin(time * 50) * 0.12)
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
	if limb == "Head" then
		local turned = math.clamp(sinceNoticed / 1.4, 0, 1)
		local turn = math.rad(HEAD_TURN[name] or 0) * turned * turned
		return CFrame.Angles(breath * 2, turn, math.sin(time * 0.6) * 0.06 + twitch + turned * 0.3)
	elseif limb == "Body" then
		return CFrame.Angles(breath, 0, 0)
	end
	local reach = if sinceNoticed > 0 then math.min(sinceNoticed * 0.35, 0.7) else 0
	return CFrame.Angles(breath * 3 + twitch + reach, 0, breath * 2)
end

local function update()
	local now = os.clock()
	for model, creature in creatures do
		if not model.Parent then
			creatures[model] = nil
			continue
		end
		if model:GetAttribute("Noticed") and not creature.NoticedAt then
			creature.NoticedAt = now
		end
		local isMoving = model:GetAttribute("MoveTo") ~= nil
		if isMoving and not creature.IsFaceLit and FACE_HEIGHT[model.Name] then
			lightFace(creature)
		end
		local root = getRoot(model, creature)
		local sinceNoticed = now - (creature.NoticedAt or now)
		for _, limb in creature.Limbs do
			local pose = getPose(model.Name, limb.Model.Name, now + limb.Phase, sinceNoticed, isMoving)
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
