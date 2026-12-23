--!strict
--[[
	O que acontece depois que alguém atende ou recusa um cliente no caixa (ver Configs/ImpostorConfig;
	quem decide quais não são gente é o CustomerService).

	Atendido, ou deixado esperando, ele volta uma vez na mesma noite, com a roupa que usava. Uma
	ameaça por vez: se já há uma caçada marcada para o encerramento, é ele quem vem nela.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ImpostorConfig = require(ReplicatedStorage.Configs.ImpostorConfig)
local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Format = require(ReplicatedStorage.Modules.Format)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Apparition = require(ServerScriptService.AI.Apparition)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local CheckoutService = require(ServerScriptService.Services.CheckoutService)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local CorridorService = require(script.Parent.CorridorService)
local HuntService = require(script.Parent.HuntService)
local Lights = require(script.Parent.Lights)
local OutsideService = require(script.Parent.OutsideService)

local ImpostorService = {}

local CREATURE_ID = "Impostor"
-- Depois do aviso de que a loja abriu.
local RULE_NOTICE_DELAY = 5
-- O sino da porta, antes de ele aparecer.
local BELL_SECONDS = 2.5

local notify = ReplicatedStorage.Remotes.Notify
local random = Random.new()
-- Já voltou, ou está para voltar, nesta noite.
local hasReturned = false

local function getShirt(customer: Model?): Color3?
	local torso = customer and customer:FindFirstChild("UpperTorso")
	return if torso and torso:IsA("BasePart") then torso.Color else nil
end

local function isNightOver(): boolean
	local phase = NightService.GetPhase()
	return phase == nil or phase == "Results" or NightService.HasFailed()
end

local function isBusy(): boolean
	return HuntService.IsNear()
		or OutsideService.IsActive()
		or CorridorService.IsOpen()
		or os.clock() - Apparition.getLastFeltAt() < ImpostorConfig.CalmSeconds
end

local function ringBell()
	local door = CollectionService:GetTagged(Tags.CustomerEntrance)[1]
	local anchor = door and door:FindFirstChild("PromptAnchor")
	if anchor and anchor:IsA("BasePart") then
		AudioService.Play("EntryBell", anchor.Position)
		Lights.flickerAt(anchor.Position, 1.5)
	end
end

-- Espera a hora e o traz de volta. Cede a execução.
local function bringBack(customer: Model?)
	if hasReturned or not ImpostorConfig.Enabled or isNightOver() then
		return
	end
	hasReturned = true
	local night, shirt = NightService.GetNight(), getShirt(customer)
	task.wait(random:NextNumber(ImpostorConfig.ReturnDelay.Min, ImpostorConfig.ReturnDelay.Max))
	if NightService.GetNight() ~= night or isNightOver() then
		return
	end
	HuntService.Expect({ CreatureId = CREATURE_ID, Shirt = shirt })
	while NightService.GetNight() == night and not isNightOver() do
		if not HuntService.IsExpecting() then
			return -- veio em uma caçada que já estava marcada
		elseif not HuntService.IsPlannedFor("Closing") and not isBusy() then
			ringBell()
			task.wait(BELL_SECONDS)
			HuntService.Run(ImpostorConfig.ReturnSeconds)
			return
		end
		task.wait(1)
	end
end

local function onRefused(player: Player, ticket: CheckoutService.Ticket)
	if ticket.IsImpostor then
		local head = ticket.Customer and ticket.Customer:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			AudioService.Play("Crack", head.Position)
			Lights.flickerAt(head.Position, 1.5)
		end
		EconomyService.AddMoney(player, ImpostorConfig.Reward)
		notify:FireClient(player, "notify.impostor.exposed", { amount = Format.money(ImpostorConfig.Reward) })
		return
	end
	local fine = math.min(ImpostorConfig.Fine, (player:GetAttribute("Money") or 0) :: number)
	if fine > 0 and EconomyService.TrySpendMoney(player, fine) then
		notify:FireClient(player, "notify.impostor.mistake", { amount = Format.money(fine) })
	else
		notify:FireClient(player, "notify.impostor.mistakeFree")
	end
end

function ImpostorService.Init()
	CheckoutService.Refused:Connect(onRefused)
	-- Quem o atendeu não é avisado: só descobre quando o sino toca.
	CheckoutService.Served:Connect(function(_: Player, ticket: CheckoutService.Ticket)
		if ticket.IsImpostor then
			task.spawn(bringBack, ticket.Customer)
		end
	end)
	CheckoutService.Abandoned:Connect(function(ticket: CheckoutService.Ticket)
		if ticket.IsImpostor then
			task.spawn(bringBack, ticket.Customer)
		end
	end)
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			hasReturned = false
		elseif phase == "Shift" and ImpostorConfig.Enabled then
			local isRuled = RulesConfig.Enabled and NightPlan.get(Story, NightService.GetNight()).Rule ~= nil
			-- Nas noites com regra, é ela que precisa ser lida.
			if not isRuled then
				task.delay(RULE_NOTICE_DELAY, function()
					notify:FireAllClients("notify.impostor.rule")
				end)
			end
		end
	end)
end

return ImpostorService
