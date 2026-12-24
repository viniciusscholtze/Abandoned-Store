--!strict
--[[
	As patas de aranha do Rastejante: onde nascem, onde pisam e como se dobram. O servidor as monta em
	repouso (AI/SpiderParts), e cada cliente as faz andar (Controllers/SpiderLegs).

	Medidas no espaço da raiz da criatura, que fica na superfície em que ela anda (Y = 0), com o corpo
	do lado de Y negativo: é assim no teto, e no chão ela vem virada.
]]
local SpiderShape = {}

export type Leg = { Hip: Vector3, Foot: Vector3, Side: number }

local FEMUR, LOWER = 3.1, 4.6
-- Os gomos se sobrepõem um pouco, para não haver vão nas dobras.
local OVERLAP = 1.14
SpiderShape.Sizes = {
	Femur = Vector3.new(0.4, 0.4, FEMUR * OVERLAP),
	Tibia = Vector3.new(0.27, 0.27, LOWER * 0.6 * OVERLAP),
	Tarsus = Vector3.new(0.15, 0.15, LOWER * 0.5 * OVERLAP),
}

local legs: { Leg } = {}
for _, row in
	{
		{ HipZ = -1.3, X = 2.1, Z = -4.4 },
		{ HipZ = -0.8, X = 3.1, Z = -2 },
		{ HipZ = -0.3, X = 3.1, Z = 0.9 },
		{ HipZ = 0.2, X = 2.3, Z = 3.6 },
	}
do
	for _, side in { -1, 1 } do
		table.insert(legs, {
			Hip = Vector3.new(side * 0.45, -2.45, row.HipZ),
			Foot = Vector3.new(side * row.X, 0, row.Z),
			Side = side,
		})
	end
end
SpiderShape.Legs = legs

local function segment(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt((from + to) / 2, to)
end

-- Dobra a pata entre o quadril e o pé, com o joelho para o lado de away (longe da superfície).
function SpiderShape.solve(hip: Vector3, foot: Vector3, away: Vector3): (CFrame, CFrame, CFrame)
	local reach = foot - hip
	local distance = math.clamp(reach.Magnitude, 0.6, FEMUR + LOWER - 0.05)
	local direction = if reach.Magnitude > 0.05 then reach.Unit else -away
	foot = hip + direction * distance
	local along = (FEMUR * FEMUR - LOWER * LOWER + distance * distance) / (2 * distance)
	local height = math.sqrt(math.max(0.01, FEMUR * FEMUR - along * along))
	local lift = away - direction * away:Dot(direction)
	lift = if lift.Magnitude > 0.05 then lift.Unit else direction:Cross(Vector3.xAxis).Unit
	local knee = hip + direction * along + lift * height
	-- A ponta é um gomo mais fino, que desce mais reto que o do meio.
	local ankle = knee:Lerp(foot, 0.56) + (foot - hip).Unit * 0.22
	return segment(hip, knee), segment(knee, ankle), segment(ankle, foot)
end

return SpiderShape
