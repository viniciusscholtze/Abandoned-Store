--!strict
--[[
	As noites com regra (ver Configs/RulesConfig e Story), com a loja aberta:
	  Faceless - encarar um cliente. Para onde cada um olha só o cliente do jogo sabe; ele avisa por
	             StareRequest, e aqui se confere se era possível. O CustomerService faz os corpos.
	  Lights   - deixar uma área apagada.
	  Silence  - correr.
	Publica Player.RuleMeter (0 a 1), só na noite de silêncio: na dos sem rosto a barra é do cliente.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local Apparition = require(ServerScriptService.AI.Apparition)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local LightService = require(ServerScriptService.Services.LightService)
local SurvivalService = require(ServerScriptService.Services.SurvivalService)
local Observers = require(script.Parent.Observers)

local RuleService = {}

local STEP = 0.25
-- Folga para a posição do cliente no servidor, que anda um pouco diferente.
local STARE_TOLERANCE = 8
-- O corpo em primeira pessoa acompanha a câmera: quem encara está virado para lá.
local STARE_DOT = 0.5
local SPAWN_DISTANCE = 6
-- O corpo precisa chegar ao cliente do jogo antes do susto, que o copia.
local REPLICATE_SECONDS = 0.45

local Remotes = ReplicatedStorage.Remotes
local random = Random.new()
local limiter = RateLimiter.new(1)
local strikes: { [Player]: number } = {}
local struckAt: { [Player]: number } = {}
local noise: { [Player]: number } = {}

-- A regra em vigor agora, ou nil.
function RuleService.GetActive(): string?
	if not RulesConfig.Enabled or NightService.GetPhase() ~= "Shift" then
		return nil
	end
	return NightPlan.get(Story, NightService.GetNight()).Rule
end

local function getObserver(player: Player): Observers.Observer?
	for _, observer in Observers.get() do
		if observer.Player == player then
			return observer
		end
	end
	return nil
end

-- O susto por quebrar a regra; na última vez, a pessoa cai. Cede a execução.
local function strike(player: Player, creatureName: string)
	local observer = getObserver(player)
	if not observer or os.clock() - (struckAt[player] or -math.huge) < RulesConfig.StrikeRest then
		return
	end
	struckAt[player] = os.clock()
	local count = (strikes[player] or 0) + 1
	strikes[player] = count
	local look = Vector3.new(observer.Look.X, 0, observer.Look.Z).Unit
	local feet = observer.Position + look * SPAWN_DISTANCE - Vector3.new(0, 3, 0)
	local body = Apparition.create(creatureName, CFrame.lookAt(feet, feet - look))
	task.wait(REPLICATE_SECONDS)
	Apparition.jumpscare(body, player, 1)
	task.wait(1)
	body:Destroy()
	if count >= RulesConfig.StrikesToFall then
		strikes[player] = 0
		SurvivalService.Down(player)
	else
		task.wait(1.6)
		Remotes.Notify:FireClient(player, "notify.rule.strike", { left = RulesConfig.StrikesToFall - count })
	end
end

local function onStare(player: Player, customer: unknown)
	if RuleService.GetActive() ~= "Faceless" or not limiter:Allow(player.UserId) then
		return
	end
	local folder = workspace:FindFirstChild("Customers")
	if typeof(customer) ~= "Instance" or not customer:IsA("Model") or customer.Parent ~= folder then
		return
	end
	local root, observer = customer.PrimaryPart, getObserver(player)
	if not (root and observer and customer:GetAttribute("Faceless")) then
		return
	end
	local offset = Vector3.new(root.Position.X - observer.Position.X, 0, root.Position.Z - observer.Position.Z)
	if offset.Magnitude > RulesConfig.Faceless.Range + STARE_TOLERANCE or offset.Unit:Dot(observer.Look) < STARE_DOT then
		if RunService:IsStudio() then
			warn(`[RuleService] {player.Name} não poderia estar encarando: a {math.round(offset.Magnitude)} studs`)
		end
		return
	end
	AudioService.PlayTo(player, "Whisper", root.Position)
	strike(player, "Watcher")
end

-- Mede quanto cada um correu há pouco.
local function updateSilence(dt: number)
	local rule = RulesConfig.Silence
	local isActive = RuleService.GetActive() == "Silence"
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local level = noise[player] or 0
		if isActive and root and root:IsA("BasePart") and player:GetAttribute("State") == "Active" then
			local velocity = root.AssemblyLinearVelocity
			local isRunning = Vector2.new(velocity.X, velocity.Z).Magnitude > rule.Speed
			level += if isRunning then dt / rule.Seconds else -dt / rule.RecoverSeconds
		else
			level = 0
		end
		level = math.clamp(level, 0, 1)
		if level == 1 then
			level = 0
			task.spawn(strike, player, "Crawler")
		end
		if level ~= noise[player] then
			noise[player] = level
			player:SetAttribute("RuleMeter", level)
		end
	end
end

-- Quem está mais perto do escuro.
local function punishDarkness(zone: string)
	local best: Player?, bestDistance = nil, math.huge
	for _, observer in Observers.get() do
		local position = observer.Position
		local isInside = position.Z < 0
		local area = if position.Z > -34 then "Sales" elseif position.Z > -42 then "Corridor" else "Storage"
		local distance = if not isInside then math.huge elseif area == zone then 0 else 1
		if distance < bestDistance then
			best, bestDistance = observer.Player, distance
		end
	end
	if best then
		strike(best, "Employee")
	end
end

-- Apaga uma área por vez e espera alguém acendê-la.
local function runLights()
	local rule = RulesConfig.Lights
	local nextAt = os.clock() + random:NextNumber(rule.Interval.Min, rule.Interval.Max) * 0.5
	while RuleService.GetActive() == "Lights" do
		task.wait(STEP)
		if os.clock() < nextAt or not LightService.HasPower() then
			continue
		end
		local zone = rule.Zones[random:NextInteger(1, #rule.Zones)]
		if not LightService.IsZoneOn(zone) then
			continue
		end
		LightService.SetZone(zone, false)
		AudioService.Play("PowerDown")
		Remotes.Notify:FireAllClients("notify.rule.dark." .. zone)
		local deadline = os.clock() + rule.DarkSeconds
		while os.clock() < deadline and not LightService.IsZoneOn(zone) and RuleService.GetActive() == "Lights" do
			task.wait(STEP)
		end
		if not LightService.IsZoneOn(zone) then
			if RuleService.GetActive() == "Lights" then
				punishDarkness(zone)
			end
			LightService.SetZone(zone, true)
		end
		nextAt = os.clock() + random:NextNumber(rule.Interval.Min, rule.Interval.Max)
	end
end

function RuleService.Init()
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			table.clear(strikes)
			table.clear(struckAt)
		elseif phase == "Shift" and RuleService.GetActive() == "Lights" then
			runLights()
		end
	end)
end

function RuleService.Start()
	Remotes.StareRequest.OnServerEvent:Connect(onStare)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:Clear(player.UserId)
		strikes[player], struckAt[player], noise[player] = nil, nil, nil
	end)
	while true do
		updateSilence(task.wait(STEP))
	end
end

return RuleService
