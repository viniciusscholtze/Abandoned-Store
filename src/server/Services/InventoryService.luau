--!strict
--[[
	O que cada jogador carrega: até GameConfig.MaxCarriedBoxes caixas, de qualquer produto.
	Publica o atributo CarriedBoxes no Player e mostra a pilha nas mãos.
	Quem morre ou sai devolve tudo ao depósito.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local CarriedBoxes = require(ReplicatedStorage.Modules.CarriedBoxes)
local ProductService = require(script.Parent.ProductService)

local InventoryService = {}

local BOX_SIZE = Vector3.new(1.8, 1.1, 1.2)
-- Em frente ao peito. A caixa de cima fica sempre na mesma altura e as outras vão por
-- baixo, para a pilha não cobrir a visão em primeira pessoa.
local TOP, MIDDLE = Vector3.new(0, -0.6, -2), Vector3.new(0, -1.72, -2)
local SIDE = Vector3.new(0.93, 0, 0)
local POSES = {
	{ TOP },
	{ MIDDLE, TOP },
	{ MIDDLE - SIDE, MIDDLE + SIDE, TOP },
}

local carried: { [Player]: { CarriedBoxes.Box } } = {}
local piles: { [Player]: Model } = {}
local pileFolder: Folder

local function createBox(productId: string, root: BasePart, offset: Vector3): BasePart
	local box = Instance.new("Part")
	box.Name = "Box"
	box.Size = BOX_SIZE
	box.Material = Enum.Material.Cardboard
	box.Color = Color3.fromHex(Products[productId].BoxColor)
	box.CanCollide, box.CanTouch, box.CanQuery = false, false, false
	box.Massless = true

	local band = box:Clone()
	band.Name = "Band"
	band.Size = BOX_SIZE * Vector3.new(0.4, 1.01, 1.01)
	band.Material = Enum.Material.SmoothPlastic
	band.Color = box.Color:Lerp(Color3.new(), 0.35)

	local function weld(part: BasePart, to: BasePart, position: Vector3)
		local joint = Instance.new("Weld")
		joint.Part0, joint.Part1, joint.C0 = to, part, CFrame.new(position)
		joint.Parent = part
	end
	weld(box, root, offset)
	weld(band, box, Vector3.zero)
	band.Parent = box
	return box
end

local function showPile(player: Player)
	if piles[player] then
		piles[player]:Destroy()
		piles[player] = nil
	end
	local boxes = carried[player] or {}
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if #boxes == 0 or not (root and root:IsA("BasePart")) then
		return
	end
	local pile = Instance.new("Model")
	pile.Name = "CarriedPile"
	for index, box in boxes do
		createBox(box.ProductId, root, POSES[#boxes][index]).Parent = pile
	end
	-- Fora do personagem: em primeira pessoa o Roblox esconde tudo que está dentro dele.
	pile.Parent = pileFolder
	piles[player] = pile
end

local function publish(player: Player)
	local boxes = carried[player]
	player:SetAttribute("CarriedBoxes", if boxes and #boxes > 0 then CarriedBoxes.encode(boxes) else nil)
	showPile(player)
end

-- Retorna quantas caixas voltaram ao depósito.
function InventoryService.ReturnAll(player: Player): number
	local boxes = carried[player] or {}
	carried[player] = nil
	for _, box in boxes do
		ProductService.ReturnBox(box.ProductId, box.Quantity)
	end
	publish(player)
	return #boxes
end

local function onCharacterAdded(player: Player, character: Model)
	InventoryService.ReturnAll(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			InventoryService.ReturnAll(player)
		end)
	end
end

function InventoryService.GetBoxes(player: Player): { CarriedBoxes.Box }
	return carried[player] or {}
end

function InventoryService.TakeBox(player: Player, productId: string): "Taken" | "HandsFull" | "OutOfStock"
	local boxes = carried[player] or {}
	if #boxes >= GameConfig.MaxCarriedBoxes then
		return "HandsFull"
	end
	local quantity = ProductService.TakeBox(productId)
	if quantity == 0 then
		return "OutOfStock"
	end
	table.insert(boxes, { ProductId = productId, Quantity = quantity })
	carried[player] = boxes
	publish(player)
	return "Taken"
end

-- Põe na prateleira o que couber de todas as caixas do produto. Retorna quantas entraram.
function InventoryService.Restock(player: Player, productId: string): number
	local boxes = carried[player] or {}
	local placed = ProductService.Restock(productId, CarriedBoxes.count(boxes, productId))
	CarriedBoxes.remove(boxes, productId, placed)
	publish(player)
	return placed
end

function InventoryService.Init()
	assert(POSES[GameConfig.MaxCarriedBoxes], "MaxCarriedBoxes sem posição definida em POSES")
end

function InventoryService.Start()
	pileFolder = Instance.new("Folder")
	pileFolder.Name = "CarriedBoxes"
	pileFolder.Parent = workspace

	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		InventoryService.ReturnAll(player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return InventoryService
