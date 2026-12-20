--!strict
--[[
	O corredor 7: um trecho reto debaixo da loja, ao longo de Z, que só existe nas noites dele (ver
	Story). O gerador do mapa também lê este módulo. Distâncias em studs e tempos em segundos.
]]
local CorridorConfig = {
	X = 25,
	Y = -60,
	-- Da porta de volta até o balcão do fundo, para -Z.
	StartZ = -90,
	SegmentLength = 11,
	Segments = 14,

	-- Quem espera de costas na fila, até alguém mexer no balcão.
	QueuePeople = 4,
	QueueSpacing = 4,

	-- A Fila: anda mais depressa que quem anda e mais devagar que quem corre.
	ChaseSpeed = 18.5,
	ChaseDelay = 1.6,
	CatchDistance = 5,
	BlackSeconds = 1.2,

	-- Para cada um que volta com o que foi buscar, e para a equipe que desliga o corredor.
	EscapeReward = 100,
	SwitchReward = 400,
}

return table.freeze(CorridorConfig)
