--!strict
--[[
	Melhorias compradas no computador do depósito.
	Team usa o caixa da equipe e vale para a loja; Personal usa o dinheiro do jogador.
	Values é o efeito em cada nível, e Base o efeito sem a melhoria. UnlockNight e UnlockClues:
	ver Modules/Unlocks. Todas são salvas (ver PlayerDataService).
]]
export type Upgrade = {
	Scope: "Team" | "Personal",
	Order: number,
	Name: string,
	Description: string,
	Base: number,
	Values: { number },
	Prices: { number },
	UnlockNight: number?,
	UnlockClues: number?,
}

local Upgrades: { [string]: Upgrade } = {
	Scanner = {
		Scope = "Team",
		Order = 1,
		Name = "Leitor duplo",
		Description = "Os caixas registram dois itens por vez",
		Base = 1,
		Values = { 2 },
		Prices = { 250 },
	},
	Shelves = {
		Scope = "Team",
		Order = 2,
		Name = "Prateleiras reforçadas",
		Description = "Cabem 25% mais produtos por nível",
		Base = 1,
		Values = { 1.25, 1.5 },
		Prices = { 300, 600 },
	},
	Advertising = {
		Scope = "Team",
		Order = 3,
		Name = "Propaganda",
		Description = "Mais clientes na loja ao mesmo tempo",
		Base = 0,
		Values = { 1, 2 },
		Prices = { 250, 500 },
	},
	Delivery = {
		Scope = "Team",
		Order = 4,
		Name = "Entrega expressa",
		Description = "Pedidos chegam em 10 segundos, e não em 30",
		Base = 30,
		Values = { 10 },
		Prices = { 150 },
	},
	Stamina = {
		Scope = "Personal",
		Order = 1,
		Name = "Fôlego",
		Description = "Correr cansa 20% menos por nível",
		Base = 1,
		Values = { 0.8, 0.6 },
		Prices = { 120, 240 },
	},
	Speed = {
		Scope = "Personal",
		Order = 2,
		Name = "Tênis confortável",
		Description = "Ande e corra 6% mais rápido por nível",
		Base = 1,
		Values = { 1.06, 1.12 },
		Prices = { 150, 300 },
	},
	Badge = {
		Scope = "Personal",
		Order = 3,
		Name = "Crachá de veterano",
		Description = "Ganhe 10% mais no fim da noite por nível",
		Base = 1,
		Values = { 1.1, 1.2 },
		Prices = { 200, 400 },
		UnlockNight = 3,
	},
}

return table.freeze(Upgrades)
