--!strict
--[[
	Acontecimentos do terror. O que cada um faz está em ServerScriptService/Horror, pelo Id.

	Sem Trigger, são sorteados pelo HorrorDirector de tempos em tempos. Com Trigger, respondem a
	algo que um jogador acabou de fazer:
	  Door (abriu uma porta de serviço), Checkout (registrou um item), Delivery (chegou um pedido),
	  Sealed (entrou na sala lacrada pela primeira vez)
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
	RestNights: number?, -- noites sem ele depois de uma em que apareceu
	Group: string?, -- divide MaxPerNight e RestNights com os do mesmo grupo
	Trigger: string?,
	Chance: number?, -- de responder ao Trigger
	Major: boolean?, -- susto: alguém precisa ver para contar
	-- Criatura cujo aviso pode vir antes (ver OmenConfig). Nos que respondem a um Trigger, ouvir o
	-- aviso há pouco troca Chance por ArmedChance.
	Omen: string?,
	ArmedChance: number?,
}

local WITH_CUSTOMERS = { "Shift" }
local AFTER_OPENING = { "Shift", "Closing" }

local HorrorEvents: { Event } = {
	-- Reações ao jogador
	-- Raros de propósito: o Repositor, uma vez em noites alternadas; o Rastejante, uma vez por
	-- noite, de um lugar que muda.
	{ Id = "DoorAmbush", Trigger = "Door", Omen = "Stocker", Chance = 0.09, ArmedChance = 0.4, Min = 18, MinNight = 1, Cooldown = 200, Weight = 1, Relief = 8, Major = true, MaxPerNight = 1, RestNights = 1 },
	{ Id = "CheckoutCrawler", Group = "Crawler", Trigger = "Checkout", Omen = "Crawler", Chance = 0.06, ArmedChance = 0.2, Min = 20, MinNight = 1, Cooldown = 200, Weight = 1, Relief = 8, Major = true, MaxPerNight = 1 },
	{ Id = "CargoThing", Trigger = "Delivery", Omen = "Cargo", Chance = 0.5, ArmedChance = 0.9, Min = 14, MinNight = 1, Cooldown = 150, Weight = 1, Relief = 5, Major = true, MaxPerNight = 1 },

	{ Id = "SealedGuest", Trigger = "Sealed", Min = 0, MinNight = 1, Cooldown = 200, Weight = 1, Relief = 8, Major = true, MaxPerNight = 1 },

	{ Id = "InYourFace", Trigger = "Overdue", Min = 10, MinNight = 1, Cooldown = 20, Weight = 1, Relief = 3, Major = true, MaxPerNight = 2 },

	-- Sustos sorteados
	{ Id = "BehindYou", Omen = "Watcher", Min = 18, MinNight = 1, Cooldown = 110, Weight = 4, Relief = 4, Major = true, MaxPerNight = 2 },
	{ Id = "WindowKnock", Min = 15, MinNight = 1, Cooldown = 110, Weight = 3, Relief = 2, Major = true, MaxPerNight = 2 },
	{ Id = "CeilingCrawler", Group = "Crawler", Omen = "Crawler", Min = 24, MinNight = 1, Cooldown = 200, Weight = 2, Relief = 8, Major = true, MaxPerNight = 1 },
	{ Id = "FloorCrawler", Group = "Crawler", Omen = "Crawler", Min = 24, MinNight = 1, Cooldown = 200, Weight = 2, Relief = 8, Major = true, MaxPerNight = 1 },
	{ Id = "ManagerInOffice", Min = 16, MinNight = 1, Cooldown = 150, Weight = 4, Relief = 5, Major = true, MaxPerNight = 1 },
	{ Id = "ForbiddenVisitor", Min = 24, MinNight = 1, Phases = AFTER_OPENING, Cooldown = 120, Weight = 2, Relief = 3, Major = true, MaxPerNight = 1 },
	{ Id = "LightsChase", Omen = "Manager", Min = 26, MinNight = 1, Cooldown = 150, Weight = 3, Relief = 4, Major = true, MaxPerNight = 1 },

	-- Clima
	-- O aviso de uma criatura, sem que ela venha em seguida.
	{ Id = "FalseOmen", Min = 12, MinNight = 1, Cooldown = 60, Weight = 4, Relief = 0, MaxPerNight = 3 },
	{ Id = "DistantNoise", Min = 0, MinNight = 1, Cooldown = 45, Weight = 3, Relief = 0 },
	{ Id = "LightFlicker", Min = 4, MinNight = 1, Cooldown = 70, Weight = 2, Relief = 0 },
	{ Id = "DoorOpens", Min = 8, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0 },
	{ Id = "CartRolls", Min = 10, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0, MaxPerNight = 2 },
	{ Id = "SealedKnock", Min = 14, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0 },
	{ Id = "MonitorStatic", Min = 16, MinNight = 1, Cooldown = 100, Weight = 1, Relief = 0 },
	{ Id = "Whisper", Min = 18, MinNight = 1, Cooldown = 50, Weight = 2, Relief = 0 },
	-- O que muda fica mudado até amanhecer (ver Horror/StoreChanges).
	{ Id = "StoreChanges", Min = 12, MinNight = 1, Cooldown = 60, Weight = 4, Relief = 0, MaxPerNight = 3 },
	{ Id = "ShelfCorrupts", Min = 22, MinNight = 1, Cooldown = 80, Weight = 2, Relief = 0 },
	{ Id = "Silence", Min = 24, MinNight = 1, Cooldown = 120, Weight = 1, Relief = 0 },
	{ Id = "ImpossibleRequest", Min = 20, MinNight = 1, Phases = WITH_CUSTOMERS, Cooldown = 70, Weight = 1, Relief = 0 },
	{ Id = "FacelessCustomer", Min = 30, MinNight = 1, Phases = WITH_CUSTOMERS, Cooldown = 80, Weight = 2, Relief = 0, MaxPerNight = 1 },
	{ Id = "EmptyCar", Min = 28, MinNight = 1, Phases = AFTER_OPENING, Cooldown = 160, Weight = 1, Relief = 0, MaxPerNight = 1 },
	{ Id = "ZoneOutage", Min = 32, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 3 },
	-- Obriga alguém a ir ao pátio, no escuro.
	{ Id = "Blackout", Min = 42, MinNight = 2, Cooldown = 240, Weight = 6, Relief = 15, MaxPerNight = 1 },
}

return HorrorEvents
