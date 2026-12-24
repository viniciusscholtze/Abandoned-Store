--!strict
--[[
	Os clientes que não são gente. Cada um tem sinais que dá para notar no caixa, e nenhum deles
	aparece nas câmeras. Recusado, vai embora; atendido (ou deixado esperando), volta mais tarde na
	mesma noite, para caçar. Tempos em segundos, valores em dólares.

	Os sinais (Tells):
	  Neck   - parado, o pescoço pende para o lado
	  Gaze   - parado, a cabeça acompanha quem está na loja, virando demais, e ele não pisca
	  Glide  - desliza sem mexer as pernas
	  Silent - os passos não fazem som
	  Echo   - repete a última frase dita no caixa
	Quem não tem rosto também é um deles, fora da noite dos sem rosto (ver RulesConfig).
]]
local ImpostorConfig = {
	Enabled = true,

	-- Por noite; a última posição vale para as seguintes. EasyTells vale só na primeira.
	PerNight = { 1, 1, 1, 2 },
	TellCount = { 2, 2, 1 },
	Tells = { "Neck", "Gaze", "Glide", "Silent", "Echo" },
	EasyTells = { "Neck", "Gaze", "Glide" },
	-- Este não basta sozinho: depende de alguém ter falado há pouco.
	NeverAlone = "Echo",

	-- Qual cliente da noite é o primeiro, e quantos vêm entre um e outro.
	First = { Min = 3, Max = 5 },
	Spacing = { Min = 4, Max = 6 },

	-- Para quem recusa o certo, e de quem recusa uma pessoa comum.
	Reward = 25,
	Fine = 10,

	-- A volta: só uma por noite. Se já houver uma caçada marcada para o encerramento, é ele quem vem.
	ReturnDelay = { Min = 35, Max = 60 },
	ReturnSeconds = 35,
	-- Sem outro susto há pelo menos isto.
	CalmSeconds = 20,
}

return table.freeze(ImpostorConfig)
