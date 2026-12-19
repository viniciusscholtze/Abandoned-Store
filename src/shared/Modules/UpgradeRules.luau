--!strict
-- Contas das melhorias. O nível fica no atributo getAttribute(id) da sessão ou do jogador.
local UpgradeRules = {}

type Levels = { Base: number, Values: { number }, Prices: { number } }

function UpgradeRules.getAttribute(upgradeId: string): string
	return "Upgrade" .. upgradeId
end

function UpgradeRules.getValue(upgrade: Levels, level: number): number
	return if level > 0 then upgrade.Values[math.min(level, #upgrade.Values)] else upgrade.Base
end

-- Preço do próximo nível, ou nil se já estiver no máximo.
function UpgradeRules.getNextPrice(upgrade: Levels, level: number): number?
	return upgrade.Prices[level + 1]
end

return UpgradeRules
