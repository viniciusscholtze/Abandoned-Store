--!strict
--[[
	Visita de um cliente comum, do estacionamento até ir embora:
	  Entering -> Browsing -> Queueing -> Paying -> Leaving

	Cada visita roda em sua própria thread. O estado atual fica no atributo "State" do corpo.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerLines = require(ReplicatedStorage.Configs.CustomerLines)
local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioService = require(ServerScriptService.Services.AudioService)
local CheckoutService = require(ServerScriptService.Services.CheckoutService)
local DoorService = require(ServerScriptService.Services.DoorService)
local ProductService = require(ServerScriptService.Services.ProductService)
local Navigator = require(script.Parent.Navigator)

export type Visit = {
	Model: Model,
	Basket: { [string]: number }, -- produtos reservados e ainda não vendidos nem devolvidos
	Ticket: CheckoutService.Ticket?,
	Lines: string?, -- lista de CustomerLines; nil para um cliente comum
}

local Customer = {}

local OUTSIDE_DISTANCE = 5
local INSIDE_DISTANCE = 9 -- além do giro das folhas
local SHELF_DISTANCE = 2
local LINE_SECONDS = 6

local random = Random.new()

local function setState(visit: Visit, state: string)
	visit.Model:SetAttribute("State", state)
end

local function pickProducts(): { string }
	local ids = {}
	for productId in Products do
		table.insert(ids, productId)
	end
	random:Shuffle(ids)
	local range = CustomerConfig.DistinctProducts
	return table.move(ids, 1, random:NextInteger(range.Min, range.Max), 1, {})
end

-- O PromptAnchor da entrada olha para dentro da loja.
local function passEntrance(visit: Visit, isEntering: boolean)
	local door = CollectionService:GetTagged(Tags.CustomerEntrance)[1]
	local anchor = door and door:FindFirstChild("PromptAnchor") :: BasePart
	if not anchor then
		return
	end
	local inward = anchor.CFrame.LookVector
	local outside = anchor.Position - inward * OUTSIDE_DISTANCE
	local inside = anchor.Position + inward * INSIDE_DISTANCE
	Navigator.walkTo(visit.Model, if isEntering then outside else inside)
	DoorService.EnsureOpen(door)
	Navigator.walkTo(visit.Model, if isEntering then inside else outside)
	DoorService.CloseWhenClear(door)
end

local function browse(visit: Visit)
	for _, productId in pickProducts() do
		local shelf = ProductService.GetShelf(productId)
		local anchors: { BasePart } = {}
		for _, child in if shelf then shelf:GetChildren() else {} do
			if child.Name == "PromptAnchor" and child:IsA("BasePart") then
				table.insert(anchors, child)
			end
		end
		if #anchors > 0 then
			local anchor = anchors[random:NextInteger(1, #anchors)]
			local outward = anchor.CFrame.LookVector
			Navigator.walkTo(visit.Model, anchor.Position + outward * SHELF_DISTANCE)
			Navigator.face(visit.Model, -outward)
			task.wait(random:NextNumber(CustomerConfig.BrowseTime.Min, CustomerConfig.BrowseTime.Max))
			local range = CustomerConfig.UnitsPerProduct
			local taken = ProductService.Reserve(productId, random:NextInteger(range.Min, range.Max))
			if taken > 0 then
				visit.Basket[productId] = taken
			end
		end
	end
end

local function joinQueue(): CheckoutService.Ticket?
	local deadline = os.clock() + CustomerConfig.Patience
	repeat
		local ticket = CheckoutService.JoinQueue()
		if ticket then
			return ticket
		end
		task.wait(1)
	until os.clock() > deadline
	return nil
end

-- O SpeechController de cada cliente mostra o atributo Line sobre a cabeça.
function Customer.say(model: Model, listName: string)
	local lines = (CustomerLines :: any)[listName] :: { string }
	model:SetAttribute("Line", lines[random:NextInteger(1, #lines)])
	task.delay(LINE_SECONDS, function()
		model:SetAttribute("Line", nil)
	end)
end

local function speak(visit: Visit)
	if visit.Lines or random:NextNumber() < CustomerLines.NormalChance then
		Customer.say(visit.Model, visit.Lines or "Normal")
	end
end

-- Fica na fila até pagar ou perder a paciência.
local function checkout(visit: Visit)
	setState(visit, "Queueing")
	local ticket = joinQueue()
	if not ticket then
		return
	end
	visit.Ticket = ticket
	local deadline = os.clock() + CustomerConfig.Patience
	local standingAt: number? = nil
	local hasOrdered = false
	while not ticket.IsPaid and os.clock() < deadline do
		local position = CheckoutService.GetPosition(ticket)
		if position and position ~= standingAt then
			standingAt = position
			Navigator.walkTo(visit.Model, CheckoutService.GetSpot(ticket, position))
			Navigator.face(visit.Model, Vector3.xAxis)
		elseif position == 1 and not hasOrdered then
			hasOrdered = true
			setState(visit, "Paying")
			CheckoutService.PlaceOrder(ticket, visit.Basket)
			speak(visit)
			deadline = os.clock() + CustomerConfig.Patience
		else
			task.wait(0.2)
		end
	end
	if ticket.IsPaid then
		visit.Basket = {}
	end
end

-- Desfaz o que a visita deixou pendente. Seguro em qualquer momento, inclusive após erro.
function Customer.settle(visit: Visit)
	if visit.Ticket then
		if visit.Ticket.IsPaid then
			visit.Basket = {}
		end
		CheckoutService.Leave(visit.Ticket)
		visit.Ticket = nil
	end
	ProductService.ReleaseBasket(visit.Basket)
	visit.Basket = {}
end

function Customer.run(visit: Visit, exitPosition: Vector3)
	setState(visit, "Entering")
	passEntrance(visit, true)
	AudioService.Play("EntryBell", (visit.Model.PrimaryPart :: BasePart).Position)
	setState(visit, "Browsing")
	browse(visit)
	if next(visit.Basket) then
		checkout(visit)
	end
	Customer.settle(visit)
	setState(visit, "Leaving")
	passEntrance(visit, false)
	Navigator.walkTo(visit.Model, exitPosition)
end

return Customer
