--!strict
-- Anima as folhas das portas quando o servidor muda o atributo "Open".
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)

local DoorController = {}

local SWING = TweenInfo.new(InteractionConfig.DoorSwingDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local connections: { [Instance]: RBXScriptConnection } = {}

-- Sem colisão durante o giro, para a folha não empurrar quem está no vão.
local function setCollision(leaves: { Model }, canCollide: boolean)
	for _, leaf in leaves do
		for _, part in leaf:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "Hinge" then
				part.CanCollide = canCollide
			end
		end
	end
end

local function swing(door: Instance)
	local isOpen = door:GetAttribute("Open") == true
	local leaves = DoorMotion.getLeaves(door)
	local openness = Instance.new("NumberValue")
	openness.Value = if isOpen then 0 else 1
	openness.Changed:Connect(function(value: number)
		for _, leaf in leaves do
			DoorMotion.pose(leaf, value)
		end
	end)

	setCollision(leaves, false)
	local tween = TweenService:Create(openness, SWING, { Value = if isOpen then 1 else 0 })
	tween.Completed:Once(function()
		setCollision(leaves, true)
		openness:Destroy()
	end)
	tween:Play()
end

local function onAdded(door: Instance)
	connections[door] = door:GetAttributeChangedSignal("Open"):Connect(function()
		swing(door)
	end)
end

local function onRemoved(door: Instance)
	local connection = connections[door]
	if connection then
		connections[door] = nil
		connection:Disconnect()
	end
end

function DoorController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.Door):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.Door):Connect(onRemoved)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		onAdded(door)
	end
end

return DoorController
