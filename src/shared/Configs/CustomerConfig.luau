--!strict
-- Ritmo e comportamento dos clientes. Tempos em segundos, distâncias em studs.
local CustomerConfig = {
	Enabled = true,

	-- Clientes simultâneos: BaseActive + PerPlayer por jogador, até MaxActive.
	BaseActive = 3,
	PerPlayer = 1,
	MaxActive = 8,

	-- Só chegam clientes durante o expediente, mais rápido com mais jogadores.
	SpawnInterval = { Min = 10, Max = 18 },
	SpeedPerExtraPlayer = 0.25,

	-- Chance de vir de carro só para comprar, se houver vaga. MaxCars inclui os das bombas.
	CarChance = 0.08,
	MaxCars = 2,
	CarColors = { "7C1F24", "27406B", "C9CCD0", "2C2F33", "5F6B4E", "8A7B5E" },

	WalkSpeed = 7,
	BrowseTime = { Min = 1.5, Max = 3 },
	DistinctProducts = { Min = 1, Max = 4 },
	UnitsPerProduct = { Min = 1, Max = 2 },

	-- Tempo parado na fila ou no caixa até desistir da compra.
	Patience = 150,

	-- Um caixa aberto para cada tantos jogadores, para ninguém precisar cobrir vários sozinho.
	PlayersPerCheckout = 2,

	-- Cores de pele, camisa e calça sorteadas ao criar cada corpo.
	SkinColors = { "F2D3B8", "E0AC86", "C58C62", "8D5B3C", "5C3A28" },
	ShirtColors = { "3E5C76", "7A3B3B", "556B4A", "8A7A5C", "4B4453", "A0683C", "5A6670" },
	PantsColors = { "2B2F3A", "3B3A36", "4A4F5C", "52463A" },
}

return table.freeze(CustomerConfig)
