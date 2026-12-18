--!strict
-- Leitor de documentos em tela cheia. O conteúdo vem de Configs/Documents.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Documents = require(ReplicatedStorage.Configs.Documents)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)
local InteractionController = require(script.Parent.InteractionController)

local DocumentController = {}

local CLOSE_ACTION = "AbandonedStoreCloseDocument"
local CLOSE_PRIORITY = Enum.ContextActionPriority.High.Value

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local screen: ScreenGui
local titleLabel: TextLabel
local sourceLabel: TextLabel
local bodyLabel: TextLabel
local bodyFrame: ScrollingFrame
local closeButton: TextButton

local function close()
	if not screen.Enabled then
		return
	end
	screen.Enabled = false
	UserInputService.MouseIconEnabled = false
	GuiService.SelectedObject = nil
	ContextActionService:UnbindAction(CLOSE_ACTION)
	InteractionController.SetEnabled(true)
end

local function open(documentId: string)
	local document = Documents[documentId]
	if not document then
		warn(`[DocumentController] Documento inexistente: {documentId}`)
		return
	end
	titleLabel.Text = document.Title
	sourceLabel.Text = document.Source
	bodyLabel.Text = document.Body
	bodyFrame.CanvasPosition = Vector2.zero
	screen.Enabled = true
	UserInputService.MouseIconEnabled = true
	InteractionController.SetEnabled(false)
	ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			close()
		end
		return Enum.ContextActionResult.Sink
	end, false, CLOSE_PRIORITY, Enum.KeyCode.E, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX)
end

local function createText(order: number, font: Font, size: number, color: Color3): TextLabel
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

local function createReader()
	sourceLabel = createText(1, Theme.Bold, 17, Theme.Green)
	titleLabel = createText(2, Theme.Bold, 30, Theme.Ink)
	bodyLabel = createText(1, Theme.Document, 18, Theme.Ink)
	bodyLabel.LineHeight = 1.2
	bodyFrame = Create("ScrollingFrame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 1, -140),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.PaperMuted,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		Create("UIPadding", { PaddingRight = UDim.new(0, 14) }),
		bodyLabel,
	})
	closeButton = Create("TextButton", {
		LayoutOrder = 4,
		Size = UDim2.fromOffset(140, 46),
		BackgroundColor3 = Theme.Green,
		FontFace = Theme.Bold,
		TextSize = 19,
		TextColor3 = Theme.Light,
		Text = Text.get("document.close"),
		Modal = true, -- libera o mouse, travado pela primeira pessoa
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	closeButton.Activated:Connect(close)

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
		Size = UDim2.fromOffset(560, 500),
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
		sourceLabel,
		titleLabel,
		bodyFrame,
		closeButton,
	})
	ScreenScale.attach(sheet)
end

function DocumentController.Start()
	screen = playerGui:WaitForChild("InvestigationUI") :: ScreenGui
	createReader()
	ReplicatedStorage.Remotes.ShowDocument.OnClientEvent:Connect(open)
end

return DocumentController
