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
	IsImpostor: boolean?, -- não é gente (ver ImpostorConfig)
	IsEcho: boolean?, -- repete a última frase dita no caixa
}

local Customer = {}

local OUTSIDE_DISTANCE = 5
local INSIDE_DISTANCE = 9 -- além do giro das folhas
local SHELF_DISTANCE = 2
local LINE_SECONDS = 6
local REACTION_SECONDS = 2.2

local random = Random.new()
-- A última frase dita no caixa, por qualquer um.
local lastLine: string? = nil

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

local function joinQueue(visit: Visit): CheckoutService.Ticket?
	local deadline = os.clock() + CustomerConfig.Patience
	repeat
		local ticket = CheckoutService.JoinQueue(visit.Model, visit.IsImpostor)
		if ticket then
			return ticket
		end
		task.wait(1)
	until os.clock() > deadline
	return nil
end

-- O SpeechController de cada cliente mostra o atributo Line sobre a cabeça.
local function show(model: Model, line: string)
	model:SetAttribute("Line", line)
	task.delay(LINE_SECONDS, function()
		if model:GetAttribute("Line") == line then
			model:SetAttribute("Line", nil)
		end
	end)
end

-- Nunca a mesma que acabou de ser dita: só quem não é gente repete.
function Customer.say(model: Model, listName: string)
	local options: { string } = {}
	for _, line in (CustomerLines :: any)[listName] :: { string } do
		if line ~= lastLine then
			table.insert(options, line)
		end
	end
	show(model, options[random:NextInteger(1, #options)])
end

-- Alguém já disse algo no caixa?
function Customer.hasSpoken(): boolean
	return lastLine ~= nil
end

local function speak(visit: Visit)
	local model = visit.Model
	if visit.IsEcho and lastLine then
		show(model, lastLine)
	elseif visit.Lines or random:NextNumber() < CustomerLines.NormalChance then
		Customer.say(model, visit.Lines or "Normal")
		lastLine = model:GetAttribute("Line") :: string?
	end
end

-- Uma última frase antes de ir embora, para quem foi recusado ou não é gente.
local function react(visit: Visit, ticket: CheckoutService.Ticket)
	local list = if ticket.IsRefused
		then (if visit.IsImpostor then "Exposed" else "Refused")
		elseif ticket.IsPaid and visit.IsImpostor then "Welcomed"
		else nil
	if list then
		Customer.say(visit.Model, list)
		task.wait(REACTION_SECONDS)
	end
end

-- Fica na fila até pagar ou perder a paciência.
local function checkout(visit: Visit)
	setState(visit, "Queueing")
	local ticket = joinQueue(visit)
	if not ticket then
		return
	end
	visit.Ticket = ticket
	local deadline = os.clock() + CustomerConfig.Patience
	local standingAt: number? = nil
	local hasOrdered = false
	while not (ticket.IsPaid or ticket.IsRefused) and os.clock() < deadline do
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
	react(visit, ticket)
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
