--!strict
--[[
	O que cada jogador carrega. Nesta etapa é só a caixa de mercadoria, uma por vez.
	Publica CarriedProduct e CarriedQuantity no Player e mostra a caixa nas mãos.
	Quem morre ou sai devolve a caixa ao depósito.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)
local ProductService = require(script.Parent.ProductService)

export type Carried = { ProductId: string, Quantity: number }

local InventoryService = {}

-- Em frente ao peito, baixo o bastante para não cobrir a visão em primeira pessoa.
local HOLD_OFFSET = CFrame.new(0, -0.6, -2)
local BOX_SIZE = Vector3.new(1.8, 1.1, 1.2)

local carried: { [Player]: Carried } = {}
local boxes: { [Player]: BasePart } = {}
local boxFolder: Folder

local function showBox(player: Player, productId: string)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local box = Instance.new("Part")
	box.Name = "CarriedBox"
	box.Size = BOX_SIZE
	box.Material = Enum.Material.Cardboard
	box.Color = Color3.fromRGB(176, 136, 92)
	box.CanCollide, box.CanTouch, box.CanQuery = false, false, false
	box.Massless = true

	local band = box:Clone()
	band.Name = "Band"
	band.Size = BOX_SIZE * Vector3.new(0.4, 1.01, 1.01)
	band.Material = Enum.Material.SmoothPlastic
	band.Color = Color3.fromHex(Products[productId].Visual.Color)

	local function weld(part: BasePart, to: BasePart, offset: CFrame)
		local joint = Instance.new("Weld")
		joint.Part0, joint.Part1, joint.C0 = to, part, offset
		joint.Parent = part
	end
	weld(box, root, HOLD_OFFSET)
	weld(band, box, CFrame.identity)
	band.Parent = box
	-- Fora do personagem: em primeira pessoa o Roblox esconde tudo que está dentro dele.
	box.Parent = boxFolder
	boxes[player] = box
end

local function set(player: Player, value: Carried?)
	carried[player] = value
	player:SetAttribute("CarriedProduct", if value then value.ProductId else nil)
	player:SetAttribute("CarriedQuantity", if value then value.Quantity else nil)
	if not value and boxes[player] then
		boxes[player]:Destroy()
		boxes[player] = nil
	end
end

local function returnBox(player: Player)
	local current = carried[player]
	if current then
		ProductService.ReturnBox(current.ProductId, current.Quantity)
		set(player, nil)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	returnBox(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			returnBox(player)
		end)
	end
end

function InventoryService.GetCarried(player: Player): Carried?
	return carried[player]
end

-- Retorna false se o jogador já tiver algo nas mãos ou o estoque acabou.
function InventoryService.TakeBox(player: Player, productId: string): boolean
	if carried[player] then
		return false
	end
	local quantity = ProductService.TakeBox(productId)
	if quantity == 0 then
		return false
	end
	set(player, { ProductId = productId, Quantity = quantity })
	showBox(player, productId)
	return true
end

InventoryService.ReturnBox = returnBox

-- Coloca na prateleira o que couber e fica com o resto. Retorna quantas unidades entraram.
function InventoryService.RestockFromHands(player: Player): number
	local current = carried[player]
	if not current then
		return 0
	end
	local placed = ProductService.Restock(current.ProductId, current.Quantity)
	local left = current.Quantity - placed
	set(player, if left > 0 then { ProductId = current.ProductId, Quantity = left } else nil)
	return placed
end

function InventoryService.Start()
	boxFolder = Instance.new("Folder")
	boxFolder.Name = "CarriedBoxes"
	boxFolder.Parent = workspace

	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(returnBox)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return InventoryService
