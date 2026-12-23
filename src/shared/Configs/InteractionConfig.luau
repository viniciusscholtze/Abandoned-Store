--!strict
-- Regras de interação por tipo. O tipo vem do atributo "InteractionType" do objeto.
export type TypeConfig = {
	MaxDistance: number,
	HoldDuration: number,
	RequiresLineOfSight: boolean,
	-- Outra tecla e outro botão (nomes de Enum.KeyCode), para uma segunda ação no mesmo lugar.
	Key: string?,
	Button: string?,
}

local Types: { [string]: TypeConfig } = {
	-- O ponto de interação da porta fica dentro do vão, encoberto pela própria folha.
	Door = { MaxDistance = 8, HoldDuration = 0, RequiresLineOfSight = false },
	LightSwitch = { MaxDistance = 6, HoldDuration = 0, RequiresLineOfSight = true },
	Document = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	StockCrate = { MaxDistance = 6, HoldDuration = 0, RequiresLineOfSight = true },
	ReturnPoint = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	Shelf = { MaxDistance = 8, HoldDuration = 0, RequiresLineOfSight = true },
	Pump = { MaxDistance = 8, HoldDuration = 0, RequiresLineOfSight = true },
	Breaker = { MaxDistance = 7, HoldDuration = 2, RequiresLineOfSight = true },
	Terminal = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	-- Cada bagunça define o próprio HoldDuration (ver Messes).
	Mess = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	-- Segurar a tecla: RescueHold, em SurvivalConfig.
	Rescue = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	-- De dentro do armário a própria porta fica na frente.
	Hide = { MaxDistance = 6, HoldDuration = 0, RequiresLineOfSight = false },
	Radio = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	Checkout = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	-- Segurar, para ninguém ser recusado por engano.
	Refuse = {
		MaxDistance = 7,
		HoldDuration = 0.8,
		RequiresLineOfSight = true,
		Key = "R",
		Button = "ButtonY",
	},
	Scrap = { MaxDistance = 6, HoldDuration = 0, RequiresLineOfSight = true },
	Keypad = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	Gauge = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	Passage = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	CorridorExit = { MaxDistance = 9, HoldDuration = 0, RequiresLineOfSight = false },
	CorridorGoal = { MaxDistance = 8, HoldDuration = 1.2, RequiresLineOfSight = true },
	CameraConsole = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
}

local InteractionConfig = {
	-- Folga de distância no servidor para compensar a latência.
	DistanceTolerance = 4,
	-- Folga, em segundos, para a tecla segurada: o aviso de início pode chegar atrasado.
	HoldTolerance = 0.35,
	-- Intervalo mínimo entre interações do mesmo jogador, em segundos.
	MinInterval = 0.1,
	DoorSwingDuration = 0.55,
	Types = Types,
}

return table.freeze(InteractionConfig)
