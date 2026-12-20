--!strict
--[[
	Máquina de estados do Funcionário, só com regras. O AI/Hunter informa o que ele percebe a
	cada passo e faz o corpo obedecer.

	  Idle -> Patrol -> Detect -> Chase -> Attack -> Return -> Patrol
	                                 \-> Search -> Return

	Um golpe que erra volta a Chase.

	Goal é o ponto para onde ir. Em Patrol e Return fica nil quando o Hunter deve escolher um.
]]
local HunterBrain = {}

export type State = "Idle" | "Patrol" | "Detect" | "Chase" | "Attack" | "Search" | "Return"

export type Config = {
	read SightRange: number,
	read DetectNear: number,
	read DetectFar: number,
	read TrackSeconds: number,
	read LoseSeconds: number,
	read IdleSeconds: number,
	read SearchSeconds: number,
	read AttackRange: number,
	read AttackSeconds: number,
	read GraceSeconds: number,
}

export type Brain<T> = {
	State: State,
	Time: number, -- segundos no estado atual
	Awareness: number, -- 0 a 1; em 1, persegue
	Unseen: number, -- segundos desde que viu o alvo
	Blind: number, -- segundos que ainda ignora todo mundo
	Goal: T?,
}

export type Senses<T> = {
	CanSee: boolean,
	Distance: number, -- até o alvo visto
	Target: T?, -- onde o alvo está, mesmo fora da vista enquanto persegue
	Noise: T?,
	HasArrived: boolean, -- chegou ao Goal
}

function HunterBrain.new<T>(): Brain<T>
	return { State = "Idle" :: State, Time = 0, Awareness = 0, Unseen = 0, Blind = 0, Goal = nil :: T? }
end

local function enter<T>(brain: Brain<T>, state: State, goal: T?)
	brain.State, brain.Time, brain.Goal = state, 0, goal
end

local function getDetectSeconds(config: Config, distance: number): number
	local far = math.clamp(distance / config.SightRange, 0, 1)
	return config.DetectNear + (config.DetectFar - config.DetectNear) * far
end

-- Avança dt segundos. Retorna true se mudou de estado.
function HunterBrain.step<T>(brain: Brain<T>, config: Config, senses: Senses<T>, dt: number): boolean
	local before = brain.State
	brain.Time += dt
	brain.Blind = math.max(0, brain.Blind - dt)
	local canSee = senses.CanSee and brain.Blind == 0
	local state = brain.State

	if state == "Attack" then
		-- satisfy foi chamado se o golpe acertou; se errou, continua atrás.
		if brain.Time >= config.AttackSeconds then
			if brain.Blind > 0 then
				brain.Awareness = 0
				enter(brain, "Return", nil)
			else
				brain.Unseen = 0
				enter(brain, "Chase", senses.Target or brain.Goal)
			end
		end
	elseif state == "Chase" then
		brain.Unseen = if canSee then 0 else brain.Unseen + dt
		if brain.Unseen <= config.TrackSeconds then
			brain.Goal = senses.Target or brain.Goal
		end
		if canSee and senses.Distance <= config.AttackRange then
			enter(brain, "Attack", brain.Goal)
		elseif brain.Unseen >= config.LoseSeconds or brain.Goal == nil then
			brain.Awareness = 0
			enter(brain, "Search", brain.Goal)
		end
	elseif state == "Detect" then
		if canSee then
			brain.Goal = senses.Target
			brain.Awareness += dt / getDetectSeconds(config, senses.Distance)
		else
			brain.Awareness -= dt / config.DetectFar
		end
		if brain.Awareness >= 1 then
			brain.Unseen = 0
			enter(brain, "Chase", brain.Goal)
		elseif brain.Awareness <= 0 then
			brain.Awareness = 0
			enter(brain, "Search", brain.Goal)
		end
	elseif canSee then
		-- Quem já estava procurando reconhece mais rápido.
		brain.Awareness = if state == "Search" then 0.5 else 0.05
		enter(brain, "Detect", senses.Target)
	elseif senses.Noise ~= nil and brain.Blind == 0 then
		enter(brain, "Search", senses.Noise)
	elseif state == "Idle" then
		if brain.Time >= config.IdleSeconds then
			enter(brain, "Patrol", nil)
		end
	elseif state == "Search" then
		if brain.Time >= config.SearchSeconds then
			enter(brain, "Return", nil)
		end
	elseif senses.HasArrived then
		enter(brain, "Idle", nil)
	end
	return brain.State ~= before
end

-- Depois de derrubar alguém.
function HunterBrain.satisfy<T>(brain: Brain<T>, config: Config)
	brain.Blind = config.GraceSeconds
end

return HunterBrain
