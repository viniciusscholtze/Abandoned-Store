--!strict
-- Coisas da loja que se mexem ou mudam sozinhas.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioService = require(ServerScriptService.Services.AudioService)
local CarService = require(ServerScriptService.Services.CarService)
local DoorService = require(ServerScriptService.Services.DoorService)
local NightService = require(ServerScriptService.GameManager.NightService)
local Observers = require(script.Parent.Observers)

local random = Random.new()
local cue = ReplicatedStorage.Remotes.HorrorCue
local SIGHT = 75

local Effects = {}

-- Um elemento ao acaso entre os que passam no teste.
local function pick(items: { Instance }, accepts: (Instance) -> boolean): Instance?
	local options: { Instance } = {}
	for _, item in items do
		if accepts(item) then
			table.insert(options, item)
		end
	end
	return if #options > 0 then options[random:NextInteger(1, #options)] else nil
end

local function getAnchor(model: Instance): BasePart
	return model:FindFirstChild("PromptAnchor") :: BasePart
end

function Effects.DoorOpens(): boolean
	local door = pick(CollectionService:GetTagged(Tags.Door), function(candidate)
		if candidate:GetAttribute("Open") or candidate:GetAttribute("Locked") then
			return false
		end
		if candidate:HasTag(Tags.CustomerEntrance) then
			return false
		end
		local _, distance = Observers.nearest(getAnchor(candidate).Position)
		return distance > 10 and distance < 60
	end)
	if not door then
		return false
	end
	AudioService.Play("DoorCreak", getAnchor(door).Position)
	return DoorService.SetOpen(door, true)
end

-- Um carrinho estacionado desliza sozinho. Volta ao lugar na noite seguinte.
-- Curta o bastante para o carrinho não fechar a entrada do corredor.
local CART_DISTANCE, CART_SECONDS = 4.5, 2.4
local homes: { [Model]: CFrame } = {}
function Effects.CartRolls(): boolean
	local cart = pick(CollectionService:GetTagged(Tags.Cart), function(candidate)
		local model = candidate :: Model
		local _, distance = Observers.nearest(model:GetPivot().Position)
		return homes[model] == nil and distance > 12 and distance < 70
	end) :: Model?
	if not cart then
		return false
	end
	local home = cart:GetPivot()
	local target = home * CFrame.new(0, 0, -CART_DISTANCE)
	homes[cart] = home
	AudioService.Play("CartRoll", home.Position)
	cue:FireAllClients("Slide", cart, target, CART_SECONDS)
	task.wait(CART_SECONDS)
	cart:PivotTo(target)
	return true
end

-- Uma placa passa a indicar o corredor 7 enquanto ninguém olha, e volta do mesmo jeito.
local FALSE_SIGNS = { "7  Saída", "7", "7  Funcionários" }
function Effects.SignChanges(): boolean
	local sign = pick(CollectionService:GetTagged(Tags.AisleSign), function(candidate)
		return not Observers.isSeen((candidate :: BasePart).Position, SIGHT)
	end) :: BasePart?
	if not sign then
		return false
	end
	local labels, original = {}, ""
	for _, descendant in sign:GetDescendants() do
		if descendant:IsA("TextLabel") then
			original = descendant.Text
			table.insert(labels, descendant)
		end
	end
	local text = FALSE_SIGNS[random:NextInteger(1, #FALSE_SIGNS)]
	for _, label in labels do
		label.Text = text
	end
	local deadline = os.clock() + 60
	task.wait(20)
	while Observers.isSeen(sign.Position, SIGHT) and os.clock() < deadline do
		task.wait(0.5)
	end
	for _, label in labels do
		label.Text = original
	end
	return true
end

-- Os produtos de uma prateleira mudam de aparência (ver StockVisualController).
function Effects.ShelfCorrupts(): boolean
	local shelf = pick(CollectionService:GetTagged(Tags.ProductShelf), function(candidate)
		local position = getAnchor(candidate).Position
		local _, distance = Observers.nearest(position)
		return distance < 60 and not Observers.isSeen(position, SIGHT) and not candidate:GetAttribute("Corrupted")
	end)
	if not shelf then
		return false
	end
	shelf:SetAttribute("Corrupted", true)
	task.wait(random:NextNumber(18, 26))
	shelf:SetAttribute("Corrupted", nil)
	return true
end

-- Um carro chega, espera com os faróis acesos, e ninguém desce.
function Effects.EmptyCar(): boolean
	local car = CarService.Arrive("Parking")
	if not car then
		return false
	end
	task.wait(random:NextNumber(14, 20))
	CarService.Depart(car)
	return true
end

NightService.PhaseChanged:Connect(function(phase: string)
	if phase == "Preparation" then
		for cart, home in homes do
			cart:PivotTo(home)
		end
		table.clear(homes)
	end
end)

return { Effects = Effects }
