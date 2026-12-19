--!strict
-- Ciclo de uma noite. Durações em segundos; relógio do jogo em minutos desde a meia-noite.
export type Phase = { Id: string, Seconds: number }

local Phases: { Phase } = {
	{ Id = "Preparation", Seconds = 60 },
	{ Id = "Shift", Seconds = 270 },
	{ Id = "Closing", Seconds = 90 },
}

local NightConfig = {
	Phases = Phases,
	-- Tela de resultados entre uma noite e a próxima.
	ResultsSeconds = 10,

	ClockStart = 22 * 60,
	ClockEnd = 30 * 60, -- 6h da manhã seguinte
}

return table.freeze(NightConfig)
