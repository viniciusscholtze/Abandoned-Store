--!strict
--[[
	Uma unidade de produto, só para exibição. Copia o modelo pronto do ProductModelService;
	se ele não existir, usa um bloco ou cilindro com as medidas do catálogo.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)

local ItemFactory = {}

local WAIT_SECONDS = 30

local function createSimple(product: Products.Product): BasePart
	local visual = product.Visual
	local item = Instance.new("Part")
	item.Anchored = true
	item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	item.CastShadow = false
	item.Material = Enum.Material.SmoothPlastic
	item.Color = Color3.fromHex(visual.Color)
	local rotation = CFrame.identity
	if visual.Shape == "Cylinder" then
		-- O cilindro do Roblox é deitado: o eixo dele é o X.
		item.Shape = Enum.PartType.Cylinder
		item.Size = Vector3.new(visual.Height, visual.Width, visual.Width)
		rotation = CFrame.Angles(0, 0, math.pi / 2)
	else
		item.Size = Vector3.new(visual.Width, visual.Height, visual.Width * 0.6)
	end
	item:SetAttribute("Rest", CFrame.new(0, visual.Height / 2, 0) * rotation)
	return item
end

-- Pode ceder a execução na primeira vez, enquanto os modelos chegam.
function ItemFactory.create(productId: string): BasePart
	local folder = ReplicatedStorage.Assets:WaitForChild("Products", WAIT_SECONDS)
	local template = folder and folder:FindFirstChild(productId)
	local item = if template then template:Clone() :: BasePart else createSimple(Products[productId])
	item.Name = "Item"
	return item
end

-- base: ponto da superfície em que o produto se apoia, com a frente dele para -Z.
function ItemFactory.place(item: BasePart, base: CFrame)
	item.CFrame = base * (item:GetAttribute("Rest") :: CFrame)
end

return ItemFactory
