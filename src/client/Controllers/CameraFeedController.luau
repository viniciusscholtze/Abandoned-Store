--!strict
--[[
	A tela das câmeras de segurança: a visão deste jogador passa para um ponto do mapa, com imagem de
	monitor antigo. Esquerda e direita trocam de câmera; qualquer outra tecla de andar sai.
	As criaturas com ViewerId só aparecem aqui (ver Horror/CameraFeed). Já os clientes que não são gente
	(atributo Tell, ver ImpostorConfig) não aparecem na imagem.
]]
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Format = require(ReplicatedStorage.Modules.Format)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)
local AudioController = require(script.Parent.AudioController)

local CameraFeedController = {}

local ACTION = "AbandonedStoreCameras"
local PRIORITY = Enum.ContextActionPriority.High.Value + 10
local PREVIOUS = { Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft, Enum.KeyCode.ButtonL1 }
local NEXT = { Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonR1 }
local LEAVE = { Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX }
local SWEEP, SWEEP_SPEED = math.rad(14), 0.35

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

local screen: ScreenGui
local nameLabel: TextLabel
local clockLabel: TextLabel
local noise: Frame
local grading: ColorCorrectionEffect
local current = 0 -- 0: fora das câmeras
-- O painel da noite e as tarefas cobririam a imagem, e o relógio dela.
local HIDDEN_SCREENS = { "MainHUD", "TaskUI" }
-- Clientes escondidos enquanto alguém assiste.
local hidden: { [Instance]: boolean } = {}

local function getSpots(): { BasePart }
	local spots: { BasePart } = {}
	for _, spot in CollectionService:GetTagged(Tags.CameraSpot) do
		if spot:IsA("BasePart") then
			table.insert(spots, spot)
		end
	end
	table.sort(spots, function(a: BasePart, b: BasePart)
		return (a:GetAttribute("Order") :: number) < (b:GetAttribute("Order") :: number)
	end)
	return spots
end

function CameraFeedController.IsOpen(): boolean
	return current > 0
end

-- O número da câmera na tela; 0 fora do painel.
function CameraFeedController.GetCurrent(): number
	return current
end

-- Chuvisco rápido por cima da imagem.
function CameraFeedController.Static(seconds: number)
	if current == 0 then
		return
	end
	noise.BackgroundTransparency = 0.05
	task.delay(seconds, function()
		noise.BackgroundTransparency = 0.93
	end)
end

local function show(index: number)
	local spots = getSpots()
	if #spots == 0 then
		return
	end
	current = (index - 1) % #spots + 1
	nameLabel.Text = Text.get("camera.name", { number = current, place = Text.get("camera." .. spots[current].Name) })
	AudioController.play("Keypad")
	CameraFeedController.Static(0.16)
	ReplicatedStorage.Remotes.CameraRequest:FireServer(current)
end

local function setHud(isVisible: boolean)
	for _, name in HIDDEN_SCREENS do
		local hud = playerGui:FindFirstChild(name)
		if hud and hud:IsA("ScreenGui") then
			hud.Enabled = isVisible
		end
	end
end

