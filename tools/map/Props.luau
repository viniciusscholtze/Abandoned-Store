-- Móveis e equipamentos reutilizáveis entre estabelecimentos.
local Kit = require("./Kit")

local roblox = Kit.roblox
local Vector3, CFrame, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local Styles = Kit.Styles

local Props = {}

local SHELF_LEVELS = { 0.5, 2.2, 3.9, 5.6 }

-- Gôndola de dois lados ao longo de Z, centrada em x.
function Props.gondola(parent, name, x, z0, z1)
	local model = Kit.model(parent, name)
	Kit.box(model, "Base", x - 2, x + 2, 0, 0.45, z0, z1, Styles.DarkMetal)
	Kit.box(model, "Back", x - 0.12, x + 0.12, 0.45, 7, z0, z1, Styles.ShelfMetal)
	Kit.box(model, "End", x - 2, x + 2, 0.45, 7, z0 - 0.15, z0, Styles.Green)
	Kit.box(model, "End", x - 2, x + 2, 0.45, 7, z1, z1 + 0.15, Styles.Green)
	for _, y in SHELF_LEVELS do
		Kit.box(model, "Shelf", x - 1.9, x - 0.12, y, y + 0.14, z0, z1, Styles.ShelfMetal)
		Kit.box(model, "Shelf", x + 0.12, x + 1.9, y, y + 0.14, z0, z1, Styles.ShelfMetal)
		Kit.box(model, "PriceStrip", x - 1.98, x - 1.9, y - 0.12, y + 0.2, z0, z1, Styles.PriceStrip)
		Kit.box(model, "PriceStrip", x + 1.9, x + 1.98, y - 0.12, y + 0.2, z0, z1, Styles.PriceStrip)
	end
	return model
end

-- Prateleira encostada em uma parede paralela a X, voltada para +Z.
function Props.wallShelf(parent, name, x0, x1, zBack)
	local model = Kit.model(parent, name)
	Kit.box(model, "Base", x0, x1, 0, 0.45, zBack, zBack + 2, Styles.DarkMetal)
	Kit.box(model, "Back", x0, x1, 0.45, 7, zBack, zBack + 0.15, Styles.ShelfMetal)
	for _, y in SHELF_LEVELS do
		Kit.box(model, "Shelf", x0, x1, y, y + 0.14, zBack + 0.15, zBack + 1.9, Styles.ShelfMetal)
		Kit.box(model, "PriceStrip", x0, x1, y - 0.12, y + 0.2, zBack + 1.9, zBack + 1.98, Styles.PriceStrip)
	end
	for _, x in { x0, x1 - 0.15 } do
		Kit.box(model, "Side", x, x + 0.15, 0.45, 7, zBack + 0.15, zBack + 1.9, Styles.ShelfMetal)
	end
	return model
end

-- Geladeira vertical encostada em uma parede paralela a Z, com porta de vidro para +X.
function Props.cooler(parent, name, xBack, z0, z1)
	local model = Kit.model(parent, name)
	local x1 = xBack + 3.4
	local mid = (z0 + z1) / 2
	Kit.box(model, "Back", xBack, xBack + 0.3, 0, 9, z0, z1, Styles.White)
	Kit.box(model, "Base", xBack + 0.3, x1, 0, 0.8, z0, z1, Styles.DarkMetal)
	Kit.box(model, "Top", xBack + 0.3, x1, 8.2, 9, z0, z1, Styles.Green)
	Kit.box(model, "Side", xBack + 0.3, x1, 0.8, 8.2, z0, z0 + 0.15, Styles.White)
	Kit.box(model, "Side", xBack + 0.3, x1, 0.8, 8.2, z1 - 0.15, z1, Styles.White)
	for _, y in { 2.6, 4.4, 6.2 } do
		Kit.box(model, "Shelf", xBack + 0.3, x1 - 0.5, y, y + 0.1, z0 + 0.15, z1 - 0.15, Styles.ShelfMetal)
	end
	Kit.box(model, "Door", x1 - 0.15, x1, 0.8, 8.2, z0 + 0.15, z1 - 0.15, Styles.Glass)
	Kit.box(model, "Handle", x1, x1 + 0.15, 3.4, 5.6, mid - 0.1, mid + 0.1, Styles.DarkMetal)
	Kit.fixture(
		model,
		"Coolers",
		Vector3.new(0.2, 0.15, z1 - z0 - 0.6),
		CFrame.new(x1 - 0.6, 8.1, mid),
		Color3.fromRGB(214, 236, 244),
		{ Class = "SurfaceLight", Range = 11, Brightness = 0.9, Angle = 150 }
	)
	return model
end

-- Caixa registradora ao longo de Z; o operador fica do lado +X.
function Props.checkout(parent, number, x, z0, z1)
	local model = Kit.model(parent, `Checkout_{number}`)
	model:SetAttribute("CheckoutId", number)
	Kit.box(model, "Counter", x - 1.4, x + 1.4, 0, 3, z0, z1, Styles.White)
	Kit.box(model, "Trim", x - 1.5, x + 1.5, 3, 3.2, z0 - 0.1, z1 + 0.1, Styles.Green)
	Kit.box(model, "Belt", x - 1.1, x + 1.1, 3.2, 3.26, z0 + 0.2, z1 - 3.6, Styles.Black)
	Kit.box(model, "Scanner", x - 0.7, x + 0.7, 3.2, 3.28, z1 - 3.4, z1 - 2.2, Styles.Steel)
	Kit.box(model, "Register", x + 0.3, x + 1.3, 3.2, 3.8, z1 - 2, z1 - 0.8, Styles.Black)
	Kit.part(
		model,
		"RegisterScreen",
		Vector3.new(0.1, 0.9, 1.2),
		CFrame.new(x + 0.6, 4.3, z1 - 1.4) * CFrame.Angles(0, 0, math.rad(10)),
		Styles.Screen
	)
	Kit.box(model, "Pole", x - 1.2, x - 1, 3.2, 8.4, z0 + 0.4, z0 + 0.6, Styles.Steel)
	local sign = Kit.box(model, "Number", x - 1.9, x - 0.3, 8, 9.6, z0 + 0.3, z0 + 0.7, Styles.Green)
	Kit.label(sign, { Enum.NormalId.Front, Enum.NormalId.Back }, tostring(number), { TextSize = 54 })
	return model
end

-- Carrinho simplificado; cframe no chão, cabo em +Z.
function Props.cart(parent, cframe)
	local model = Kit.model(parent, "Cart")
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
