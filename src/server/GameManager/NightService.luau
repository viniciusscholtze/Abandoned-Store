--!strict
--[[
	Conduz o ciclo da noite: Preparation -> Shift -> Closing -> Results -> noite seguinte.
	Começa quando o primeiro jogador entra e a loja dele é carregada (ver PlayerDataService).

	Uma noite fracassada (Fail) vai direto aos resultados e se repete.

	Publica em SessionState: Night, Phase, PhaseEndsAt (hora do servidor), ClockMinutes e Failed.
	Outros serviços reagem por PhaseChanged, conectado no Init deles.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local NightConfig = require(ReplicatedStorage.Configs.NightConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)
local NightClock = require(ServerScriptService.Data.NightClock)
local PlayerDataService = require(ServerScriptService.Services.PlayerDataService)

local LOAD_TIMEOUT = 30

local sessionState = ReplicatedStorage.SessionState
local nightStartedAt = 0
local hasFailed = false

local NightService = {
	-- (phase: string)
	PhaseChanged = Signal.new(),
}

local function setPhase(phase: string, seconds: number)
	sessionState:SetAttribute("PhaseEndsAt", workspace:GetServerTimeNow() + seconds)
	sessionState:SetAttribute("Phase", phase)
	NightService.PhaseChanged:Fire(phase)
	ReplicatedStorage.Remotes.Notify:FireAllClients("notify.phase." .. phase)
end

local function runNight()
	nightStartedAt = os.clock()
	local current: string? = nil
	while true do
		local elapsed = os.clock() - nightStartedAt
		local phase, remaining = NightClock.getPhase(NightConfig, elapsed)
		sessionState:SetAttribute("ClockMinutes", NightClock.getClockMinutes(NightConfig, elapsed))
		if not phase or hasFailed then
			return
		end
		if phase ~= current then
			current = phase
			setPhase(phase, remaining)
		end
		task.wait(math.min(1, remaining))
	end
end

function NightService.GetPhase(): string?
	return sessionState:GetAttribute("Phase") :: string?
end

function NightService.GetNight(): number
	return sessionState:GetAttribute("Night") :: number
end

-- Ninguém sobrou de pé: encerra a noite.
function NightService.Fail()
	local phase = NightService.GetPhase()
	if phase ~= nil and phase ~= "Results" then
		hasFailed = true
		sessionState:SetAttribute("Failed", true)
	end
end

function NightService.HasFailed(): boolean
	return hasFailed
end

-- 0 no começo da noite, 1 no fim do encerramento.
function NightService.GetProgress(): number
	return math.clamp((os.clock() - nightStartedAt) / NightClock.getDuration(NightConfig), 0, 1)
end

function NightService.Init()
	sessionState:SetAttribute("Night", GameConfig.InitialNight)
	sessionState:SetAttribute("ClockMinutes", NightConfig.ClockStart)
end

function NightService.Start()
	while #Players:GetPlayers() == 0 do
		Players.PlayerAdded:Wait()
	end
	PlayerDataService.WaitForStore(LOAD_TIMEOUT)
	while true do
		hasFailed = false
		sessionState:SetAttribute("Failed", false)
		runNight()
		setPhase("Results", NightConfig.ResultsSeconds)
		task.wait(NightConfig.ResultsSeconds)
		if not hasFailed then
			sessionState:SetAttribute("Night", NightService.GetNight() + 1)
		end
	end
end

return NightService