local function leave()
	if current == 0 then
		return
	end
	current = 0
	ReplicatedStorage.Remotes.CameraRequest:FireServer(0)
	screen.Enabled = false
	grading.Enabled = false
	setHud(true)
	ContextActionService:UnbindAction(ACTION)
	ProximityPromptService.Enabled = true
	UserInputService.MouseIconEnabled = false
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function open()
	screen.Enabled = true
	grading.Enabled = true
	setHud(false)
	ProximityPromptService.Enabled = false
	UserInputService.MouseIconEnabled = true
	local keys = {}
	for _, list in { PREVIOUS, NEXT, LEAVE } do
		table.move(list, 1, #list, #keys + 1, keys)
	end
	ContextActionService:BindActionAtPriority(ACTION, function(_, inputState: Enum.UserInputState, input: InputObject)
		if inputState == Enum.UserInputState.Begin then
			if table.find(PREVIOUS, input.KeyCode) then
				show(current - 1)
			elseif table.find(NEXT, input.KeyCode) then
				show(current + 1)
			else
				leave()
			end
		end
		return Enum.ContextActionResult.Sink
	end, false, PRIORITY, table.unpack(keys))
	show(1)
end

local function createScreen()
	local function text(anchor: Vector2, position: UDim2, size: number): TextLabel
		return Create("TextLabel", {
			AnchorPoint = anchor,
			Position = position,
			Size = UDim2.fromOffset(420, 34),
			BackgroundTransparency = 1,
			FontFace = Theme.Document,
			TextSize = size,
			TextColor3 = Theme.Light,
			TextXAlignment = if anchor.X == 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			Text = "",
		})
	end
	nameLabel = text(Vector2.new(0, 0), UDim2.fromOffset(28, 64), 24)
	clockLabel = text(Vector2.new(1, 0), UDim2.new(1, -28, 0, 64), 24)
	noise = Create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(150, 160, 150),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
	})
	screen = playerGui:WaitForChild("CameraUI") :: ScreenGui
	noise.Parent, nameLabel.Parent, clockLabel.Parent = screen, screen, screen
	-- Linhas de varredura.
	for index = 0, 39 do
		Create("Frame", {
			Position = UDim2.fromScale(0, index / 40),
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = Color3.new(),
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
			Parent = screen,
		})
	end
	local bar = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -28),
		Size = UDim2.fromOffset(440, 48),
		BackgroundTransparency = 1,
		Parent = screen,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	ScreenScale.attach(bar)
	local function button(order: number, label: string, width: number, onActivated: () -> ())
		Create("TextButton", {
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, 46),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.2,
			FontFace = Theme.Bold,
			TextSize = 20,
			TextColor3 = Theme.Light,
			Text = label,
			Modal = true, -- libera o mouse, travado pela primeira pessoa
			Parent = bar,
		}, { Create("UICorner", { CornerRadius = Theme.Corner }) }).Activated:Connect(onActivated)
	end
	button(1, "<", 70, function()
		show(current - 1)
	end)
	button(2, Text.get("screen.close"), 150, leave)
	button(3, ">", 70, function()
		show(current + 1)
	end)
	grading = Create("ColorCorrectionEffect", {
		Name = "CameraFeed",
		Saturation = -0.85,
		Contrast = 0.25,
		Brightness = 0.06,
		TintColor = Color3.fromRGB(196, 232, 200),
		Enabled = false,
		Parent = Lighting,
	})
end

local function setVisible(customer: Instance, isVisible: boolean)
	for _, item in customer:GetDescendants() do
		-- O rosto é um adesivo, e não some com a cabeça.
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = if isVisible then 0 else 1
		end
	end
end

local function updateCustomers()
	for customer in hidden do
		if current == 0 or not customer.Parent or not customer:GetAttribute("Tell") then
			hidden[customer] = nil
			setVisible(customer, true)
		end
	end
	local folder = workspace:FindFirstChild("Customers")
	if current == 0 or not folder then
		return
	end
	for _, customer in folder:GetChildren() do
		if customer:GetAttribute("Tell") then
			hidden[customer] = true
			setVisible(customer, false)
		end
	end
end

local function update()
	updateCustomers()
	-- Quem não está assistindo, ou não é o espectador, não vê quem só existe na câmera.
	for _, creature in CollectionService:GetTagged(Tags.Creature) do
		if creature:GetAttribute("CameraOnly") then
			local isVisible = current > 0 and creature:GetAttribute("ViewerId") == localPlayer.UserId
			for _, part in creature:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = if isVisible then 0 else 1
				end
			end
		end
	end
	if current == 0 then
		return
	end
	local spot = getSpots()[current]
	local isGone = localPlayer:GetAttribute("State") ~= "Active" or sessionState:GetAttribute("Power") == false
	if not spot or isGone then
		leave()
		return
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 78
	camera.CFrame = CFrame.new(spot.Position)
		* CFrame.Angles(0, math.sin(os.clock() * SWEEP_SPEED) * SWEEP, 0)
		* spot.CFrame.Rotation
	clockLabel.Text = `REC  {Format.clock((sessionState:GetAttribute("ClockMinutes") or 0) :: number)}`
end

function CameraFeedController.Start()
	createScreen()
	ReplicatedStorage.Remotes.OpenCameras.OnClientEvent:Connect(open)
	RunService:BindToRenderStep("AbandonedStoreCameraFeed", Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraFeedController
