--!strict
--[[
	Tela que cobre o jogo: fundo escurecido, folha central e botão Fechar.
	Enquanto está aberta, solta o mouse e desliga as interações. Só uma fica aberta por vez.
]]
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Text = require(ReplicatedStorage.Modules.Text)
local Create = require(script.Parent.Create)
local ScreenScale = require(script.Parent.ScreenScale)
local Theme = require(script.Parent.Theme)

local CLOSE_ACTION = "AbandonedStoreCloseScreen"
local CLOSE_PRIORITY = Enum.ContextActionPriority.High.Value

local ModalScreen = {}
ModalScreen.__index = ModalScreen

type Fields = { _screen: ScreenGui, _closeButton: TextButton }

export type ModalScreen = typeof(setmetatable({} :: Fields, ModalScreen))

local current: ModalScreen? = nil

-- Os filhos ficam empilhados por LayoutOrder, com o botão Fechar no fim.
function ModalScreen.new(screen: ScreenGui, size: Vector2, children: { Instance }): ModalScreen
	local closeButton = Create("TextButton", {
		Name = "Close",
		LayoutOrder = 100,
		Size = UDim2.fromOffset(140, 46),
		BackgroundColor3 = Theme.Green,
		FontFace = Theme.Bold,
		TextSize = 19,
		TextColor3 = Theme.Light,
		Text = Text.get("screen.close"),
		Modal = true, -- libera o mouse, travado pela primeira pessoa
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })

	Create("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = screen,
	})
	local sheet = Create("Frame", {
		Name = "Sheet",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Theme.Paper,
		BorderSizePixel = 0,
		Parent = screen,
	}, {
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 28),
			PaddingBottom = UDim.new(0, 24),
			PaddingLeft = UDim.new(0, 34),
			PaddingRight = UDim.new(0, 34),
		}),
		Create("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
		closeButton,
	})
	for _, child in children do
		child.Parent = sheet
	end
	ScreenScale.attach(sheet)

	local self: ModalScreen = setmetatable({ _screen = screen, _closeButton = closeButton }, ModalScreen)
	closeButton.Activated:Connect(function()
		self:Close()
	end)
	return self
end

function ModalScreen.IsOpen(self: ModalScreen): boolean
	return current == self and self._screen.Enabled
end

function ModalScreen.Close(self: ModalScreen)
	if current ~= self then
		return
	end
	current = nil
	self._screen.Enabled = false
	UserInputService.MouseIconEnabled = false
	GuiService.SelectedObject = nil
	ContextActionService:UnbindAction(CLOSE_ACTION)
	ProximityPromptService.Enabled = true
end

-- firstButton: onde o controle começa; sem ele, no botão Fechar.
function ModalScreen.Open(self: ModalScreen, firstButton: GuiButton?)
	if current then
		current:Close()
	end
	current = self
	self._screen.Enabled = true
	UserInputService.MouseIconEnabled = true
	ProximityPromptService.Enabled = false
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = firstButton or self._closeButton
	end
	ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			self:Close()
		end
		return Enum.ContextActionResult.Sink
	end, false, CLOSE_PRIORITY, Enum.KeyCode.E, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX)
end

-- Texto de uma folha, com a altura do conteúdo.
function ModalScreen.createText(order: number, font: Font, size: number, color: Color3): TextLabel
	return Create("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		FontFace = font,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
	})
end

-- Área rolável que ocupa a altura da folha menos reserved.
function ModalScreen.createScroll(order: number, reserved: number, children: { Instance }): ScrollingFrame
	return Create("ScrollingFrame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 1, -reserved),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.PaperMuted,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, { Create("UIPadding", { PaddingRight = UDim.new(0, 14) }), table.unpack(children) })
end

return ModalScreen
