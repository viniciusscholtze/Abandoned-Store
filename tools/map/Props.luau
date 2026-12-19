-- Móveis e equipamentos reutilizáveis entre estabelecimentos.
local Kit = require("./Kit")
local Tags = require("../../src/shared/Configs/Tags")

local roblox = Kit.roblox
local Vector3, CFrame, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local Styles = Kit.Styles

local Props = {}

local SHELF_LEVELS = { 0.5, 2.2, 3.9, 5.6 }

--[[
	Prateleira de um produto: o conjunto de tábuas em que ele é exposto.
	Quem chama acrescenta peças "Board"; o cliente do jogo coloca os itens sobre elas e
	escreve nome e preço nas "ProductTag".
]]
local function productShelf(parent, productId)
	local model = Kit.model(parent, `Shelf_{productId}`)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag(Tags.ProductShelf)
	Kit.markInteractable(model, "Shelf", { ProductId = productId })
	return model
end

-- Ponto de interação e etiqueta em uma posição da frente da prateleira.
local function shelfFront(model, x, z, normal)
	local front = Vector3.new(x, 0, z)
	Kit.promptAnchor(model, front + normal * 0.4 + Vector3.new(0, 3.6, 0), normal)
	local tagPosition = front + normal * 0.05 + Vector3.new(0, 3.95, 0)
	Kit.part(
		model,
		"ProductTag",
		Vector3.new(3.4, 0.5, 0.06),
		CFrame.lookAt(tagPosition, tagPosition + normal),
		Styles.White
	)
end

-- Gôndola de dois lados ao longo de Z, centrada em x, com um produto em cada lado.
function Props.gondola(parent, name, x, z0, z1, productLeft, productRight)
	local model = Kit.model(parent, name)
	Kit.box(model, "Base", x - 2, x + 2, 0, 0.45, z0, z1, Styles.DarkMetal)
	Kit.box(model, "Back", x - 0.12, x + 0.12, 0.45, 7, z0, z1, Styles.ShelfMetal)
	Kit.box(model, "End", x - 2, x + 2, 0.45, 7, z0 - 0.15, z0, Styles.Green)
	Kit.box(model, "End", x - 2, x + 2, 0.45, 7, z1, z1 + 0.15, Styles.Green)

	local left, right = productShelf(parent, productLeft), productShelf(parent, productRight)
	for _, y in SHELF_LEVELS do
		Kit.box(left, "Board", x - 1.9, x - 0.12, y, y + 0.14, z0, z1, Styles.ShelfMetal)
		Kit.box(right, "Board", x + 0.12, x + 1.9, y, y + 0.14, z0, z1, Styles.ShelfMetal)
		Kit.box(left, "PriceStrip", x - 1.98, x - 1.9, y - 0.12, y + 0.2, z0, z1, Styles.PriceStrip)
		Kit.box(right, "PriceStrip", x + 1.9, x + 1.98, y - 0.12, y + 0.2, z0, z1, Styles.PriceStrip)
	end
	for index = 1, 3 do
		local z = z0 + (z1 - z0) * (index * 2 - 1) / 6
		shelfFront(left, x - 1.98, z, Vector3.new(-1, 0, 0))
		shelfFront(right, x + 1.98, z, Vector3.new(1, 0, 0))
	end
	return model
end

-- Prateleiras encostadas em uma parede paralela a X, voltadas para +Z, com um só produto.
function Props.wallShelves(parent, productId, spans, zBack)
	local model = productShelf(parent, productId)
	for _, span in spans do
		local x0, x1 = span[1], span[2]
		Kit.box(model, "Base", x0, x1, 0, 0.45, zBack, zBack + 2, Styles.DarkMetal)
		Kit.box(model, "Back", x0, x1, 0.45, 7, zBack, zBack + 0.15, Styles.ShelfMetal)
		for _, y in SHELF_LEVELS do
			Kit.box(model, "Board", x0, x1, y, y + 0.14, zBack + 0.15, zBack + 1.9, Styles.ShelfMetal)
			Kit.box(model, "PriceStrip", x0, x1, y - 0.12, y + 0.2, zBack + 1.9, zBack + 1.98, Styles.PriceStrip)
		end
		for _, x in { x0, x1 - 0.15 } do
			Kit.box(model, "Side", x, x + 0.15, 0.45, 7, zBack + 0.15, zBack + 1.9, Styles.ShelfMetal)
		end
		for _, fraction in { 0.25, 0.75 } do
			shelfFront(model, x0 + (x1 - x0) * fraction, zBack + 1.98, Vector3.new(0, 0, 1))
		end
	end
	return model
end

