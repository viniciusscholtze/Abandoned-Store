--!strict
-- Em que ponto da noite estamos, a partir dos segundos decorridos. Só faz contas.
local NightClock = {}

type Config = {
	read Phases: { { Id: string, Seconds: number } },
	read ClockStart: number,
	read ClockEnd: number,
}

function NightClock.getDuration(config: Config): number
	local total = 0
	for _, phase in config.Phases do
		total += phase.Seconds
	end
	return total
end

-- Fase atual e quantos segundos faltam para ela acabar; nil quando a noite terminou.
function NightClock.getPhase(config: Config, elapsed: number): (string?, number)
	local phaseEnd = 0
	for _, phase in config.Phases do
		phaseEnd += phase.Seconds
		if elapsed < phaseEnd then
			return phase.Id, phaseEnd - elapsed
		end
	end
	return nil, 0
end

-- Minutos do relógio do jogo, que anda no mesmo ritmo a noite inteira.
function NightClock.getClockMinutes(config: Config, elapsed: number): number
	local progress = math.clamp(elapsed / NightClock.getDuration(config), 0, 1)
	return math.floor(config.ClockStart + (config.ClockEnd - config.ClockStart) * progress)
end

return NightClock
