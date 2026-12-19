--!strict
-- Tags do CollectionService. O gerador do mapa usa este mesmo módulo.
local Tags = {
	Interactable = "Interactable",
	Door = "Door",
	LightFixture = "LightFixture",
	ProductShelf = "ProductShelf",
	StockCrate = "StockCrate",
	Checkout = "Checkout",
	-- Posta pelo InteractionService nos prompts que exigem linha de visão.
	SightPrompt = "SightPrompt",
	MessSpot = "MessSpot",
	CustomerSpawn = "CustomerSpawn",
	CustomerEntrance = "CustomerEntrance",
}

return table.freeze(Tags)
