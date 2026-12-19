--!strict
local CameraConfig = {
	FieldOfView = 75,
	SprintFieldOfView = 81,
	FieldOfViewResponse = 6, -- maior = transição mais rápida

	HeadBob = {
		Vertical = 0.09, -- studs
		Horizontal = 0.05,
		CyclesPerStud = 0.08,
		Response = 10,
	},
}

return table.freeze(CameraConfig)
