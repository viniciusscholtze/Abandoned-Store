--!strict
-- Indicador das caixas que o jogador está carregando (atributo do InventoryService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local CarriedBoxes = require(ReplicatedStorage.Modules.CarriedBoxes)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local CarryController = {}

local HEADER_HEIGHT = 20
local ROW_HEIGHT = 24

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local function createRow(order: number): (Frame, Frame, TextLabel)
	local swatch = Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(10, 16),
		BorderSizePixel = 0,
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	local label = Create("TextLabel", {
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -20, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 18,
		TextColor3 = Theme.Light,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	})
	local row = Create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
	}, { swatch, label })
	return row, swatch, label
end

function CarryController.Start()
	local header = Create("TextLabel", {
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 15,
		TextColor3 = Theme.LightMuted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	})
	local panel = Create("Frame", {
		Name = "Carried",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -64),
		Size = UDim2.fromOffset(230, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		Parent = playerGui:WaitForChild("MainHUD"),
	}, {
		Create("UICorner", { CornerRadius = Theme.Corner }),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
		}),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		header,
	})
	ScreenScale.attach(panel)

	local rows = {}
	for index = 1, GameConfig.MaxCarriedBoxes do
		local row, swatch, label = createRow(index)
		row.Parent = panel
		rows[index] = { Row = row, Swatch = swatch, Label = label }
	end

	local function update()
		local boxes = CarriedBoxes.decode(localPlayer:GetAttribute("CarriedBoxes"))
		panel.Visible = #boxes > 0
		header.Text = Text.get("carry.title", { count = #boxes, max = GameConfig.MaxCarriedBoxes })
		for index, row in rows do
			local box = boxes[index]
			row.Row.Visible = box ~= nil
			if box then
				local product = Products[box.ProductId]
				row.Swatch.BackgroundColor3 = Color3.fromHex(product.Visual.Color)
				row.Label.Text = Text.get("carry.label", { product = product.Name, quantity = box.Quantity })
			end
		end
	end
	localPlayer:GetAttributeChangedSignal("CarriedBoxes"):Connect(update)
	update()
end

return CarryController
