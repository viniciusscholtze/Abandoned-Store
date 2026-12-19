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

listen("TestFinish", function(_, summary)
	-- Só funciona quando a sessão foi aberta por tools/studio-test.ps1; com F5, não faz nada.
	pcall(StudioTestService.EndTest, StudioTestService, summary)
end)
