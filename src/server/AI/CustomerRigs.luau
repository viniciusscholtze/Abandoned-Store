--!strict
--[[
	Corpos dos clientes, criados a partir de Configs/CustomerBodies e reutilizados na sessão.
	De vez em quando vem uma visita rara, com um corpo só dela, desfeito quando vai embora.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerBodies = require(ReplicatedStorage.Configs.CustomerBodies)
local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local CollisionGroups = require(ServerScriptService.GameManager.CollisionGroups)

local CustomerRigs = {}

-- Pacote Rthro do próprio Roblox, feito para corpos de proporção humana.
local IDLE_ANIMATION = "rbxassetid://2510197257"
local WALK_ANIMATION = "rbxassetid://2510202577"
local WALK_ANIMATION_SPEED = 9 -- velocidade em que os passos combinam com o chão

local DISABLED_STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.Jumping,
}
local BODY_COLORS = { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }

local available: { Model } = {}
local random = Random.new()
local created = 0
local poolCount = 0
-- Percorre a lista embaralhada, para os primeiros clientes não se repetirem.
local queue: { number } = {}

local function nextPerson(): number
	if #queue == 0 then
		queue = table.clone(CustomerBodies.People)
		random:Shuffle(queue)
	end
	return table.remove(queue) :: number
end

local function createDescription(outfitId: number, isRare: boolean): HumanoidDescription
	local ok, result = pcall(Players.GetHumanoidDescriptionFromOutfitIdAsync, Players, outfitId)
	if not ok then
		warn(`[CustomerRigs] Corpo {outfitId} indisponível, usando o padrão: {result}`)
	end
	local description: HumanoidDescription = if ok then result else Instance.new("HumanoidDescription")
	if not isRare then
		-- Vale para a pele; a roupa já vem pintada no corpo.
		local skin = Color3.fromHex(CustomerConfig.SkinColors[random:NextInteger(1, #CustomerConfig.SkinColors)])
		for _, name in BODY_COLORS do
			(description :: any)[name] = skin
		end
		local variation = CustomerBodies.HeightVariation
		description.HeightScale *= random:NextNumber(1 - variation, 1 + variation)
	end
	return description
end

local function animate(humanoid: Humanoid)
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
	humanoid.Running:Connect(function(speed: number)
		if speed > 0.5 then
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
			walk:AdjustSpeed(speed / WALK_ANIMATION_SPEED)
		else
			walk:Stop(0.2)
		end
	end)
end

local function create(outfitId: number, isRare: boolean): Model
	local description = createDescription(outfitId, isRare)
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

local function take(isRare: boolean): (Model, boolean)
	if isRare then
		local skins = CustomerBodies.Skins
		return create(skins[random:NextInteger(1, #skins)], true), true
	elseif #available > 0 and (poolCount >= CustomerBodies.PoolSize or random:NextNumber() < 0.5) then
		return table.remove(available, random:NextInteger(1, #available)) :: Model, false
	end
	poolCount += 1
	return create(nextPerson(), false), true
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
		animate(humanoid) -- o Animator precisa estar no Workspace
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
		local ok, rig = pcall(create, nextPerson(), false)
		if ok then
			table.insert(available, rig)
		else
			poolCount -= 1
		end
	end
end

return CustomerRigs
