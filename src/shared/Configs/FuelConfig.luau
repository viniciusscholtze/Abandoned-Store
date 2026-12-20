--!strict
-- Posto de gasolina. Tempos em segundos, valores em dólares.
local FuelConfig = {
	Enabled = true,

	-- Durante o expediente chega um carro a cada intervalo, se houver bomba livre.
	SpawnInterval = { Min = 100, Max = 140 },
	SpeedPerExtraPlayer = 0.3,

	-- Chance de o motorista não saber abastecer e esperar por um funcionário.
	-- Nunca há mais motoristas esperando do que jogadores, nem dois seguidos que se viram sozinhos.
	NeedsHelpChance = 0.65,
	Amounts = { 30, 40, 50, 60 },
	PricePerLiter = 5.89,

	-- Quem abastece sozinho leva SelfSeconds. Com ajuda são FillSeconds, e o funcionário precisa
	-- ficar a até Reach studs da bomba, ou o abastecimento para.
	SelfSeconds = 10,
	FillSeconds = 9,
	Reach = 13,

	-- Quanto espera antes de desistir, e de quanto em quanto tempo buzina.
	Patience = 90,
	HonkInterval = 28,
	-- Chance de entrar na loja depois de abastecer.
	ShopAfterChance = 0.45,
}

return table.freeze(FuelConfig)
