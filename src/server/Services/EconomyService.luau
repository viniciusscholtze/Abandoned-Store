--!strict
-- Dinheiro da equipe. A carteira individual e as recompensas entram na Etapa 3.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sessionState = ReplicatedStorage.SessionState

local EconomyService = {}

function EconomyService.GetTeamMoney(): number
	return sessionState:GetAttribute("TeamMoney") :: number
end

function EconomyService.AddTeamMoney(amount: number)
	assert(amount >= 0 and amount % 1 == 0, "valor inválido")
	sessionState:SetAttribute("TeamMoney", EconomyService.GetTeamMoney() + amount)
end

return EconomyService