local function cooler(parent, shelf, name, xBack, z0, z1)
	local model = Kit.model(parent, name)
	local x1 = xBack + 3.4
	local mid = (z0 + z1) / 2
	Kit.box(model, "Back", xBack, xBack + 0.3, 0, 9, z0, z1, Styles.White)
	Kit.box(model, "Base", xBack + 0.3, x1, 0, 0.8, z0, z1, Styles.DarkMetal)
	Kit.box(model, "Top", xBack + 0.3, x1, 8.2, 9, z0, z1, Styles.Green)
	Kit.box(model, "Side", xBack + 0.3, x1, 0.8, 8.2, z0, z0 + 0.15, Styles.White)
	Kit.box(model, "Side", xBack + 0.3, x1, 0.8, 8.2, z1 - 0.15, z1, Styles.White)
	for _, y in { 0.8, 2.6, 4.4, 6.2 } do
		Kit.box(shelf, "Board", xBack + 0.8, x1 - 0.5, y, y + 0.1, z0 + 0.15, z1 - 0.15, Styles.ShelfMetal)
	end
	Kit.box(model, "Door", x1 - 0.15, x1, 0.8, 8.2, z0 + 0.15, z1 - 0.15, Styles.Glass)
	Kit.box(model, "Handle", x1, x1 + 0.15, 3.4, 5.6, z0 + 0.4, z0 + 0.6, Styles.DarkMetal)
	Kit.fixture(
		model,
		"Coolers",
		Vector3.new(0.2, 0.15, z1 - z0 - 0.6),
		CFrame.new(x1 - 0.6, 8.1, mid),
		Color3.fromRGB(214, 236, 244),
		{ Class = "SurfaceLight", Range = 11, Brightness = 0.9, Angle = 150 }
	)
	shelfFront(shelf, x1 + 0.05, mid, Vector3.new(1, 0, 0))
end

-- Fileira de geladeiras encostada em uma parede paralela a Z, abertas para +X, com um produto.
function Props.coolers(parent, productId, xBack, z0, count, width)
	local shelf = productShelf(parent, productId)
	for index = 1, count do
		local start = z0 + (index - 1) * width
		cooler(parent, shelf, `Cooler_{productId}_{index}`, xBack, start, start + width - 0.1)
	end
	return shelf
end

--[[
	Pilha de um produto no depósito, voltada para +Z. O cliente do jogo mostra mais ou
	menos caixas conforme o estoque e escreve a placa.
]]
function Props.stockCrate(parent, productId, x, z)
	local model = Kit.model(parent, `Crate_{productId}`)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag(Tags.StockCrate)
	Kit.markInteractable(model, "StockCrate", { ProductId = productId })
	Kit.box(model, "Pallet", x - 1.8, x + 1.8, 0, 0.4, z - 1.6, z + 1.6, Styles.Wood)
	for layer = 0, 1 do
		for _, offsetZ in { -0.75, 0.75 } do
			for _, offsetX in { -0.85, 0.85 } do
				local y = 0.4 + layer * 1.3
				local cx, cz = x + offsetX, z + offsetZ
				Kit.box(model, "Box", cx - 0.8, cx + 0.8, y, y + 1.28, cz - 0.7, cz + 0.7, Styles.Cardboard)
			end
		end
	end
	Kit.box(model, "SignPost", x - 0.1, x + 0.1, 0.4, 3.4, z - 1.6, z - 1.5, Styles.DarkMetal)
	Kit.box(model, "Sign", x - 1.8, x + 1.8, 3.3, 4.7, z - 1.6, z - 1.5, Styles.White)
	Kit.promptAnchor(model, Vector3.new(x, 2.6, z + 1.9), Vector3.new(0, 0, 1))
	return model
end

-- Ponto do depósito onde se devolvem caixas, encostado em uma parede e voltado para -Z.
function Props.returnPoint(parent, x, zWall)
	local model = Kit.model(parent, "ReturnPoint")
	Kit.markInteractable(model, "ReturnPoint", {})
	Kit.box(model, "Platform", x - 2, x + 2, 0, 0.5, zWall - 2.6, zWall - 0.2, Styles.Wood)
	Kit.box(model, "Edge", x - 2, x + 2, 0.5, 0.56, zWall - 2.6, zWall - 2.4, Styles.PriceStrip)
	local sign = Kit.box(model, "Sign", x - 2, x + 2, 4.6, 5.9, zWall - 0.1, zWall, Styles.PriceStrip)
	Kit.label(sign, { Enum.NormalId.Front }, "DEVOLUÇÃO", { TextSize = 30, Color = Styles.Black.Color })
	Kit.promptAnchor(model, Vector3.new(x, 3, zWall - 1.6), Vector3.new(0, 0, -1))
	return model
end

