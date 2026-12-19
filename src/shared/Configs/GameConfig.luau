--!strict
-- Parâmetros gerais da sessão.
local GameConfig = {
	MaxPlayers = 6,
	StoreId = "GreenMarket",
	MaxCarriedBoxes = 3,

	-- Estado com que toda sessão começa. O relógio fica parado até existir o ciclo de noites.
	InitialNight = 1,
	InitialClockMinutes = 22 * 60,
}

return table.freeze(GameConfig)
