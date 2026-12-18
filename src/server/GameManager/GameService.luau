--!strict
--[[
	Dono do estado da sessão e da entrada dos jogadores.

	O estado é publicado em atributos, que o Roblox replica sozinho, inclusive para
	quem entra no meio da partida:
	  ReplicatedStorage.SessionState: StoreId, Night, ClockMinutes, TeamMoney
	  Player: Money, State
	Só o servidor escreve nesses atributos; mudanças feitas por um cliente não replicam.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Text = require(ReplicatedStorage.Modules.Text)

local sessionState = ReplicatedStorage.SessionState

local GameService = {}

local function onPlayerAdded(player: Player)
	if #Players:GetPlayers() > GameConfig.MaxPlayers then
		player:Kick(Text.get("kick.storeFull"))
		return
	end
	player:SetAttribute("Money", 0)
	player:SetAttribute("State", "Active")
end

function GameService.Init()
	sessionState:SetAttribute("StoreId", GameConfig.StoreId)
	sessionState:SetAttribute("Night", GameConfig.InitialNight)
	sessionState:SetAttribute("ClockMinutes", GameConfig.InitialClockMinutes)
	sessionState:SetAttribute("TeamMoney", 0)
end

function GameService.Start()
	if Players.MaxPlayers > GameConfig.MaxPlayers then
		warn(
			`[GameService] O servidor aceita {Players.MaxPlayers} jogadores, mas o limite do jogo é `
				.. `{GameConfig.MaxPlayers}. Ajuste "Server Size" nas configurações da experiência.`
		)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return GameService
