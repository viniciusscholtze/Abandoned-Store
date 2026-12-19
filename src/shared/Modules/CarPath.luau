--!strict
--[[
	Trajeto dos carros no estacionamento. O servidor guarda só a rota e o horário de início, e
	cada cliente calcula a posição a cada quadro, para o movimento ficar liso.

	A rua corre ao longo de X. Na chegada o carro vem de -X, vira e para na vaga de frente para
	a loja (-Z). Na saída dá ré até a rua e segue para +X.
]]
export type Route = "Arrive" | "Leave"
export type Pose = { X: number, Z: number, Heading: number } -- Heading: 0 para -Z, em radianos

local CarPath = {}

CarPath.LANE_Z = 72
CarPath.STALL_Z = 51
CarPath.EDGE_X = 190
CarPath.Duration = { Arrive = 10, Leave = 12 } :: { [Route]: number }

local TURN_RADIUS = 7
local REVERSE_SECONDS = 4
local EAST = -math.pi / 2

local ARC_LENGTH = TURN_RADIUS * math.pi / 2
local TURN_END_Z = CarPath.LANE_Z - TURN_RADIUS

-- Posição a uma distância do ponto em que o carro deixa a rua; negativa, ainda nela.
local function fromLane(stallX: number, distance: number): Pose
	if distance <= 0 then
		return { X = stallX - TURN_RADIUS + distance, Z = CarPath.LANE_Z, Heading = EAST }
	elseif distance < ARC_LENGTH then
		local angle = distance / TURN_RADIUS
		return {
			X = stallX - TURN_RADIUS + TURN_RADIUS * math.sin(angle),
			Z = TURN_END_Z + TURN_RADIUS * math.cos(angle),
			Heading = EAST + angle,
		}
	end
	return { X = stallX, Z = TURN_END_Z - (distance - ARC_LENGTH), Heading = 0 }
end

local function getStallDistance(): number
	return ARC_LENGTH + TURN_END_Z - CarPath.STALL_Z
end

-- elapsed: segundos desde o começo da rota.
function CarPath.getPose(route: Route, stallX: number, elapsed: number): Pose
	local stall = getStallDistance()
	if route == "Arrive" then
		local progress = math.clamp(elapsed / CarPath.Duration.Arrive, 0, 1)
		local start = -(CarPath.EDGE_X + stallX - TURN_RADIUS)
		local eased = 1 - (1 - progress) ^ 2 -- vai freando
		return fromLane(stallX, start + (stall - start) * eased)
	end
	if elapsed < REVERSE_SECONDS then
		local progress = math.clamp(elapsed / REVERSE_SECONDS, 0, 1)
		local eased = progress * progress * (3 - 2 * progress)
		return fromLane(stallX, stall * (1 - eased))
	end
	local away = CarPath.Duration.Leave - REVERSE_SECONDS
	local progress = math.clamp((elapsed - REVERSE_SECONDS) / away, 0, 1)
	local startX = stallX - TURN_RADIUS
	return {
		X = startX + (CarPath.EDGE_X - startX) * progress * progress,
		Z = CarPath.LANE_Z,
		Heading = EAST,
	}
end

return CarPath
