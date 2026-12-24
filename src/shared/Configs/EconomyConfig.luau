--!strict
-- Recompensas do fim da noite e preço das mercadorias. Valores em dólares.
local EconomyConfig = {
	-- Ações de trabalho na noite para não contar como inativo.
	MinActions = 3,
	Participation = 30,
	Survival = 20,
	-- Parte do pagamento que sobra quando alguém da equipe morre e quando a noite fracassa.
	CasualtyFactor = 0.8,
	FailedFactor = 0.4,

	-- Bônus de desempenho por unidade de trabalho, até o limite.
	PerformancePerWork = {
		Restock = 0.25,
		Serve = 3,
		Clean = 3,
		TidyBox = 2,
		Repair = 10,
		Fuel = 6,
		Inspect = 2,
		Patrol = 4,
	} :: { [string]: number },
	MaxPerformance = 50,

	-- Para quem lê um documento pela primeira vez, e para cada um na primeira vez em que a equipe
	-- abre a sala lacrada.
	ClueReward = 15,
	SealedReward = 150,

	-- Pedidos ao fornecedor: custo em relação ao preço de venda e caixas por pedido.
	WholesaleFactor = 0.5,
	BoxesPerOrder = 2,
	-- O depósito aceita até tantas vezes o estoque inicial de cada produto.
	MaxStorageFactor = 2,
	-- Com até esta parte da prateleira cheia, a pilha do produto pede reposição no depósito.
	LowShelfRatio = 0.4,
}

return table.freeze(EconomyConfig)
