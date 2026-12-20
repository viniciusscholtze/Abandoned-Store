--!strict
--[[
	Sons do jogo. Todos são do Creator Store, gratuitos e de criadores verificados: efeitos da
	Pro Sound Effects (conta 7462895450) e música da APM (conta 7462718749). A lista com o nome
	original de cada um está em docs/AUDIO.md.

	Range: distância em studs em que o som some. Speed: variação de tom a cada vez.
]]
export type Group = "Ambience" | "Effects" | "Horror" | "Music"
export type Sound = {
	Id: number,
	Group: Group,
	Volume: number,
	Range: number?,
	Speed: { Min: number, Max: number }?,
}

local Sounds: { [string]: Sound } = {
	-- Ambiente contínuo
	StoreHum = { Id = 9125446564, Group = "Ambience", Volume = 0.22 },
	Fridge = { Id = 9112825488, Group = "Ambience", Volume = 0.3, Range = 26 },
	Tension = { Id = 9112795295, Group = "Horror", Volume = 0.5 },
	Dread = { Id = 9114353539, Group = "Horror", Volume = 0.3 },
	StoreMusic = { Id = 1841647093, Group = "Music", Volume = 0.16 },

	-- Trabalho
	Scan = { Id = 9113400139, Group = "Effects", Volume = 0.35, Range = 45 },
	Keypad = { Id = 9113400139, Group = "Effects", Volume = 0.18, Speed = { Min = 1.5, Max = 1.6 } },
	Register = { Id = 9113728049, Group = "Effects", Volume = 0.5, Range = 45 },
	EntryBell = { Id = 9119643158, Group = "Effects", Volume = 0.25, Range = 90 },
	BoxPick = { Id = 9114054266, Group = "Effects", Volume = 0.5, Range = 40, Speed = { Min = 0.9, Max = 1.1 } },
	Restock = { Id = 9113578876, Group = "Effects", Volume = 0.5, Range = 40, Speed = { Min = 0.9, Max = 1.1 } },
	Clean = { Id = 9118768776, Group = "Effects", Volume = 0.45, Range = 35, Speed = { Min = 0.9, Max = 1.1 } },
	DoorOpen = { Id = 9114135682, Group = "Effects", Volume = 0.4, Range = 60, Speed = { Min = 0.9, Max = 1.05 } },
	DockDoor = { Id = 9114206844, Group = "Effects", Volume = 0.45, Range = 90 },
	LightSwitch = { Id = 9125609743, Group = "Effects", Volume = 0.4, Range = 30 },
	CarEngine = { Id = 9112886237, Group = "Effects", Volume = 0.45, Range = 130 },
	CarDoor = { Id = 9113022904, Group = "Effects", Volume = 0.4, Range = 70 },

	Honk = { Id = 9114402205, Group = "Effects", Volume = 0.55, Range = 170, Speed = { Min = 0.72, Max = 0.85 } },
	PumpRun = { Id = 9114883275, Group = "Effects", Volume = 0.3, Range = 45 },

	-- Terror
	Stinger = { Id = 9125736638, Group = "Horror", Volume = 0.65 },
	Shriek = { Id = 9116876960, Group = "Horror", Volume = 0.6, Range = 90 },
	GlassTap = { Id = 9119919230, Group = "Horror", Volume = 0.65, Range = 70, Speed = { Min = 0.8, Max = 0.9 } },
	DoorCreak = { Id = 9120838740, Group = "Horror", Volume = 0.5, Range = 80, Speed = { Min = 0.75, Max = 0.95 } },
	Knock = { Id = 9120918417, Group = "Horror", Volume = 0.6, Range = 85, Speed = { Min = 0.8, Max = 0.9 } },
	Thud = { Id = 9113134899, Group = "Horror", Volume = 0.5, Range = 110 },
	MetalBoom = { Id = 9119388187, Group = "Horror", Volume = 0.45, Range = 130 },
	CanDrop = { Id = 9116786248, Group = "Horror", Volume = 0.4, Range = 80 },
	CartRoll = { Id = 9119096399, Group = "Horror", Volume = 0.5, Range = 80 },
	Whisper = { Id = 9125440141, Group = "Horror", Volume = 0.55, Range = 30 },
	Giggle = { Id = 9114571545, Group = "Horror", Volume = 0.35, Range = 35, Speed = { Min = 0.75, Max = 0.9 } },
	Breath = { Id = 9120658787, Group = "Horror", Volume = 0.4, Range = 25, Speed = { Min = 0.75, Max = 0.85 } },
	Growl = { Id = 9114628818, Group = "Horror", Volume = 0.5, Range = 60, Speed = { Min = 0.7, Max = 0.85 } },
	Skitter = { Id = 9113977489, Group = "Horror", Volume = 0.6, Range = 60, Speed = { Min = 0.7, Max = 0.8 } },
	Crack = { Id = 9113739011, Group = "Horror", Volume = 0.5, Range = 45, Speed = { Min = 0.8, Max = 0.95 } },
	Phone = { Id = 9114566764, Group = "Horror", Volume = 0.4, Range = 95, Speed = { Min = 0.96, Max = 0.96 } },
	BulbBuzz = { Id = 9112823813, Group = "Horror", Volume = 0.35, Range = 45 },
	Static = { Id = 9119583122, Group = "Horror", Volume = 0.3, Range = 50, Speed = { Min = 0.85, Max = 1.1 } },
	Jumpscare = { Id = 9116302511, Group = "Horror", Volume = 0.7, Speed = { Min = 0.72, Max = 0.82 } },
	-- Um grito para cada criatura, e o golpe comum a todas
	ScreamStocker = { Id = 9125474518, Group = "Horror", Volume = 0.7, Speed = { Min = 0.7, Max = 0.78 } },
	ScreamWatcher = { Id = 9114038256, Group = "Horror", Volume = 0.7, Speed = { Min = 0.95, Max = 1.05 } },
	ScreamManager = { Id = 9114038441, Group = "Horror", Volume = 0.7, Speed = { Min = 0.72, Max = 0.8 } },
	ScreamCrawler = { Id = 9125478014, Group = "Horror", Volume = 0.7, Speed = { Min = 0.85, Max = 0.95 } },
	ScreamCargo = { Id = 9116967612, Group = "Horror", Volume = 0.7, Speed = { Min = 0.75, Max = 0.85 } },
	ScreamQueue = { Id = 9125905021, Group = "Horror", Volume = 0.7 },
	ScareHit = { Id = 9117314924, Group = "Horror", Volume = 0.6 },
	Scuttle = { Id = 9113982943, Group = "Horror", Volume = 0.7, Range = 70 },
	BoneCrack = { Id = 9113538757, Group = "Horror", Volume = 0.7, Range = 60, Speed = { Min = 0.75, Max = 0.95 } },
	DistantScream = { Id = 9114397034, Group = "Horror", Volume = 0.5, Range = 160 },
	Howl = { Id = 9120789596, Group = "Horror", Volume = 0.4, Range = 170, Speed = { Min = 0.8, Max = 0.9 } },
	SheetMetal = { Id = 9119068481, Group = "Horror", Volume = 0.6, Range = 120, Speed = { Min = 0.8, Max = 1 } },
	NightWind = { Id = 9114057104, Group = "Ambience", Volume = 0.4 },

	-- Caçada
	RadioVoices = { Id = 9113733793, Group = "Effects", Volume = 0.7, Range = 80 },
	HuntAlarm = { Id = 9118026602, Group = "Horror", Volume = 0.6 },
	HunterStep = { Id = 9114523345, Group = "Horror", Volume = 0.7, Range = 70, Speed = { Min = 0.7, Max = 0.8 } },
	HunterScream = { Id = 9113985604, Group = "Horror", Volume = 0.55, Range = 120, Speed = { Min = 0.8, Max = 0.9 } },
	ChaseThrob = { Id = 9119838740, Group = "Horror", Volume = 0.6 },
	Heartbeat = { Id = 9119855716, Group = "Horror", Volume = 0.6 },
	BodyFall = { Id = 9113470969, Group = "Horror", Volume = 0.7, Range = 60 },
	Gasp = { Id = 9125572450, Group = "Horror", Volume = 0.5, Range = 35 },
	Locker = { Id = 9116646197, Group = "Effects", Volume = 0.45, Range = 40 },
	PowerDown = { Id = 9117870876, Group = "Horror", Volume = 0.6 },
	PowerUp = { Id = 9119816522, Group = "Horror", Volume = 0.35 },
	Breaker = { Id = 9120104199, Group = "Horror", Volume = 0.6, Range = 80 },
}

return table.freeze(Sounds)
