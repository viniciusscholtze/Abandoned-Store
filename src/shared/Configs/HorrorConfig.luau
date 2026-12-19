--!strict
--[[
	Ritmo do terror. A tensão vai de 0 a 100, sobe durante a noite e de uma noite para a outra.
	Além dos acontecimentos sorteados de tempos em tempos, há os que reagem ao jogador: abrir uma
	porta, abastecer um carro, receber uma entrega (ver Trigger em HorrorEvents).
]]
local HorrorConfig = {
	Enabled = true,
	-- Multiplica a tensão de todas as noites.
	Difficulty = 1,

	-- Tensão no começo e no fim de cada noite. A última linha vale para as seguintes.
	Nights = {
		{ From = 14, To = 52 },
		{ From = 30, To = 70 },
		{ From = 40, To = 82 },
		{ From = 50, To = 92 },
		{ From = 60, To = 100 },
	},
	-- Cada jogador além do primeiro soma um pouco, porque a equipe cobre mais da loja.
	TensionPerExtraPlayer = 1.5,

	-- Segundos entre acontecimentos, com tensão 0 e com tensão 100.
	Interval = { Calm = 32, Intense = 20 },
	FirstEventDelay = 20,
	-- Passado este tempo sem ninguém ver um susto, o próximo é obrigatoriamente um (Major).
	MaxSecondsWithoutScare = 65,
	-- E, passado este, vem o que funciona em qualquer lugar (Trigger = "Overdue").
	GuaranteedScareSeconds = 95,
	-- Depois de falhar, um acontecimento espera isto antes de ser tentado de novo.
	FailureCooldown = 20,
	-- Respiro mínimo entre dois sustos. Nele não acontece mais nada estranho.
	MinSecondsBetweenScares = 40,
	-- O alívio depois de um evento forte some ao longo destes segundos.
	ReliefSeconds = 45,

	-- Brilho das luzes internas em cada fase.
	LightLevel = { Preparation = 1, Shift = 1, Closing = 0.5, Results = 0.5 } :: { [string]: number },

	-- Sem ninguém no quadro de energia, ela volta sozinha depois disto.
	BlackoutSeconds = 75,
}

return table.freeze(HorrorConfig)
