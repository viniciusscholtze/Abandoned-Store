--!strict
--[[
	O medo de sair da loja. Quanto mais tempo alguém fica lá fora, pior: primeiro os sons, depois as
	luzes, vultos, e por fim o Vigia, que vem do escuro.

	Encarado, ele continua vindo, bem devagar; sem ninguém olhando, anda. E a luz do posto cai de
	tempos em tempos, e no escuro ele corre: olhar para ele atrasa, e não salva.
	Tempos em segundos, distâncias em studs.
]]
local OutsideConfig = {
	Enabled = true,

	-- Segundos lá fora até cada coisa poder acontecer.
	SoundsAfter = 1.5,
	LampsAfter = 4,
	StalkerAfter = 6,
	RunnerAfter = 9,

	SoundInterval = { Min = 3.5, Max = 7 },
	LampInterval = { Min = 4, Max = 7 },
	RunnerInterval = { Min = 11, Max = 18 },
	RunnerSpeed = 30,

	AppearDistance = { Min = 36, Max = 66 },
	-- Quem corre anda a 23 e quem está cansado, a 15 (MovementConfig): dá para escapar, por pouco.
	Speed = 7,
	WatchedSpeed = 3,
	-- Quedas de luz com ele por perto, quanto duram e quanto ele avança em cada uma.
	BeatInterval = { Min = 7, Max = 11 },
	BeatSeconds = { Min = 0.8, Max = 1.4 },
	BeatDistance = 13,

	-- Encostar nele é acordar na porta da loja, depois da tela preta.
	CatchDistance = 6,
	BlackSeconds = 1.6,
	-- Quando o último entra na loja o Vigia some na hora; as luzes voltam ao normal depois disto.
	LeaveSeconds = 4,
	CooldownSeconds = 25,

	-- Só na tela de cada um (ver OutdoorsController). Passos que acompanham quem anda e param um
	-- instante depois dele; olhos no escuro, que se fecham quando encarados; luzes que falham.
	StepsInterval = { Min = 9, Max = 17 },
	EyesInterval = { Min = 11, Max = 20 },
	EyesDistance = { Min = 34, Max = 52 },
	FlickerInterval = { Min = 4, Max = 9 },
}

return table.freeze(OutsideConfig)
