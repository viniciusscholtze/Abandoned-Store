--!strict
--[[
	Ritmo do terror. A tensão vai de 0 a 100:
	  0-20 ruídos e pequenas falhas    21-40 luzes e anomalias    41-60 clientes estranhos
	  61-80 criaturas (Etapa 6)        81-100 eventos críticos
]]
local HorrorConfig = {
	Enabled = true,
	-- Multiplica a tensão de todas as noites.
	Difficulty = 1,

	-- Tensão no começo e no fim de cada noite. A última linha vale para as seguintes.
	Nights = {
		{ From = 0, To = 35 },
		{ From = 20, To = 65 },
		{ From = 28, To = 75 },
		{ From = 35, To = 92 },
		{ From = 45, To = 100 },
	},
	-- Cada jogador além do primeiro soma um pouco, porque a equipe cobre mais da loja.
	TensionPerExtraPlayer = 1.5,

	-- Segundos entre acontecimentos, com tensão 0 e com tensão 100.
	Interval = { Calm = 50, Intense = 16 },
	FirstEventDelay = 20,
	-- O alívio depois de um evento forte some ao longo destes segundos.
	ReliefSeconds = 60,

	-- Brilho das luzes internas em cada fase.
	LightLevel = { Preparation = 1, Shift = 1, Closing = 0.5, Results = 0.5 } :: { [string]: number },

	-- Sem ninguém no quadro de energia, ela volta sozinha depois disto.
	BlackoutSeconds = 75,
}

return table.freeze(HorrorConfig)
