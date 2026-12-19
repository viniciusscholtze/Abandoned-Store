--!strict
--[[
	Acontecimentos do terror. O que cada um faz está em ServerScriptService/Horror, pelo Id.

	Sem Trigger, são sorteados pelo HorrorDirector de tempos em tempos. Com Trigger, respondem a
	algo que um jogador acabou de fazer:
	  Door (abriu uma porta de serviço), Fueling (ligou uma bomba), Delivery (chegou um pedido)
	Overdue é do próprio diretor: faz tempo demais que ninguém leva um susto.
]]
export type Event = {
	Id: string,
	-- Faixa de tensão em que pode acontecer.
	Min: number,
	Max: number?,
	MinNight: number,
	MaxNight: number?,
	-- Fases permitidas; sem esta lista, qualquer uma.
	Phases: { string }?,
	-- Estabelecimentos em que existe; sem esta lista, todos.
	Stores: { string }?,
	Cooldown: number, -- segundos até poder se repetir
	Weight: number,
	Relief: number, -- tensão aliviada depois
	MaxPerNight: number?,
	Trigger: string?,
	Chance: number?, -- de responder ao Trigger
	Major: boolean?, -- susto: alguém precisa ver para contar
	Waits: boolean?, -- fica à espera de ser visto, sem impedir outros enquanto isso
}

local WITH_CUSTOMERS = { "Shift" }
local AFTER_OPENING = { "Shift", "Closing" }

local HorrorEvents: { Event } = {
	-- Reações ao jogador
	{ Id = "DoorAmbush", Trigger = "Door", Chance = 0.34, Min = 12, MinNight = 1, Cooldown = 40, Weight = 1, Relief = 4, Major = true },
	{ Id = "PumpStalker", Trigger = "Fueling", Chance = 0.7, Min = 14, MinNight = 1, Cooldown = 45, Weight = 1, Relief = 5, Major = true },
	{ Id = "CargoThing", Trigger = "Delivery", Chance = 0.6, Min = 14, MinNight = 1, Cooldown = 60, Weight = 1, Relief = 5, Major = true },

	{ Id = "InYourFace", Trigger = "Overdue", Min = 10, MinNight = 1, Cooldown = 0, Weight = 1, Relief = 3, Major = true },

	-- Sustos sorteados
	{ Id = "BehindYou", Min = 18, MinNight = 1, Cooldown = 45, Weight = 4, Relief = 4, Major = true },
	{ Id = "WindowKnock", Min = 15, MinNight = 1, Cooldown = 55, Weight = 3, Relief = 2, Major = true, Waits = true },
	{ Id = "StockerSeen", Min = 16, MinNight = 1, Cooldown = 45, Weight = 4, Relief = 4, Major = true, Waits = true },
	{ Id = "Watcher", Min = 15, MinNight = 1, Cooldown = 60, Weight = 2, Relief = 2, Major = true, Waits = true },
	{ Id = "CeilingCrawler", Min = 24, MinNight = 1, Cooldown = 60, Weight = 4, Relief = 4, Major = true },
	{ Id = "ManagerInOffice", Min = 22, MinNight = 1, Cooldown = 110, Weight = 2, Relief = 5, Major = true, Waits = true },
	{ Id = "ForbiddenVisitor", Min = 24, MinNight = 1, Phases = AFTER_OPENING, Cooldown = 70, Weight = 2, Relief = 3, Major = true, Waits = true },
	{ Id = "LightsChase", Min = 26, MinNight = 1, Cooldown = 75, Weight = 3, Relief = 4, Major = true },

	-- Clima
	{ Id = "DistantNoise", Min = 0, MinNight = 1, Cooldown = 25, Weight = 3, Relief = 0 },
	{ Id = "LightFlicker", Min = 4, MinNight = 1, Cooldown = 35, Weight = 2, Relief = 0 },
	{ Id = "DoorOpens", Min = 8, MinNight = 1, Cooldown = 60, Weight = 2, Relief = 0 },
	{ Id = "CartRolls", Min = 10, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0, MaxPerNight = 2 },
	{ Id = "SealedKnock", Min = 14, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0 },
	{ Id = "MonitorStatic", Min = 16, MinNight = 1, Cooldown = 100, Weight = 1, Relief = 0 },
	{ Id = "Whisper", Min = 18, MinNight = 1, Cooldown = 50, Weight = 2, Relief = 0 },
	{ Id = "SignChanges", Min = 20, MinNight = 1, Cooldown = 120, Weight = 1, Relief = 0 },
	{ Id = "ShelfCorrupts", Min = 22, MinNight = 1, Cooldown = 80, Weight = 2, Relief = 0 },
	{ Id = "Silence", Min = 24, MinNight = 1, Cooldown = 120, Weight = 1, Relief = 0 },
	{ Id = "ImpossibleRequest", Min = 20, MinNight = 1, Phases = WITH_CUSTOMERS, Cooldown = 70, Weight = 1, Relief = 0 },
	{ Id = "FacelessCustomer", Min = 30, MinNight = 1, Phases = WITH_CUSTOMERS, Cooldown = 80, Weight = 2, Relief = 0 },
	{ Id = "EmptyCar", Min = 28, MinNight = 1, Phases = AFTER_OPENING, Cooldown = 160, Weight = 1, Relief = 0, MaxPerNight = 1 },
	{ Id = "ZoneOutage", Min = 32, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 3 },
	-- Obriga alguém a ir ao pátio, no escuro.
	{ Id = "Blackout", Min = 42, MinNight = 2, Cooldown = 240, Weight = 6, Relief = 15, MaxPerNight = 1 },
}

return HorrorEvents
