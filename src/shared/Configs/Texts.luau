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
	["action.takeBox"] = "Pegar caixa",
	["action.restock"] = "Repor",
	["action.returnBoxes"] = "Devolver caixas",
	["action.scan"] = "Registrar item ({scanned}/{total})",
	["action.charge"] = "Receber {total}",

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
	["object.crate"] = "{product}: {quantity} no estoque",
	["object.returnPoint"] = "Devolução",
	["object.shelf"] = "{product}: {quantity} de {capacity}",
	["object.checkout"] = "Caixa {number}",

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

	["notify.handsFull"] = "Você já está com {count} caixas, o máximo que dá para carregar.",
	["notify.boxesReturned"] = "Caixas devolvidas ao estoque: {count}.",
	["notify.nothingToReturn"] = "Você não está carregando nenhuma caixa.",
	["notify.storageEmpty"] = "Acabou o estoque de {product}.",
	["notify.needBox"] = "Pegue uma caixa de {product} no depósito.",
	["notify.wrongShelf"] = "Esta prateleira é de {product}.",
	["notify.shelfFull"] = "A prateleira de {product} já está cheia.",

	["carry.title"] = "CAIXAS {count}/{max}",
	["carry.label"] = "{product} × {quantity}",

	["shelf.tag"] = "{product}   {price}",
	["crate.tag"] = "{product}\n{quantity}",

	["checkout.closed"] = "FECHADO",
	["checkout.idle"] = "LIVRE",
	["checkout.progress"] = "{scanned} de {total} itens",

	["document.close"] = "Fechar",
	["kick.storeFull"] = "Este supermercado já está com a equipe completa.",
}

return table.freeze(Texts)