-- Computador de pedidos em uma mesa encostada na parede, voltado para -Z.
function Props.terminal(parent, x, zWall)
	local model = Props.table(parent, "Terminal", x - 2.5, x + 2.5, zWall - 2.4, zWall - 0.1)
	Kit.markInteractable(model, "Terminal", {})
	Kit.box(model, "MonitorStand", x - 0.3, x + 0.3, 3, 3.4, zWall - 1.1, zWall - 0.7, Styles.Black)
	Props.monitor(model, CFrame.new(x, 4.3, zWall - 0.9) * CFrame.Angles(0, math.rad(180), 0), 2.8, 1.8)
	Kit.box(model, "Keyboard", x - 0.9, x + 0.9, 3, 3.1, zWall - 2.1, zWall - 1.5, Styles.Black)
	local sign = Kit.box(model, "Sign", x - 2.2, x + 2.2, 6, 7, zWall - 0.1, zWall, Styles.Green)
	Kit.label(sign, { Enum.NormalId.Front }, "PEDIDOS", { TextSize = 30 })
	Kit.promptAnchor(model, Vector3.new(x, 4, zWall - 1.9), Vector3.new(0, 0, -1))
	return model
end

-- Quadro de energia em uma parede paralela a X, voltado para -Z.
function Props.breaker(parent, x, zWall)
	local model = Kit.model(parent, "Breaker")
	Kit.markInteractable(model, "Breaker", {})
	Kit.box(model, "Cabinet", x - 1.2, x + 1.2, 3.2, 6.6, zWall - 0.5, zWall, Styles.DarkMetal)
	Kit.box(model, "Door", x - 1.1, x + 1.1, 3.3, 6.5, zWall - 0.56, zWall - 0.5, Styles.Steel)
	for index = 0, 3 do
		local y = 4 + index * 0.6
		Kit.box(model, "Lever", x - 0.5, x + 0.5, y, y + 0.3, zWall - 0.72, zWall - 0.56, Styles.Black)
	end
	local sign = Kit.box(model, "Sign", x - 1.2, x + 1.2, 6.8, 7.6, zWall - 0.1, zWall, Styles.PriceStrip)
	Kit.label(sign, { Enum.NormalId.Front }, "ENERGIA", { TextSize = 22, Color = Styles.Black.Color })
	Kit.promptAnchor(model, Vector3.new(x, 4.6, zWall - 1), Vector3.new(0, 0, -1))
	return model
end

--[[
	Caixa registradora ao longo de Z. O operador fica do lado +X; os clientes fazem fila do
	lado -X, nos pontos Queue_1 (sendo atendido) em diante.
]]
function Props.checkout(parent, number, x, z0, z1)
	local model = Kit.model(parent, `Checkout_{number}`)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag(Tags.Checkout)
	Kit.markInteractable(model, "Checkout", { CheckoutNumber = number })
	for index = 1, 4 do
		Kit.marker(model, `Queue_{index}`, x - 3, z1 - 2.5 - (index - 1) * 3.5)
	end
	Kit.promptAnchor(model, Vector3.new(x + 1.9, 3.9, z1 - 1.4), Vector3.new(1, 0, 0))
	Kit.box(model, "Counter", x - 1.4, x + 1.4, 0, 3, z0, z1, Styles.White)
	Kit.box(model, "Trim", x - 1.5, x + 1.5, 3, 3.2, z0 - 0.1, z1 + 0.1, Styles.Green)
	Kit.box(model, "Belt", x - 1.1, x + 1.1, 3.2, 3.26, z0 + 0.2, z1 - 3.6, Styles.Black)
	Kit.box(model, "Scanner", x - 0.7, x + 0.7, 3.2, 3.28, z1 - 3.4, z1 - 2.2, Styles.Steel)
	Kit.box(model, "Register", x + 0.3, x + 1.3, 3.2, 3.8, z1 - 2, z1 - 0.8, Styles.Black)
	Kit.part(
		model,
		"RegisterScreen",
		Vector3.new(0.12, 1.3, 1.9),
		CFrame.new(x + 0.6, 4.5, z1 - 1.4) * CFrame.Angles(0, 0, math.rad(10)),
		Styles.Black
	)
	Kit.box(model, "Pole", x - 1.2, x - 1, 3.2, 8.4, z0 + 0.4, z0 + 0.6, Styles.Steel)
	local sign = Kit.box(model, "Number", x - 1.9, x - 0.3, 8, 9.6, z0 + 0.3, z0 + 0.7, Styles.Green)
	Kit.label(sign, { Enum.NormalId.Front, Enum.NormalId.Back }, tostring(number), { TextSize = 54 })
	return model
end

