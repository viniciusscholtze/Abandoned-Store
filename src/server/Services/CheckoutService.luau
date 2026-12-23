--!strict
--[[
	Filas e cobrança nos caixas.

	Cliente: JoinQueue -> anda conforme GetPosition -> PlaceOrder quando chega a 1º.
	Jogador: registra item por item e, no fim, recebe o pagamento; ou recusa o cliente (tipo de
	interação Refuse). Total, venda e dinheiro da equipe são calculados aqui; o cliente do jogo só
	mostra.

	Atributos publicados em cada caixa: IsOpen, Items ("Milk,Milk,Bread"), Scanned, Subtotal.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CustomerConfig = require(ReplicatedStorage.Configs.CustomerConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Format = require(ReplicatedStorage.Modules.Format)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local CheckoutOrder = require(ServerScriptService.Data.CheckoutOrder)
local AudioService = require(script.Parent.AudioService)
local EconomyService = require(script.Parent.EconomyService)
local InteractionService = require(script.Parent.InteractionService)
local LightService = require(script.Parent.LightService)
local ProductService = require(script.Parent.ProductService)
local TaskService = require(script.Parent.TaskService)
local UpgradeService = require(script.Parent.UpgradeService)

type Checkout = {
	Model: Instance,
	Number: number,
	Spots: { BasePart },
	Queue: { any }, -- Ticket; o primeiro está sendo atendido
	Order: CheckoutOrder.CheckoutOrder?,
	RefusePoint: BasePart,
}

export type Ticket = {
	Checkout: Checkout,
	Basket: CheckoutOrder.Basket?,
	IsPaid: boolean,
	IsRefused: boolean,
	Customer: Model?,
	IsImpostor: boolean, -- não é gente (ver ImpostorConfig)
}

local CheckoutService = {
	-- (player: Player, checkout: Instance), a cada item registrado
	Scanned = Signal.new(),
	-- (player: Player, ticket: Ticket)
	Served = Signal.new(),
	Refused = Signal.new(),
	-- (ticket: Ticket), quem saiu da fila sem ser atendido nem recusado
	Abandoned = Signal.new(),
}

local checkouts: { Checkout } = {}
local byModel: { [Instance]: Checkout } = {}
local byRefusePoint: { [Instance]: Checkout } = {}
local prices: { [string]: number } = {}

local function publish(checkout: Checkout)
	local order = checkout.Order
	local model = checkout.Model
	model:SetAttribute("Items", if order then table.concat(order.Units, ",") else nil)
	model:SetAttribute("Scanned", if order then order.Scanned else 0)
	model:SetAttribute("Subtotal", if order then order.Subtotal else 0)
	InteractionService.Refresh(model)
	InteractionService.Refresh(checkout.RefusePoint)
end

local function updateOpenCheckouts()
	local openCount = math.max(1, math.ceil(#Players:GetPlayers() / CustomerConfig.PlayersPerCheckout))
	for _, checkout in checkouts do
		checkout.Model:SetAttribute("IsOpen", checkout.Number <= openCount)
	end
end

local function charge(player: Player, checkout: Checkout, order: CheckoutOrder.CheckoutOrder)
	local ticket = table.remove(checkout.Queue, 1) :: Ticket
	checkout.Order = nil
	ticket.IsPaid = true
	ProductService.SellBasket(ticket.Basket :: CheckoutOrder.Basket)
	EconomyService.AddTeamMoney(order.Subtotal)
	TaskService.Report(player, "Serve", 1)
	publish(checkout)
	CheckoutService.Served:Fire(player, ticket)
end

-- Manda embora quem está sendo atendido. Os produtos voltam quando o cliente encerrar a visita.
local function refuse(player: Player, checkout: Checkout)
	if not checkout.Order then
		return
	end
	local ticket = table.remove(checkout.Queue, 1) :: Ticket
	checkout.Order = nil
	ticket.IsRefused = true
	if ticket.IsImpostor then
		TaskService.Report(player, "Serve", 1)
	end
	publish(checkout)
	CheckoutService.Refused:Fire(player, ticket)
end

-- No mesmo lugar do aviso de registrar, com outra tecla.
local function createRefusePoint(model: Instance): BasePart
	local anchor = model:FindFirstChild("PromptAnchor") :: BasePart
	local point = Instance.new("Part")
	point.Name = "RefusePoint"
	point.Size = Vector3.one * 0.2
	point.CFrame = anchor.CFrame
	point.Transparency = 1
	point.Anchored, point.CanCollide, point.CanQuery, point.CanTouch = true, false, false, false
	point:SetAttribute("InteractionType", "Refuse")
	point:AddTag(Tags.Interactable)
	point.Parent = model
	return point
end

-- Entra na menor fila entre os caixas abertos. Retorna nil se todas estiverem cheias.
function CheckoutService.JoinQueue(customer: Model?, isImpostor: boolean?): Ticket?
	local best: Checkout? = nil
	for _, checkout in checkouts do
		local hasRoom = checkout.Model:GetAttribute("IsOpen") and #checkout.Queue < #checkout.Spots
		if hasRoom and (not best or #checkout.Queue < #best.Queue) then
			best = checkout
		end
	end
	if not best then
		return nil
	end
	local ticket: Ticket = { Checkout = best, Basket = nil, IsPaid = false, IsRefused = false, Customer = customer, IsImpostor = isImpostor == true }
	table.insert(best.Queue, ticket)
	return ticket
end

-- Posição atual na fila (1 = sendo atendido), ou nil se já saiu dela.
function CheckoutService.GetPosition(ticket: Ticket): number?
	return table.find(ticket.Checkout.Queue, ticket)
end

function CheckoutService.GetSpot(ticket: Ticket, position: number): Vector3
	return ticket.Checkout.Spots[position].Position
end

function CheckoutService.PlaceOrder(ticket: Ticket, basket: CheckoutOrder.Basket)
	local checkout = ticket.Checkout
	assert(checkout.Queue[1] == ticket, "só o primeiro da fila pode ser atendido")
	ticket.Basket = basket
	checkout.Order = CheckoutOrder.new(basket, prices)
	publish(checkout)
end

-- Sai da fila sem pagar. Quem chama decide o destino dos produtos.
function CheckoutService.Leave(ticket: Ticket)
	local checkout = ticket.Checkout
	local position = CheckoutService.GetPosition(ticket)
	if not position then
		return
	end
	table.remove(checkout.Queue, position)
	if ticket.Basket then
		checkout.Order = nil
		publish(checkout)
	end
	CheckoutService.Abandoned:Fire(ticket)
end

function CheckoutService.Init()
	for productId, product in Products do
		prices[productId] = product.Price
	end

	InteractionService.RegisterHandler("Checkout", {
		IsAvailable = function(model)
			return byModel[model] ~= nil and byModel[model].Order ~= nil and LightService.HasPower()
		end,
		GetActionText = function(model)
			local order = byModel[model].Order :: CheckoutOrder.CheckoutOrder
			if order:IsFullyScanned() then
				return Text.get("action.charge", { total = Format.money(order.Subtotal) })
			end
			return Text.get("action.scan", { scanned = order.Scanned, total = #order.Units })
		end,
		GetObjectText = function(model)
			return Text.get("object.checkout", { number = byModel[model].Number })
		end,
		Interact = function(player, model)
			local checkout = byModel[model]
			local order = checkout.Order
			if not order then
				return
			end
			local counter = model:FindFirstChild("PromptAnchor") :: BasePart
			if order:IsFullyScanned() then
				AudioService.Play("Register", counter.Position)
				charge(player, checkout, order)
				return
			end
			AudioService.Play("Scan", counter.Position)
			CheckoutService.Scanned:Fire(player, model)
			for _ = 1, UpgradeService.GetTeamValue("Scanner") do
				order:Scan()
			end
			publish(checkout)
		end,
	})

	InteractionService.RegisterHandler("Refuse", {
		IsAvailable = function(point)
			return byRefusePoint[point] ~= nil and byRefusePoint[point].Order ~= nil
		end,
		GetActionText = function()
			return Text.get("action.refuse")
		end,
		GetObjectText = function()
			return Text.get("object.refuse")
		end,
		Interact = function(player, point)
			refuse(player, byRefusePoint[point])
		end,
	})

	for _, model in CollectionService:GetTagged(Tags.Checkout) do
		local spots = {}
		while true do
			local spot = model:FindFirstChild(`Queue_{#spots + 1}`)
			if not (spot and spot:IsA("BasePart")) then
				break
			end
			table.insert(spots, spot)
		end
		local checkout: Checkout = {
			Model = model,
			Number = model:GetAttribute("CheckoutNumber") :: number,
			Spots = spots,
			Queue = {},
			Order = nil,
			RefusePoint = createRefusePoint(model),
		}
		byRefusePoint[checkout.RefusePoint] = checkout
		table.insert(checkouts, checkout)
		byModel[model] = checkout
		publish(checkout)
	end
	updateOpenCheckouts()
	LightService.PowerChanged:Connect(function()
		for _, checkout in checkouts do
			InteractionService.Refresh(checkout.Model)
		end
	end)
end

function CheckoutService.Start()
	Players.PlayerAdded:Connect(updateOpenCheckouts)
	Players.PlayerRemoving:Connect(function()
		-- O jogador que sai ainda conta na lista durante este evento.
		task.defer(updateOpenCheckouts)
	end)
end

return CheckoutService
