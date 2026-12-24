--!strict
--[[
	Faz as patas do Rastejante andarem: cada pé fica cravado onde pisou, no chão ou no teto, e só salta
	para o lugar novo quando o corpo já se afastou. Parado, uma pata ou outra tateia. Quem chama é o
	CreatureController, a cada quadro.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpiderShape = require(ReplicatedStorage.Modules.SpiderShape)

local SpiderLegs = {}

type Leg = {
	Shape: SpiderShape.Leg,
	Pieces: { BasePart },
	At: Vector3, -- onde o pé está
	From: Vector3,
	Reach: Vector3, -- desvio do lugar de sempre, ao tatear
	StepAt: number?,
	Seconds: number,
}
export type Legs = { Legs: { Leg }, Last: Vector3?, Velocity: Vector3, NextFidget: number }

-- Longe assim do lugar, o pé dá um passo; mais que SNAP, a criatura mudou de lugar de uma vez.
local STEP_DISTANCE, HURRY_DISTANCE, SNAP = 1.1, 2.4, 7
local LIFT = 0.9
local SLOW_STEP, FAST_STEP = 0.15, 0.045
local LEAD_SECONDS, MAX_LEAD = 0.05, 1.5

local random = Random.new()

function SpiderLegs.new(model: Model): Legs?
	local legs: { Leg } = {}
	for index, shape in SpiderShape.Legs do
		local limb = model:FindFirstChild(`SpiderLeg{index}`)
		if not limb then
			return nil
		end
		local pieces = {}
		for _, name in { "Femur", "Tibia", "Tarsus" } do
			local part = limb:FindFirstChild(name)
			if not (part and part:IsA("BasePart")) then
				return nil
			end
			table.insert(pieces, part)
		end
		table.insert(legs, {
			Shape = shape,
			Pieces = pieces,
			At = Vector3.zero,
			From = Vector3.zero,
			Reach = Vector3.zero,
			StepAt = nil,
			Seconds = SLOW_STEP,
		})
	end
	return { Legs = legs, Last = nil, Velocity = Vector3.zero, NextFidget = 0 }
end

-- As patas vizinhas da mesma fileira e do mesmo lado seguram o corpo enquanto uma está no ar.
local function isSupported(legs: { Leg }, index: number): boolean
	for _, offset in { -2, 2, if index % 2 == 0 then -1 else 1 } do
		local other = legs[index + offset]
		if other and other.StepAt then
			return false
		end
	end
	return true
end

function SpiderLegs.update(state: Legs, root: CFrame, dt: number)
	local now = os.clock()
	local last = state.Last
	local isPlaced = last ~= nil and (root.Position - last).Magnitude < SNAP
	if last and isPlaced then
		state.Velocity = state.Velocity:Lerp((root.Position - last) / math.max(dt, 0.001), math.min(1, dt * 18))
	else
		state.Velocity = Vector3.zero
	end
	state.Last = root.Position
	local speed = state.Velocity.Magnitude
	local lead = state.Velocity * LEAD_SECONDS
	if lead.Magnitude > MAX_LEAD then
		lead = lead.Unit * MAX_LEAD
	end
	local away = -root.UpVector

	local fidget = 0
	if speed < 1 and now > state.NextFidget then
		fidget = random:NextInteger(1, #state.Legs)
		state.NextFidget = now + random:NextNumber(0.12, 0.9)
	end
	for index, leg in state.Legs do
		if speed > 1 then
			leg.Reach = Vector3.zero
		end
		local home = root * (leg.Shape.Foot + leg.Reach) + lead
		local off = (leg.At - home).Magnitude
		if not isPlaced or off > SNAP then
			leg.At, leg.StepAt = home, nil
		elseif leg.StepAt then
			local progress = (now - leg.StepAt) / leg.Seconds
			if progress >= 1 then
				leg.At, leg.StepAt = home, nil
			else
				leg.At = leg.From:Lerp(home, progress) + away * math.sin(progress * math.pi) * LIFT
			end
		elseif index == fidget or (off > STEP_DISTANCE and (off > HURRY_DISTANCE or isSupported(state.Legs, index))) then
			if index == fidget then
				leg.Reach = Vector3.new(random:NextNumber(-0.5, 0.5), 0, random:NextNumber(-0.7, 0.7))
			end
			leg.StepAt, leg.From = now, leg.At
			leg.Seconds = math.clamp(SLOW_STEP - speed * 0.004, FAST_STEP, SLOW_STEP)
		end
		local femur, tibia, tarsus = SpiderShape.solve(root * leg.Shape.Hip, leg.At, away)
		leg.Pieces[1].CFrame, leg.Pieces[2].CFrame, leg.Pieces[3].CFrame = femur, tibia, tarsus
	end
end

return SpiderLegs
