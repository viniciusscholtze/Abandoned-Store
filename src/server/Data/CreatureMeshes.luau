--!strict
--[[
	Como cada modelo esculpido de ServerStorage/Monsters (assets/Monsters.rbxm, ver docs/MONSTROS.md)
	veste a sua criatura. Quem aplica é o AI/CreatureDresser; sem o modelo, a criatura fica como o
	CreatureBuilder a montou.

	Head troca só a cabeça: o corpo continua se mexendo por membros. Body troca o corpo todo por uma
	peça só. ScareOnly aparece apenas no susto de tela inteira.

	Face é o centro do rosto, em fração do tamanho do modelo a partir do meio dele (Y para cima, -Z
	para a frente), e FaceSize a altura do rosto em fração da altura do modelo. Turn gira o modelo,
	em graus, se ele não vier de frente para -Z.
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
}

-- Medidas estimadas pelas fotos: acertar depois de importar os modelos.
local Meshes: { [string]: { Fit } } = {
	Manager = { { Mesh = "Manager", Covers = "Head", Height = 1.1, Face = Vector3.zero, FaceSize = 1 } },
	Employee = { { Mesh = "Employee", Covers = "Head", Height = 1.15, Face = Vector3.zero, FaceSize = 1 } },
	Stocker = { { Mesh = "Stocker", Covers = "Head", Height = 1.1, Face = Vector3.zero, FaceSize = 1 } },
	Watcher = {
		{ Mesh = "WatcherBody", Covers = "Body", Height = 9, Face = Vector3.new(0, 0.44, -0.2), FaceSize = 0.11 },
		{ Mesh = "WatcherFace", Covers = "Head", Height = 1, Face = Vector3.new(0, 0.1, -0.1), FaceSize = 0.8, ScareOnly = true },
	},
	Crawler = {
		{ Mesh = "Crawler", Covers = "Body", Height = 4.2, Face = Vector3.new(0, 0.3, -0.4), FaceSize = 0.3, OnCeiling = true },
	},
	Cargo = { { Mesh = "Cargo", Covers = "Body", Height = 5, Face = Vector3.new(0, -0.1, -0.3), FaceSize = 0.45 } },
	Queue = { { Mesh = "Queue", Covers = "Body", Height = 9.5, Face = Vector3.new(0, 0.36, -0.3), FaceSize = 0.25 } },
}

return table.freeze(Meshes)
