--!strict
-- Todos os textos curtos da interface, por chave.
local Texts: { [string]: string } = {
	["hud.night"] = "NOITE {night}",
	["hud.money"] = "Seu dinheiro",
	["hud.teamMoney"] = "Caixa da equipe",
	["hud.tasks"] = "TAREFAS",
	["hud.noTasks"] = "Nenhuma tarefa no momento",
	["hud.stamina"] = "FÔLEGO",
	["hud.sprint"] = "CORRER",

	["interaction.touch"] = "TOQUE",
	["action.open"] = "Abrir",
	["action.close"] = "Fechar",
	["action.tryOpen"] = "Tentar abrir",
	["action.lightOn"] = "Acender",
	["action.lightOff"] = "Apagar",
	["action.read"] = "Ler",

	["object.entrance"] = "Entrada",
	["object.staffDoor"] = "Acesso de funcionários",
	["object.storage"] = "Depósito",
	["object.coldRoom"] = "Câmara fria",
	["object.staffRoom"] = "Sala de funcionários",
	["object.office"] = "Escritório do gerente",
	["object.security"] = "Sala de segurança",
	["object.bathroomA"] = "Banheiro A",
	["object.bathroomB"] = "Banheiro B",
	["object.sealedDoor"] = "Porta sem identificação",
	["object.lightSwitch"] = "Luzes: {zone}",
	["object.notice"] = "Aviso",
	["object.memo"] = "Memorando",

	["zone.Sales"] = "área de vendas",
	["zone.Corridor"] = "corredor",
	["zone.Storage"] = "depósito",
	["zone.ColdRoom"] = "câmara fria",
	["zone.StaffRoom"] = "funcionários",
	["zone.Office"] = "escritório",
	["zone.Security"] = "segurança",
	["zone.BathroomA"] = "banheiro A",
	["zone.BathroomB"] = "banheiro B",

	["notify.doorLocked"] = "Trancada. A fechadura é nova, e o resto da porta não.",

	["document.close"] = "Fechar",
	["kick.storeFull"] = "Este supermercado já está com a equipe completa.",
}

return table.freeze(Texts)
