--!strict
-- Liga as sombras das luminárias acesas mais próximas da câmera (ver Configs/ShadowConfig).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShadowConfig = require(ReplicatedStorage.Configs.ShadowConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local SettingsController = require(script.Parent.SettingsController)

type Option = { Light: Light, Distance: number }

local ShadowController = {}

-- As que o mapa já traz com sombra (poste e bomba do posto) ficam como estão.
local fixed: { [Light]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local active: { [Light]: boolean } = {}

local function update()
	local eye = workspace.CurrentCamera.CFrame.Position
	local options: { Option } = {}
	if SettingsController.Get("Shadows") then
		for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
			local light = fixture:FindFirstChildWhichIsA("Light", true)
			if not (light and fixture:IsA("BasePart") and fixture:GetAttribute("Lit")) then
				continue
			end
			if fixed[light] == nil then
				fixed[light] = light.Shadows
			end
			local distance = (fixture.Position - eye).Magnitude
			if not fixed[light] and distance < ShadowConfig.Range then
				table.insert(options, { Light = light, Distance = distance * (if active[light] then ShadowConfig.Hold else 1) })
			end
		end
		table.sort(options, function(a: Option, b: Option)
			return a.Distance < b.Distance
		end)
	end
	local chosen: { [Light]: boolean } = {}
	for index = 1, math.min(ShadowConfig.Count, #options) do
		chosen[options[index].Light] = true
	end
	for light in active do
		if not chosen[light] then
			light.Shadows = false
		end
	end
	for light in chosen do
		light.Shadows = true
	end
	active = chosen
end

function ShadowController.Start()
	while true do
		update()
		task.wait(ShadowConfig.Interval)
	end
end

return ShadowController
