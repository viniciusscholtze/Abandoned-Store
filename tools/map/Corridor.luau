--[[
	O corredor 7 (ver Configs/CorridorConfig), guardado em ServerStorage e posto no mapa só nas noites
	dele. Repete as prateleiras da loja, longas demais, até um balcão no fundo.
]]
local Kit = require("./Kit")
local Config = require("../../src/shared/Configs/CorridorConfig")

local roblox = Kit.roblox
local Vector3, CFrame, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local Instance = roblox.Instance
local Styles = Kit.Styles

local HALF_WIDTH, HEIGHT = 9, 11
local SHELF_DEPTH = 3.2
local PACKAGES = { "5E4A32", "6B2F2A", "3D4A52", "6E6642", "4A3B4E", "394A38" }

return function()
	local root = Instance.new("Model")
	root.Name = "Corridor"
	local x, y = Config.X, Config.Y
	local z1 = Config.StartZ
	local z0 = z1 - Config.SegmentLength * Config.Segments
	local random = Kit.random(707)
	local wall = Kit.style(Styles.Wall, { Color = Color3.fromRGB(92, 94, 80) })
	local ceiling = Kit.style(Styles.Ceiling, { Color = Color3.fromRGB(70, 70, 62) })

	Kit.box(root, "Floor", x - HALF_WIDTH, x + HALF_WIDTH, y - 1, y, z0 - 1, z1 + 1, Styles.SalesFloor)
	Kit.box(root, "Ceiling", x - HALF_WIDTH, x + HALF_WIDTH, y + HEIGHT, y + HEIGHT + 1, z0 - 1, z1 + 1, ceiling)
	Kit.box(root, "Wall", x - HALF_WIDTH - 1, x - HALF_WIDTH, y - 1, y + HEIGHT + 1, z0 - 1, z1 + 1, wall)
	Kit.box(root, "Wall", x + HALF_WIDTH, x + HALF_WIDTH + 1, y - 1, y + HEIGHT + 1, z0 - 1, z1 + 1, wall)
	Kit.box(root, "Wall", x - HALF_WIDTH, x + HALF_WIDTH, y, y + HEIGHT, z1, z1 + 1, wall)
	Kit.box(root, "Wall", x - HALF_WIDTH, x + HALF_WIDTH, y, y + HEIGHT, z0 - 1, z0, wall)

	for segment = 1, Config.Segments do
		local from = z1 - segment * Config.SegmentLength
		local to = from + Config.SegmentLength
		for _, side in { -1, 1 } do
			-- O balcão ocupa o último trecho.
			if segment == Config.Segments then
				continue
			end
			local edge = x + side * HALF_WIDTH
			local front = edge - side * SHELF_DEPTH
			local low, high = math.min(edge, front), math.max(edge, front)
			Kit.box(root, "ShelfBase", low, high, y, y + 0.5, from + 0.1, to - 0.1, Styles.DarkMetal)
			Kit.box(root, "ShelfEnd", low, high, y + 0.5, y + 8, from, from + 0.2, Styles.Green)
			for level = 0, 2 do
				local height = y + 0.5 + level * 2.5
				if level > 0 then
					Kit.box(root, "Board", low, high, height, height + 0.12, from + 0.2, to - 0.1, Styles.ShelfMetal)
				end
				-- Fileiras do mesmo produto, sem espaço entre as embalagens; às vezes falta um trecho.
				local depth = random(0.4, 0.9)
				local start = if random(0, 1) < 0.2 then from + random(2, 6) else from + 0.3
				local package = Kit.style(Styles.Cardboard, {
					Color = Color3.fromHex(PACKAGES[1 + math.floor(random(0, #PACKAGES - 0.01))]),
					CastShadow = false,
				})
				Kit.box(root, "Packages", low + (if side > 0 then depth else 0.2), high - (if side > 0 then 0.2 else depth), height + 0.12, height + random(1.2, 2), start, to - 0.2, package)
			end
			if segment % 3 == 0 then
				local tag = Kit.part(root, "NameTag", Vector3.new(2.6, 0.5, 0.06), CFrame.new(front - side * 0.04, y + 3.1, from + 5) * CFrame.Angles(0, math.rad(side * 90), 0), Styles.PriceStrip)
				Kit.label(tag, { Enum.NormalId.Front }, "", { TextSize = 16, Color = Styles.Black.Color })
			end
		end
		if segment % 4 == 2 then
			local sign = Kit.box(root, "Sign", x - 2.6, x + 2.6, y + 8.4, y + 10, from, from + 0.2, Styles.Green)
			Kit.label(sign, { Enum.NormalId.Front, Enum.NormalId.Back }, "7", { TextSize = 60 })
		end
		local lamp = Kit.part(root, "Lamp", Vector3.new(1.2, 0.15, 5), CFrame.new(x, y + HEIGHT - 0.08, from + Config.SegmentLength / 2), {
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(206, 214, 170),
			CanCollide = false,
			CastShadow = false,
		})
		local attachment = Instance.new("Attachment")
		attachment.CFrame = CFrame.new(0, -2.5, 0)
		attachment.Parent = lamp
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = lamp.Color, 17, 0.38
		light.Parent = attachment
	end

	-- O fundo: o balcão e o que se vem buscar, em duas versões (ver CorridorService).
	Kit.box(root, "Counter", x - 5, x + 5, y, y + 3, z0 + 3.4, z0 + 5.4, Styles.White)
	Kit.box(root, "CounterTop", x - 5.2, x + 5.2, y + 3, y + 3.2, z0 + 3.2, z0 + 5.6, Styles.Green)
	local book = Kit.model(root, "Book")
	Kit.box(book, "Cover", x - 0.8, x + 0.8, y + 3.2, y + 3.45, z0 + 4, z0 + 5.1, Kit.style(Styles.Black, { Color = Color3.fromRGB(62, 20, 18) }))
	Kit.box(book, "Pages", x - 0.74, x + 0.74, y + 3.45, y + 3.5, z0 + 4.06, z0 + 5.04, Styles.White)
	Kit.promptAnchor(book, Vector3.new(x, y + 3.9, z0 + 5), Vector3.new(0, 0, 1))
	Kit.markInteractable(book, "CorridorGoal", { Goal = "Book" })
	local switch = Kit.model(root, "Switch")
	Kit.box(switch, "Cabinet", x - 0.9, x + 0.9, y + 3.2, y + 5.4, z0 + 3.8, z0 + 4.5, Styles.DarkMetal)
	Kit.box(switch, "Lever", x - 0.16, x + 0.16, y + 4, y + 5, z0 + 4.5, z0 + 4.8, Kit.style(Styles.Black, { Color = Color3.fromRGB(150, 24, 18) }))
	Kit.promptAnchor(switch, Vector3.new(x, y + 4.4, z0 + 5.1), Vector3.new(0, 0, 1))
	Kit.markInteractable(switch, "CorridorGoal", { Goal = "Switch" })

	local exit = Kit.model(root, "Exit")
	Kit.box(exit, "Void", x - 2.6, x + 2.6, y, y + 8.6, z1 - 0.12, z1, Kit.style(Styles.Black, { Color = Color3.fromRGB(4, 4, 5), CastShadow = false }))
	for _, side in { -1, 1 } do
		Kit.box(exit, "Frame", x + side * 2.8 - 0.2, x + side * 2.8 + 0.2, y, y + 8.8, z1 - 0.3, z1, Styles.Rust)
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 60, 40), 14, 0.9
	glow.Parent = Kit.box(exit, "Sign", x - 1.2, x + 1.2, y + 8.9, y + 9.7, z1 - 0.3, z1 - 0.1, { Material = Enum.Material.Neon, Color = Color3.fromRGB(170, 30, 22), CanCollide = false, CastShadow = false })
	Kit.promptAnchor(exit, Vector3.new(x, y + 4, z1 - 0.8), Vector3.new(0, 0, -1))
	Kit.markInteractable(exit, "CorridorExit", {})
	return root
end
