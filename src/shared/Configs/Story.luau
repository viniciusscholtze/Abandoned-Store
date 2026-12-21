--!strict
--[[
	A história, noite por noite. Uma noite pode ter uma regra (ver RulesConfig) ou abrir o corredor 7
	no encerramento (ver CorridorConfig). Depois da última de Nights, as de Later se repetem em ordem.

	Corridor: "Book" é buscar o livro de ponto; "Switch", desligar o corredor, o que leva ao final.
]]
export type Night = {
	Chapter: number,
	Title: string,
	Rule: string?,
	Corridor: string?,
}
export type Ending = { Title: string, Body: string }

local Nights: { Night } = {
	{ Chapter = 1, Title = "O primeiro turno" },
	{ Chapter = 1, Title = "Um funcionário a mais" },
	{ Chapter = 2, Title = "Clientes da madrugada", Rule = "Faceless" },
	{ Chapter = 2, Title = "Meia-luz", Rule = "Lights" },
	{ Chapter = 3, Title = "O quarto corredor", Corridor = "Book" },
	{ Chapter = 3, Title = "Silêncio", Rule = "Silence" },
	{ Chapter = 4, Title = "A última escala", Corridor = "Switch" },
}

local Later: { Night } = {
	{ Chapter = 5, Title = "Eles voltaram", Rule = "Faceless" },
	{ Chapter = 5, Title = "Mais uma noite" },
	{ Chapter = 5, Title = "Meia-luz", Rule = "Lights" },
	{ Chapter = 5, Title = "O corredor ainda está aqui", Corridor = "Switch" },
	{ Chapter = 5, Title = "Silêncio", Rule = "Silence" },
	{ Chapter = 5, Title = "Mais uma noite" },
}

local Endings: { [string]: Ending } = {
	Closed = {
		Title = "Corredor fechado",
		Body = "A luz do quarto circuito se apagou. O medidor voltou a marcar três corredores.\n\nDe manhã, a rede ligou. Perguntaram quantos ficaram. Vocês disseram a verdade, e do outro lado ninguém falou nada por muito tempo.\n\nOs quatro armários foram abertos. Havia um nome em cada um. Nenhum era o de vocês.\n\nA loja continua aberta 24 horas. Alguém precisa repor o que faltar.",
	},
	Open = {
		Title = "Escalados",
		Body = "Amanheceu, e o corredor continuou aceso.\n\nA rede ligou satisfeita. Disse que a unidade está em dia e que não é preciso contratar ninguém por enquanto.\n\nNo quadro de funcionários há uma escala nova, sem data para terminar. Os nomes estão com a letra de vocês.\n\nVocês não se lembram de ter escrito.",
	},
}

local Story = {
	Chapters = { "Turno da madrugada", "Quem compra a esta hora", "Atrás da parede", "A última escala", "Plantão" },
	Nights = Nights,
	Later = Later,
	-- A noite que termina em um dos finais.
	LastNight = 7,
	-- O que se precisa saber, sempre à vista durante a noite. Corridor vale para as duas formas.
	Rules = {
		Faceless = { Name = "NÃO OLHE PARA O ROSTO DELES", Detail = "Hoje todos os clientes são altos e não têm rosto. Atenda olhando para o balcão." },
		Lights = { Name = "NÃO DEIXE NENHUMA ÁREA NO ESCURO", Detail = "As luzes vão se apagar sozinhas. Corra até o interruptor antes que algo entre." },
		Silence = { Name = "NÃO CORRA", Detail = "Com a loja aberta, eles escutam quem corre. Ande." },
		Corridor = { Name = "HÁ UM CORREDOR A MAIS", Detail = "No encerramento, uma passagem se abre dentro da sala lacrada." },
	} :: { [string]: { Name: string, Detail: string } },
	Endings = Endings,
}

return table.freeze(Story)
