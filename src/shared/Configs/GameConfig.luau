--!strict
-- Parâmetros gerais da sessão.
local GameConfig = {
	MaxPlayers = 6,
	StoreId = "GreenMarket",
	MaxCarriedBoxes = 3,

	InitialNight = 1,
}

return table.freeze(GameConfig)
