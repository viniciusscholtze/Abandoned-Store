--!strict
-- Do lado de fora a neblina fecha, a luz some e o vento toma o lugar dos sons da loja.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Sounds = require(game:GetService("ReplicatedStorage").Configs.Sounds)
local AudioController = require(script.Parent.AudioController)

local OutdoorsController = {}

local FOG = { Density = 0.6, Haze = 4.5 }
local DARKNESS = -0.35 -- somado à exposição
local RESPONSE = 1.4 -- por segundo

local function isOutdoors(): boolean
	local position = workspace.CurrentCamera.CFrame.Position
	return position.Z > 1 or math.abs(position.X) > 33
end

function OutdoorsController.Start()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		return
	end
	local density, haze, exposure = atmosphere.Density, atmosphere.Haze, Lighting.ExposureCompensation
	local wind = AudioController.create("NightWind", SoundService)
	wind.Looped = true
	wind.Volume = 0
	wind:Play()
	local blend = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local goal = if isOutdoors() then 1 else 0
		if blend == goal then
			return
		end
		blend += math.clamp(goal - blend, -RESPONSE * dt, RESPONSE * dt)
		atmosphere.Density = density + (FOG.Density - density) * blend
		atmosphere.Haze = haze + (FOG.Haze - haze) * blend
		Lighting.ExposureCompensation = exposure + DARKNESS * blend
		wind.Volume = Sounds.NightWind.Volume * blend
	end)
end

return OutdoorsController
