--!strict
-- Fim da noite: calcula o pagamento de cada jogador, deposita e envia o demonstrativo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local RewardCalculator = require(ServerScriptService.Data.RewardCalculator)
local NightService = require(ServerScriptService.GameManager.NightService)
local EconomyService = require(script.Parent.EconomyService)
local TaskService = require(script.Parent.TaskService)
local UpgradeService = require(script.Parent.UpgradeService)

local RewardService = {}

local function pay(player: Player, team: TaskService.Summary, hasCasualties: boolean)
	local own = TaskService.GetSummary(player)
	if not own then
		return
	end
	local reward = RewardCalculator.calculate(EconomyConfig, {
		Actions = own.Actions,
		Work = own.Work,
		IndividualReward = own.Reward,
		TeamReward = team.Reward,
		-- Quem amanhece caído foi salvo pelo fim da noite.
		HasSurvived = player:GetAttribute("State") ~= "Dead",
		HasCasualties = hasCasualties,
		HasFailed = NightService.HasFailed(),
		Multiplier = UpgradeService.GetPersonalValue(player, "Badge"),
	})
	EconomyService.AddMoney(player, reward.Total)
	if not NightService.HasFailed() and player:GetAttribute("State") ~= "Dead" then
		local best = (player:GetAttribute("BestNight") or 0) :: number
		player:SetAttribute("BestNight", math.max(best, NightService.GetNight()))
	end
	ReplicatedStorage.Remotes.NightResults:FireClient(player, {
		Night = NightService.GetNight(),
		HasFailed = NightService.HasFailed(),
		Reward = reward,
		Tasks = { Completed = own.Completed, Total = own.Total },
		TeamTasks = { Completed = team.Completed, Total = team.Total },
		TeamWork = { Serve = team.Work.Serve or 0, Restock = team.Work.Restock or 0 },
	})
end

function RewardService.Init()
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Results" then
			local team = TaskService.GetTeamSummary()
			local hasCasualties = false
			for _, player in Players:GetPlayers() do
				hasCasualties = hasCasualties or player:GetAttribute("State") == "Dead"
			end
			for _, player in Players:GetPlayers() do
				pay(player, team, hasCasualties)
			end
		end
	end)
end

return RewardService
