--!strict
--[[
	Melhorias compradas na sessão. O nível de cada uma é um atributo de SessionState (Team)
	ou do Player (Personal); ver UpgradeRules.getAttribute.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local Journal = require(ReplicatedStorage.Modules.Journal)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Unlocks = require(ReplicatedStorage.Modules.Unlocks)
local UpgradeRules = require(ReplicatedStorage.Modules.UpgradeRules)
local EconomyService = require(script.Parent.EconomyService)

local sessionState = ReplicatedStorage.SessionState

local UpgradeService = {
	-- (upgradeId: string), só para melhorias da equipe
	TeamUpgraded = Signal.new(),
}

local function getLevel(holder: Instance, upgradeId: string): number
	return (holder:GetAttribute(UpgradeRules.getAttribute(upgradeId)) or 0) :: number
end

function UpgradeService.GetTeamValue(upgradeId: string): number
	return UpgradeRules.getValue(Upgrades[upgradeId], getLevel(sessionState, upgradeId))
end

function UpgradeService.GetPersonalValue(player: Player, upgradeId: string): number
	return UpgradeRules.getValue(Upgrades[upgradeId], getLevel(player, upgradeId))
end

function UpgradeService.Purchase(player: Player, upgradeId: string): "Bought" | "NoMoney" | "MaxLevel" | "Locked"
	local upgrade = Upgrades[upgradeId]
	local isTeam = upgrade.Scope == "Team"
	local holder: Instance = if isTeam then sessionState else player
	local level = getLevel(holder, upgradeId)
	local price = UpgradeRules.getNextPrice(upgrade, level)
	if not price then
		return "MaxLevel"
	end
	local bestNight = (player:GetAttribute("BestNight") or 0) :: number
	if Unlocks.getMissing(upgrade, bestNight, Journal.count(player:GetAttribute("Clues"))) then
		return "Locked"
	end
	local isPaid = if isTeam
		then EconomyService.TrySpendTeamMoney(price)
		else EconomyService.TrySpendMoney(player, price)
	if not isPaid then
		return "NoMoney"
	end
	holder:SetAttribute(UpgradeRules.getAttribute(upgradeId), level + 1)
	if isTeam then
		UpgradeService.TeamUpgraded:Fire(upgradeId)
	end
	return "Bought"
end

return UpgradeService
