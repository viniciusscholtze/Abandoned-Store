--!strict
--[[
	O aviso de cada criatura: um som que é só dela, sempre vindo do mesmo tipo de lugar. Às vezes ela
	vem depois, às vezes não, e às vezes vem sem avisar: assim o som já dá medo sozinho.
	Quem toca é o Horror/Omens. Tempos em segundos.

	Estes sons não devem ser usados em ruídos comuns, ou deixam de querer dizer alguma coisa.
]]
export type Omen = {
	Sound: string, -- ver Configs/Sounds
	Times: number,
	Interval: number,
	-- Window, Manager e Cargo são HorrorSpots do mapa; Ceiling é sobre a cabeça de alguém, e Door,
	-- atrás da porta de serviço fechada mais próxima.
	Place: "Window" | "Manager" | "Cargo" | "Ceiling" | "Door",
}

local Creatures: { [string]: Omen } = {
	-- Unhas no vidro.
	Watcher = { Sound = "GlassTap", Times = 3, Interval = 0.8, Place = "Window" },
	-- O telefone do escritório, um toque só.
	Manager = { Sound = "Phone", Times = 1, Interval = 0, Place = "Manager" },
	-- Algo correndo dentro do forro.
	Crawler = { Sound = "Scuttle", Times = 2, Interval = 1.3, Place = "Ceiling" },
	-- Alguém mexendo nas latas, do outro lado da porta.
	Stocker = { Sound = "CanDrop", Times = 2, Interval = 1.6, Place = "Door" },
	-- Pancadas na lata do caminhão.
	Cargo = { Sound = "SheetMetal", Times = 2, Interval = 1.1, Place = "Cargo" },
}

local OmenConfig = {
	Creatures = Creatures,
	-- Chance de um susto sorteado vir com o aviso, e quanto tempo antes.
	Chance = 0.55,
	Lead = { Min = 4, Max = 11 },
	-- Por quanto tempo o aviso aumenta a chance dos sustos que respondem ao jogador.
	ArmedSeconds = 50,
}

return table.freeze(OmenConfig)
