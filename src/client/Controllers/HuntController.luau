--!strict
--[[
	O que este jogador sente durante a caçada: coração acelerando com a distância, um pulso grave
	quando é ele o perseguido e as bordas da tela se fechando. O Funcionário é animado pelo
	CreatureController; aqui só se leem os atributos State e TargetId dele.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Sounds = require(ReplicatedStorage.Configs.Sounds)
local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioController = require(script.Parent.AudioController)
local HorrorEffectsController = require(script.Parent.HorrorEffectsController)

local HuntController = {}

-- A partir desta distância o coração começa a ser ouvido.
local FEAR_RANGE = 45
local FADE_PER_SECOND = 1.6

local localPlayer = Players.LocalPlayer

local function findHunter(): Model?
	for _, creature in CollectionService:GetTagged(Tags.Creature) do
		if creature.Name == HuntConfig.CreatureId and creature:IsDescendantOf(workspace) then
			return creature :: Model
		end
	end
	return nil
end

local function loop(name: string): Sound
	local sound = AudioController.create(name, SoundService)
	sound.Looped = true
	sound.Volume = 0
	return sound
end

local function approach(sound: Sound, target: number, dt: number)
	local full = Sounds[sound.Name].Volume
	local step = FADE_PER_SECOND * full * dt
	sound.Volume += math.clamp(target * full - sound.Volume, -step, step)
	if sound.Volume > 0.001 and not sound.IsPlaying then
		sound:Play()
	elseif sound.Volume <= 0.001 and sound.IsPlaying then
		sound:Stop()
	end
end

-- Quanto medo (0 a 1), e se ele está atrás deste jogador.
local function getThreat(): (number, boolean)
	local hunter = findHunter()
	local root = hunter and hunter:FindFirstChild("Root")
	if not (hunter and root and root:IsA("BasePart")) or localPlayer:GetAttribute("State") ~= "Active" then
		return 0, false
	end
	local distance = (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
	local isChased = hunter:GetAttribute("TargetId") == localPlayer.UserId
	local fear = math.clamp(1 - distance / FEAR_RANGE, 0, 1)
	return if isChased then math.max(fear, 0.7) else fear, isChased
end

function HuntController.Start()
	local heart, throb = loop("Heartbeat"), loop("ChaseThrob")
	local danger = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local fear, isChased = getThreat()
		approach(heart, fear, dt)
		heart.PlaybackSpeed = 0.8 + fear * 0.6
		approach(throb, if isChased then 1 else 0, dt)
		local goal = if isChased then 1 else fear * 0.5
		if math.abs(goal - danger) > 0.01 then
			danger += math.clamp(goal - danger, -dt, dt * 2)
			HorrorEffectsController.SetDanger(danger)
		end
	end)
end

return HuntController
