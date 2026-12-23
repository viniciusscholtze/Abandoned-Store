--!strict
--[[
	Quando a caçada acontece (ver HuntConfig.Hunts). Enquanto dura, o HorrorDirector para: é uma
	ameaça por vez. Publica SessionState.Hunt.

	Quem caça é o Funcionário, a não ser que alguém seja esperado (Expect): então é ele, na próxima.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HorrorConfig = require(ReplicatedStorage.Configs.HorrorConfig)
local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Tags = require(ReplicatedStorage.Configs.Tags)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Hunter = require(ServerScriptService.AI.Hunter)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local DoorService = require(ServerScriptService.Services.DoorService)
local LightService = require(ServerScriptService.Services.LightService)
local Noise = require(script.Parent.Noise)

local HuntService = {}

local WARNING_SECONDS = 3
-- Antes da caçada, tudo se cala.
local HUSH_SECONDS = 12

local sessionState = ReplicatedStorage.SessionState
local isActive = false
local isComing = false
local expected: Hunter.Guest? = nil

function HuntService.IsActive(): boolean
	return isActive
end

-- Acontecendo ou prestes a começar.
function HuntService.IsNear(): boolean
	return isActive or isComing
end

-- A próxima caçada desta noite será desta criatura.
function HuntService.Expect(guest: Hunter.Guest)
	expected = guest
end

function HuntService.IsExpecting(): boolean
	return expected ~= nil
end

local function isNightOver(): boolean
	local phase = NightService.GetPhase()
	return NightService.HasFailed() or phase == nil or phase == "Results"
end

-- Uma caçada inteira. Cede a execução até o fim; retorna false se não pôde acontecer.
function HuntService.Run(seconds: number): boolean
	if isActive or isNightOver() then
		return false
	end
	isActive = true
	local guest = expected
	expected = nil
	sessionState:SetAttribute("Hunt", true)
	AudioService.Play("HuntAlarm")
	LightService.SetLevel(HuntConfig.LightLevel)
	ReplicatedStorage.Remotes.Notify:FireAllClients(if guest then "notify.impostor.return" else "notify.hunt.start")
	task.wait(WARNING_SECONDS)
	local ok, problem = pcall(Hunter.run, seconds, isNightOver, guest)
	if not ok then
		warn(`[HuntService] Caçada interrompida: {problem}`)
	end
	isActive = false
	sessionState:SetAttribute("Hunt", false)
	LightService.SetLevel(HorrorConfig.LightLevel[NightService.GetPhase() or ""] or 1)
	if not isNightOver() then
		ReplicatedStorage.Remotes.Notify:FireAllClients("notify.hunt.end")
	end
	return ok
end

local function isPlanned(hunt: HuntConfig.Hunt, night: number): boolean
	-- Uma ameaça por vez: o corredor 7 ocupa o encerramento, e a regra da noite, o expediente.
	local plan = NightPlan.get(Story, night)
	local isTaken = if hunt.Phase == "Closing" then plan.Corridor ~= nil else plan.Rule ~= nil
	return HuntConfig.Enabled and night >= hunt.MinNight and not isTaken
end

-- Esta noite tem uma caçada marcada para tal fase?
function HuntService.IsPlannedFor(phase: string): boolean
	for _, hunt in HuntConfig.Hunts do
		if hunt.Phase == phase and isPlanned(hunt, NightService.GetNight()) then
			return true
		end
	end
	return false
end

function HuntService.Init()
	sessionState:SetAttribute("Hunt", false)
	DoorService.OpenedByPlayer:Connect(function(_: Player, door: Instance)
		if isActive and not door:HasTag(Tags.CustomerEntrance) then
			Noise.emit((door:FindFirstChild("PromptAnchor") :: BasePart).Position, HuntConfig.DoorNoise)
		end
	end)
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			expected = nil
		end
		local night = NightService.GetNight()
		for _, hunt in HuntConfig.Hunts do
			if hunt.Phase == phase and isPlanned(hunt, night) then
				local hush = math.min(HUSH_SECONDS, hunt.Delay)
				task.delay(hunt.Delay - hush, function()
					isComing = true
					task.wait(hush)
					isComing = false
					if NightService.GetNight() == night and NightService.GetPhase() == phase then
						HuntService.Run(hunt.Seconds)
					end
				end)
			end
		end
	end)
end

return HuntService
