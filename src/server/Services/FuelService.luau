--!strict
--[[
	Bombas de combustível. Alguns motoristas abastecem sozinhos; os outros buzinam e esperam um
	funcionário ir até lá, ligar a bomba, ficar por perto e receber.

	Atributos de cada bomba: State (Waiting, Filling, Paused, Ready, SelfService ou nenhum),
	Progress (0 a 1) e Amount. O FuelVisualController de cada cliente desenha a partir deles.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local FuelConfig = require(ReplicatedStorage.Configs.FuelConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Format = require(ReplicatedStorage.Modules.Format)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local Customer = require(ServerScriptService.AI.Customer)
local CustomerRigs = require(ServerScriptService.AI.CustomerRigs)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(script.Parent.AudioService)
local CarService = require(script.Parent.CarService)
local CustomerService = require(script.Parent.CustomerService)
local EconomyService = require(script.Parent.EconomyService)
local InteractionService = require(script.Parent.InteractionService)
local LightService = require(script.Parent.LightService)
local TaskService = require(script.Parent.TaskService)

local FuelService = {
	-- (player: Player, pump: Instance)
	FillingStarted = Signal.new(),
}

local STEP = 0.25
local random = Random.new()
local pumps: { [number]: Instance } = {}
local attendants: { [Instance]: Player } = {}

local function setState(pump: Instance, state: string?)
	pump:SetAttribute("State", state)
	InteractionService.Refresh(pump)
end

local function getAnchor(pump: Instance): BasePart
	return pump:FindFirstChild("PromptAnchor") :: BasePart
end

local function isAttended(pump: Instance): boolean
	local player = attendants[pump]
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil
		and root:IsA("BasePart")
		and (root.Position - getAnchor(pump).Position).Magnitude <= FuelConfig.Reach
end

-- Enche o tanque enquanto alguém acompanha. Cede a execução até encher.
local function fill(pump: Instance, seconds: number, needsAttendant: boolean)
	local progress = 0
	while progress < 1 do
		task.wait(STEP)
		if not LightService.HasPower() then
			continue -- sem energia, a bomba para
		elseif needsAttendant and not isAttended(pump) then
			if pump:GetAttribute("State") == "Filling" then
				setState(pump, "Paused")
			end
		elseif not needsAttendant or pump:GetAttribute("State") == "Filling" then
			progress = math.min(1, progress + STEP / seconds)
			pump:SetAttribute("Progress", progress)
		end
	end
end

local function waitWhile(pump: Instance, state: string, seconds: number, onTick: ((number) -> ())?): boolean
	local startedAt = os.clock()
	while pump:GetAttribute("State") == state do
		local elapsed = os.clock() - startedAt
		if elapsed > seconds then
			return false
		end
		if onTick then
			onTick(elapsed)
		end
		task.wait(0.2)
	end
	return true
end

-- Retorna true se foi atendido e pagou.
local function serve(pump: Instance, car: CarService.Car, rig: Model): boolean
	local number = pump:GetAttribute("PumpNumber")
	local carPosition = car.Stall.Position + Vector3.new(0, 2, 0)
	setState(pump, "Waiting")
	Customer.say(rig, "Fuel")
	ReplicatedStorage.Remotes.Notify:FireAllClients("notify.fuel.waiting", { number = number })
	local nextHonk = 0
	local isAnswered = waitWhile(pump, "Waiting", FuelConfig.Patience, function(elapsed)
		if elapsed >= nextHonk then
			nextHonk += FuelConfig.HonkInterval
			AudioService.Play("Honk", carPosition)
		end
	end)
	if not isAnswered then
		ReplicatedStorage.Remotes.Notify:FireAllClients("notify.fuel.lost", { number = number })
		return false
	end
	fill(pump, FuelConfig.FillSeconds, true)
	setState(pump, "Ready")
	-- Quem já encheu o tanque espera o quanto for para pagar, até o fim da noite.
	waitWhile(pump, "Ready", FuelConfig.Patience * 2)
	return true
end

local lastNeededHelp = false
local function needsHelp(): boolean
	local unattended = 0
	for _, pump in pumps do
		local state = pump:GetAttribute("State")
		if state ~= nil and state ~= "SelfService" then
			unattended += 1
		end
	end
	lastNeededHelp = unattended < #Players:GetPlayers()
		and (not lastNeededHelp or random:NextNumber() < FuelConfig.NeedsHelpChance)
	return lastNeededHelp
end

local function runVisit()
	local car = CarService.Arrive("Pump")
	if not car then
		return
	end
	local pump = pumps[car.Stall:GetAttribute("Number") :: number]
	local door = CarService.GetDoor(car)
	CarService.Slam(car)
	CarService.TurnOff(car)
	local traits = CustomerService.TakeTraits()
	local ok, rig = pcall(CustomerRigs.acquire, workspace:WaitForChild("Customers"), door)
	if ok then
		CustomerRigs.setFaceless(rig, traits ~= nil and traits.IsFaceless)
		pump:SetAttribute("Progress", 0)
		pump:SetAttribute("Amount", FuelConfig.Amounts[random:NextInteger(1, #FuelConfig.Amounts)])
		local isHelpNeeded = needsHelp()
		local hasFinished, err = pcall(function()
			local isServed = true
			if isHelpNeeded then
				isServed = serve(pump, car, rig)
			else
				setState(pump, "SelfService")
				fill(pump, FuelConfig.SelfSeconds, false)
				EconomyService.AddTeamMoney(pump:GetAttribute("Amount") :: number)
				AudioService.Play("Register", getAnchor(pump).Position)
			end
			setState(pump, nil)
			local canShop = NightService.GetPhase() == "Shift"
			if isServed and canShop and random:NextNumber() < FuelConfig.ShopAfterChance then
				local visit: Customer.Visit = { Model = rig, Basket = {}, Ticket = nil, Lines = nil }
				local isDone, problem = pcall(Customer.run, visit, door)
				if not isDone then
					Customer.settle(visit)
					error(problem)
				end
			end
		end)
		if not hasFinished then
			warn(`[FuelService] Visita interrompida: {err}`)
		end
		CustomerRigs.setFaceless(rig, false)
		CustomerRigs.release(rig)
	else
		warn(`[FuelService] Não foi possível criar um motorista: {rig}`)
	end
	setState(pump, nil)
	attendants[pump] = nil
	CarService.Slam(car)
	CarService.Depart(car)
end

local function interact(player: Player, pump: Instance)
	local state = pump:GetAttribute("State")
	if state == "Waiting" or state == "Paused" then
		attendants[pump] = player
		setState(pump, "Filling")
		if state == "Waiting" then
			FuelService.FillingStarted:Fire(player, pump)
		end
	elseif state == "Ready" then
		EconomyService.AddTeamMoney(pump:GetAttribute("Amount") :: number)
		AudioService.Play("Register", getAnchor(pump).Position)
		TaskService.Report(player, "Fuel", 1)
		setState(pump, "Paid")
	end
end

function FuelService.Init()
	InteractionService.RegisterHandler("Pump", {
		IsAvailable = function(pump)
			local state = pump:GetAttribute("State")
			return state == "Waiting" or state == "Paused" or state == "Ready"
		end,
		GetActionText = function(pump)
			local state = pump:GetAttribute("State")
			if state == "Ready" then
				return Text.get("action.charge", { total = Format.money(pump:GetAttribute("Amount") :: number) })
			end
			return Text.get(if state == "Paused" then "action.resumeFuel" else "action.fuel")
		end,
		GetObjectText = function(pump)
			return Text.get("object.pump", { number = pump:GetAttribute("PumpNumber") })
		end,
		Interact = interact,
	})
	for _, pump in CollectionService:GetTagged(Tags.FuelPump) do
		pumps[pump:GetAttribute("PumpNumber") :: number] = pump
	end
end

function FuelService.Start()
	if not (CustomerConfig.Enabled and FuelConfig.Enabled) then
		return
	end
	while true do
		local speed = 1 + FuelConfig.SpeedPerExtraPlayer * math.max(0, #Players:GetPlayers() - 1)
		local interval = random:NextNumber(FuelConfig.SpawnInterval.Min, FuelConfig.SpawnInterval.Max) / speed
		if NightService.GetPhase() == "Shift" then
			task.spawn(runVisit)
			task.wait(interval)
		else
			task.wait(1)
		end
	end
end

return FuelService
