--!strict
--[[
	As duas carteiras: a da equipe (SessionState.TeamMoney) e a de cada jogador
	(Player.Money). Só este serviço muda os dois atributos depois da entrada do jogador.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sessionState = ReplicatedStorage.SessionState

local EconomyService = {}

local function get(holder: Instance, attribute: string): number
	return (holder:GetAttribute(attribute) or 0) :: number
end

local function add(holder: Instance, attribute: string, amount: number)
	assert(amount >= 0 and amount % 1 == 0, "valor inválido")
	holder:SetAttribute(attribute, get(holder, attribute) + amount)
end

local function trySpend(holder: Instance, attribute: string, amount: number): boolean
	assert(amount >= 0 and amount % 1 == 0, "valor inválido")
	local balance = get(holder, attribute)
	if balance < amount then
		return false
	end
	holder:SetAttribute(attribute, balance - amount)
	return true
end

function EconomyService.AddTeamMoney(amount: number)
	add(sessionState, "TeamMoney", amount)
end

-- Retorna false, sem descontar nada, se o saldo não bastar.
function EconomyService.TrySpendTeamMoney(amount: number): boolean
	return trySpend(sessionState, "TeamMoney", amount)
end

function EconomyService.AddMoney(player: Player, amount: number)
	add(player, "Money", amount)
end

function EconomyService.TrySpendMoney(player: Player, amount: number): boolean
	return trySpend(player, "Money", amount)
end

return EconomyService
