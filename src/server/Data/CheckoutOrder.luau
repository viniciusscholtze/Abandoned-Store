--!strict
-- Uma compra no caixa: itens registrados um a um e cobrança só depois do último.
local CheckoutOrder = {}
CheckoutOrder.__index = CheckoutOrder

export type Basket = { [string]: number }

type Fields = {
	Units: { string }, -- um ProductId por unidade, na ordem da esteira
	Scanned: number,
	Subtotal: number, -- soma só do que já foi registrado
	_prices: { [string]: number },
}

export type CheckoutOrder = typeof(setmetatable({} :: Fields, CheckoutOrder))

function CheckoutOrder.new(basket: Basket, prices: { [string]: number }): CheckoutOrder
	local units = {}
	for productId, quantity in basket do
		assert(prices[productId], `Produto sem preço: {productId}`)
		for _ = 1, quantity do
			table.insert(units, productId)
		end
	end
	table.sort(units)
	assert(#units > 0, "compra vazia")
	local fields: Fields = { Units = units, Scanned = 0, Subtotal = 0, _prices = prices }
	return setmetatable(fields, CheckoutOrder)
end

function CheckoutOrder.IsFullyScanned(self: CheckoutOrder): boolean
	return self.Scanned == #self.Units
end

-- Retorna false se não houver mais nada para registrar.
function CheckoutOrder.Scan(self: CheckoutOrder): boolean
	if self:IsFullyScanned() then
		return false
	end
	self.Scanned += 1
	self.Subtotal += self._prices[self.Units[self.Scanned]]
	return true
end

return CheckoutOrder
