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
	-- Depois de cada susto se sorteia, por peso, quanto falta para o próximo. As faixas são bem
	-- diferentes de propósito: com um intervalo regular, em poucas noites se aprende a esperar por ele.
	-- IsLull: na maior parte da espera não acontece nada, nem um ruído. IsDouble: logo em seguida,
	-- quando a pessoa já relaxou; no máximo uma vez por noite, e nunca nas noites com regra.
	Gaps = {
		{ Weight = 3, Min = 45, Max = 70 },
		{ Weight = 3, Min = 70, Max = 105 },
		{ Weight = 2, Min = 110, Max = 150, IsLull = true },
		{ Weight = 1, Min = 9, Max = 15, IsDouble = true },
	},
	-- Parte da calmaria em que nada acontece.
	LullQuiet = 0.7,
	-- Se a hora do susto passou há tanto tempo e nenhum deu certo, vem o que funciona em qualquer
	-- lugar (Trigger = "Overdue").
	OverdueSeconds = 25,
	-- Depois de falhar, um acontecimento espera isto antes de ser tentado de novo.
	FailureCooldown = 20,
	-- Respiro mínimo entre dois sustos (fora IsDouble). Nele não acontece mais nada estranho.
	MinSecondsBetweenScares = 40,
	-- O alívio depois de um evento forte some ao longo destes segundos.
	ReliefSeconds = 45,

	-- Brilho das luzes internas em cada fase.
	LightLevel = { Preparation = 1, Shift = 1, Closing = 0.5, Results = 0.5 } :: { [string]: number },

	-- Sem ninguém no quadro de energia, ela volta sozinha depois disto.
	BlackoutSeconds = 75,
}

return table.freeze(HorrorConfig)
