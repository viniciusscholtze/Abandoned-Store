--!strict
--[[
	Apresentação dos ProximityPrompts (Style = Custom). O Roblox escolhe qual mostrar e
	trata tecla e controle; aqui ficam o visual e o acionamento por toque.
	Quem executa a interação é sempre o servidor (InteractionService).
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local InteractionController = {}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel: TextButton
local keyLabel: TextLabel
local actionLabel: TextLabel
local objectLabel: TextLabel

local currentPrompt: ProximityPrompt? = nil
local connections: { RBXScriptConnection } = {}

local function getKeyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return Text.get("interaction.touch")
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	local name = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if name ~= "" then name else prompt.KeyboardKeyCode.Name
end

local function createPanel(parent: Instance)
	keyLabel = Create("TextLabel", {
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
	actionLabel = createLine(1, Theme.Bold, 21, Theme.Light)
	objectLabel = createLine(2, Theme.Regular, 16, Theme.LightMuted)

	panel = Create("TextButton", {
		Name = "Prompt",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 48),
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
	ScreenScale.attach(panel)

	panel.InputBegan:Connect(function(input: InputObject)
		if currentPrompt and input.UserInputType == Enum.UserInputType.Touch then
			currentPrompt:InputHoldBegin()
		end
	end)
	panel.InputEnded:Connect(function(input: InputObject)
		if currentPrompt and input.UserInputType == Enum.UserInputType.Touch then
			currentPrompt:InputHoldEnd()
		end
	end)
end

local function clear()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	currentPrompt = nil
	panel.Visible = false
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	clear()
	currentPrompt = prompt
	keyLabel.Text = getKeyText(prompt, inputType)
	local function updateText()
		actionLabel.Text = prompt.ActionText
		objectLabel.Text = prompt.ObjectText
	end
	updateText()
	table.insert(connections, prompt:GetPropertyChangedSignal("ActionText"):Connect(updateText))
	table.insert(connections, prompt:GetPropertyChangedSignal("ObjectText"):Connect(updateText))
	panel.Active = inputType == Enum.ProximityPromptInputType.Touch
	panel.Visible = true
end

-- Usado quando um painel em tela cheia está aberto.
function InteractionController.SetEnabled(isEnabled: boolean)
	ProximityPromptService.Enabled = isEnabled
end

function InteractionController.Start()
	createPanel(playerGui:WaitForChild("InteractionUI"))
	ProximityPromptService.PromptShown:Connect(show)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		if prompt == currentPrompt then
			clear()
		end
	end)
end

return InteractionController
