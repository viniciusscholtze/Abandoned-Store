--!strict
--[[
	Estoque compartilhado da equipe. Toda mudança passa pelo StockLedger e é publicada nos
	objetos do mapa, de onde a interface e as prateleiras de cada cliente leem:
	  prateleira: Quantity, Capacity
	  pilha do depósito: Quantity, Initial, Pending (a caminho),
	    IsShelfLow (falta na loja)
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local StockLedger = require(ServerScriptService.Data.StockLedger)
local InteractionService = require(script.Parent.InteractionService)
local UpgradeService = require(script.Parent.UpgradeService)

local ProductService = {}

local ledger = StockLedger.new(Products :: any)
local shelves: { [string]: Instance } = {}
local crates: { [string]: Instance } = {}

local function publish(productId: string)
	local entry = ledger:Get(productId)
	local shelf, crate = shelves[productId], crates[productId]
	if shelf then
		shelf:SetAttribute("Capacity", entry.ShelfCapacity)
		shelf:SetAttribute("Quantity", entry.Shelf)
		InteractionService.Refresh(shelf)
	end
	if crate then
		crate:SetAttribute("Quantity", entry.Storage)
		crate:SetAttribute("IsShelfLow", entry.Shelf <= entry.ShelfCapacity * EconomyConfig.LowShelfRatio)
		InteractionService.Refresh(crate)
	end
end

local function index(tag: string, into: { [string]: Instance })
	for _, instance in CollectionService:GetTagged(tag) do
		local productId = tostring(instance:GetAttribute("ProductId"))
		if Products[productId] then
			into[productId] = instance
		else
			warn(`[ProductService] {instance:GetFullName()}: produto "{productId}" inexistente`)
		end
	end
end

local function applyShelfUpgrade()
	local factor = UpgradeService.GetTeamValue("Shelves")
	for productId, product in Products do
		ledger:SetShelfCapacity(productId, math.floor(product.ShelfCapacity * factor))
		publish(productId)
	end
end

function ProductService.Init()
	index(Tags.ProductShelf, shelves)
	index(Tags.StockCrate, crates)
	for productId, product in Products do
		if crates[productId] then
			crates[productId]:SetAttribute("Initial", product.InitialStorage)
		end
		publish(productId)
	end
	UpgradeService.TeamUpgraded:Connect(function(upgradeId: string)
		if upgradeId == "Shelves" then
			applyShelfUpgrade()
		end
	end)
end

function ProductService.GetEntry(productId: string): StockLedger.Entry
	return ledger:Get(productId)
end

function ProductService.GetShelf(productId: string): Instance?
	return shelves[productId]
end

-- Troca dois produtos de prateleira. O estoque de cada um vai junto.
function ProductService.SwapShelves(first: string, second: string)
	local one, other = shelves[first], shelves[second]
	if one and other then
		shelves[first], shelves[second] = other, one
		other:SetAttribute("ProductId", first)
		one:SetAttribute("ProductId", second)
		publish(first)
		publish(second)
	end
end

-- Cada função devolve quantas unidades foram movidas de fato.

function ProductService.TakeBox(productId: string): number
	local taken = ledger:TakeFromStorage(productId, Products[productId].BoxSize)
	publish(productId)
	return taken
end

function ProductService.ReturnBox(productId: string, quantity: number): number
	local returned = ledger:ReturnToStorage(productId, quantity)
	publish(productId)
	return returned
end

function ProductService.Restock(productId: string, quantity: number): number
	local placed = ledger:PlaceOnShelf(productId, quantity)
	publish(productId)
	return placed
end

function ProductService.Discard(productId: string, quantity: number): number
	local discarded = ledger:Discard(productId, quantity)
	publish(productId)
	return discarded
end

function ProductService.Reserve(productId: string, quantity: number): number
	local reserved = ledger:Reserve(productId, quantity)
	publish(productId)
	return reserved
end

function ProductService.Receive(productId: string, quantity: number)
	ledger:Receive(productId, quantity)
	publish(productId)
end

function ProductService.FillShelves(): number
	local count = 0
	for productId in Products do
		count += ledger:FillShelf(productId)
		publish(productId)
	end
	return count
end

function ProductService.SetPending(productId: string, quantity: number)
	if crates[productId] then
		crates[productId]:SetAttribute("Pending", quantity)
	end
end

function ProductService.ReleaseBasket(basket: { [string]: number })
	for productId, quantity in basket do
		ledger:Release(productId, quantity)
		publish(productId)
	end
end

function ProductService.SellBasket(basket: { [string]: number })
	for productId, quantity in basket do
		ledger:Sell(productId, quantity)
		publish(productId)
	end
end

return ProductService
