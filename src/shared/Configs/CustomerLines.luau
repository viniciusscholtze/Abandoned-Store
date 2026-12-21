--!strict
-- O que os clientes dizem no caixa.
local CustomerLines = {
	-- Chance de um cliente comum dizer alguma coisa.
	NormalChance = 0.4,
	Normal = {
		"Boa noite.",
		"Ainda bem que vocês abrem de madrugada.",
		"Só isso, obrigado.",
		"Está tranquilo hoje, né?",
		"Pode ser sem sacola.",
		"Plantão puxado?",
	},
	-- Motoristas que não sabem abastecer.
	Fuel = {
		"Enche o tanque, por favor.",
		"Eu não sei mexer nisso. Você me ajuda?",
		"Completa pra mim?",
		"Pode abastecer? Não quero sair daqui.",
		"Coloca o de sempre.",
	},
	-- A loja tem três corredores.
	Strange = {
		"Onde fica o corredor 7?",
		"O outro funcionário já foi embora?",
		"Vocês fecharam a câmara fria?",
		"Eu já comprei isso aqui ontem. Com você.",
		"Tem alguém batendo. Você não vai abrir?",
		"Faz tempo que eu não saio daqui.",
		"Por que são quatro armários?",
	},
	Faceless = { "...", "Você está me vendo?", "Não olhe para trás." },
}

return table.freeze(CustomerLines)
