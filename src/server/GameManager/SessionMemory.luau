--!strict
--[[
	Guarda dinheiro e melhorias de quem sai, para quem cai e volta ao mesmo servidor.
	Vale só enquanto o servidor existir; o salvamento permanente é da Etapa 7.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local UpgradeRules = require(ReplicatedStorage.Modules.UpgradeRules)

local SessionMemory = {}

local remembered: { [number]: { [string]: any } } = {}
local attributes = { "Money" }
for upgradeId, upgrade in Upgrades do
	if upgrade.Scope == "Personal" then
		table.insert(attributes, UpgradeRules.getAttribute(upgradeId))
	end
end

function SessionMemory.remember(player: Player)
	local values = {}
	for _, name in attributes do
		values[name] = player:GetAttribute(name)
	end
	remembered[player.UserId] = values
end

function SessionMemory.restore(player: Player)
	for name, value in remembered[player.UserId] or {} do
		player:SetAttribute(name, value)
	end
end

return SessionMemory
