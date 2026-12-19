--!strict
-- Identidade visual: etiqueta de preço e papel impresso sobre a noite.
local Theme = {
	Ink = Color3.fromRGB(22, 27, 24),
	Paper = Color3.fromRGB(240, 240, 230),
	PaperMuted = Color3.fromRGB(92, 98, 92),
	Light = Color3.fromRGB(244, 246, 240),
	LightMuted = Color3.fromRGB(190, 198, 190),
	Green = Color3.fromRGB(46, 125, 72),
	Done = Color3.fromRGB(134, 214, 158),
	Warning = Color3.fromRGB(226, 120, 72),

	Regular = Font.fromEnum(Enum.Font.BuilderSans),
	Bold = Font.fromEnum(Enum.Font.BuilderSansBold),
	Document = Font.fromEnum(Enum.Font.RobotoMono),

	Corner = UDim.new(0, 4),
}

return table.freeze(Theme)
