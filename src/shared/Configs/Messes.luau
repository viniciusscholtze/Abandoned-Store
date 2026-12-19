--!strict
--[[
	Bagunças da loja. O modelo de cada tipo está em ServerStorage/Messes e os lugares em que
	aparece são marcados no mapa com a tag MessSpot. Tempos em segundos.
]]
export type Mess = {
	ActionKey: string,
	ObjectKey: string,
	Work: string, -- trabalho informado ao TaskService (ver Tasks)
	HoldDuration: number,
	Weight: number, -- quantas vezes entra em cada rodada do sorteio
}

local Kinds: { [string]: Mess } = {
	Stain = { ActionKey = "action.clean", ObjectKey = "object.stain", Work = "Clean", HoldDuration = 1.6, Weight = 3 },
	Trash = { ActionKey = "action.collect", ObjectKey = "object.trash", Work = "Clean", HoldDuration = 0.8, Weight = 2 },
	EmptyBox = {
		ActionKey = "action.collect",
		ObjectKey = "object.emptyBox",
		Work = "TidyBox",
		HoldDuration = 0.8,
		Weight = 3,
	},
	Cart = { ActionKey = "action.storeCart", ObjectKey = "object.cart", Work = "Clean", HoldDuration = 1.2, Weight = 1 },
	Equipment = {
		ActionKey = "action.clean",
		ObjectKey = "object.equipment",
		Work = "Clean",
		HoldDuration = 1.6,
		Weight = 1,
	},
	Expired = {
		ActionKey = "action.discard",
		ObjectKey = "object.expired",
		Work = "Clean",
		HoldDuration = 1,
		Weight = 1,
	},
}

local Messes = {
	Kinds = Kinds,
	-- Quantidade no começo da noite e limite simultâneo.
	InitialBase = 4,
	InitialPerPlayer = 2,
	MaxBase = 6,
	MaxPerPlayer = 2,
	-- Durante o expediente surge uma a cada intervalo, mais rápido com mais gente.
	SpawnInterval = { Min = 14, Max = 22 },
	SpeedPerExtraPlayer = 0.35,
	-- Nada surge a menos desta distância de um jogador.
	MinPlayerDistance = 12,
	-- Unidades vencidas retiradas da prateleira por vez.
	ExpiredUnits = 2,
}

return table.freeze(Messes)
