--!strict
-- Cair, ser resgatado e morrer. Tempos em segundos.
local SurvivalConfig = {
	-- Quanto tempo cada queda da noite espera por socorro; a última vale para as seguintes.
	BleedoutSeconds = { 45, 30, 18 },
	RescueHold = 3.5,
	-- Depois de se levantar, fica este tempo sem ser visto pela criatura.
	ProtectedSeconds = 5,

	-- Sozinho não há quem ajude: a pessoa se levanta por conta própria, esta quantidade de
	-- vezes por noite.
	SoloSecondChances = 1,
	SoloRecoverSeconds = 7,

	-- Com todos caídos, a noite acaba depois disto.
	TeamDownSeconds = 4,

	-- Armários: o ar acaba.
	HideSeconds = 22,
}

return table.freeze(SurvivalConfig)
