--!strict
--[[
	Som de fundo da loja: zumbido, geladeiras, música e, conforme a tensão sobe, um grave que
	toma o lugar da música. Tudo se cala sem energia e nos momentos de silêncio.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage.Configs.Sounds)
local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioController = require(script.Parent.AudioController)

local AmbienceController = {}

local FADE_PER_SECOND = 0.7
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

-- 1 dentro da loja, 0.25 do lado de fora, onde ela se ouve abafada.
local function getIndoors(): number
	local position = workspace.CurrentCamera.CFrame.Position
	local isInside = math.abs(position.X) < 60 and position.Z < 0 and position.Z > -112
	return if isInside then 1 else 0.25
end

local function loop(name: string, parent: Instance): Sound
	local sound = AudioController.create(name, parent)
	sound.Looped = true
	sound.Volume = 0
	sound:Play()
	return sound
end

function AmbienceController.Start()
	local hum, music = loop("StoreHum", SoundService), loop("StoreMusic", SoundService)
	local tension, dread = loop("Tension", SoundService), loop("Dread", SoundService)
	local fridges: { Sound } = {}
	-- Com streaming, as geladeiras podem chegar depois.
	local function addFridge(fixture: Instance)
		if fixture:GetAttribute("Zone") == "Coolers" and not fixture:FindFirstChild("Fridge") then
			table.insert(fridges, loop("Fridge", fixture))
		end
	end
	CollectionService:GetInstanceAddedSignal(Tags.LightFixture):Connect(addFridge)
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		addFridge(fixture)
	end

	local function approach(sound: Sound, target: number, dt: number)
		local step = FADE_PER_SECOND * Sounds[sound.Name].Volume * dt
		sound.Volume += math.clamp(target * Sounds[sound.Name].Volume - sound.Volume, -step * 3, step)
	end

	RunService.Heartbeat:Connect(function(dt: number)
		local level = ((sessionState:GetAttribute("Tension") or 0) :: number) / 100
		local isRunning = sessionState:GetAttribute("Power") ~= false and sessionState:GetAttribute("Silence") ~= true
		local machines = if isRunning then getIndoors() else 0
		approach(hum, machines, dt)
		for _, fridge in fridges do
			approach(fridge, if isRunning then 1 else 0, dt)
		end
		-- A música vai perdendo o tom, e some quando a loja já não é a mesma.
		approach(music, machines * math.clamp(1.5 - level * 2.2, 0, 1), dt)
		music.PlaybackSpeed = 1 - math.clamp(level - 0.25, 0, 0.5) * 0.5
		local isSilent = sessionState:GetAttribute("Silence") == true
		approach(tension, if isSilent then 0 else math.clamp(level * 1.6 - 0.2, 0, 1), dt)
		approach(dread, if isSilent then 0 else math.clamp(level * 2 - 1.1, 0, 1), dt)
	end)
end

return AmbienceController
