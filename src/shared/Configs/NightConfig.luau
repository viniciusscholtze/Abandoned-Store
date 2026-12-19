--!strict
-- Ciclo de uma noite. Durações em segundos; relógio do jogo em minutos desde a meia-noite.
export type Phase = { Id: string, Seconds: number }

local Phases: { Phase } = {
	{ Id = "Preparation", Seconds = 180 },
	{ Id = "Shift", Seconds = 360 },
	{ Id = "Closing", Seconds = 180 },
}

local NightConfig = {
	Phases = Phases,
	-- Tela de resultados entre uma noite e a próxima.
	ResultsSeconds = 25,

	ClockStart = 22 * 60,
	ClockEnd = 30 * 60, -- 6h da manhã seguinte
}

return table.freeze(NightConfig)
