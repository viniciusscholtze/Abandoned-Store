--!strict
-- Posto de gasolina. Tempos em segundos, valores em dólares.
local FuelConfig = {
	Enabled = true,

	-- Durante o expediente chega um carro a cada intervalo, se houver bomba livre.
	SpawnInterval = { Min = 26, Max = 42 },
	SpeedPerExtraPlayer = 0.3,

	-- Chance de o motorista não saber abastecer e esperar por um funcionário.
	NeedsHelpChance = 0.65,
	Amounts = { 30, 40, 50, 60 },
	PricePerLiter = 5.89,

	-- Quem abastece sozinho leva SelfSeconds. Com ajuda são FillSeconds, e o funcionário precisa
	-- ficar a até Reach studs da bomba, ou o abastecimento para.
	SelfSeconds = 10,
	FillSeconds = 9,
	Reach = 13,

	-- Quanto espera antes de desistir, e de quanto em quanto tempo buzina.
	Patience = 70,
	HonkInterval = 16,
	-- Chance de entrar na loja depois de abastecer.
	ShopAfterChance = 0.45,
}

return table.freeze(FuelConfig)
