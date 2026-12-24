--!strict
--[[
	Documentos que podem ser lidos e guardados no diário. O mapa aponta para eles pelo atributo
	DocumentId. Order é a ordem em que a história faz sentido, e MinNight, a primeira noite em que o
	papel está no lugar. Place = "Corridor" não fica no mapa: é dado pelo CorridorService.
]]
export type Document = {
	Order: number,
	MinNight: number?,
	Place: string?,
	Title: string,
	Source: string,
	Body: string,
}

local Documents: { [string]: Document } = {
	EntranceNotice = {
		Order = 1,
		Title = "Horário de funcionamento",
		Source = "Green Market",
		Body = "Aberto 24 horas, todos os dias.\n\nEntre 22h e 6h o atendimento é feito por equipe reduzida. Agradecemos a paciência.\n\nEstamos contratando para o turno da madrugada. Não é necessário ter experiência.",
	},
	NightShiftRules = {
		Order = 2,
		Title = "Turno da madrugada",
		Source = "Quadro de funcionários",
		Body = "1. Confira o estoque antes de abrir os caixas.\n\n2. Mantenha as luzes da área de vendas acesas durante o expediente.\n\n3. Feche a câmara fria ao sair. Sempre.\n\n4. A porta ao lado dos banheiros não faz parte da loja. Não há nada para repor lá dentro.\n\n5. Se um cliente perguntar por um funcionário que não está na escala, diga que ele já foi embora.",
	},
	ManagerMemo = {
		Order = 3,
		Title = "Reposição de pessoal",
		Source = "Escritório do gerente",
		Body = "A rede aprovou quatro vagas para a madrugada.\n\nSão as mesmas quatro vagas do mês passado. Os armários já foram esvaziados e os crachás antigos, recolhidos.\n\nNão comentar com a equipe nova.",
	},
	CashierNote = {
		Order = 4,
		Title = "Para quem ficar no caixa 1",
		Source = "Debaixo do balcão",
		Body = "Nem todo mundo que entra aqui é gente. Olhe bem antes de registrar.\n\nPescoço torto. A cabeça que vira demais para seguir você. Pernas que não mexem, ou passos sem som. Um deles só repetia o que o cliente de antes tinha dito.\n\nNa dúvida, corra até as câmeras: eles não aparecem na imagem.\n\nSe não for gente, recuse. Eu atendi um. Ele voltou na mesma noite.\n\nR.",
	},
	LockerLetter = {
		Order = 5,
		Title = "Carta que não foi enviada",
		Source = "Armário 04",
		Body = "Mãe, o serviço é tranquilo. Pagam direitinho.\n\nSó é esquisito que ninguém daqui se lembra do colega que treinou a gente. Perguntei por ele no escritório e o gerente disse que nunca houve treinamento.\n\nAcho que vi o colete dele ontem, atrás da porta do depósito. Tinha alguém dentro.",
	},
	DeliverySlip = {
		Order = 6,
		MinNight = 2,
		Title = "Nota de entrega 0007",
		Source = "Doca",
		Body = "Remetente: Central de Distribuição, corredor 7\n\n60 un. arroz\n48 un. detergente\n1 un. sem descrição. Manter no escuro. Não empilhar. Não responder.\n\nRecebido por: (a assinatura é um risco que sai da folha)",
	},
	CameraLog = {
		Order = 7,
		MinNight = 2,
		Title = "Registro das câmeras",
		Source = "Sala de segurança",
		Body = "01h12  Câmera 2: cliente parado há 40 min. Sem rosto na imagem. Fui até lá. Ninguém.\n\n02h03  Câmera 5: homem alto junto às bombas. Só se mexe quando troco de câmera.\n\n02h04  Mais perto.\n\n02h05  Desliguei o monitor.\n\n02h06  Ele está no reflexo.",
	},
	MaintenanceReport = {
		Order = 8,
		MinNight = 3,
		Title = "Laudo de manutenção",
		Source = "Gerador",
		Body = "A planta prevê três corredores de vendas. O medidor acusa consumo de iluminação em quatro.\n\nRefizemos a medição com a loja vazia. Quatro.\n\nO quarto circuito passa por trás da sala lacrada e tem 70 metros. O terreno tem 35.\n\nRecomendo não abrir a parede.",
	},
	ManagerDiary = {
		Order = 9,
		MinNight = 4,
		Title = "Anotações do gerente",
		Source = "Escritório do gerente",
		Body = "A rede liga todas as noites. Perguntam quantos ficaram.\n\nHoje eu disse: quatro. Desligaram satisfeitos.\n\nMinhas mangas estão curtas. O teto do escritório parece mais baixo a cada semana, e preciso inclinar a cabeça para entrar.\n\nO telefone toca quando alguém abre a minha porta. Não sei como eles sabem.",
	},
	NetworkLetter = {
		Order = 10,
		Title = "Aos gerentes de unidade",
		Source = "Sala lacrada",
		Body = "Cada unidade existe para manter um corredor fechado. O comércio é o que justifica a luz acesa, as portas abertas e gente circulando. Ele não atravessa onde há movimento.\n\nÀ noite o movimento cai. Por isso há um turno da madrugada.\n\nA equipe não precisa vencer nada. Precisa apenas estar lá.\n\nReponha o que faltar.",
	},
	CorridorSeven = {
		Order = 11,
		Title = "Corredor 7",
		Source = "Sala lacrada",
		Body = "Entramos quatro. As prateleiras têm os mesmos produtos da loja, na mesma ordem, com a nossa letra nas etiquetas.\n\nNo fundo há um balcão, e atrás dele alguém de avental sorri e espera. O crachá diz 7. Debaixo do número há um nome riscado.\n\nEra o meu.\n\nSe você está lendo isto, conte quantos são na sua equipe. Conte de novo quando sair.",
	},
	LastShift = {
		Order = 12,
		Place = "Corridor",
		Title = "Livro de ponto",
		Source = "Corredor 7",
		Body = "Todas as folhas têm a data de hoje.\n\nEntrada, 22h. Saída, em branco. Entrada, 22h. Saída, em branco. São quarenta páginas assim, com caligrafias diferentes.\n\nNa última folha, a tinta ainda está fresca. Os nomes são os da sua equipe, e a coluna da saída já foi riscada.\n\nNo rodapé, a lápis: \"Há uma chave no balcão. Ela desliga tudo. Ninguém que chegou até ela teve tempo de voltar andando.\"",
	},
}

return table.freeze(Documents)
