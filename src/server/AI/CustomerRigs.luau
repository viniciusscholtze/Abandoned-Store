--!strict
-- Corpos dos clientes, criados uma vez e reutilizados durante a sessão.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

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
local random = Random.new()
local created = 0

local function pick(colors: { string }): Color3
	return Color3.fromHex(colors[random:NextInteger(1, #colors)])
end

local function createDescription(): HumanoidDescription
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

local function create(): Model
	local model = Players:CreateHumanoidModelFromDescriptionAsync(createDescription(), Enum.HumanoidRigType.R15)
	created += 1
	model.Name = `Customer_{created}`
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy() -- o script Animate só serve para personagens de jogadores
		elseif descendant:IsA("BasePart") then
			descendant.CollisionGroup = CollisionGroups.Customers
			descendant.CanTouch = false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = CustomerConfig.WalkSpeed
	for _, state in DISABLED_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	return model
end

-- Esconde ou devolve o rosto, que é a textura da cabeça.
function CustomerRigs.setFaceless(rig: Model, isFaceless: boolean)
	local head = rig:FindFirstChild("Head")
	if not (head and head:IsA("MeshPart")) then
		return
	end
	local face = head:GetAttribute("FaceTexture") or head.TextureID
	head:SetAttribute("FaceTexture", face)
	head.TextureID = if isFaceless then "" else face :: string
	rig:SetAttribute("Faceless", isFaceless)
end

-- Coloca um corpo no mapa. Pode ceder a execução e falhar na primeira criação.
function CustomerRigs.acquire(parent: Instance, position: Vector3): Model
	local model = table.remove(available)
	local isNew = model == nil
	local rig = model or create()
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	rig:PivotTo(CFrame.new(position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)))
	rig.Parent = parent
	root:SetNetworkOwner(nil)
	if isNew then
		animate(humanoid) -- o Animator precisa estar no Workspace
	end
	return rig
end

function CustomerRigs.release(rig: Model)
	rig.Parent = nil
	table.insert(available, rig)
end

return CustomerRigs
