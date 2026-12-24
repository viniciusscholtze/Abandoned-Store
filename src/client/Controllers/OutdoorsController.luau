--!strict
--[[
	Do lado de fora a neblina fecha, preta, a luz some e o vento toma o lugar dos sons da loja. E há
	o que só quem está lá percebe: passos que seguem os seus, olhos no escuro e lâmpadas que falham.
	Os tempos estão em OutsideConfig; o Vigia é do servidor (ver Horror/OutsideService).
]]
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local OutsideConfig = require(ReplicatedStorage.Configs.OutsideConfig)
local Sounds = require(ReplicatedStorage.Configs.Sounds)
local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioController = require(script.Parent.AudioController)
local SettingsController = require(script.Parent.SettingsController)

type Range = { read Min: number, read Max: number }

local OutdoorsController = {}

local FOG = { Density = 0.68, Haze = 2.2, Color = Color3.fromRGB(4, 5, 7), Decay = Color3.new() }
local DARKNESS = -0.55 -- somado à exposição
local RESPONSE = 1.4 -- por segundo

local WALKING = 4 -- studs por segundo
local STEP_SECONDS, STEPS_BEHIND = 0.46, 9
local EYE_COLOR = Color3.fromRGB(226, 220, 176)
local EYE_HEIGHT, EYE_GAP = 6.4, 0.62
-- Encarados por este tempo, a menos deste ângulo do centro da tela, os olhos se fecham.
local STARE_SECONDS, STARE_DOT = 0.4, 0.985

local random = Random.new()

local function between(range: Range): number
	return random:NextNumber(range.Min, range.Max)
end

local function isOutside(position: Vector3): boolean
	-- O depósito, no fundo (Z menor que -40), é mais largo que a loja.
	return position.Z > 1 or (math.abs(position.X) > 33 and position.Z > -40)
end

local function isOutdoors(): boolean
	return isOutside(workspace.CurrentCamera.CFrame.Position)
end

local function flat(direction: Vector3): Vector3
	local result = Vector3.new(direction.X, 0, direction.Z)
	return if result.Magnitude > 0.05 then result.Unit else Vector3.zAxis
end

local function getRoot(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function isWalking(root: BasePart): boolean
	local velocity = root.AssemblyLinearVelocity
	return Vector3.new(velocity.X, 0, velocity.Z).Magnitude > WALKING
end

local function stepBehind(root: BasePart, distance: number)
	local back = -flat(workspace.CurrentCamera.CFrame.LookVector)
	AudioController.play("HunterStep", root.Position + back * distance - Vector3.new(0, 2, 0))
end

-- Alguém anda junto com a pessoa. Quando ela para, ele ainda dá dois passos, mais perto.
local function follow()
	local root = getRoot()
	if not (root and isWalking(root)) then
		return
	end
	local deadline = os.clock() + 7
	while os.clock() < deadline and isOutdoors() and root.Parent and isWalking(root) do
		stepBehind(root, STEPS_BEHIND)
		task.wait(STEP_SECONDS * random:NextNumber(0.94, 1.08))
	end
	for index = 1, 2 do
		if isOutdoors() and root.Parent then
			task.wait(STEP_SECONDS * 0.8)
			stepBehind(root, STEPS_BEHIND - index * 2.6)
		end
	end
end

local function findDarkness(): Vector3?
	local camera = workspace.CurrentCamera.CFrame
	for _ = 1, 8 do
		local turn = CFrame.Angles(0, random:NextNumber(-0.7, 0.7), 0)
		local at = camera.Position + turn * flat(camera.LookVector) * between(OutsideConfig.EyesDistance)
		at = Vector3.new(at.X, EYE_HEIGHT, at.Z)
		local isClear = workspace:Raycast(camera.Position, at - camera.Position) == nil
		if isClear and isOutside(at) and (at.Z > 12 or math.abs(at.X) > 40) then
			return at
		end
	end
	return nil
end

local function showEyes()
	local at = findDarkness()
	if not at then
		return
	end
	local camera = workspace.CurrentCamera
	local facing = CFrame.lookAt(at, camera.CFrame.Position)
	local eyes = {}
	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name, eye.Shape = "Eye", Enum.PartType.Ball
		eye.Size, eye.Color, eye.Material = Vector3.one * 0.2, EYE_COLOR, Enum.Material.Neon
		eye.Anchored, eye.CanCollide, eye.CanQuery, eye.CanTouch = true, false, false, false
		eye.CastShadow = false
		eye.CFrame = facing * CFrame.new(side * EYE_GAP / 2, 0, 0)
		eye.Parent = workspace
		table.insert(eyes, eye)
	end
	local stared, deadline = 0, os.clock() + random:NextNumber(4, 8)
	local blinkAt = os.clock() + random:NextNumber(0.8, 2)
	while os.clock() < deadline and stared < STARE_SECONDS and isOutdoors() do
		local dt = task.wait()
		local view = camera.CFrame
		stared += if view.LookVector:Dot((at - view.Position).Unit) > STARE_DOT then dt else 0
		local isShut = os.clock() > blinkAt and os.clock() < blinkAt + 0.12
		if os.clock() > blinkAt + 0.12 then
			blinkAt = os.clock() + random:NextNumber(0.8, 2.4)
		end
		for _, eye in eyes do
			eye.Transparency = if isShut then 1 else 0
		end
	end
	for _, eye in eyes do
		eye:Destroy()
	end
end

-- Uma lâmpada acesa falha algumas vezes. Só na tela: o estado dela é do LightService.
local function flicker()
	if SettingsController.Get("ReduceFlashes") then
		return
	end
	local lit: { BasePart } = {}
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		local zone = fixture:GetAttribute("Zone")
		if fixture:IsA("BasePart") and fixture:GetAttribute("Lit") and (zone == "Station" or zone == "Parking" or zone == "Entrance") then
			table.insert(lit, fixture)
		end
	end
	if #lit == 0 then
		return
	end
	local fixture = lit[random:NextInteger(1, #lit)]
	local source = fixture:FindFirstChildWhichIsA("Light", true)
	if not source then
		return
	end
	AudioController.play("BulbBuzz", fixture.Position)
	for _ = 1, random:NextInteger(2, 4) do
		source.Enabled = false
		task.wait(random:NextNumber(0.07, 0.3))
		source.Enabled = fixture:GetAttribute("Lit") == true
		task.wait(random:NextNumber(0.12, 0.35))
	end
end

-- Repete algo de tempos em tempos, só enquanto a pessoa está lá fora.
local function haunt(interval: Range, act: () -> ())
	task.spawn(function()
		while true do
			local remaining = between(interval)
			while remaining > 0 do
				local dt = task.wait(0.25)
				remaining -= if isOutdoors() then dt else 0
			end
			act()
		end
	end)
end

function OutdoorsController.Start()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		return
	end
	local density, haze, exposure = atmosphere.Density, atmosphere.Haze, Lighting.ExposureCompensation
	local color, decay = atmosphere.Color, atmosphere.Decay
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
		-- Neblina clara iluminaria a noite em vez de escondê-la.
		atmosphere.Color = color:Lerp(FOG.Color, blend)
		atmosphere.Decay = decay:Lerp(FOG.Decay, blend)
		Lighting.ExposureCompensation = exposure + DARKNESS * blend
		wind.Volume = Sounds.NightWind.Volume * blend
	end)
	if OutsideConfig.Enabled then
		haunt(OutsideConfig.StepsInterval, follow)
		haunt(OutsideConfig.EyesInterval, showEyes)
	end
	haunt(OutsideConfig.FlickerInterval, flicker)
end

return OutdoorsController
