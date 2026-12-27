-- Objetos de cena: dão vida à loja, mas não têm função no jogo.
local Kit = require("./Kit")
local Tags = require("../../src/shared/Configs/Tags")

local roblox = Kit.roblox
local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local Enum = roblox.Enum
local Styles = Kit.Styles

local Decor = {}

local PAPER = Kit.style(Styles.White, { Color = Color3.fromRGB(222, 214, 190) })
local RED = Kit.style(Styles.Green, { Color = Color3.fromRGB(150, 34, 32) })
local CHROME = Kit.style(Styles.Steel, { Reflectance = 0.25 })

local function rgb(r, g, b)
	return Kit.style(Styles.White, { Color = Color3.fromRGB(r, g, b), CastShadow = false })
end
local SNACKS = { rgb(184, 48, 40), rgb(226, 170, 44), rgb(52, 104, 168), rgb(70, 136, 74), rgb(206, 98, 40), rgb(128, 70, 142) }

-- Espaço local: x para a direita e -Z para a frente do objeto.
local function placer(model, cframe)
	return function(name, x0, x1, y0, y1, z0, z1, style)
		return Kit.part(
			model,
			name,
			Vector3.new(x1 - x0, y1 - y0, z1 - z0),
			cframe * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
			style
		)
	end
end

