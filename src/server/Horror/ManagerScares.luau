--!strict
--[[
	O Gerente. O telefone do escritório toca, com a sala no escuro. Quem abre a porta vê dois olhos
	acesos, e ele já vem. Quem não atende ouve o telefone parar no meio do toque: ele desligou, e vem
	pelo caminho, com passos cada vez mais perto.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(ServerScriptService.AI.Apparition)
local AudioService = require(ServerScriptService.Services.AudioService)
local LightService = require(ServerScriptService.Services.LightService)
local Lights = require(script.Parent.Lights)
local Observers = require(script.Parent.Observers)
local Places = require(script.Parent.Places)

local cue = ReplicatedStorage.Remotes.HorrorCue

local Effects = {}

local MIN_DISTANCE, MAX_DISTANCE = 14, 90
-- Quanto tempo o telefone toca, e o intervalo entre os toques.
local RING_SECONDS, RING_INTERVAL = 11, 3.6
-- Do instante em que é visto até estar em cima da pessoa.
local LUNGE_SECONDS = 0.28
local BLACK_SECONDS = 1.1
-- Passos dele, em studs da pessoa, e o tempo entre um e outro.
local STEPS, STEP_INTERVAL = { 30, 23, 16, 10, 6 }, 0.42
-- O silêncio antes do susto.
local HUSH_SECONDS = 0.7

local function findSpot(): BasePart?
	for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
		if spot:IsA("BasePart") and spot:GetAttribute("Kind") == "Manager" then
			local _, distance = Observers.nearest(spot.Position)
			return if distance >= MIN_DISTANCE and distance <= MAX_DISTANCE then spot else nil
		end
	end
	return nil
end

-- Os passos chegam por trás de quem está mais sozinho, param, e ele está ali.
local function visit(): boolean
	local target = Observers.mostIsolated()
	if not target or target.Position.Z > 0 then
		return false
	end
	Lights.flickerAt(target.Position, #STEPS * STEP_INTERVAL, 34)
	for _, distance in STEPS do
		local observer = Places.getObserver(target.Player)
		if not observer then
			return false
		end
		local behind = observer.Position - Places.flat(observer.Look) * distance
		AudioService.Play("HunterStep", behind)
		task.wait(STEP_INTERVAL)
	end
	task.wait(HUSH_SECONDS)
	local observer = Places.getObserver(target.Player)
	if not observer or observer.Position.Z > 0 then
		return false -- fugiu para a rua ou se escondeu
	end
	local place = Places.findAhead(observer) or observer.Position + Places.flat(observer.Look) * 4
	local manager = Apparition.create("Manager", Places.standing(place, observer.Position))
	manager:SetAttribute("Noticed", true)
	Apparition.startLunge(manager, observer.Position, LUNGE_SECONDS)
	AudioService.PlayTo(observer.Player, "BoneCrack")
	task.wait(LUNGE_SECONDS * 0.6)
	Apparition.jumpscare(manager, observer.Player, BLACK_SECONDS)
	task.wait(0.8)
	manager:Destroy()
	return true
end

function Effects.ManagerInOffice(): boolean
	local spot = findSpot()
	if not spot or not LightService.HasPower() then
		return false
	end
	LightService.SetZone("Office", false)
	local manager = Apparition.create("Manager", spot.CFrame)
	local head = Apparition.getHead(manager)
	local startedAt, nextRing = os.clock(), os.clock()
	local victim: Observers.Observer? = nil
	while not victim and os.clock() - startedAt < RING_SECONDS do
		if os.clock() >= nextRing then
			nextRing += RING_INTERVAL
			AudioService.Play("Phone", spot.Position)
		end
		task.wait(0.05)
		if Observers.isSeen(head, 40, { manager }) then
			victim = Observers.nearest(spot.Position)
		end
	end
	if victim then
		manager:SetAttribute("Noticed", true)
		AudioService.Play("Growl", spot.Position)
		Apparition.startLunge(manager, victim.Position, LUNGE_SECONDS)
		task.wait(LUNGE_SECONDS)
		Apparition.jumpscare(manager, victim.Player, BLACK_SECONDS)
		task.wait(0.8)
	end
	manager:Destroy()
	LightService.SetZone("Office", true)
	if victim then
		cue:FireAllClients("Vanish", spot.Position)
		return true
	end
	AudioService.Play("Locker", spot.Position) -- bateu o telefone
	task.wait(1.2)
	return visit()
end

return { Effects = Effects }
