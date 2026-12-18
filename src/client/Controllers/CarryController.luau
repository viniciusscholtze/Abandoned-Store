--!strict
-- Indicador do que o jogador está carregando (atributos do InventoryService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local CarryController = {}

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

function CarryController.Start()
	local swatch = Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(10, 34),
		BorderSizePixel = 0,
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	local function line(y: number, font: Font, size: number, color: Color3): TextLabel
		return Create("TextLabel", {
			Position = UDim2.fromOffset(22, y),
			Size = UDim2.new(1, -22, 0, 20),
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
		})
	end
	local title = line(8, Theme.Bold, 19, Theme.Light)
	local hint = line(28, Theme.Regular, 15, Theme.LightMuted)
	hint.Text = Text.get("carry.hint")

	local panel = Create("Frame", {
		Name = "Carried",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -64),
		Size = UDim2.fromOffset(336, 56),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		Parent = playerGui:WaitForChild("MainHUD"),
	}, {
		Create("UICorner", { CornerRadius = Theme.Corner }),
		Create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		swatch,
		title,
		hint,
	})
	ScreenScale.attach(panel)

	local function update()
		local product = Products[tostring(localPlayer:GetAttribute("CarriedProduct"))]
		panel.Visible = product ~= nil
		if product then
			swatch.BackgroundColor3 = Color3.fromHex(product.Visual.Color)
			title.Text = Text.get("carry.label", {
				product = product.Name,
				quantity = localPlayer:GetAttribute("CarriedQuantity"),
			})
		end
	end
	localPlayer:GetAttributeChangedSignal("CarriedProduct"):Connect(update)
	localPlayer:GetAttributeChangedSignal("CarriedQuantity"):Connect(update)
	update()
end

return CarryController
