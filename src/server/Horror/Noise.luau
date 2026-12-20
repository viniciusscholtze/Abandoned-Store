--!strict
-- Barulhos que a criatura pode ouvir. Quem faz barulho chama emit; o Hunter consulta hear.
local Noise = {}

local MEMORY_SECONDS = 0.6

local last: { Position: Vector3, Radius: number, At: number }? = nil

function Noise.emit(position: Vector3, radius: number)
	last = { Position = position, Radius = radius, At = os.clock() }
end

-- O último barulho, se ainda é recente e dá para ouvi-lo daqui. Cada barulho é ouvido uma vez.
function Noise.hear(from: Vector3): Vector3?
	local noise = last
	if not noise or os.clock() - noise.At > MEMORY_SECONDS then
		return nil
	end
	local distance = Vector2.new(noise.Position.X - from.X, noise.Position.Z - from.Z).Magnitude
	if distance > noise.Radius then
		return nil
	end
	last = nil
	return noise.Position
end

return Noise
