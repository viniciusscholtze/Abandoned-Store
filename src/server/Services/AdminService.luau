--!strict
-- Atalhos de teste do dono do jogo (ver Configs/AdminConfig). Quem decide se pode é o servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local AdminConfig = require(ReplicatedStorage.Configs.AdminConfig)
local AudioService = require(script.Parent.AudioService)
local ProductService = require(script.Parent.ProductService)

local AdminService = {}

local function isAllowed(player: Player): boolean
	local isOwner = game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
	return RunService:IsStudio() or isOwner
end

local function restock(player: Player)
	if not isAllowed(player) then
		return
	end
	local count = ProductService.FillShelves()
	AudioService.PlayTo(player, "Restock")
	ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.admin.restocked", { count = count })
end

function AdminService.Start()
	local command = Instance.new("TextChatCommand")
	command.Name = "AdminRestock"
	command.PrimaryAlias, command.SecondaryAlias = AdminConfig.Restock.Command, AdminConfig.Restock.Alias
	command.Triggered:Connect(function(source: TextSource)
		local player = Players:GetPlayerByUserId(source.UserId)
		if player then
			restock(player)
		end
	end)
	command.Parent = TextChatService
	ReplicatedStorage.Remotes.AdminRequest.OnServerEvent:Connect(function(player: Player, action: unknown)
		if action == "Restock" then
			restock(player)
		end
	end)
end

return AdminService
