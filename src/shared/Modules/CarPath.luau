--!strict
--[[
	Trajeto dos carros no pátio. O servidor guarda só a rota e o horário de início, e cada
	cliente calcula a posição a cada quadro, para o movimento ficar liso.

	A rua corre ao longo de X. Na chegada o carro vem de -X, vira e para na vaga ou na bomba, de
	frente para a loja (-Z). Na saída dá ré até a rua e segue para +X.
]]
export type Route = "Arrive" | "Leave"
export type Pose = { X: number, Z: number, Heading: number } -- Heading: 0 para -Z, em radianos

local CarPath = {}

CarPath.LANE_Z = 70
CarPath.EDGE_X = 165

local TURN_RADIUS = 7
local ARRIVE_SECONDS = 10
local REVERSE_SPEED = 9
local AWAY_SECONDS = 7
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

local function getStallDistance(stallZ: number): number
	return ARC_LENGTH + TURN_END_Z - stallZ
end

local function getReverseSeconds(stallZ: number): number
	return getStallDistance(stallZ) / REVERSE_SPEED
end

function CarPath.getDuration(route: Route, stallZ: number): number
	return if route == "Arrive" then ARRIVE_SECONDS else getReverseSeconds(stallZ) + AWAY_SECONDS
end

-- elapsed: segundos desde o começo da rota.
function CarPath.getPose(route: Route, stallX: number, stallZ: number, elapsed: number): Pose
	local stall = getStallDistance(stallZ)
	if route == "Arrive" then
		local progress = math.clamp(elapsed / ARRIVE_SECONDS, 0, 1)
		local start = -(CarPath.EDGE_X + stallX - TURN_RADIUS)
		local eased = 1 - (1 - progress) ^ 2 -- vai freando
		return fromLane(stallX, start + (stall - start) * eased)
	end
	local reverse = getReverseSeconds(stallZ)
	if elapsed < reverse then
		local progress = math.clamp(elapsed / reverse, 0, 1)
		local eased = progress * progress * (3 - 2 * progress)
		return fromLane(stallX, stall * (1 - eased))
	end
	local progress = math.clamp((elapsed - reverse) / AWAY_SECONDS, 0, 1)
	local startX = stallX - TURN_RADIUS
	return {
		X = startX + (CarPath.EDGE_X - startX) * progress * progress,
		Z = CarPath.LANE_Z,
		Heading = EAST,
	}
end

return CarPath
