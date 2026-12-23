--!strict
-- Contas do HorrorDirector: tensão, intervalo e escolha do próximo acontecimento.
local HorrorModel = {}

type Config = {
	read Difficulty: number,
	read Nights: { { From: number, To: number } },
	read TensionPerExtraPlayer: number,
	read Interval: { Calm: number, Intense: number },
}

export type Gap = { Weight: number, Min: number, Max: number, IsLull: boolean?, IsDouble: boolean? }

type Event = {
	Id: string,
	Min: number,
	Max: number?,
	MinNight: number,
	MaxNight: number?,
	Phases: { string }?,
	Stores: { string }?,
	Cooldown: number,
	Weight: number,
	MaxPerNight: number?,
	RestNights: number?,
	Group: string?,
	Trigger: string?,
	Major: boolean?,
}

export type State = {
	Tension: number,
	Night: number,
	Phase: string,
	StoreId: string,
	Now: number,
	LastId: string?,
	LastAt: { [string]: number },
	Counts: { [string]: number }, -- vezes em que cada um aconteceu nesta noite
	LastNight: { [string]: number }, -- última noite em que cada um aconteceu
}

-- progress: 0 no começo da noite, 1 no fim. relief: alívio que ainda resta.
function HorrorModel.getTension(
	config: Config,
	night: number,
	progress: number,
	playerCount: number,
	relief: number
): number
	local range = config.Nights[math.min(night, #config.Nights)]
	local base = range.From + (range.To - range.From) * math.clamp(progress, 0, 1)
	local players = config.TensionPerExtraPlayer * math.max(0, playerCount - 1)
	return math.clamp(base * config.Difficulty + players - relief, 0, 100)
end

function HorrorModel.getInterval(config: Config, tension: number): number
	return config.Interval.Calm + (config.Interval.Intense - config.Interval.Calm) * tension / 100
end

-- Sorteia quanto falta para o próximo susto (ver HorrorConfig.Gaps). roll e amount: de 0 a 1.
function HorrorModel.drawGap(gaps: { Gap }, roll: number, amount: number, canDouble: boolean): (number, Gap)
	local options: { Gap }, total = {}, 0
	for _, gap in gaps do
		if canDouble or not gap.IsDouble then
			table.insert(options, gap)
			total += gap.Weight
		end
	end
	local target, picked = roll * total, options[#options]
	for _, gap in options do
		target -= gap.Weight
		if target <= 0 then
			picked = gap
			break
		end
	end
	return picked.Min + (picked.Max - picked.Min) * amount, picked
end

local function contains(list: { string }?, value: string): boolean
	return list == nil or table.find(list, value) ~= nil
end

-- Acontecimentos do mesmo Group dividem o limite por noite e o descanso.
function HorrorModel.getKey(event: Event): string
	return event.Group or event.Id
end

function HorrorModel.canHappen(event: Event, state: State): boolean
	local lastAt, lastNight = state.LastAt[event.Id], state.LastNight[HorrorModel.getKey(event)]
	local isRested = lastNight == nil
		or lastNight == state.Night
		or state.Night - lastNight > (event.RestNights or 0)
	return isRested
		and state.Tension >= event.Min
		and state.Tension <= (event.Max or 100)
		and state.Night >= event.MinNight
		and state.Night <= (event.MaxNight or math.huge)
		and contains(event.Phases, state.Phase)
		and contains(event.Stores, state.StoreId)
		and (lastAt == nil or state.Now - lastAt >= event.Cooldown)
		and (state.Counts[HorrorModel.getKey(event)] or 0) < (event.MaxPerNight or math.huge)
end

-- Sorteio por peso. Não repete o último, e prefere os que ainda não aconteceram nesta noite.
-- roll: número de 0 a 1. trigger: só os que respondem a essa ação; sem ele, só os sorteados.
-- isMajor: true, só sustos; false, só o que não é susto; nil, tanto faz.
function HorrorModel.pick(
	events: { Event },
	state: State,
	roll: number,
	trigger: string?,
	isMajor: boolean?
): Event?
	local options, total = {}, 0
	for _, event in events do
		local isCandidate = event.Trigger == trigger and (isMajor == nil or (event.Major == true) == isMajor)
		if isCandidate and event.Id ~= state.LastId and HorrorModel.canHappen(event, state) then
			local weight = event.Weight / (1 + (state.Counts[HorrorModel.getKey(event)] or 0))
			total += weight
			table.insert(options, { Event = event, Weight = weight })
		end
	end
	local target = roll * total
	for _, option in options do
		target -= option.Weight
		if target <= 0 then
			return option.Event
		end
	end
	return nil
end

return HorrorModel
