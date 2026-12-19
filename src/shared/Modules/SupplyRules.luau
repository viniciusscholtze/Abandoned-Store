--!strict
-- Contas de um pedido de mercadoria. O servidor cobra por elas, e a tela de pedidos as exibe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)

local SupplyRules = {}

type ProductInfo = { Price: number, BoxSize: number, InitialStorage: number }

function SupplyRules.getUnits(product: ProductInfo): number
	return product.BoxSize * EconomyConfig.BoxesPerOrder
end

function SupplyRules.getPrice(product: ProductInfo): number
	return math.ceil(SupplyRules.getUnits(product) * product.Price * EconomyConfig.WholesaleFactor)
end

-- expectedStorage: unidades no depósito mais as que já estão a caminho.
function SupplyRules.fits(product: ProductInfo, expectedStorage: number): boolean
	return expectedStorage + SupplyRules.getUnits(product) <= product.InitialStorage * EconomyConfig.MaxStorageFactor
end

return SupplyRules
