--!strict
--[[
	O que já foi liberado. Cada melhoria ou equipamento pode exigir uma noite já sobrevivida
	(BestNight) ou uma quantidade de documentos achados.
]]
local Unlocks = {}

type Requirement = { read UnlockNight: number?, read UnlockClues: number? }

-- Retorna nil se está liberado, ou o que falta: a chave do texto e o número.
function Unlocks.getMissing(item: Requirement, bestNight: number, clues: number): (string?, number?)
	if item.UnlockNight and bestNight < item.UnlockNight then
		return "unlock.night", item.UnlockNight
	elseif item.UnlockClues and clues < item.UnlockClues then
		return "unlock.clues", item.UnlockClues
	end
	return nil, nil
end

return Unlocks
