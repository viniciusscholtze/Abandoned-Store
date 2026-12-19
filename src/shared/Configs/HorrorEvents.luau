--!strict
--[[
	Acontecimentos que o HorrorDirector pode escolher. O que cada um faz está em
	ServerScriptService/Horror, pelo mesmo Id.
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
}

local WITH_CUSTOMERS = { "Shift" }
local AFTER_OPENING = { "Shift", "Closing" }

local HorrorEvents: { Event } = {
	{ Id = "DistantNoise", Min = 0, MinNight = 1, Cooldown = 25, Weight = 4, Relief = 0 },
	{ Id = "LightFlicker", Min = 4, MinNight = 1, Cooldown = 35, Weight = 3, Relief = 0 },
	{ Id = "DoorOpens", Min = 8, MinNight = 1, Cooldown = 60, Weight = 2, Relief = 0 },
	{ Id = "CartRolls", Min = 10, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0, MaxPerNight = 3 },
	{ Id = "SealedKnock", Min = 14, MinNight = 1, Cooldown = 100, Weight = 2, Relief = 0 },
	{ Id = "MonitorStatic", Min = 16, MinNight = 1, Cooldown = 90, Weight = 1, Relief = 0 },
	{ Id = "Whisper", Min = 21, MinNight = 1, Cooldown = 60, Weight = 2, Relief = 4 },
	{ Id = "SignChanges", Min = 22, MinNight = 1, Cooldown = 120, Weight = 2, Relief = 0 },
	{ Id = "ShelfCorrupts", Min = 25, MinNight = 1, Cooldown = 90, Weight = 2, Relief = 0 },
	{ Id = "Silence", Min = 28, MinNight = 1, Cooldown = 130, Weight = 2, Relief = 8 },
	{ Id = "ImpossibleRequest", Min = 35, MinNight = 2, Phases = WITH_CUSTOMERS, Cooldown = 80, Weight = 2, Relief = 0 },
	-- Só na primeira noite, uma vez, no encerramento.
	{ Id = "FirstGlimpse", Min = 28, MinNight = 1, MaxNight = 1, Phases = { "Closing" }, Cooldown = 60, Weight = 6, Relief = 6, MaxPerNight = 1 },
	{ Id = "EmptyCar", Min = 34, MinNight = 2, Phases = AFTER_OPENING, Cooldown = 200, Weight = 1, Relief = 0, MaxPerNight = 1 },
	{ Id = "Watcher", Min = 36, MinNight = 2, Phases = AFTER_OPENING, Cooldown = 110, Weight = 2, Relief = 8 },
	{ Id = "FacelessCustomer", Min = 38, MinNight = 2, Phases = WITH_CUSTOMERS, Cooldown = 100, Weight = 2, Relief = 0 },
	{ Id = "StockerSeen", Min = 40, MinNight = 2, Cooldown = 110, Weight = 3, Relief = 12 },
	{ Id = "CargoThing", Min = 42, MinNight = 2, Cooldown = 150, Weight = 2, Relief = 14, MaxPerNight = 2 },
	{ Id = "ManagerInOffice", Min = 44, MinNight = 2, Cooldown = 160, Weight = 2, Relief = 14, MaxPerNight = 2 },
	{ Id = "ForbiddenVisitor", Min = 45, MinNight = 2, Phases = AFTER_OPENING, Cooldown = 110, Weight = 2, Relief = 12 },
	{ Id = "CeilingCrawler", Min = 52, MinNight = 3, Cooldown = 90, Weight = 3, Relief = 16, MaxPerNight = 2 },
	{ Id = "ZoneOutage", Min = 45, MinNight = 2, Cooldown = 100, Weight = 2, Relief = 8 },
	{ Id = "Blackout", Min = 60, MinNight = 4, Cooldown = 300, Weight = 5, Relief = 40, MaxPerNight = 1 },
}

return HorrorEvents
