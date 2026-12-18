--!strict
-- Documentos que podem ser lidos. O mapa aponta para eles pelo atributo "DocumentId".
export type Document = {
	Title: string,
	Source: string,
	Body: string,
}

local Documents: { [string]: Document } = {
	EntranceNotice = {
		Title = "Horário de funcionamento",
		Source = "Green Market",
		Body = "Aberto 24 horas, todos os dias.\n\nEntre 22h e 6h o atendimento é feito por equipe reduzida. Agradecemos a paciência.\n\nEstamos contratando para o turno da madrugada. Não é necessário ter experiência.",
	},
	NightShiftRules = {
		Title = "Turno da madrugada",
		Source = "Quadro de funcionários",
		Body = "1. Confira o estoque antes de abrir os caixas.\n\n2. Mantenha as luzes da área de vendas acesas durante o expediente.\n\n3. Feche a câmara fria ao sair. Sempre.\n\n4. A porta ao lado dos banheiros não faz parte da loja. Não há nada para repor lá dentro.\n\n5. Se um cliente perguntar por um funcionário que não está na escala, diga que ele já foi embora.",
	},
	ManagerMemo = {
		Title = "Reposição de pessoal",
		Source = "Escritório do gerente",
		Body = "A rede aprovou seis vagas para a madrugada.\n\nSão as mesmas seis vagas do mês passado. Os armários já foram esvaziados e os crachás antigos, recolhidos.\n\nNão comentar com a equipe nova.",
	},
}

return table.freeze(Documents)
