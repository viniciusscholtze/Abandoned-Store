--!strict
-- Terror que só se ouve.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioService = require(ServerScriptService.Services.AudioService)
local Observers = require(script.Parent.Observers)

local random = Random.new()
-- Sem os sons que avisam de uma criatura (ver OmenConfig).
local DISTANT = { "Thud", "MetalBoom", "DoorCreak" }
-- Longe o bastante para não se saber o que foi.
local MIN_DISTANCE, MAX_DISTANCE = 28, 75
local WHISPER_ISOLATION = 18

local Effects = {}

local function getPoints(kind: string?): { BasePart }
	local points: { BasePart } = {}
	for _, point in CollectionService:GetTagged(Tags.HorrorSpot) do
		if point:IsA("BasePart") and (kind == nil or point:GetAttribute("Kind") == kind) then
			table.insert(points, point)
		end
	end
	return points
end

function Effects.DistantNoise(): boolean
	local options: { BasePart } = {}
	for _, point in getPoints() do
		local _, distance = Observers.nearest(point.Position)
		if distance > MIN_DISTANCE and distance < MAX_DISTANCE then
			table.insert(options, point)
		end
	end
	if #options == 0 then
		return false
	end
	AudioService.Play(DISTANT[random:NextInteger(1, #DISTANT)], options[random:NextInteger(1, #options)].Position)
	return true
end

-- Alguém bate na porta lacrada, do lado de dentro. Cada vez com mais insistência.
local knockCount = 0
function Effects.SealedKnock(): boolean
	for _, door in CollectionService:GetTagged(Tags.Door) do
		if door:GetAttribute("Locked") then
			local position = (door:FindFirstChild("PromptAnchor") :: BasePart).Position
			knockCount += 1
			for _ = 1, math.min(1 + knockCount, 4) do
				AudioService.Play("Knock", position)
				task.wait(random:NextNumber(1.8, 2.6))
			end
			if knockCount >= 3 then
				AudioService.Play("MetalBoom", position)
			end
			return true
		end
	end
	return false
end

-- Só quem está sozinho ouve, e vem de trás dele.
function Effects.Whisper(): boolean
	local target, isolation = Observers.mostIsolated()
	if not target or isolation < WHISPER_ISOLATION then
		return false
	end
	local behind = target.Position - target.Look * 7 + Vector3.new(0, 1.5, 0)
	local sounds = { "Whisper", "Breath", "Giggle" }
	AudioService.PlayTo(target.Player, sounds[random:NextInteger(1, #sounds)], behind)
	return true
end

-- Tudo se cala: geladeiras, música e o zumbido da loja.
function Effects.Silence(): boolean
	local sessionState = ReplicatedStorage.SessionState
	sessionState:SetAttribute("Silence", true)
	task.wait(random:NextNumber(10, 15))
	sessionState:SetAttribute("Silence", false)
	Effects.DistantNoise()
	return true
end

return { Effects = Effects }
