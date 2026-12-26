--!strict
--[[
	Aparência das criaturas: um corpo humano esticado, torcido e refeito pelo AI/CreatureBuilder.

	Body e Head são visuais oficiais do Roblox (ver docs/BODIES.md). Scale estica cada grupo de
	peças; Pose gira cada junta, em graus (X para a frente e para trás, Y torce, Z abre para o lado).
	A criatura olha para -Z.
]]
export type Face = {
	Eyes: "Sockets" | "Pinpoints" | "None",
	Mouth: "Scream" | "Grin" | "None",
	IsHidden: boolean?, -- só se revela no susto de tela inteira
}
export type Look = {
	Body: number,
	Head: number?, -- sem ele, usa a cabeça de Body
	KeepsTexture: boolean?, -- mantém a roupa pintada de Body
	KeepsFace: boolean?, -- mantém o rosto pintado de Head
	Hair: number?, -- visual de onde vem o cabelo
	HairColor: string?,
	HairScale: number?,
	Colors: { Torso: string, Sleeves: string, Arms: string, Legs: string, Feet: string, Head: string },
	Scale: { Head: Vector3?, Torso: Vector3?, Arms: Vector3?, Hands: Vector3?, Legs: Vector3? },
	NeckLength: number?,
	Pose: { [string]: Vector3 },
	Face: Face,
	OnCeiling: boolean?, -- pendurada: mãos e pés no teto
	ExtraArms: number?,
	ExtraHeads: number?,
	Badge: string?,
	Tie: boolean?,
}

local SLENDER = 742189824 -- Sammy "Slick" Witter: roupa justa, o molde mais limpo
local WOMAN = 4886052516 -- Linlin
local ZOMBIE = 895148395 -- Roblox Zombie
local BARISTA = 2397235071 -- Cheerful Barista
local LONG_HAIR = 1405384123 -- Vanessa

