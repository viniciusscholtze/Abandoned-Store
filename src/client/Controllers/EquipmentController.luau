--!strict
--[[
	Equipamentos na tela e na mão: os botões de uso (que no PC mostram a tecla), a bateria e a luz
	das lanternas de todos. Perto de uma criatura a luz falha.
]]
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Equipment = require(ReplicatedStorage.Configs.Equipment)
local Tags = require(ReplicatedStorage.Configs.Tags)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)
local AudioController = require(script.Parent.AudioController)

local EquipmentController = {}

local FAILURE_RANGE = 26
local BRIGHTNESS = 2.6

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local random = Random.new()
local lamps: { [Player]: BasePart } = {}

local function use(itemId: string)
	if localPlayer:GetAttribute("Own" .. itemId) then
		ReplicatedStorage.Remotes.EquipmentRequest:FireServer(itemId)
	end
end

local function createLamp(): BasePart
	local part = Instance.new("Part")
	part.Name = "FlashlightBeam"
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	local light = Instance.new("SpotLight")
	light.Angle, light.Range, light.Brightness = 62, 52, BRIGHTNESS
	light.Color = Color3.fromRGB(255, 240, 208)
	light.Shadows = true
	light.Parent = part
	part.Parent = workspace
	return part
end

-- Quão perto está a criatura mais próxima, de 0 (longe) a 1.
local function getInterference(position: Vector3): number
	local nearest = math.huge
	for _, creature in CollectionService:GetTagged(Tags.Creature) do
		local root = creature:IsDescendantOf(workspace) and (creature :: Model).PrimaryPart
		if root and not creature:GetAttribute("CameraOnly") then
			nearest = math.min(nearest, (root.Position - position).Magnitude)
		end
	end
	return math.clamp(1 - nearest / FAILURE_RANGE, 0, 1)
end

local function updateLamps()
	for _, player in Players:GetPlayers() do
		local isOn = player:GetAttribute("FlashlightOn") == true
		local head = player.Character and player.Character:FindFirstChild("Head")
		local lamp = lamps[player]
		if not (isOn and head and head:IsA("BasePart")) then
			if lamp then
				lamp:Destroy()
				lamps[player] = nil
			end
			continue
		end
		if not lamp then
			lamp = createLamp()
			lamps[player] = lamp
		end
		local source = if player == localPlayer then workspace.CurrentCamera.CFrame else head.CFrame
		lamp.CFrame = source * CFrame.new(0.5, -0.5, -0.4)
		local interference = getInterference(lamp.Position)
		local isFailing = interference > 0.1 and random:NextNumber() < interference * 0.3
		local light = lamp:FindFirstChildOfClass("SpotLight") :: SpotLight
		light.Brightness = if isFailing then BRIGHTNESS * 0.15 else BRIGHTNESS
	end
end

local function createBar()
	local bar = Create("Frame", {
		Name = "Equipment",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = playerGui:WaitForChild("MainHUD"),
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	ScreenScale.attach(bar)
	-- Acima dos botões do canto; no toque, acima do de correr.
	local function place()
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		bar.Position = if isTouch then UDim2.new(1, -24, 1, -294) else UDim2.new(1, -16, 1, -54)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place)
	place()

	for itemId, item in Equipment.Items do
		local key = item.Key
		if not key then
			continue
		end
		local battery = Create("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 4),
			BackgroundColor3 = Theme.Done,
			BorderSizePixel = 0,
			Visible = itemId == "Flashlight",
		})
		local button = Create("TextButton", {
			Name = itemId,
			LayoutOrder = item.Order,
			Size = UDim2.fromOffset(132, 40),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.3,
			FontFace = Theme.Bold,
			TextSize = 15,
			TextColor3 = Theme.Light,
			ClipsDescendants = true,
			Parent = bar,
		}, { Create("UICorner", { CornerRadius = Theme.Corner }), battery })
		button.Activated:Connect(function()
			use(itemId)
		end)
		local function update()
			button.Visible = localPlayer:GetAttribute("Own" .. itemId) == true
			local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
			button.Text = if isTouch then item.Name else `{item.Name} [{key.Name}]`
			local isSpent = itemId == "Decoy" and localPlayer:GetAttribute("DecoyUsed") == true
			local isOn = itemId == "Flashlight" and localPlayer:GetAttribute("FlashlightOn") == true
			button.TextColor3 = if isSpent then Theme.PaperMuted elseif isOn then Theme.Done else Theme.Light
			battery.Size = UDim2.new((localPlayer:GetAttribute("Battery") or 1) :: number, 0, 0, 4)
		end
		for _, name in { "Own" .. itemId, "DecoyUsed", "FlashlightOn", "Battery" } do
			localPlayer:GetAttributeChangedSignal(name):Connect(update)
		end
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
		update()
		ContextActionService:BindAction("AbandonedStoreUse" .. itemId, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin then
				use(itemId)
			end
			return Enum.ContextActionResult.Pass
		end, false, key, item.Button :: Enum.KeyCode)
	end
end

function EquipmentController.Start()
	createBar()
	localPlayer:GetAttributeChangedSignal("FlashlightOn"):Connect(function()
		AudioController.play("LightSwitch", workspace.CurrentCamera.CFrame.Position)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		if lamps[player] then
			lamps[player]:Destroy()
			lamps[player] = nil
		end
	end)
	RunService.PreRender:Connect(updateLamps)
end

return EquipmentController
