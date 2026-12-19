-- Modelos das bagunças (ver Configs/Messes). O pivô fica no ponto onde a peça se apoia.
local Kit = require("./Kit")
local Props = require("./Props")

local roblox = Kit.roblox
local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local Enum = roblox.Enum
local Styles = Kit.Styles

-- Ninguém deve tropeçar em sujeira; só o carrinho é sólido. Sem CanQuery, as peças também não
-- tapam a linha de visão até o próprio ponto de interação.
local function soft(base, overrides)
	local style = Kit.style(base, { CanCollide = false, CastShadow = false, CanQuery = false })
	for key, value in overrides or {} do
		style[key] = value
	end
	return style
end

local function newMess(parent, kind, anchorHeight)
	local model = Kit.model(parent, kind)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Uma peça invisível na origem serve de pivô: o WorldPivot não vai para o arquivo.
	local base = Kit.marker(model, "Base", 0, 0)
	base.CFrame = CFrame.new()
	model.PrimaryPart = base
	Kit.markInteractable(model, "Mess", {})
	Kit.promptAnchor(model, Vector3.new(0, anchorHeight, 0), Vector3.new(0, 0, -1))
	return model
end

-- Disco deitado no chão. O cilindro do Roblox tem o eixo em X.
local function puddle(model, x, z, diameter, y, style)
	local disc = Kit.part(
		model,
		"Puddle",
		Vector3.new(0.04, diameter, diameter),
		CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90)),
		style
	)
	disc.Shape = Enum.PartType.Cylinder
end

return function()
	local root = Instance.new("Folder")
	root.Name = "Messes"

	local stain = newMess(root, "Stain", 1)
	local spill = soft(Styles.Black, { Color = Color3.fromRGB(92, 70, 46), Reflectance = 0.06 })
	puddle(stain, 0, 0, 2.4, 0.02, spill)
	puddle(stain, 1.1, -0.5, 1.5, 0.025, spill)
	puddle(stain, -1.6, 0.5, 0.6, 0.03, spill)
	puddle(stain, 0.2, 1.6, 0.35, 0.03, spill)

	-- Cores fortes: o piso da loja é quase branco.
	local trash = newMess(root, "Trash", 1)
	local bag = soft(Styles.Black, { Color = Color3.fromRGB(52, 58, 66) })
	local bagBody = Kit.part(trash, "Bag", Vector3.new(1.2, 1.2, 1.2), CFrame.new(-0.3, 0.5, 0.2), bag)
	bagBody.Shape = Enum.PartType.Ball
	Kit.box(trash, "Knot", -0.4, -0.2, 1, 1.3, 0.1, 0.3, bag)
	Kit.box(trash, "Cup", 0.5, 0.9, 0, 0.6, -0.5, -0.1, soft(Styles.White, { Color = Color3.fromRGB(190, 60, 52) }))
	Kit.box(trash, "Wrapper", -0.5, 0.4, 0, 0.06, -1, -0.5, soft(Styles.Black, { Color = Color3.fromRGB(52, 98, 160) }))
	local can = Kit.part(
		trash,
		"Can",
		Vector3.new(0.6, 0.35, 0.35),
		CFrame.new(0.8, 0.18, 0.6) * CFrame.Angles(0, math.rad(35), 0),
		soft(Styles.Green)
	)
	can.Shape = Enum.PartType.Cylinder

	local emptyBox = newMess(root, "EmptyBox", 1.6)
	local cardboard = soft(Styles.Cardboard)
	Kit.box(emptyBox, "Bottom", -0.9, 0.9, 0, 0.08, -0.6, 0.6, cardboard)
	Kit.box(emptyBox, "Side", -0.9, 0.9, 0.08, 1.1, -0.6, -0.52, cardboard)
	Kit.box(emptyBox, "Side", -0.9, 0.9, 0.08, 1.1, 0.52, 0.6, cardboard)
	Kit.box(emptyBox, "Side", -0.9, -0.82, 0.08, 1.1, -0.52, 0.52, cardboard)
	Kit.box(emptyBox, "Side", 0.82, 0.9, 0.08, 1.1, -0.52, 0.52, cardboard)
	for _, side in { -1, 1 } do
		Kit.part(
			emptyBox,
			"Flap",
			Vector3.new(0.7, 0.05, 1.2),
			CFrame.new(side * 1.2, 1.2, 0) * CFrame.Angles(0, 0, math.rad(side * 25)),
			cardboard
		)
	end

	local cart = newMess(root, "Cart", 2.8)
	for _, part in Props.cart(cart, CFrame.new()):GetChildren() do
		part.Parent = cart
	end
	cart:FindFirstChild("Cart"):Destroy()

	local equipment = newMess(root, "Equipment", 0.5)
	local grime = soft(Styles.Black, { Color = Color3.fromRGB(96, 84, 58), Transparency = 0.2 })
	puddle(equipment, 0, 0, 1.3, 0.03, grime)
	puddle(equipment, 0.7, 0.3, 0.7, 0.035, grime)

	local expired = newMess(root, "Expired", 1.6)
	Kit.box(expired, "Basket", -0.8, 0.8, 0, 0.8, -0.5, 0.5, soft(Styles.White, { Color = Color3.fromRGB(170, 48, 44) }))
	for index, x in { -0.5, 0, 0.5 } do
		local color = Color3.fromRGB(150 + index * 15, 140, 96)
		Kit.box(expired, "Item", x - 0.2, x + 0.2, 0.8, 1.1 + index * 0.08, -0.25, 0.25, soft(Styles.White, { Color = color }))
	end
	local tag = Kit.box(expired, "Tag", -0.75, 0.75, 1.5, 2, -0.04, 0.04, soft(Styles.PriceStrip))
	Kit.label(tag, { Enum.NormalId.Front, Enum.NormalId.Back }, "VENCIDO", { TextSize = 13, Color = Styles.Black.Color })

	return root
end
