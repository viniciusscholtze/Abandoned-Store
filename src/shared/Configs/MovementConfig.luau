--!strict
-- Velocidades em studs/s; fôlego normalizado de 0 a 1.
local MovementConfig = {
	WalkSpeed = 10,
	SprintSpeed = 17,
	JumpHeight = 3.5,

	Stamina = {
		DrainPerSecond = 1 / 7,
		RegenPerSecond = 1 / 5,
		RegenDelay = 1, -- segundos sem correr até começar a recuperar
		RecoverThreshold = 0.3, -- fôlego mínimo para voltar a correr após a exaustão
	},
}

return table.freeze(MovementConfig)
