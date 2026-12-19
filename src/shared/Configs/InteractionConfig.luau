--!strict
-- Regras de interação por tipo. O tipo vem do atributo "InteractionType" do objeto.
export type TypeConfig = {
	MaxDistance: number,
	HoldDuration: number,
	RequiresLineOfSight: boolean,
}

local Types: { [string]: TypeConfig } = {
	-- O ponto de interação da porta fica dentro do vão, encoberto pela própria folha.
	Door = { MaxDistance = 8, HoldDuration = 0, RequiresLineOfSight = false },
	LightSwitch = { MaxDistance = 6, HoldDuration = 0, RequiresLineOfSight = true },
	Document = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	StockCrate = { MaxDistance = 6, HoldDuration = 0, RequiresLineOfSight = true },
	ReturnPoint = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	Shelf = { MaxDistance = 8, HoldDuration = 0, RequiresLineOfSight = true },
	Terminal = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	-- Cada bagunça define o próprio HoldDuration (ver Messes).
	Mess = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
	Checkout = { MaxDistance = 7, HoldDuration = 0, RequiresLineOfSight = true },
}

local InteractionConfig = {
	-- Folga de distância no servidor para compensar a latência.
	DistanceTolerance = 4,
	-- Intervalo mínimo entre interações do mesmo jogador, em segundos.
	MinInterval = 0.2,
	DoorSwingDuration = 0.55,
	Types = Types,
}

return table.freeze(InteractionConfig)
