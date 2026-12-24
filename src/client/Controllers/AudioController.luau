--!strict
--[[
	Toca os sons de Configs/Sounds. Cada categoria é um SoundGroup com volume próprio (ver
	SettingsController). Sons com posição usam um ponto no Terrain e somem com a distância.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage.Configs.Sounds)
local SettingsController = require(script.Parent.SettingsController)

local AudioController = {}

local GROUPS = { "Ambience", "Effects", "Horror", "Music" }
local random = Random.new()
local groups: { [string]: SoundGroup } = {}

-- Enquanto os.clock() for menor que isto, só o terror é ouvido.
local duckedUntil = 0

local function updateVolumes()
	local isDucked = os.clock() < duckedUntil
	for name, group in groups do
		local scale = if isDucked and name ~= "Horror" then 0 else 1
		group.Volume = SettingsController.Get(name) * SettingsController.Get("Master") * scale
	end
end

-- Cala loja, música e efeitos por um tempo, para o susto cair no silêncio.
function AudioController.duck(seconds: number)
	duckedUntil = math.max(duckedUntil, os.clock() + seconds)
	updateVolumes()
	task.delay(seconds + 0.05, updateVolumes)
end

-- Cria um som sem tocar. parent: peça ou ponto de onde ele sai.
function AudioController.create(name: string, parent: Instance): Sound
	local config = Sounds[name]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{config.Id}`
	sound.Volume = config.Volume
	sound.SoundGroup = groups[config.Group]
	if config.Range then
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = config.Range * 0.12
		sound.RollOffMaxDistance = config.Range
	end
	if config.Speed then
		sound.PlaybackSpeed = random:NextNumber(config.Speed.Min, config.Speed.Max)
	end
	sound.Parent = parent
	return sound
end

-- Toca uma vez. Sem posição, o som é igual em toda parte.
function AudioController.play(name: string, position: Vector3?)
	local parent: Instance = SoundService
	if position then
		local point = Instance.new("Attachment")
		point.Name = "SoundPoint"
		point.Position = position -- o Terrain fica na origem
		point.Parent = workspace.Terrain
		parent = point
	end
	local sound = AudioController.create(name, parent)
	sound.Ended:Once(function()
		if position then
			parent:Destroy()
		else
			sound:Destroy()
		end
	end)
	-- Play começa de onde TimePosition estiver.
	sound.TimePosition = Sounds[name].Start or 0
	sound:Play()
end

function AudioController.Init()
	for _, name in GROUPS do
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Parent = SoundService
		groups[name] = group
	end
	-- Corredores e salas de alvenaria.
	local reverb = Instance.new("ReverbSoundEffect")
	reverb.DecayTime, reverb.Density, reverb.Diffusion = 1.8, 0.7, 0.8
	reverb.DryLevel, reverb.WetLevel = 0, -14
	reverb.Parent = groups.Horror
end

function AudioController.Start()
	updateVolumes()
	SettingsController.Changed:Connect(updateVolumes)
	ReplicatedStorage.Remotes.PlaySound.OnClientEvent:Connect(AudioController.play)
end

return AudioController
