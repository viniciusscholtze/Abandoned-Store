-- Lado do servidor das variantes de teste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")
local EconomyService = require(game:GetService("ServerScriptService").Services.EconomyService)

local function listen(name, callback)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.OnServerEvent:Connect(callback)
	remote.Parent = ReplicatedStorage
end

-- Dá dinheiro para o teste comprar sem jogar várias noites.
listen("TestGrant", function(player, team, personal)
	EconomyService.AddTeamMoney(team)
	EconomyService.AddMoney(player, personal)
end)

-- Roda um acontecimento do terror e devolve se ele aconteceu.
local trigger = Instance.new("RemoteFunction")
trigger.Name = "TestTrigger"
trigger.OnServerInvoke = function(player, eventId, target)
	local context = { Player = player, Door = target, Checkout = target }
	return require(game:GetService("ServerScriptService").Horror.HorrorDirector).Trigger(eventId, context)
end
trigger.Parent = ReplicatedStorage

-- Caçada e quedas sob encomenda.
local hunt = Instance.new("RemoteFunction")
hunt.Name = "TestHunt"
hunt.OnServerInvoke = function(player, action, seconds)
	if action == "run" then
		task.spawn(require(game:GetService("ServerScriptService").Horror.HuntService).Run, seconds)
	elseif action == "down" then
		return require(game:GetService("ServerScriptService").Services.SurvivalService).Down(player)
	end
	return true
end
hunt.Parent = ReplicatedStorage

-- Pula para uma noite e uma fase, como se o relógio tivesse chegado lá.
local night = Instance.new("RemoteFunction")
night.Name = "TestNight"
night.OnServerInvoke = function(_, number, phase)
	local session = ReplicatedStorage.SessionState
	session:SetAttribute("Night", number)
	session:SetAttribute("Phase", phase)
	require(game:GetService("ServerScriptService").GameManager.NightService).PhaseChanged:Fire(phase)
	return true
end
night.Parent = ReplicatedStorage

listen("TestFinish", function(_, summary)
	-- Só funciona quando a sessão foi aberta por tools/studio-test.ps1; com F5, não faz nada.
	pcall(StudioTestService.EndTest, StudioTestService, summary)
end)
