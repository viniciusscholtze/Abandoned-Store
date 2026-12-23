--!strict
--[[
	Corpos dos clientes: o personagem padrão do Roblox, com pele, camisa e calça sorteadas (ver
	CustomerConfig), reutilizado na sessão. De vez em quando vem uma visita rara, com uma fantasia do
	catálogo (ver CustomerBodies), desfeita quando vai embora.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerBodies = require(ReplicatedStorage.Configs.CustomerBodies)
local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local CollisionGroups = require(ServerScriptService.GameManager.CollisionGroups)

local CustomerRigs = {}

-- Animações padrão do próprio Roblox para R15.
local IDLE_ANIMATION = "rbxassetid://507766388"
local WALK_ANIMATION = "rbxassetid://507777826"
local WALK_ANIMATION_SPEED = 8 -- velocidade em que os passos combinam com o chão

local DISABLED_STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.Jumping,
}

local available: { Model } = {}
local tracks: { [Model]: { Idle: AnimationTrack, Walk: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
local random = Random.new()
local created = 0
local poolCount = 0

local function pick(colors: { string }): Color3
	return Color3.fromHex(colors[random:NextInteger(1, #colors)])
end

-- O corpo padrão, com as cores sorteadas.
local function createPerson(): HumanoidDescription
	local skin, shirt, pants =
		pick(CustomerConfig.SkinColors), pick(CustomerConfig.ShirtColors), pick(CustomerConfig.PantsColors)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = skin
	description.TorsoColor = shirt
	description.LeftArmColor = shirt
	description.RightArmColor = shirt
	description.LeftLegColor = pants
	description.RightLegColor = pants
	description.HeightScale = random:NextNumber(0.94, 1.06)
	description.WidthScale = random:NextNumber(0.85, 1)
	description.DepthScale = description.WidthScale
	return description
end

-- Uma fantasia do catálogo; se não carregar, vem uma pessoa comum.
local function createDescription(outfitId: number?): HumanoidDescription
	if not outfitId then
		return createPerson()
	end
	local ok, result = pcall(Players.GetHumanoidDescriptionFromOutfitIdAsync, Players, outfitId)
	if not ok then
		warn(`[CustomerRigs] Visual {outfitId} indisponível, usando o padrão: {result}`)
	end
	return if ok then result else createPerson()
end

local function isGliding(model: Instance): boolean
	return string.find(tostring(model:GetAttribute("Tell")), "Glide") ~= nil
end

local function animate(model: Model, humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local function load(id: string): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = (animator :: Animator):LoadAnimation(animation)
		track.Looped = true
		return track
	end
	local idle, walk = load(IDLE_ANIMATION), load(WALK_ANIMATION)
	idle.Priority = Enum.AnimationPriority.Idle
	walk.Priority = Enum.AnimationPriority.Movement
	idle:Play()
	tracks[model] = { Idle = idle, Walk = walk }
	humanoid.Running:Connect(function(speed: number)
		if speed > 0.5 and not isGliding(model) then
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
			walk:AdjustSpeed(speed / WALK_ANIMATION_SPEED)
		else
			walk:Stop(0.2)
		end
	end)
end

-- outfitId: a fantasia de uma visita rara; sem ele, uma pessoa comum.
local function create(outfitId: number?): Model
	local isRare = outfitId ~= nil
	local description = createDescription(outfitId)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	created += 1
	model.Name = `Customer_{created}`
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy() -- o script Animate só serve para personagens de jogadores
		elseif descendant:IsA("BasePart") then
			descendant.CollisionGroup = CollisionGroups.Customers
			descendant.CanTouch = false
			-- Eram 4 em cada 5 triângulos de sombra da cena, e quase não se viam (ver tests/ingame/Perf).
			descendant.CastShadow = false
		end
	end
	model:SetAttribute("Rare", isRare)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = CustomerConfig.WalkSpeed
	for _, state in DISABLED_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	return model
end

-- Põe ou tira uma pele lisa por cima do rosto.
function CustomerRigs.setFaceless(rig: Model, isFaceless: boolean)
	local head = rig:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	local blank = head:FindFirstChild("BlankFace")
	if blank and not isFaceless then
		blank:Destroy()
	elseif isFaceless and not blank then
		local skin = Instance.new("Part")
		skin.Name = "BlankFace"
		skin.Size = head.Size * Vector3.new(1.04, 1, 1.06)
		skin.Color = head.Color
		skin.Material = Enum.Material.SmoothPlastic
		skin.CanCollide, skin.CanTouch, skin.CanQuery, skin.Massless = false, false, false, true
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = skin
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = head, skin, CFrame.new(0, 0, -head.Size.Z * 0.03)
		weld.Parent = skin
		skin.Parent = head
	end
	rig:SetAttribute("Faceless", isFaceless)
end

-- Os sinais de quem não é gente (ver ImpostorConfig), separados por vírgula; nil para uma pessoa. O
-- que é de imagem e som fica com o CustomerPresenceController de cada cliente do jogo.
function CustomerRigs.setTells(rig: Model, tells: string?)
	rig:SetAttribute("Tell", tells)
	local pair = tracks[rig]
	if not pair then
		return
	elseif isGliding(rig) then
		pair.Idle:Stop(0)
		pair.Walk:Stop(0)
	elseif not pair.Idle.IsPlaying then
		pair.Idle:Play()
	end
end

local function take(isRare: boolean): (Model, boolean)
	if isRare then
		local skins = CustomerBodies.Skins
		return create(skins[random:NextInteger(1, #skins)]), true
	elseif #available > 0 and (poolCount >= CustomerBodies.PoolSize or random:NextNumber() < 0.5) then
		return table.remove(available, random:NextInteger(1, #available)) :: Model, false
	end
	poolCount += 1
	return create(), true
end

-- ScaleTo nem sempre leva junto a altura do quadril, e o corpo afundaria no chão.
local function setScale(rig: Model, humanoid: Humanoid, scale: number)
	local current = rig:GetScale()
	if math.abs(current - scale) < 0.001 then
		return
	end
	local hip = humanoid.HipHeight * scale / current
	rig:ScaleTo(scale)
	humanoid.HipHeight = hip
end

-- Coloca um corpo no mapa. Pode ceder a execução e falhar na primeira criação. Com scale, é sempre
-- uma pessoa comum, mais alta.
function CustomerRigs.acquire(parent: Instance, position: Vector3, scale: number?): Model
	local rig, isNew = take(scale == nil and random:NextNumber() < CustomerBodies.SkinChance)
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	setScale(rig, humanoid, scale or 1)
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	rig:PivotTo(CFrame.new(position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)))
	rig.Parent = parent
	root:SetNetworkOwner(nil)
	if isNew or not rig:GetAttribute("Animated") then
		rig:SetAttribute("Animated", true)
		animate(rig, humanoid) -- o Animator precisa estar no Workspace
	end
	return rig
end

function CustomerRigs.release(rig: Model)
	if rig:GetAttribute("Rare") then
		rig:Destroy()
	else
		rig.Parent = nil
		table.insert(available, rig)
	end
end

-- Deixa alguns corpos prontos, para os primeiros clientes não demorarem.
function CustomerRigs.warm()
	for _ = 1, CustomerBodies.Warm do
		poolCount += 1
		local ok, rig = pcall(create, nil)
		if ok then
			table.insert(available, rig)
		else
			poolCount -= 1
		end
	end
end

return CustomerRigs
