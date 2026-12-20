--!strict
--[[
	Equipamentos comprados com o dinheiro do jogador no computador do depósito. Ficam para sempre.
	Quem os tem recebe o atributo Own<Id>. UnlockNight e UnlockClues: ver Modules/Unlocks.
]]
export type Item = {
	Order: number,
	Name: string,
	Description: string,
	Price: number,
	UnlockNight: number?,
	UnlockClues: number?,
	-- Tecla e botão do controle; sem eles, o efeito é automático.
	Key: Enum.KeyCode?,
	Button: Enum.KeyCode?,
}

local Equipment = {
	Items = {
		Flashlight = {
			Order = 1,
			Name = "Lanterna",
			Description = "Ilumina o caminho. A bateria dura pouco e recarrega desligada",
			Price = 120,
			Key = Enum.KeyCode.F,
			Button = Enum.KeyCode.DPadLeft,
		},
		Decoy = {
			Order = 2,
			Name = "Rádio de pilha",
			Description = "Deixe no chão para atrair quem está caçando. Um por noite",
			Price = 180,
			UnlockNight = 2,
			Key = Enum.KeyCode.G,
			Button = Enum.KeyCode.DPadRight,
		},
		MedKit = {
			Order = 3,
			Name = "Kit de socorros",
			Description = "Uma vez por noite, levante-se sem ajuda",
			Price = 260,
			UnlockClues = 4,
		},
	} :: { [string]: Item },

	-- Segundos de luz com a bateria cheia, e para recarregá-la.
	BatterySeconds = 75,
	RechargeSeconds = 40,
	-- Abaixo disto não dá para acender.
	MinBattery = 0.12,

	DecoySeconds = 12,
}

return table.freeze(Equipment)
