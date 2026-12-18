--!strict
-- Texto em uma face de uma peça do mapa.
local Create = require(script.Parent.Create)
local Theme = require(script.Parent.Theme)

local SurfaceText = {}

function SurfaceText.create(part: BasePart, face: Enum.NormalId, textSize: number): TextLabel
	local label = Create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = textSize,
		TextColor3 = Theme.Ink,
		TextWrapped = true,
		Text = "",
	})
	Create("SurfaceGui", {
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 60,
		LightInfluence = 1,
		MaxDistance = 60,
		Parent = part,
	}, { label })
	return label
end

return SurfaceText
