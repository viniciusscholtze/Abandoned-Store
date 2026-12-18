--!strict
-- Reposição: pegar a caixa na pilha do depósito e abastecer a prateleira do mesmo produto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)
local Text = require(ReplicatedStorage.Modules.Text)
local InteractionService = require(script.Parent.InteractionService)
local InventoryService = require(script.Parent.InventoryService)
local ProductService = require(script.Parent.ProductService)

local RestockService = {}

local function getProductId(target: Instance): string
	return tostring(target:GetAttribute("ProductId"))
end

local function notify(player: Player, key: string, productId: string)
	ReplicatedStorage.Remotes.Notify:FireClient(player, key, { product = Products[productId].Name })
end

local function interactWithCrate(player: Player, crate: Instance)
	local productId = getProductId(crate)
	local carried = InventoryService.GetCarried(player)
	if carried and carried.ProductId == productId then
		InventoryService.ReturnBox(player)
		notify(player, "notify.boxReturned", productId)
	elseif carried then
		notify(player, "notify.handsFull", carried.ProductId)
	elseif not InventoryService.TakeBox(player, productId) then
		notify(player, "notify.storageEmpty", productId)
	end
end

local function interactWithShelf(player: Player, shelf: Instance)
	local productId = getProductId(shelf)
	local carried = InventoryService.GetCarried(player)
	if not carried then
		notify(player, "notify.needBox", productId)
	elseif carried.ProductId ~= productId then
		notify(player, "notify.wrongShelf", productId)
	elseif InventoryService.RestockFromHands(player) == 0 then
		notify(player, "notify.shelfFull", productId)
	end
end

function RestockService.Init()
	InteractionService.RegisterHandler("StockCrate", {
		GetActionText = function()
			return Text.get("action.takeBox")
		end,
		GetObjectText = function(crate)
			local productId = getProductId(crate)
			return Text.get("object.crate", {
				product = Products[productId].Name,
				quantity = ProductService.GetEntry(productId).Storage,
			})
		end,
		Interact = interactWithCrate,
	})
	InteractionService.RegisterHandler("Shelf", {
		GetActionText = function()
			return Text.get("action.restock")
		end,
		GetObjectText = function(shelf)
			local productId = getProductId(shelf)
			local entry = ProductService.GetEntry(productId)
			return Text.get("object.shelf", {
				product = Products[productId].Name,
				quantity = entry.Shelf,
				capacity = entry.ShelfCapacity,
			})
		end,
		Interact = interactWithShelf,
	})
end

return RestockService
