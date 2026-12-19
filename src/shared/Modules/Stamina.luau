--!strict
-- Modelo de fôlego da corrida, independente do motor do jogo.
local Stamina = {}
Stamina.__index = Stamina

export type Config = {
	DrainPerSecond: number,
	RegenPerSecond: number,
	RegenDelay: number,
	RecoverThreshold: number,
}

type Fields = {
	Value: number,
	IsExhausted: boolean,
	_restTime: number,
	_config: Config,
}

export type Stamina = typeof(setmetatable({} :: Fields, Stamina))

function Stamina.new(config: Config): Stamina
	local fields: Fields = { Value = 1, IsExhausted = false, _restTime = 0, _config = config }
	return setmetatable(fields, Stamina)
end

-- Avança a simulação e informa se o jogador está correndo neste passo.
-- drainScale multiplica o gasto (melhoria de fôlego).
function Stamina.Step(self: Stamina, dt: number, wantsToSprint: boolean, drainScale: number?): boolean
	local config = self._config
	local isSprinting = wantsToSprint and not self.IsExhausted and self.Value > 0

	if isSprinting then
		self._restTime = 0
		self.Value = math.max(0, self.Value - config.DrainPerSecond * (drainScale or 1) * dt)
		if self.Value == 0 then
			self.IsExhausted = true
		end
	else
		self._restTime += dt
		if self._restTime >= config.RegenDelay then
			self.Value = math.min(1, self.Value + config.RegenPerSecond * dt)
		end
		if self.IsExhausted and self.Value >= config.RecoverThreshold then
			self.IsExhausted = false
		end
	end

	return isSprinting
end

return Stamina
