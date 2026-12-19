--!strict
--[[
	Decide quando e qual acontecimento estranho ocorre. As contas estão em HorrorModel, o
	ritmo em HorrorConfig, as condições em HorrorEvents e os efeitos nos módulos desta pasta.

	Cada efeito é uma função que faz tudo e só retorna quando acaba; se retornar false, não
	achou condições (ninguém por perto, porta já aberta) e outro é sorteado logo em seguida.

	Publica SessionState.Tension.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local HorrorConfig = require(ReplicatedStorage.Configs.HorrorConfig)
local HorrorEvents = require(ReplicatedStorage.Configs.HorrorEvents)
local HorrorModel = require(ServerScriptService.Data.HorrorModel)
local NightService = require(ServerScriptService.GameManager.NightService)

type Effect = () -> boolean?

local HorrorDirector = {}

local EFFECT_MODULES = { script.Parent.Noises, script.Parent.Lights, script.Parent.Objects, script.Parent.Visitors }
local RETRY_SECONDS = 3

local sessionState = ReplicatedStorage.SessionState
local random = Random.new()
local effects: { [string]: Effect } = {}

local lastId: string? = nil
local lastAt: { [string]: number } = {}
local counts: { [string]: number } = {}
local relief = 0
local nextAt = math.huge

local function getTension(): number
	local night, progress = NightService.GetNight(), NightService.GetProgress()
	return HorrorModel.getTension(HorrorConfig, night, progress, #Players:GetPlayers(), relief)
end

local function run(event: HorrorEvents.Event)
	local ok, result = pcall(effects[event.Id])
	if not ok then
		warn(`[HorrorDirector] {event.Id} falhou: {result}`)
	end
	return ok and result ~= false
end

local function findEvent(eventId: string): HorrorEvents.Event
	for _, event in HorrorEvents do
		if event.Id == eventId then
			return event
		end
	end
	error(`Acontecimento inexistente: {eventId}`)
end

-- Roda um acontecimento agora. Retorna false se ele não achou condições.
function HorrorDirector.Trigger(eventId: string): boolean
	return run(findEvent(eventId))
end

local function tryNext(now: number, phase: string, tension: number)
	local picked = HorrorModel.pick(HorrorEvents :: any, {
		Tension = tension,
		Night = NightService.GetNight(),
		Phase = phase,
		StoreId = GameConfig.StoreId,
		Now = now,
		LastId = lastId,
		LastAt = lastAt,
		Counts = counts,
	}, random:NextNumber())
	nextAt = now + RETRY_SECONDS
	if not picked then
		return
	end
	local event = findEvent(picked.Id)
	local previousId, previousAt = lastId, lastAt[event.Id]
	lastId, lastAt[event.Id] = event.Id, now
	counts[event.Id] = (counts[event.Id] or 0) + 1
	nextAt = now + HorrorModel.getInterval(HorrorConfig, tension) * random:NextNumber(0.75, 1.25)
	relief += event.Relief
	task.spawn(function()
		local startedAt = os.clock()
		if run(event) then
			if RunService:IsStudio() then
				print(`[HorrorDirector] {event.Id} (tensão {math.round(tension)})`)
			end
		elseif os.clock() - startedAt < 1 then
			-- Não aconteceu: desfaz o registro e tenta outro.
			lastId, lastAt[event.Id] = previousId, previousAt
			counts[event.Id] -= 1
			relief = math.max(0, relief - event.Relief)
			nextAt = os.clock() + RETRY_SECONDS
		end
	end)
end

function HorrorDirector.Init()
	for _, module in EFFECT_MODULES do
		for eventId, effect in (require :: any)(module).Effects do
			effects[eventId] = effect
		end
	end
	for _, event in HorrorEvents do
		assert(effects[event.Id], `{event.Id} não tem efeito`)
	end
	sessionState:SetAttribute("Tension", 0)
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			table.clear(counts)
			relief = 0
			nextAt = os.clock() + HorrorConfig.FirstEventDelay
		end
	end)
end

function HorrorDirector.Start()
	if not HorrorConfig.Enabled then
		return
	end
	while true do
		local dt = task.wait(1)
		relief = math.max(0, relief - dt * 40 / HorrorConfig.ReliefSeconds)
		local phase = NightService.GetPhase()
		local isResting = phase == nil or phase == "Results"
		local tension = if isResting then 0 else getTension()
		sessionState:SetAttribute("Tension", math.round(tension))
		local now = os.clock()
		if not isResting and now >= nextAt then
			tryNext(now, phase :: string, tension)
		end
	end
end

return HorrorDirector
