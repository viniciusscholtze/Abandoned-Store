--!strict
--[[
	A caçada: o Funcionário entra na loja, patrulha e persegue. Tempos em segundos, distâncias
	em studs e velocidades em studs/s. Quem anda faz 15 e quem corre, 23 (ver MovementConfig).
]]
export type Hunt = { Phase: string, Delay: number, Seconds: number, MinNight: number }

-- No encerramento a loja já esvaziou, e não há clientes para dividir a atenção.
local Hunts: { Hunt } = {
	{ Phase = "Closing", Delay = 10, Seconds = 62, MinNight = 2 },
	{ Phase = "Shift", Delay = 150, Seconds = 45, MinNight = 4 },
}

local HuntConfig = {
	Enabled = true,
	Hunts = Hunts,
	CreatureId = "Employee",
	-- Brilho das luzes internas enquanto ela está na loja (ver HorrorConfig.LightLevel).
	LightLevel = 0.28,

	Speed = { Patrol = 7, Detect = 0, Search = 10, Chase = 18, Return = 13 } :: { [string]: number },

	-- Visão: um cone à frente, e tudo em volta quando já está perto.
	SightRange = 48,
	SightAngle = 65, -- para cada lado
	CloseRange = 7,
	-- Ouve quem corre, e portas e rádios, cada um com o seu alcance.
	SprintSpeed = 18, -- acima disto, é corrida
	SprintNoise = 30,
	DoorNoise = 24,
	RadioNoise = 90,

	-- Segundos vendo alguém até perseguir, de perto e de longe.
	DetectNear = 0.5,
	DetectFar = 1.8,
	-- Sem ver o alvo, ainda adivinha por onde ele foi durante TrackSeconds; depois vai até onde o
	-- viu por último e, passados LoseSeconds, começa a procurar.
	TrackSeconds = 0.5,
	LoseSeconds = 2.6,

	IdleSeconds = 1.4,
	SearchSeconds = 11,
	SearchRadius = 16,
	AttackRange = 4.8,
	-- O golpe leva AttackSeconds; quem sair de AttackReach nesse tempo escapa.
	AttackSeconds = 0.55,
	AttackReach = 7.5,
	-- Depois de derrubar alguém, vai embora e ignora todos por um tempo.
	GraceSeconds = 11,
	-- Porta fechada no caminho o atrasa.
	DoorSeconds = 0.8,

	-- A partir desta noite pode abrir um armário perto de onde procura, com esta chance.
	OpensLockersFromNight = 5,
	OpensLockerChance = 0.4,
}

return table.freeze(HuntConfig)
