--!strict
--[[
	Dono do estado da sessão e da entrada dos jogadores.

	O estado é publicado em atributos, que o Roblox replica sozinho, inclusive para
	quem entra no meio da partida:
	  ReplicatedStorage.SessionState: StoreId, TeamMoney; noite e relógio (NightService);
	    tarefas da equipe (TaskService); melhorias da loja (UpgradeService)
	  Player: Money, State (ver SurvivalService), CarriedBoxes; tarefas e melhorias próprias;
	    o que é salvo (ver PlayerDataService)
	Só o servidor escreve nesses atributos; mudanças feitas por um cliente não replicam.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(script.Parent.CollisionGroups)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Text = require(ReplicatedStorage.Modules.Text)

local sessionState = ReplicatedStorage.SessionState

local GameService = {}

local function onCharacterAdded(character: Model)
	local function assign(instance: Instance)
		if instance:IsA("BasePart") then
			instance.CollisionGroup = CollisionGroups.Players
		end
	end
	character.DescendantAdded:Connect(assign)
	for _, descendant in character:GetDescendants() do
		assign(descendant)
	end
end

-- Avisa os outros jogadores, e não quem entrou ou saiu.
local function announce(player: Player, textKey: string)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			ReplicatedStorage.Remotes.Notify:FireClient(other, textKey, { name = player.DisplayName })
		end
	end
end

local function onPlayerAdded(player: Player)
	if #Players:GetPlayers() > GameConfig.MaxPlayers then
		player:Kick(Text.get("kick.storeFull"))
		return
	end
	-- O PlayerDataService pode já ter posto o dinheiro salvo.
	if player:GetAttribute("Money") == nil then
		player:SetAttribute("Money", 0)
	end
	-- O SurvivalService pode já ter marcado quem morreu nesta noite, saiu e voltou.
	if player:GetAttribute("State") == nil then
		player:SetAttribute("State", "Active")
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
	announce(player, "notify.playerJoined")
end

local function onPlayerRemoving(player: Player)
	-- Sem State: foi recusado na entrada porque a loja estava cheia.
	if player:GetAttribute("State") then
		announce(player, "notify.playerLeft")
	end
end

function GameService.Init()
	CollisionGroups.register()
	sessionState:SetAttribute("StoreId", GameConfig.StoreId)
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
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return GameService
