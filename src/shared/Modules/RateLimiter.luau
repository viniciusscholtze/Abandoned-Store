--!strict
-- Intervalo mínimo entre ações por chave (normalmente o UserId).
local RateLimiter = {}
RateLimiter.__index = RateLimiter

type Fields = {
	_interval: number,
	_clock: () -> number,
	_last: { [any]: number },
}

export type RateLimiter = typeof(setmetatable({} :: Fields, RateLimiter))

function RateLimiter.new(interval: number, clock: (() -> number)?): RateLimiter
	local fields: Fields = { _interval = interval, _clock = clock or os.clock, _last = {} }
	return setmetatable(fields, RateLimiter)
end

function RateLimiter.Allow(self: RateLimiter, key: any): boolean
	local now = self._clock()
	local last = self._last[key]
	if last and now - last < self._interval then
		return false
	end
	self._last[key] = now
	return true
end

function RateLimiter.Clear(self: RateLimiter, key: any)
	self._last[key] = nil
end

return RateLimiter