-- Carrinho simplificado; cframe no chão, cabo em +Z.
function Props.cart(parent, cframe)
	local model = Kit.model(parent, "Cart")
	model.WorldPivot = cframe
	local function add(name, size, x, y, z, style)
		Kit.part(model, name, size, cframe * CFrame.new(x, y, z), style)
	end
	local mesh = Kit.style(Styles.Steel, { Transparency = 0.45 })
	add("Floor", Vector3.new(1.9, 0.1, 2.8), 0, 1.5, 0, mesh)
	add("Side", Vector3.new(0.08, 1.3, 2.8), -0.95, 2.2, 0, mesh)
	add("Side", Vector3.new(0.08, 1.3, 2.8), 0.95, 2.2, 0, mesh)
	add("Front", Vector3.new(1.9, 1.3, 0.08), 0, 2.2, -1.4, mesh)
	add("Gate", Vector3.new(1.9, 1.3, 0.08), 0, 2.2, 1.4, mesh)
	add("Handle", Vector3.new(2, 0.16, 0.16), 0, 3.1, 1.65, Styles.Green)
	add("Frame", Vector3.new(1.5, 0.1, 2.9), 0, 0.5, 0, Styles.Steel)
	for _, x in { -0.7, 0.7 } do
		add("Post", Vector3.new(0.12, 1.1, 0.12), x, 1, 1.2, Styles.Steel)
		for _, z in { -1.2, 1.2 } do
			add("Wheel", Vector3.new(0.15, 0.4, 0.4), x, 0.22, z, Styles.Black)
		end
	end
	return model
end

-- Fileira de caixas de tamanhos variados sobre uma superfície plana.
function Props.boxes(parent, random, x0, x1, y, z0, z1, style)
	local cursor = x0
	while true do
		local width = random(1.5, 2.5)
		if cursor + width > x1 then
			break
		end
		local height, depth = random(1.2, 2.1), random(0.75, 1) * (z1 - z0)
		Kit.box(parent, "Box", cursor, cursor + width, y, y + height, z0, z0 + depth, style or Styles.Cardboard)
		cursor += width + random(0.1, 0.9)
	end
end

-- Estante industrial ao longo de X.
function Props.rack(parent, random, x0, x1, z0, z1, style)
	local model = Kit.model(parent, "Rack")
	for _, x in { x0, x1 - 0.2 } do
		for _, z in { z0, z1 - 0.2 } do
			Kit.box(model, "Post", x, x + 0.2, 0, 9, z, z + 0.2, Styles.DarkMetal)
		end
	end
	for _, y in { 0.4, 3.4, 6.4 } do
		Kit.box(model, "Shelf", x0, x1, y, y + 0.2, z0, z1, Styles.Steel)
		Props.boxes(model, random, x0 + 0.4, x1 - 0.4, y + 0.2, z0 + 0.2, z1 - 0.2, style)
	end
	return model
end

function Props.pallet(parent, random, x, z)
	local model = Kit.model(parent, "Pallet")
	Kit.box(model, "Wood", x - 2.5, x + 2.5, 0, 0.5, z - 2.5, z + 2.5, Styles.Wood)
	Props.boxes(model, random, x - 2.3, x + 2.4, 0.5, z - 2.3, z - 0.1)
	Props.boxes(model, random, x - 2.3, x + 2.4, 0.5, z + 0.1, z + 2.3)
	return model
end

function Props.table(parent, name, x0, x1, z0, z1, top)
	local model = Kit.model(parent, name)
	Kit.box(model, "Top", x0, x1, 2.8, 3, z0, z1, top or Styles.Wood)
	for _, x in { x0 + 0.1, x1 - 0.3 } do
		for _, z in { z0 + 0.1, z1 - 0.3 } do
			Kit.box(model, "Leg", x, x + 0.2, 0, 2.8, z, z + 0.2, Styles.DarkMetal)
		end
	end
	return model
end

-- Cadeira voltada para -Z no espaço do cframe.
function Props.chair(parent, cframe)
	local model = Kit.model(parent, "Chair")
	Kit.part(model, "Seat", Vector3.new(1.6, 0.2, 1.6), cframe * CFrame.new(0, 1.8, 0), Styles.Black)
	Kit.part(model, "Back", Vector3.new(1.6, 1.8, 0.2), cframe * CFrame.new(0, 2.8, 0.75), Styles.Black)
	for _, x in { -0.7, 0.7 } do
		for _, z in { -0.7, 0.7 } do
			Kit.part(model, "Leg", Vector3.new(0.14, 1.7, 0.14), cframe * CFrame.new(x, 0.85, z), Styles.Steel)
		end
	end
	return model
end

-- Tela voltada para +Z no espaço do cframe.
function Props.monitor(parent, cframe, width, height)
	local model = Kit.model(parent, "Monitor")
	Kit.part(model, "Case", Vector3.new(width, height, 0.3), cframe, Styles.Black)
	local screen = Vector3.new(width - 0.2, height - 0.2, 0.06)
	Kit.part(model, "Screen", screen, cframe * CFrame.new(0, 0, 0.16), Styles.Screen)
	return model
end

return Props
