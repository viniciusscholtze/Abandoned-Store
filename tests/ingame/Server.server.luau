-- Só nas variantes de teste: dá dinheiro para o teste comprar sem jogar várias noites.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyService = require(game:GetService("ServerScriptService").Services.EconomyService)

local remote = Instance.new("RemoteEvent")
remote.Name = "TestGrant"
remote.OnServerEvent:Connect(function(player, team, personal)
	EconomyService.AddTeamMoney(team)
	EconomyService.AddMoney(player, personal)
end)
remote.Parent = ReplicatedStorage
