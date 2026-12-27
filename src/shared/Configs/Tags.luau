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
	FuelPump = "FuelPump",
	ParkingStall = "ParkingStall",
	Car = "Car",
	Cart = "Cart",
	AisleSign = "AisleSign",
	Poster = "Poster",
	SecurityScreen = "SecurityScreen",
	DockDoor = "DockDoor",
	Creature = "Creature",
	-- Lugares de ruídos e aparições, pelo atributo Kind.
	HorrorSpot = "HorrorSpot",
	MessSpot = "MessSpot",
	-- Por onde o Funcionário patrulha, e onde dá para se esconder dele.
	PatrolPoint = "PatrolPoint",
	HideSpot = "HideSpot",
	-- Onde podem estar os papéis da senha, e de onde filmam as câmeras (atributo Order).
	ScrapSpot = "ScrapSpot",
	CameraSpot = "CameraSpot",
	CustomerSpawn = "CustomerSpawn",
	CustomerEntrance = "CustomerEntrance",
}

return table.freeze(Tags)
