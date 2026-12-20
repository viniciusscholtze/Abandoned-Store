--!strict
--[[
	Os finais (ver Configs/Story). Desligar o corredor e conseguir voltar leva a um; deixar a última
	noite passar sem fazer isso leva ao outro. O jogo continua depois dos dois.

	Publica Player.Endings, os finais já vistos, que o PlayerDataService salva.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CorridorConfig = require(ReplicatedStorage.Configs.CorridorConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Journal = require(ReplicatedStorage.Modules.Journal)
local CorridorService = require(ServerScriptService.Horror.CorridorService)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local NightService = require(script.Parent.NightService)

local StoryService = {}

local hasClosed = false

local function finish(endingId: string)
	for _, player in Players:GetPlayers() do
		local seen = Journal.decode(player:GetAttribute("Endings"))
		if endingId == "Closed" then
			EconomyService.AddMoney(player, CorridorConfig.SwitchReward)
		end
		if not seen[endingId] then
			seen[endingId] = true
			player:SetAttribute("Endings", Journal.encode(seen))
			ReplicatedStorage.Remotes.ShowEnding:FireClient(player, endingId)
		end
	end
end

function StoryService.Init()
	CorridorService.Escaped:Connect(function(_: Player, goal: string)
		hasClosed = hasClosed or goal == "Switch"
	end)
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Results" then
			if hasClosed then
				finish("Closed")
			elseif NightService.GetNight() == Story.LastNight and not NightService.HasFailed() then
				finish("Open")
			end
			hasClosed = false
		end
	end)
end

return StoryService
