--!strict
-- Painéis do HUD, na coluna da direita.
local Create = require(script.Parent.Create)
local ScreenScale = require(script.Parent.ScreenScale)
local Theme = require(script.Parent.Theme)

local Panel = {}

local COLUMN_WIDTH = 250

-- top: espaço deixado para os painéis de outra tela que ocupam a mesma coluna.
function Panel.column(parent: Instance, top: number): Frame
	local column = Create("Frame", {
		Name = "Column",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 8),
		Size = UDim2.fromOffset(COLUMN_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = parent,
	}, {
		Create("UIPadding", { PaddingTop = UDim.new(0, top) }),
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	ScreenScale.attach(column)
	return column
end

-- Fundo escuro: o HUD fica sobre a loja iluminada e precisa ser legível em qualquer direção.
function Panel.dark(name: string, order: number, children: { Instance }): Frame
	local panel = Create("Frame", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, children)
	Create("UICorner", { CornerRadius = Theme.Corner, Parent = panel })
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		Parent = panel,
	})
	Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = panel })
	return panel
end

export type TextStyle = { Font: Font, Size: number, Color: Color3 }

-- Linha com um texto em cada ponta.
function Panel.splitLine(order: number, height: number, left: TextStyle, right: TextStyle): (Frame, TextLabel, TextLabel)
	local function side(style: TextStyle, alignment: Enum.TextXAlignment): TextLabel
		return Create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = style.Font,
			TextSize = style.Size,
			TextColor3 = style.Color,
			TextXAlignment = alignment,
			Text = "",
		})
	end
	local leftLabel, rightLabel = side(left, Enum.TextXAlignment.Left), side(right, Enum.TextXAlignment.Right)
	local line = Create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
	}, { leftLabel, rightLabel })
	return line, leftLabel, rightLabel
end

return Panel