local function glow(part, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, range, brightness
	light.Parent = part
end

function Decor.vendingMachine(parent, cframe, title, color)
	local model = Kit.model(parent, "VendingMachine")
	local add = placer(model, cframe)
	add("Case", -1.7, 1.7, 0, 7, -1.2, 1.2, Kit.style(Styles.Green, { Color = color }))
	add("Window", -1.45, 0.75, 1.9, 6.2, -1.26, -1.2, Kit.style(Styles.Black, { Reflectance = 0.1 }))
	for row = 0, 4 do
		for column = 0, 3 do
			local x, y = -1.25 + column * 0.5, 2.1 + row * 0.8
			add("Drink", x, x + 0.34, y, y + 0.56, -1.34, -1.27, SNACKS[(row * 2 + column) % #SNACKS + 1])
		end
	end
	add("Panel", 0.95, 1.5, 2.6, 5, -1.28, -1.2, Styles.Steel)
	add("Slot", -1.3, 0.6, 0.7, 1.4, -1.28, -1.2, Styles.Black)
	local sign = add("Sign", -1.6, 1.6, 6.3, 6.9, -1.3, -1.2, {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(214, 226, 214),
		CastShadow = false,
	})
	Kit.label(sign, { Enum.NormalId.Front }, title, { TextSize = 22, Color = color, LightInfluence = 0 })
	glow(sign, Color3.fromRGB(206, 226, 214), 13, 0.7)
	return model
end

function Decor.iceBox(parent, cframe)
	local model = Kit.model(parent, "IceBox")
	local add = placer(model, cframe)
	add("Case", -2.4, 2.4, 0, 5.6, -1.3, 1.3, Styles.White)
	add("Door", -2.2, -0.05, 0.6, 4.2, -1.4, -1.3, Styles.Steel)
	add("Door", 0.05, 2.2, 0.6, 4.2, -1.4, -1.3, Styles.Steel)
	local sign = add("Sign", -2.3, 2.3, 4.4, 5.4, -1.38, -1.3, rgb(60, 112, 170))
	Kit.label(sign, { Enum.NormalId.Front }, "GELO", { TextSize = 40 })
	return model
end

function Decor.atm(parent, cframe)
	local model = Kit.model(parent, "Atm")
	local add = placer(model, cframe)
	add("Case", -1.3, 1.3, 0, 5.6, -0.9, 1, Styles.DarkMetal)
	add("Face", -1.1, 1.1, 2.6, 5.2, -1, -0.9, Styles.Black)
	local screen = add("Screen", -0.8, 0.8, 3.8, 5, -1.04, -1, { Material = Enum.Material.Neon, Color = Color3.fromRGB(40, 88, 104) })
	Kit.label(screen, { Enum.NormalId.Front }, "FORA DE\nSERVIÇO", { TextSize = 14, LightInfluence = 0 })
	add("Keys", -0.5, 0.5, 2.8, 3.5, -1.1, -1, Styles.Steel)
	local sign = add("Sign", -1.3, 1.3, 5.6, 6.4, -0.95, 0.6, RED)
	Kit.label(sign, { Enum.NormalId.Front }, "SAQUE 24H", { TextSize = 20 })
	return model
end

function Decor.coffeeStation(parent, cframe)
	local model = Kit.model(parent, "CoffeeStation")
	local add = placer(model, cframe)
	add("Cabinet", -3.2, 3.2, 0, 3, -1.2, 1.2, Styles.DarkMetal)
	add("Top", -3.3, 3.3, 3, 3.2, -1.35, 1.25, Styles.Wood)
	for _, x in { -2.1, -0.4 } do
		add("Machine", x - 0.7, x + 0.7, 3.2, 5.4, -0.4, 1, Styles.Black)
		add("Nozzle", x - 0.2, x + 0.2, 4.3, 4.5, -0.75, -0.4, CHROME)
		add("Tray", x - 0.6, x + 0.6, 3.2, 3.35, -1, -0.4, CHROME)
		add("Led", x + 0.35, x + 0.5, 5, 5.12, -0.45, -0.4, { Material = Enum.Material.Neon, Color = Color3.fromRGB(220, 60, 40) })
	end
	for index = 0, 2 do
		local cup = Kit.part(model, "Cups", Vector3.new(1.3 - index * 0.3, 0.42, 0.42), cframe * CFrame.new(1.2 + index * 0.6, 3.85 - index * 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), PAPER)
		cup.Shape = Enum.PartType.Cylinder
	end
	local sign = add("Sign", -2.6, 2.6, 6.2, 7.4, 1, 1.15, RED)
	Kit.label(sign, { Enum.NormalId.Front }, "CAFÉ QUENTE", { TextSize = 30 })
	return model
end

function Decor.magazineRack(parent, cframe)
	local model = Kit.model(parent, "MagazineRack")
	local add = placer(model, cframe)
	add("Back", -2.6, 2.6, 0, 5.4, 0.5, 0.65, Styles.DarkMetal)
	for row = 0, 3 do
		local y = 0.7 + row * 1.15
		add("Ledge", -2.6, 2.6, y, y + 0.1, -0.35 + row * 0.2, 0.5, Styles.DarkMetal)
		for column = 0, 5 do
			local x = -2.45 + column * 0.84
			add("Magazine", x, x + 0.7, y + 0.1, y + 1, 0.05 + row * 0.1, 0.12 + row * 0.1, SNACKS[(row * 5 + column * 2) % #SNACKS + 1])
		end
	end
	return model
end

function Decor.poster(parent, cframe, text, color)
	local paper = Kit.part(parent, "Poster", Vector3.new(2.8, 3.8, 0.05), cframe, Kit.style(PAPER, { Color = color or PAPER.Color, CastShadow = false }))
	paper:AddTag(Tags.Poster)
	Kit.label(paper, { Enum.NormalId.Front }, text, { TextSize = 24, Color = if color then nil else Color3.fromRGB(120, 28, 26) })
	return paper
end

function Decor.extinguisher(parent, cframe)
	local model = Kit.model(parent, "Extinguisher")
	local body = Kit.part(model, "Body", Vector3.new(1.4, 0.55, 0.55), cframe * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(90)), RED)
	body.Shape = Enum.PartType.Cylinder
	Kit.part(model, "Head", Vector3.new(0.3, 0.3, 0.3), cframe * CFrame.new(0, 3.85, 0), Styles.Black)
	Kit.part(model, "Plate", Vector3.new(0.9, 0.9, 0.05), cframe * CFrame.new(0, 5, 0.25), RED)
end

function Decor.camera(parent, position, target)
	local model = Kit.model(parent, "SecurityCamera")
	local facing = CFrame.lookAt(position, target)
	Kit.part(model, "Body", Vector3.new(0.45, 0.45, 1.1), facing, Styles.White)
	Kit.part(model, "Lens", Vector3.new(0.3, 0.3, 0.1), facing * CFrame.new(0, 0, -0.58), Styles.Black)
	Kit.part(model, "Led", Vector3.new(0.08, 0.08, 0.06), facing * CFrame.new(0.15, 0.15, -0.6), { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 30, 20) })
end

function Decor.trashBin(parent, x, z)
	local bin = Kit.part(parent, "TrashBin", Vector3.new(2.6, 1.6, 1.6), CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.rad(90)), Styles.DarkMetal)
	bin.Shape = Enum.PartType.Cylinder
	local lid = Kit.part(parent, "TrashLid", Vector3.new(0.3, 1.8, 1.8), CFrame.new(x, 2.7, z) * CFrame.Angles(0, 0, math.rad(90)), Styles.Black)
	lid.Shape = Enum.PartType.Cylinder
end

function Decor.baskets(parent, x, z)
	for index = 0, 4 do
		Kit.box(parent, "Basket", x - 1.1, x + 1.1, 0.1 + index * 0.35, 0.4 + index * 0.35, z - 0.8, z + 0.8, RED)
	end
end

-- Balas e chicletes na frente do caixa, do lado do cliente.
function Decor.candyRack(parent, x, z)
	Kit.box(parent, "CandyRack", x - 0.26, x, 0.4, 2.9, z - 1.8, z + 1.8, Styles.DarkMetal)
	for row = 0, 2 do
		for column = 0, 4 do
			local y, at = 0.6 + row * 0.78, z - 1.65 + column * 0.68
			Kit.box(parent, "Candy", x - 0.4, x - 0.26, y, y + 0.5, at, at + 0.54, SNACKS[(row * 4 + column) % #SNACKS + 1])
		end
	end
end

-- Forro de placas: só os perfis metálicos, abaixo do teto.
function Decor.ceilingGrid(parent, x0, x1, z0, z1, y, spacing)
	local rail = Kit.style(Styles.DarkMetal, { Color = Color3.fromRGB(120, 122, 112), CastShadow = false, CanCollide = false })
	for x = x0 + spacing, x1 - 1, spacing do
		Kit.box(parent, "Rail", x - 0.06, x + 0.06, y - 0.06, y, z0, z1, rail)
	end
	for z = z0 + spacing, z1 - 1, spacing do
		Kit.box(parent, "Rail", x0, x1, y - 0.06, y, z - 0.06, z + 0.06, rail)
	end
end

-- Placas de piso trocadas ao longo dos anos, de tons diferentes.
function Decor.wornTiles(parent, random, x0, x1, z0, z1, count)
	for _ = 1, count do
		local x = math.floor(random(x0, x1 - 4) / 4) * 4
		local z = math.floor(random(z0, z1 - 4) / 4) * 4
		local tone = random(0.84, 0.96)
		Kit.box(parent, "WornTile", x, x + 4, 0, 0.015, z, z + 4, Kit.style(Styles.SalesFloor, {
			Color = Color3.fromRGB(158 * tone, 154 * tone, 138 * tone),
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		}))
	end
end

function Decor.pipes(parent, x0, x1, y, z)
	for index, size in { 0.5, 0.3, 0.3 } do
		local pipe = Kit.part(
			parent,
			"Pipe",
			Vector3.new(x1 - x0, size, size),
			CFrame.new((x0 + x1) / 2, y, z + index * 0.6),
			if index == 1 then Styles.Rust else Styles.DarkMetal
		)
		pipe.Shape = Enum.PartType.Cylinder
	end
end

function Decor.neonOpen(parent, cframe)
	local model = Kit.model(parent, "NeonSign")
	local board = Kit.part(model, "Board", Vector3.new(5, 1.8, 0.1), cframe, Kit.style(Styles.Black, { Transparency = 0.3 }))
	Kit.label(board, { Enum.NormalId.Front, Enum.NormalId.Back }, "ABERTO", {
		TextSize = 56,
		Color = Color3.fromRGB(255, 70, 56),
		LightInfluence = 0,
		Brightness = 3,
	})
	glow(board, Color3.fromRGB(255, 60, 46), 12, 0.9)
end

function Decor.tree(parent, x, z, height)
	local dark = { Material = Enum.Material.Grass, Color = Color3.fromRGB(22, 30, 22), CanCollide = false, CastShadow = false }
	local trunk = Kit.part(parent, "Trunk", Vector3.new(height, 1.6, 1.6), CFrame.new(x, height / 2 - 1.2, z) * CFrame.Angles(0, 0, math.rad(90)), {
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(38, 30, 24),
		CastShadow = false,
	})
	trunk.Shape = Enum.PartType.Cylinder
	for index = 0, 2 do
		local size = (3 - index) * height * 0.2 + 4
		local leaf = Kit.part(parent, "Leaves", Vector3.new(size, size, size), CFrame.new(x + index % 2 * 1.5, height * (0.6 + index * 0.22), z), dark)
		leaf.Shape = Enum.PartType.Ball
	end
end

-- Gerador do pátio, ao lado do quadro de energia.
function Decor.generator(parent, x, z)
	local model = Kit.model(parent, "Generator")
	Kit.box(model, "Slab", x - 2.6, x + 2.6, 0, 0.4, z - 4, z + 4, Styles.Sidewalk)
	Kit.box(model, "Case", x - 1.8, x + 1.8, 0.4, 5, z - 3.2, z + 3.2, Kit.style(Styles.DarkMetal, { Color = Color3.fromRGB(96, 104, 78) }))
	for index = 0, 5 do
		local at = z - 2.4 + index * 0.9
		Kit.box(model, "Vent", x + 1.8, x + 1.9, 1.4, 4.2, at, at + 0.4, Styles.Black)
	end
	local pipe = Kit.part(model, "Exhaust", Vector3.new(3, 0.5, 0.5), CFrame.new(x, 6.5, z - 2) * CFrame.Angles(0, 0, math.rad(90)), Styles.Rust)
	pipe.Shape = Enum.PartType.Cylinder
end

-- Luz de serviço do gerador: fraca, e a única que não depende da energia da loja.
function Decor.beacon(parent, position)
	local model = Kit.model(parent, "Beacon")
	Kit.part(model, "Arm", Vector3.new(0.16, 2.2, 0.16), CFrame.new(position - Vector3.new(0, 1.1, 0)), Styles.Rust)
	local bulb = Kit.part(model, "Bulb", Vector3.new(0.4, 0.4, 0.4), CFrame.new(position), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(196, 92, 34),
		CanCollide = false,
		CastShadow = false,
	})
	bulb.Shape = Enum.PartType.Ball
	glow(bulb, Color3.fromRGB(255, 132, 58), 15, 0.75)
end

-- Lâmpada nua pendurada por um fio, que ninguém apaga.
function Decor.bareBulb(parent, x, z, y)
	local model = Kit.model(parent, "BareBulb")
	Kit.box(model, "Cord", x - 0.04, x + 0.04, y, Kit.WALL_HEIGHT, z - 0.04, z + 0.04, Styles.Black)
	local glass = Kit.part(model, "Glass", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, y, z), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(214, 168, 96),
		CanCollide = false,
		CastShadow = false,
	})
	glass.Shape = Enum.PartType.Ball
	glow(glass, Color3.fromRGB(255, 190, 110), 14, 0.6)
end

-- Totem de preços, visível da rua e da loja.
function Decor.priceTotem(parent, x, z)
	local model = Kit.model(parent, "PriceTotem")
	for _, side in { -2.4, 2.4 } do
		Kit.box(model, "Leg", x + side - 0.3, x + side + 0.3, -0.3, 8, z - 0.3, z + 0.3, Styles.DarkMetal)
	end
	local board = Kit.box(model, "Board", x - 3.4, x + 3.4, 8, 18, z - 0.5, z + 0.5, Styles.Green)
	Kit.label(board, { Enum.NormalId.Front, Enum.NormalId.Back }, "GREEN\nMARKET\n\nGASOLINA\n5,89\nETANOL\n3,99", {
		TextSize = 44,
		LightInfluence = 0,
		Brightness = 0.5,
		MaxDistance = 300,
	})
	glow(board, Color3.fromRGB(170, 226, 180), 22, 0.8)
end

function Decor.dumpster(parent, x, z)
	local model = Kit.model(parent, "Dumpster")
	Kit.box(model, "Body", x - 3.5, x + 3.5, 0.3, 4.2, z - 2, z + 2, Styles.Rust)
	Kit.box(model, "Lid", x - 3.6, x + 3.6, 4.2, 4.5, z - 2.1, z + 2.1, Styles.Black)
	Kit.box(model, "Bag", x + 3.9, x + 5.8, 0, 1.6, z - 0.8, z + 1, Styles.Black)
end

return Decor
