--!strict
--[[
	Apresentação dos ProximityPrompts (Style = Custom). O Roblox escolhe qual mostrar e
	trata tecla e controle; aqui ficam o visual e o acionamento por toque.
	Quem executa a interação é sempre o servidor (InteractionService).
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local InteractionController = {}

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- O principal e o de uma segunda ação no mesmo lugar (atributo IsSecondary), lado a lado.
type Slot = {
	Panel: TextButton,
	Key: TextLabel,
	Action: TextLabel,
	Object: TextLabel,
	Prompt: ProximityPrompt?,
	Connections: { RBXScriptConnection },
}
local main: Slot
local secondary: Slot

-- Progresso de uma interação em que é preciso segurar a tecla.
local holdBar: Frame
local holdFill: Frame

local hiddenUntil = 0

local function getKeyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return Text.get("interaction.touch")
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	local name = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if name ~= "" then name else prompt.KeyboardKeyCode.Name
end

local function createSlot(parent: Instance, order: number): Slot
	local keyLabel = Create("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(34, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Paper,
		FontFace = Theme.Bold,
		TextSize = 20,
		TextColor3 = Theme.Ink,
		Text = "",
	}, {
		Create("UICorner", { CornerRadius = Theme.Corner }),
		Create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	local function createLine(order: number, font: Font, size: number, color: Color3): TextLabel
		return Create("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, size + 2),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
		})
	end
	local actionLabel = createLine(1, Theme.Bold, 21, Theme.Light)
	local objectLabel = createLine(2, Theme.Regular, 16, Theme.LightMuted)

	local panel = Create("TextButton", {
		Name = "Prompt",
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 56),
		AutomaticSize = Enum.AutomaticSize.X,
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		Text = "",
		Visible = false,
		Parent = parent,
	}, {
		Create("UICorner", { CornerRadius = Theme.Corner }),
		Create("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 16) }),
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		keyLabel,
		Create("Frame", {
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 42),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
			actionLabel,
			objectLabel,
		}),
	})
	local slot: Slot =
		{ Panel = panel, Key = keyLabel, Action = actionLabel, Object = objectLabel, Prompt = nil, Connections = {} }

	panel.InputBegan:Connect(function(input: InputObject)
		if slot.Prompt and input.UserInputType == Enum.UserInputType.Touch then
			slot.Prompt:InputHoldBegin()
		end
	end)
	panel.InputEnded:Connect(function(input: InputObject)
		if slot.Prompt and input.UserInputType == Enum.UserInputType.Touch then
			slot.Prompt:InputHoldEnd()
		end
	end)
	return slot
end

local function createPanels(parent: Instance)
	local row = Create("Frame", {
		Name = "Prompts",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 48),
		Size = UDim2.fromOffset(0, 56),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = parent,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	ScreenScale.attach(row)
	main, secondary = createSlot(row, 1), createSlot(row, 2)
end

local function createHoldBar(parent: Instance)
	holdFill = Create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Light,
		BorderSizePixel = 0,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	holdBar = Create("Frame", {
		Name = "HoldBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.5, 40),
		Size = UDim2.fromOffset(170, 7),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		Parent = parent,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }), holdFill })
	ScreenScale.attach(holdBar)
end

local function startHold(prompt: ProximityPrompt)
	holdFill.Size = UDim2.fromScale(0, 1)
	holdBar.Visible = true
	local info = TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear)
	TweenService:Create(holdFill, info, { Size = UDim2.fromScale(1, 1) }):Play()
end

local function clear(slot: Slot)
	for _, connection in slot.Connections do
		connection:Disconnect()
	end
	table.clear(slot.Connections)
	slot.Prompt = nil
	slot.Panel.Visible = false
	holdBar.Visible = false
end

-- Caído ou morto, o servidor recusa tudo: não há o que mostrar.
local function updateVisibility()
	local isActive = localPlayer:GetAttribute("State") == "Active"
	for _, slot in { main, secondary } do
		slot.Panel.Visible = slot.Prompt ~= nil and isActive and os.clock() >= hiddenUntil
	end
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	local slot = if prompt:GetAttribute("IsSecondary") then secondary else main
	clear(slot)
	slot.Prompt = prompt
	slot.Key.Text = getKeyText(prompt, inputType)
	local function updateText()
		slot.Action.Text = prompt.ActionText
		slot.Object.Text = prompt.ObjectText
	end
	updateText()
	local connections = slot.Connections
	table.insert(connections, prompt:GetPropertyChangedSignal("ActionText"):Connect(updateText))
	table.insert(connections, prompt:GetPropertyChangedSignal("ObjectText"):Connect(updateText))
	if prompt.HoldDuration > 0 then
		table.insert(connections, prompt.PromptButtonHoldBegan:Connect(function()
			startHold(prompt)
		end))
		table.insert(connections, prompt.PromptButtonHoldEnded:Connect(function()
			holdBar.Visible = false
		end))
	end
	slot.Panel.Active = inputType == Enum.ProximityPromptInputType.Touch
	updateVisibility()
end

-- Esconde o aviso por um instante, para não cobrir um susto. A interação continua valendo.
function InteractionController.HideFor(seconds: number)
	hiddenUntil = os.clock() + seconds
	updateVisibility()
	task.delay(seconds, updateVisibility)
end

function InteractionController.Start()
	local screen = playerGui:WaitForChild("InteractionUI")
	createHoldBar(screen)
	createPanels(screen)
	ProximityPromptService.PromptShown:Connect(show)
	localPlayer:GetAttributeChangedSignal("State"):Connect(updateVisibility)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		for _, slot in { main, secondary } do
			if slot.Prompt == prompt then
				clear(slot)
			end
		end
	end)
end

return InteractionController
