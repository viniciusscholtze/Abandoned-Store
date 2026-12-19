--!strict
-- Regras puras que o servidor aplica antes de aceitar uma interação.
local InteractionRules = {}

export type Request = {
	IsAlive: boolean,
	IsEnabled: boolean,
	Distance: number,
	MaxDistance: number,
	Tolerance: number,
	HoldDuration: number,
	HeldFor: number,
	HoldTolerance: number,
}

-- Retorna nil quando a interação é válida, ou o motivo da recusa.
function InteractionRules.getRejection(request: Request): string?
	if not request.IsAlive then
		return "NotAlive"
	end
	if not request.IsEnabled then
		return "Disabled"
	end
	-- Escrito como "não está dentro" para que NaN também seja recusado.
	if not (request.Distance <= request.MaxDistance + request.Tolerance) then
		return "TooFar"
	end
	if not (request.HeldFor >= request.HoldDuration - request.HoldTolerance) then
		return "HoldTooShort"
	end
	return nil
end

return InteractionRules
