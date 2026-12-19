--!strict
-- Reposição: pegar caixas nas pilhas do depósito, abastecer as prateleiras e devolver sobras.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local CarriedBoxes = require(ReplicatedStorage.Modules.CarriedBoxes)
local Text = require(ReplicatedStorage.Modules.Text)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)
local InventoryService = require(script.Parent.InventoryService)
local ProductService = require(script.Parent.ProductService)
local TaskService = require(script.Parent.TaskService)

local RestockService = {}

local function getProductId(target: Instance): string
	return tostring(target:GetAttribute("ProductId"))
end

local function getPosition(target: Instance): Vector3
	return (target:FindFirstChild("PromptAnchor") :: BasePart).Position
end

local function notify(player: Player, key: string, values: { [string]: any }?)
	ReplicatedStorage.Remotes.Notify:FireClient(player, key, values)
end

local function interactWithCrate(player: Player, crate: Instance)
	local productId = getProductId(crate)
	local result = InventoryService.TakeBox(player, productId)
	if result == "Taken" then
		AudioService.Play("BoxPick", getPosition(crate))
	end
	if result == "HandsFull" then
		notify(player, "notify.handsFull", { count = GameConfig.MaxCarriedBoxes })
	elseif result == "OutOfStock" then
		notify(player, "notify.storageEmpty", { product = Products[productId].Name })
	end
end

local function interactWithShelf(player: Player, shelf: Instance)
	local productId = getProductId(shelf)
	local values = { product = Products[productId].Name }
	local boxes = InventoryService.GetBoxes(player)
	if #boxes == 0 then
		notify(player, "notify.needBox", values)
	elseif CarriedBoxes.count(boxes, productId) == 0 then
		notify(player, "notify.wrongShelf", values)
	else
		local placed = InventoryService.Restock(player, productId)
		if placed == 0 then
			notify(player, "notify.shelfFull", values)
		else
			AudioService.Play("Restock", getPosition(shelf))
		end
		TaskService.Report(player, "Restock", placed)
	end
end

local function interactWithReturnPoint(player: Player)
	local count = InventoryService.ReturnAll(player)
	if count == 0 then
		notify(player, "notify.nothingToReturn")
	else
		notify(player, "notify.boxesReturned", { count = count })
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
	InteractionService.RegisterHandler("ReturnPoint", {
		GetActionText = function()
			return Text.get("action.returnBoxes")
		end,
		GetObjectText = function()
			return Text.get("object.returnPoint")
		end,
		Interact = interactWithReturnPoint,
	})
end

return RestockService
