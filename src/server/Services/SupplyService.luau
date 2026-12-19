--!strict
-- Pedidos de mercadoria: a equipe paga na hora e a entrega chega ao depósito depois.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)
local SupplyRules = require(ReplicatedStorage.Modules.SupplyRules)
local DockService = require(script.Parent.DockService)
local EconomyService = require(script.Parent.EconomyService)
local ProductService = require(script.Parent.ProductService)
local UpgradeService = require(script.Parent.UpgradeService)

local SupplyService = {}

local pending: { [string]: number } = {}

local function addPending(productId: string, amount: number)
	pending[productId] = (pending[productId] or 0) + amount
	ProductService.SetPending(productId, pending[productId])
end

function SupplyService.Order(productId: string): "Ordered" | "NoMoney" | "StorageFull"
	local product = Products[productId]
	local units = SupplyRules.getUnits(product)
	local expected = ProductService.GetEntry(productId).Storage + (pending[productId] or 0)
	if not SupplyRules.fits(product, expected) then
		return "StorageFull"
	end
	if not EconomyService.TrySpendTeamMoney(SupplyRules.getPrice(product)) then
		return "NoMoney"
	end
	addPending(productId, units)
	task.delay(UpgradeService.GetTeamValue("Delivery"), function()
		addPending(productId, -units)
		ProductService.Receive(productId, units)
		DockService.Deliver()
		ReplicatedStorage.Remotes.Notify:FireAllClients(
			"notify.delivered",
			{ product = product.Name, quantity = units }
		)
	end)
	return "Ordered"
end

return SupplyService
