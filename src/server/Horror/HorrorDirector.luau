--!strict
--[[
	Decide quando e qual acontecimento estranho ocorre. As contas estão em HorrorModel, o
	ritmo em HorrorConfig, as condições em HorrorEvents e os efeitos nos módulos desta pasta.

	Cada efeito é uma função que faz tudo e só retorna quando acaba. false quer dizer que não
	achou condições ou, no caso de um susto (Major), que ninguém viu.

	Um susto por vez: enquanto ele dura, e no respiro que vem depois, nada mais é sorteado.
	Depois de cada susto se sorteia quando vem o próximo (dueAt): até lá só acontece o que é clima, e
	a partir daí só se aceitam sustos. O tempo varia muito, para ninguém aprender o ritmo.
	Alguns sustos vêm com o aviso da criatura, segundos antes (ver Omens).

	Publica SessionState.Tension.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local HorrorConfig = require(ReplicatedStorage.Configs.HorrorConfig)
local HorrorEvents = require(ReplicatedStorage.Configs.HorrorEvents)
local OmenConfig = require(ReplicatedStorage.Configs.OmenConfig)
local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local HorrorModel = require(ServerScriptService.Data.HorrorModel)
local CorridorService = require(script.Parent.CorridorService)
local HuntService = require(script.Parent.HuntService)
local Omens = require(script.Parent.Omens)
local RuleService = require(script.Parent.RuleService)
local OutsideService = require(script.Parent.OutsideService)
local Apparition = require(ServerScriptService.AI.Apparition)
local NightService = require(ServerScriptService.GameManager.NightService)
local CheckoutService = require(ServerScriptService.Services.CheckoutService)
local DockService = require(ServerScriptService.Services.DockService)
local DoorService = require(ServerScriptService.Services.DoorService)
local InvestigationService = require(ServerScriptService.Services.InvestigationService)

type Effect = (context: any?) -> boolean?

local HorrorDirector = {}

local EFFECT_MODULES = { script.Parent.Scares, script.Parent.Noises, script.Parent.Lights, script.Parent.Objects, script.Parent.StoreChanges, script.Parent.Visitors, script.Parent.ManagerScares, script.Parent.Crawls, script.Parent.Omens }
local RETRY_SECONDS = 3
-- Um susto que ninguém viu, mas que durou, também ocupou a atenção: vem uma pausa.
local UNSEEN_PAUSE = 10
-- Som e imagem durante a caçada.
local HUNT_TENSION = 85
-- Tempo de olhar em volta na sala lacrada, e por quanto tempo depois o susto ainda vale.
local SEALED_DELAY, SEALED_TRIES = 5, 60

local sessionState = ReplicatedStorage.SessionState
local random = Random.new()
local effects: { [string]: Effect } = {}

local lastId: string? = nil
local lastAt: { [string]: number } = {}
local counts: { [string]: number } = {}
local lastNight: { [string]: number } = {}
local relief = 0
local nextAt = math.huge
local lastScareAt = 0
local isScaring = false
-- Quando vem o próximo susto, o respiro depois do último e se a noite já teve dois seguidos.
local dueAt = math.huge
local rest = 0
-- No começo da noite ninguém é incomodado.
local startAt = 0
local hasDoubled = false

-- Respiro mínimo entre dois sustos, maior quando a noite tem regra.
local function getSpacing(): number
	return HorrorConfig.MinSecondsBetweenScares * (if RuleService.GetActive() then RulesConfig.ScareSpacing else 1)
end

-- Houve um susto (ou a noite começou): sorteia quando vem o próximo.
local function planNext(from: number, canDouble: boolean)
	local isRuled = RuleService.GetActive() ~= nil
	local gap, kind = HorrorModel.drawGap(
		HorrorConfig.Gaps :: any,
		random:NextNumber(),
		random:NextNumber(),
		canDouble and not hasDoubled and not isRuled
	)
	lastScareAt = from
	if kind.IsDouble then
		hasDoubled = true
		rest = gap
	else
		gap *= if isRuled then RulesConfig.ScareSpacing else 1
		rest = if kind.IsLull then gap * HorrorConfig.LullQuiet else getSpacing()
	end
	dueAt = from + gap
	nextAt = from + math.min(rest, gap)
	if RunService:IsStudio() then
		print(`[HorrorDirector] próximo susto em {math.round(gap)} s`)
	end
end

-- Outra coisa já ocupa a atenção.
local function isBusyElsewhere(): boolean
	return HuntService.IsNear() or OutsideService.IsActive() or CorridorService.IsOpen()
end

local function getTension(): number
	local night, progress = NightService.GetNight(), NightService.GetProgress()
	return HorrorModel.getTension(HorrorConfig, night, progress, #Players:GetPlayers(), relief)
end

local function run(event: HorrorEvents.Event, context: any?): boolean
	local ok, result = pcall(effects[event.Id], context)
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
function HorrorDirector.Trigger(eventId: string, context: any?): boolean
	return run(findEvent(eventId), context)
end

local function getState(now: number, phase: string, tension: number): HorrorModel.State
	return {
		Tension = tension,
		Night = NightService.GetNight(),
		Phase = phase,
		StoreId = GameConfig.StoreId,
		Now = now,
		LastId = lastId,
		LastAt = lastAt,
		Counts = counts,
		LastNight = lastNight,
	}
end

-- Registra e roda. Se não der certo, desfaz o registro e deixa outro tentar logo.
local function perform(event: HorrorEvents.Event, tension: number, context: any?)
	local previousId = lastId
	lastId, lastAt[event.Id] = event.Id, os.clock()
	local key = HorrorModel.getKey(event :: any)
	counts[key] = (counts[key] or 0) + 1
	nextAt = os.clock() + HorrorModel.getInterval(HorrorConfig, tension) * random:NextNumber(0.75, 1.25)
	if not event.Major then
		-- O clima não atrasa o susto que já tem hora.
		nextAt = math.clamp(dueAt, os.clock() + RETRY_SECONDS, nextAt)
	end
	local startedAt = os.clock()
	isScaring = isScaring or event.Major == true
	local hasHappened = run(event, context)
	if event.Major then
		isScaring = false
	end
	if RunService:IsStudio() then
		print(`[HorrorDirector] {event.Id} (tensão {math.round(tension)}){if hasHappened then "" else ": não aconteceu"}`)
	end
	if hasHappened then
		lastNight[key] = NightService.GetNight()
		relief += event.Relief
		if event.Major then
			-- Vale o momento em que alguém o sentiu; algo visto ao longe não conta.
			local feltAt = Apparition.getLastFeltAt()
			if feltAt > lastScareAt then
				planNext(feltAt, true)
			else
				nextAt = math.max(nextAt, os.clock() + UNSEEN_PAUSE)
			end
		end
	else
		lastId = previousId
		-- Espera um pouco antes de tentar o mesmo de novo.
		lastAt[event.Id] = os.clock() - math.max(0, event.Cooldown - HorrorConfig.FailureCooldown)
		-- A contagem pode ter zerado no meio, se a noite virou.
		counts[key] = math.max(0, (counts[key] or 0) - 1)
		if os.clock() - startedAt < RETRY_SECONDS then
			nextAt = math.min(nextAt, os.clock() + RETRY_SECONDS)
		else
			nextAt = math.max(nextAt, os.clock() + UNSEEN_PAUSE)
		end
	end
end

-- Um susto sorteado, às vezes com o aviso da criatura antes. Colado no anterior, vem sem aviso.
local function performWithOmen(event: HorrorEvents.Event, tension: number)
	local isDouble = dueAt - lastScareAt < HorrorConfig.MinSecondsBetweenScares
	if event.Major and event.Omen and not isDouble and random:NextNumber() < OmenConfig.Chance then
		isScaring = true
		if Omens.play(event.Omen) then
			task.wait(random:NextNumber(OmenConfig.Lead.Min, OmenConfig.Lead.Max))
		end
		isScaring = false
		local phase = NightService.GetPhase()
		if phase == nil or phase == "Results" or isBusyElsewhere() then
			return
		end
	end
	perform(event, tension)
end

local function tryNext(now: number, phase: string, tension: number)
	local needsScare = now >= dueAt
	local state = getState(now, phase, tension)
	local picked = nil
	if now > dueAt + HorrorConfig.OverdueSeconds then
		picked = HorrorModel.pick(HorrorEvents :: any, state, random:NextNumber(), "Overdue")
	end
	picked = picked or HorrorModel.pick(HorrorEvents :: any, state, random:NextNumber(), nil, needsScare)
	nextAt = now + RETRY_SECONDS
	if picked then
		task.spawn(performWithOmen, findEvent(picked.Id), tension)
	end
end

-- Algo que um jogador fez pode render um susto. Retorna true se rendeu (e já começou).
local function react(trigger: string, context: any?): boolean
	local phase, now = NightService.GetPhase(), os.clock()
	local isResting = phase == nil or phase == "Results" or isBusyElsewhere()
	if not HorrorConfig.Enabled or isResting or isScaring then
		return false
	end
	-- A sala lacrada só se abre uma vez: uma calmaria longa não pode calar o susto dela.
	if now - lastScareAt < (if trigger == "Sealed" then math.min(rest, getSpacing()) else rest) then
		return false
	end
	local tension = getTension()
	local picked = HorrorModel.pick(HorrorEvents :: any, getState(now, phase :: string, tension), random:NextNumber(), trigger)
	if not picked then
		return false
	end
	local event = findEvent(picked.Id)
	local chance = if event.ArmedChance and Omens.isArmed(event.Omen) then event.ArmedChance else event.Chance or 1
	if random:NextNumber() > chance then
		return false
	end
	task.spawn(perform, event, tension, context)
	return true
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
	DoorService.OpenedByPlayer:Connect(function(player: Player, door: Instance)
		if not door:HasTag(Tags.CustomerEntrance) then
			react("Door", { Player = player, Door = door })
		end
	end)
	CheckoutService.Scanned:Connect(function(player: Player, checkout: Instance)
		react("Checkout", { Player = player, Checkout = checkout })
	end)
	InvestigationService.SealedEntered:Connect(function(player: Player)
		task.wait(SEALED_DELAY)
		for _ = 1, SEALED_TRIES do
			if InvestigationService.IsInSealed(player) and react("Sealed", { Player = player }) then
				return
			end
			task.wait(1)
		end
	end)
	DockService.DeliveryHook = function()
		return react("Delivery")
	end
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			table.clear(counts)
			relief = 0
			hasDoubled = false
			planNext(os.clock(), false)
			startAt = os.clock() + HorrorConfig.FirstEventDelay
			nextAt = startAt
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
		local isHunt = HuntService.IsActive()
		if isHunt then
			tension = math.max(tension, HUNT_TENSION)
			-- O respiro conta a partir do fim da caçada.
			lastScareAt = os.clock()
			dueAt = math.max(dueAt, os.clock() + HorrorConfig.MinSecondsBetweenScares)
			nextAt = math.max(nextAt, os.clock() + HorrorConfig.MinSecondsBetweenScares)
		end
		sessionState:SetAttribute("Tension", math.round(tension))
		-- Sustos de fora daqui (a regra da noite, as câmeras, o Vigia) também pedem respiro.
		local feltAt = Apparition.getLastFeltAt()
		if feltAt > lastScareAt and not isScaring then
			planNext(feltAt, false)
		end
		local now = os.clock()
		if not isResting and not isScaring and not isBusyElsewhere() and now >= math.max(nextAt, startAt) then
			tryNext(now, phase :: string, tension)
		end
	end
end

return HorrorDirector
