--!strict
-- Representação visual de uma unidade de produto, só para exibição.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)

local ItemFactory = {}

function ItemFactory.create(product: Products.Product, maxDepth: number): BasePart
	local visual = product.Visual
	local item = Instance.new("Part")
	item.Name = "Item"
	item.Anchored = true
	item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	item.CastShadow = false
	item.Material = Enum.Material.SmoothPlastic
	item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	item.Color = Color3.fromHex(visual.Color)
	if visual.Shape == "Cylinder" then
		-- O cilindro do Roblox é deitado: o eixo dele é o X.
		item.Shape = Enum.PartType.Cylinder
		item.Size = Vector3.new(visual.Height, visual.Width, visual.Width)
	else
		item.Size = Vector3.new(visual.Width, visual.Height, math.min(maxDepth, visual.Width * 1.2))
	end
	return item
end

-- base: centro da face de baixo do item, sobre a superfície.
function ItemFactory.place(item: BasePart, base: CFrame)
	local isCylinder = (item :: Part).Shape == Enum.PartType.Cylinder
	local height = if isCylinder then item.Size.X else item.Size.Y
	local upright = if isCylinder then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity
	item.CFrame = base * CFrame.new(0, height / 2, 0) * upright
end

return ItemFactory
