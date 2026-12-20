--!strict
--[[
	As noites com regra (ver Story). Quebrar a regra enche a barra do jogador; cheia, é um susto. Na
	terceira vez na mesma noite, ele cai. Só valem com a loja aberta. Tempos em segundos.
]]
local RulesConfig = {
	Enabled = true,
	StrikesToFall = 3,
	-- Entre um susto e outro da regra, para a mesma pessoa.
	StrikeRest = 12,
	-- Nestas noites os outros sustos são mais espaçados, para a regra ser o centro.
	ScareSpacing = 1.6,

	-- Todos os clientes sem rosto. A altura deixa o rosto fora da vista de quem olha para a frente.
	Faceless = {
		Scale = 1.28,
		Range = 24,
		-- Graus em volta do rosto, além do tamanho dele.
		LookAngle = 4,
		Seconds = 1.5,
		RecoverSeconds = 4,
	},

	-- As áreas se apagam; se ninguém acender a tempo, algo pega quem está mais perto.
	Lights = {
		Zones = { "Sales", "Corridor", "Storage" },
		Interval = { Min = 30, Max = 44 },
		DarkSeconds = 26,
	},

	-- Correr. Speed fica entre andar com a melhoria máxima e correr sem nenhuma.
	Silence = {
		Speed = 18.5,
		Seconds = 3.5,
		RecoverSeconds = 9,
	},
}

return table.freeze(RulesConfig)
