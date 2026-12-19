--!strict
-- Move os carros dos clientes pela rota publicada pelo CarService, com o som do motor.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local CarPath = require(ReplicatedStorage.Modules.CarPath)
local AudioController = require(script.Parent.AudioController)

local CarController = {}

local GROUND_Y = -0.3
local MAX_DRIFT = 2
local engines: { [Instance]: Sound } = {}
local clocks: { [Instance]: { Route: string, Elapsed: number } } = {}

-- Segundos desde o começo da rota. O relógio do servidor é corrigido de vez em quando, e o
-- carro daria um salto; aqui a diferença é absorvida aos poucos.
local function getElapsed(car: Instance, route: string, dt: number): number
	local target = workspace:GetServerTimeNow() - (car:GetAttribute("StartedAt") :: number)
	local clock = clocks[car]
	if not clock or clock.Route ~= route or math.abs(target - clock.Elapsed) > MAX_DRIFT then
		clock = { Route = route, Elapsed = target }
		clocks[car] = clock
	else
		clock.Elapsed += dt + (target - clock.Elapsed) * math.min(dt, 1)
	end
	return clock.Elapsed
end

local function update(dt: number)
	for _, car in CollectionService:GetTagged(Tags.Car) do
		local route = car:GetAttribute("Route")
		if not car:IsDescendantOf(workspace) then
			continue
		end
		local engine = engines[car]
		if route and not engine then
			local root = (car :: Model).PrimaryPart
			if root then
				engine = AudioController.create("CarEngine", root)
				engine.Looped = true
				engine:Play()
				engines[car] = engine
				car.Destroying:Once(function()
					engines[car] = nil
					clocks[car] = nil
				end)
			end
		elseif engine and not route and engine.IsPlaying then
			engine:Stop()
		elseif engine and route and not engine.IsPlaying then
			engine:Play()
		end
		if route then
			local elapsed = getElapsed(car, route :: string, dt)
			local stallX, stallZ = car:GetAttribute("StallX") :: number, car:GetAttribute("StallZ") :: number
			local pose = CarPath.getPose(route :: CarPath.Route, stallX, stallZ, elapsed)
			local model = car :: Model
			model:PivotTo(CFrame.new(pose.X, GROUND_Y, pose.Z) * CFrame.Angles(0, pose.Heading, 0))
		end
	end
end

function CarController.Start()
	RunService.PreRender:Connect(update)
end

return CarController
