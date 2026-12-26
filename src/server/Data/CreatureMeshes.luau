--!strict
--[[
	Como cada modelo esculpido de ServerStorage/Monsters (assets/Monsters.rbxm, ver docs/MONSTROS.md)
	veste a sua criatura. Quem aplica é o AI/CreatureDresser; sem o modelo, a criatura fica como o
	CreatureBuilder a montou.

	Head troca só a cabeça: o corpo continua se mexendo por membros. Body troca o corpo todo por uma
	peça só. ScareOnly aparece apenas no susto de tela inteira.

	Face é o centro do rosto a partir do meio do modelo (Y para cima, -Z para a frente), e FaceSize a
	altura dele, os dois em fração da altura do modelo. Turn gira o modelo, em graus, se ele não vier
	de frente para -Z. Eyes acende os olhos, nos lugares dados pela mesma medida de Face. KeepsHead mantém a cabeça e o cabelo de antes por trás: serve para máscaras.
]]
export type Fit = {
	Mesh: string,
	Covers: "Head" | "Body",
	Height: number, -- Head: do rosto, em vezes a cabeça de antes; Body: do modelo, em studs
	Face: Vector3,
	FaceSize: number,
	Turn: Vector3?,
	ScareOnly: boolean?,
	OnCeiling: boolean?,
	Forward: number?, -- quanto o rosto fica à frente da cabeça de antes, em vezes a altura dele
	KeepsHead: boolean?,
	Eyes: { Vector3 }?,
	EyeColor: string?, -- hexadecimal; sem ela, vermelho
	EyeSize: number?, -- em fração da altura do modelo
	IsSpider: boolean?, -- ganha patas, abdômen e presas (ver AI/SpiderParts)
}

-- Posições medidas nas fotos de build/monstros/pronto.
local Meshes: { [string]: { Fit } } = {
	Manager = {
		{
			Mesh = "ManagerBody",
			Covers = "Body",
			Height = 9,
			Face = Vector3.new(0, 0.4165, 0.02),
			FaceSize = 0.13,
			Eyes = { Vector3.new(-0.0168, 0.4387, 0.0215), Vector3.new(0.0175, 0.4397, 0.0215) },
			EyeSize = 0.006,
		},
	},
	Employee = {
		{ Mesh = "Employee", Covers = "Head", Height = 1.3, Face = Vector3.zero, FaceSize = 1, Forward = 0.36, KeepsHead = true },
	},
	Stocker = {
		{
			Mesh = "StockerBody",
			Covers = "Body",
			Height = 8.4,
			Face = Vector3.new(0, 0.438, -0.03),
			FaceSize = 0.12,
			Eyes = { Vector3.new(-0.0143, 0.449, -0.0499), Vector3.new(0.0143, 0.449, -0.0499) },
			EyeColor = "FFFFF0",
			EyeSize = 0.0132,
		},
	},
	Watcher = {
		{ Mesh = "WatcherBody", Covers = "Body", Height = 8.8, Face = Vector3.new(0.06, 0.403, -0.16), FaceSize = 0.12 },
		{ Mesh = "WatcherFace", Covers = "Head", Height = 1, Face = Vector3.new(0, 0.11, -0.05), FaceSize = 0.8, ScareOnly = true },
	},
	Impostor = { { Mesh = "ImpostorHead", Covers = "Head", Height = 1.05, Face = Vector3.zero, FaceSize = 0.9 } },
	Crawler = {
		{ Mesh = "Crawler", Covers = "Body", Height = 3.2, Face = Vector3.new(-0.05, 0.3, -0.8), FaceSize = 0.36, OnCeiling = true, IsSpider = true },
	},
	Cargo = { { Mesh = "Cargo", Covers = "Body", Height = 3.6, Face = Vector3.new(0.05, 0.06, -0.32), FaceSize = 0.5 } },
	Queue = { { Mesh = "Queue", Covers = "Body", Height = 9.5, Face = Vector3.new(0, 0.27, -0.22), FaceSize = 0.32 } },
}

return table.freeze(Meshes)