local Looks: { [string]: Look } = {
	-- Curvado sob o colete da loja, com braços que quase tocam o chão.
	Stocker = {
		Body = SLENDER,
		Head = ZOMBIE,
		KeepsFace = true,
		Colors = { Torso = "18422A", Sleeves = "6E6A5C", Arms = "5E302A", Legs = "191A1D", Feet = "0B0B0C", Head = "5E302A" },
		Scale = {
			Head = Vector3.new(1.35, 1.45, 1.35),
			Torso = Vector3.new(1.05, 1.15, 1.05),
			Arms = Vector3.new(0.85, 1.55, 0.85),
			Hands = Vector3.new(1.3, 1.7, 1.2),
			Legs = Vector3.new(0.95, 1.12, 0.95),
		},
		Pose = {
			Waist = Vector3.new(-38, 0, 0),
			Neck = Vector3.new(30, 0, 8),
			LeftShoulder = Vector3.new(38, 0, -8),
			RightShoulder = Vector3.new(38, 0, 8),
			LeftElbow = Vector3.new(14, 0, 0),
			RightElbow = Vector3.new(22, 0, 0),
			LeftHip = Vector3.new(14, 0, -3),
			RightHip = Vector3.new(6, 0, 3),
			LeftKnee = Vector3.new(-24, 0, 0),
			RightKnee = Vector3.new(-14, 0, 0),
		},
		Face = { Eyes = "None", Mouth = "Scream" },
	},
	-- Alto demais para a própria sala, de terno, com o pescoço comprido demais.
	Manager = {
		Body = SLENDER,
		Colors = { Torso = "131318", Sleeves = "131318", Arms = "131318", Legs = "101014", Feet = "060607", Head = "6B4C41" },
		Scale = {
			Head = Vector3.new(1.15, 1.5, 1.15),
			Torso = Vector3.new(1.15, 1.4, 1),
			Arms = Vector3.new(0.85, 1.75, 0.85),
			Hands = Vector3.new(1.2, 1.9, 1.1),
			Legs = Vector3.new(0.9, 1.45, 0.9),
		},
		-- Sem NeckLength: o rosto esculpido já traz o pescoço, que entra no colarinho.
		Pose = {
			Waist = Vector3.new(-12, 0, 0),
			Neck = Vector3.new(10, 0, 0),
			LeftShoulder = Vector3.new(12, 0, -9),
			RightShoulder = Vector3.new(12, 0, 9),
			LeftElbow = Vector3.new(18, 0, 0),
			RightElbow = Vector3.new(18, 0, 0),
		},
		Face = { Eyes = "Pinpoints", Mouth = "Scream" },
		Tie = true,
	},
	-- Uma silhueta sem rosto. A boca só se abre quando já é tarde.
	Watcher = {
		Body = SLENDER,
		Colors = { Torso = "060607", Sleeves = "060607", Arms = "060607", Legs = "060607", Feet = "030303", Head = "A9A39A" },
		Scale = {
			Head = Vector3.new(1.05, 1.4, 1.1),
			Torso = Vector3.new(1, 1.35, 0.9),
			Arms = Vector3.new(0.75, 1.85, 0.75),
			Hands = Vector3.new(1.1, 2, 1),
			Legs = Vector3.new(0.85, 1.4, 0.85),
		},
		NeckLength = 0.35,
		Pose = { Neck = Vector3.new(-6, 0, 12) },
		Face = { Eyes = "Sockets", Mouth = "Scream", IsHidden = true },
	},
	-- Pendurada pelas mãos e pelos pés, com a cabeça virada ao contrário e o cabelo caído.
	Crawler = {
		Body = WOMAN,
		Hair = LONG_HAIR,
		HairColor = "0A0A0B",
		HairScale = 1.35,
		Colors = { Torso = "8A8678", Sleeves = "8A8678", Arms = "8C8F90", Legs = "8C8F90", Feet = "6E7273", Head = "9DA09F" },
		Scale = {
			Head = Vector3.new(1.2, 1.35, 1.2),
			Torso = Vector3.new(0.9, 1.15, 0.8),
			Arms = Vector3.new(0.7, 1.5, 0.7),
			Hands = Vector3.new(1.1, 1.7, 1),
			Legs = Vector3.new(0.7, 1.2, 0.7),
		},
		NeckLength = 0.3,
		Pose = {
			Waist = Vector3.new(-12, 0, 0),
			Neck = Vector3.new(-25, 180, 0),
			LeftShoulder = Vector3.new(70, 0, -62),
			RightShoulder = Vector3.new(70, 0, 62),
			LeftElbow = Vector3.new(58, 0, 0),
			RightElbow = Vector3.new(58, 0, 0),
			LeftHip = Vector3.new(62, 0, -52),
			RightHip = Vector3.new(62, 0, 52),
			LeftKnee = Vector3.new(-12, 0, 0),
			RightKnee = Vector3.new(-12, 0, 0),
		},
		Face = { Eyes = "Sockets", Mouth = "Scream" },
		OnCeiling = true,
	},
	-- Um atendente sorridente. O resto do rosto é que falta.
	Employee = {
		Body = BARISTA,
		KeepsTexture = true,
		Colors = { Torso = "8E8A80", Sleeves = "8E8A80", Arms = "8E8A80", Legs = "1A1A1D", Feet = "0B0B0C", Head = "9A958A" },
		Scale = {
			Head = Vector3.new(1.3, 1.4, 1.3),
			Torso = Vector3.new(1.1, 1.2, 1.05),
			Arms = Vector3.new(0.95, 1.5, 0.95),
			Hands = Vector3.new(1.4, 1.9, 1.2),
			Legs = Vector3.new(1, 1.2, 1),
		},
		NeckLength = 0.25,
		Pose = { Waist = Vector3.new(-6, 0, 0), Neck = Vector3.new(4, 0, 0) },
		Hair = BARISTA,
		HairColor = "120D0A",
		HairScale = 1.35,
		Face = { Eyes = "None", Mouth = "Grin" },
		Badge = "7",
	},
	-- O cliente que não era gente, de volta. A cor da camisa é trocada pela que ele usava (AI/Hunter).
	Impostor = {
		Body = SLENDER,
		Colors = { Torso = "3E5C77", Sleeves = "3E5C77", Arms = "8E8178", Legs = "2B2F3A", Feet = "0B0B0C", Head = "8E8178" },
		Scale = {
			Head = Vector3.new(1.2, 1.35, 1.2),
			Torso = Vector3.new(1.05, 1.25, 1),
			Arms = Vector3.new(0.85, 1.7, 0.85),
			Hands = Vector3.new(1.2, 1.9, 1.1),
			Legs = Vector3.new(0.95, 1.25, 0.95),
		},
		NeckLength = 0.35,
		Pose = {
			Waist = Vector3.new(-12, 0, 0),
			Neck = Vector3.new(10, 0, 0),
			LeftElbow = Vector3.new(12, 0, 0),
			RightElbow = Vector3.new(20, 0, 0),
		},
		Face = { Eyes = "Sockets", Mouth = "Scream" },
	},
	-- Coube no fundo do caminhão porque se dobrou. Tem braços demais.
	Cargo = {
		Body = SLENDER,
		Colors = { Torso = "5C5750", Sleeves = "6B665E", Arms = "6B665E", Legs = "57524B", Feet = "46423C", Head = "7C766C" },
		Scale = {
			Head = Vector3.new(1.5, 1.4, 1.5),
			Torso = Vector3.new(1.25, 1.1, 1.3),
			Arms = Vector3.new(0.8, 1.7, 0.8),
			Hands = Vector3.new(1.3, 1.9, 1.2),
			Legs = Vector3.new(0.9, 0.95, 0.9),
		},
		Pose = {
			Waist = Vector3.new(-62, 0, 0),
			Neck = Vector3.new(58, 0, 14),
			LeftShoulder = Vector3.new(96, 0, -34),
			RightShoulder = Vector3.new(96, 0, 34),
			LeftElbow = Vector3.new(34, 0, 0),
			RightElbow = Vector3.new(34, 0, 0),
			LeftHip = Vector3.new(96, 0, -20),
			RightHip = Vector3.new(96, 0, 20),
			LeftKnee = Vector3.new(-128, 0, 0),
			RightKnee = Vector3.new(-128, 0, 0),
		},
		ExtraArms = 4,
		Face = { Eyes = "Pinpoints", Mouth = "Scream" },
	},
	-- Todos os que esperavam a vez, juntos em um corpo só. Vive no corredor 7.
	Queue = {
		Body = SLENDER,
		Colors = { Torso = "4B443C", Sleeves = "5F574C", Arms = "857D70", Legs = "2A2724", Feet = "121110", Head = "97907F" },
		Scale = {
			Head = Vector3.new(1.25, 1.4, 1.25),
			Torso = Vector3.new(1.7, 1.45, 1.7),
			Arms = Vector3.new(0.9, 1.6, 0.9),
			Hands = Vector3.new(1.3, 1.9, 1.2),
			Legs = Vector3.new(1.15, 1.2, 1.15),
		},
		NeckLength = 0.5,
		Pose = {
			Waist = Vector3.new(-24, 0, 0),
			Neck = Vector3.new(18, 0, -10),
			LeftShoulder = Vector3.new(52, 0, -24),
			RightShoulder = Vector3.new(64, 0, 20),
			LeftElbow = Vector3.new(20, 0, 0),
			RightElbow = Vector3.new(34, 0, 0),
		},
		ExtraArms = 6,
		ExtraHeads = 5,
		Face = { Eyes = "Sockets", Mouth = "Scream" },
	},
}

return table.freeze(Looks)
