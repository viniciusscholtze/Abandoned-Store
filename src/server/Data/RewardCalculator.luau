--!strict
-- Quanto um jogador recebe no fim da noite. Só faz contas.
local RewardCalculator = {}

type Config = {
	read MinActions: number,
	read Participation: number,
	read Survival: number,
	read PerformancePerWork: { [string]: number },
	read MaxPerformance: number,
}

export type Input = {
	Actions: number, -- ações de trabalho na noite
	Work: { [string]: number }, -- total por tipo de trabalho
	IndividualReward: number,
	TeamReward: number,
	HasSurvived: boolean,
	Multiplier: number,
}

export type Reward = {
	IsActive: boolean,
	Participation: number,
	Individual: number,
	Team: number,
	Survival: number,
	Performance: number,
	Bonus: number, -- acréscimo do multiplicador
	Total: number,
}

-- Quem não trabalhou o mínimo só recebe pelas tarefas próprias que concluiu.
function RewardCalculator.calculate(config: Config, input: Input): Reward
	local isActive = input.Actions >= config.MinActions
	local performance = 0
	for work, amount in input.Work do
		performance += (config.PerformancePerWork[work] or 0) * amount
	end
	local reward: Reward = {
		IsActive = isActive,
		Participation = if isActive then config.Participation else 0,
		Individual = input.IndividualReward,
		Team = if isActive then input.TeamReward else 0,
		Survival = if isActive and input.HasSurvived then config.Survival else 0,
		Performance = if isActive then math.floor(math.min(performance, config.MaxPerformance)) else 0,
		Bonus = 0,
		Total = 0,
	}
	local base = reward.Participation + reward.Individual + reward.Team + reward.Survival + reward.Performance
	-- math.round, porque 1.2 - 1 dá um pouco menos que 0.2.
	reward.Bonus = math.round(base * (input.Multiplier - 1))
	reward.Total = base + reward.Bonus
	return reward
end

return RewardCalculator
