--!strict
--[[
	Livro de estoque: onde está cada unidade de cada produto. Só faz contas.

	  Storage -> InTransit -> Shelf -> Reserved -> Sold
	  (depósito) (na mão)   (prateleira) (com o cliente)

	Uma entrega entra por Receive, e um produto vencido sai da prateleira para Discarded.
	As outras operações só movem unidades entre dois lugares e devolvem quanto realmente
	moveram. O total é sempre o estoque inicial mais Received. Missing é só um contador do que os clientes procuraram e não acharam.
]]
local StockLedger = {}
StockLedger.__index = StockLedger

export type Entry = {
	Storage: number,
	InTransit: number,
	Shelf: number,
	Reserved: number,
	Sold: number,
	Discarded: number,
	Received: number,
	Missing: number,
	ShelfCapacity: number,
}

type ProductInfo = { InitialStorage: number, InitialShelf: number, ShelfCapacity: number }

export type StockLedger = typeof(setmetatable({} :: { _entries: { [string]: Entry } }, StockLedger))

function StockLedger.new(products: { [string]: ProductInfo }): StockLedger
	local entries: { [string]: Entry } = {}
	for productId, product in products :: any do
		entries[productId] = {
			Storage = product.InitialStorage,
			InTransit = 0,
			Shelf = math.min(product.InitialShelf, product.ShelfCapacity),
			Reserved = 0,
			Sold = 0,
			Discarded = 0,
			Received = 0,
			Missing = 0,
			ShelfCapacity = product.ShelfCapacity,
		}
	end
	return setmetatable({ _entries = entries }, StockLedger)
end

local function move(entry: Entry, from: string, to: string, amount: number, limit: number?): number
	assert(amount >= 0 and amount % 1 == 0, "quantidade inválida")
	local values = entry :: any
	local moved = math.min(amount, values[from], limit or math.huge)
	values[from] -= moved
	values[to] += moved
	return moved
end

function StockLedger.Get(self: StockLedger, productId: string): Entry
	return assert(self._entries[productId], `Produto inexistente: {productId}`)
end

function StockLedger.TakeFromStorage(self: StockLedger, productId: string, amount: number): number
	return move(self:Get(productId), "Storage", "InTransit", amount)
end

function StockLedger.ReturnToStorage(self: StockLedger, productId: string, amount: number): number
	return move(self:Get(productId), "InTransit", "Storage", amount)
end

function StockLedger.PlaceOnShelf(self: StockLedger, productId: string, amount: number): number
	local entry = self:Get(productId)
	return move(entry, "InTransit", "Shelf", amount, entry.ShelfCapacity - entry.Shelf)
end

-- O cliente pega da prateleira; o que faltar entra em Missing.
function StockLedger.Reserve(self: StockLedger, productId: string, amount: number): number
	local entry = self:Get(productId)
	local reserved = move(entry, "Shelf", "Reserved", amount)
	entry.Missing += amount - reserved
	return reserved
end

-- Cliente desistiu: volta para a prateleira e, se ela encheu nesse meio-tempo, para o depósito.
function StockLedger.Release(self: StockLedger, productId: string, amount: number)
	local entry = self:Get(productId)
	local toShelf = move(entry, "Reserved", "Shelf", amount, entry.ShelfCapacity - entry.Shelf)
	move(entry, "Reserved", "Storage", amount - toShelf)
end

function StockLedger.Sell(self: StockLedger, productId: string, amount: number): number
	return move(self:Get(productId), "Reserved", "Sold", amount)
end

function StockLedger.Discard(self: StockLedger, productId: string, amount: number): number
	return move(self:Get(productId), "Shelf", "Discarded", amount)
end

function StockLedger.Receive(self: StockLedger, productId: string, amount: number)
	assert(amount >= 0 and amount % 1 == 0, "quantidade inválida")
	local entry = self:Get(productId)
	entry.Storage += amount
	entry.Received += amount
end

-- Enche a prateleira com mercadoria nova, sem mexer no depósito. Retorna quanto entrou.
function StockLedger.FillShelf(self: StockLedger, productId: string): number
	local entry = self:Get(productId)
	local amount = entry.ShelfCapacity - entry.Shelf
	entry.Shelf += amount
	entry.Received += amount
	return amount
end

function StockLedger.SetShelfCapacity(self: StockLedger, productId: string, capacity: number)
	local entry = self:Get(productId)
	assert(capacity >= entry.Shelf, "a prateleira já tem mais que isso")
	entry.ShelfCapacity = capacity
end

return StockLedger
