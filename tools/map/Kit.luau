-- Peças básicas para montar o mapa fora do Studio. Medidas em studs; chão em Y = 0.
local roblox = require("@lune/roblox")
local Tags = require("../../src/shared/Configs/Tags")

local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local Enum, UDim2, Font = roblox.Enum, roblox.UDim2, roblox.Font
local Material = Enum.Material

local Kit = {}

Kit.roblox = roblox
Kit.WALL_HEIGHT = 14

Kit.Styles = {
	Wall = { Material = Material.Plaster, Color = Color3.fromRGB(222, 224, 214) },
	ServiceWall = { Material = Material.Concrete, Color = Color3.fromRGB(150, 153, 148) },
	SalesFloor = { Material = Material.CeramicTiles, Color = Color3.fromRGB(205, 207, 198), Reflectance = 0.04 },
	ServiceFloor = { Material = Material.Concrete, Color = Color3.fromRGB(122, 124, 120) },
	ColdFloor = { Material = Material.DiamondPlate, Color = Color3.fromRGB(150, 160, 166) },
	BathroomFloor = { Material = Material.CeramicTiles, Color = Color3.fromRGB(150, 172, 168) },
	Ceiling = { Material = Material.Plaster, Color = Color3.fromRGB(200, 202, 196) },
	Green = { Material = Material.SmoothPlastic, Color = Color3.fromRGB(46, 125, 72) },
	ShelfMetal = { Material = Material.Metal, Color = Color3.fromRGB(214, 216, 210) },
	DarkMetal = { Material = Material.Metal, Color = Color3.fromRGB(62, 66, 66) },
	Steel = { Material = Material.Metal, Color = Color3.fromRGB(168, 174, 176) },
	Black = { Material = Material.SmoothPlastic, Color = Color3.fromRGB(28, 30, 30) },
	White = { Material = Material.SmoothPlastic, Color = Color3.fromRGB(236, 238, 234) },
	PriceStrip = { Material = Material.SmoothPlastic, Color = Color3.fromRGB(244, 222, 120) },
	-- Não usa Material.Glass: ele esconde textos e outras transparências que estejam atrás.
	Glass = {
		Material = Material.SmoothPlastic,
		Color = Color3.fromRGB(190, 214, 210),
		Transparency = 0.84,
		Reflectance = 0.08,
		CastShadow = false,
	},
	Wood = { Material = Material.WoodPlanks, Color = Color3.fromRGB(134, 100, 68) },
	Cardboard = { Material = Material.Cardboard, Color = Color3.fromRGB(176, 136, 92) },
	Screen = { Material = Material.Neon, Color = Color3.fromRGB(70, 104, 110) },
	Rust = { Material = Material.CorrodedMetal, Color = Color3.fromRGB(112, 92, 80) },
	Asphalt = { Material = Material.Asphalt, Color = Color3.fromRGB(62, 64, 66) },
	Sidewalk = { Material = Material.Concrete, Color = Color3.fromRGB(128, 130, 128) },
	Grass = { Material = Material.Grass, Color = Color3.fromRGB(50, 62, 44) },
	Invisible = { Material = Material.SmoothPlastic, Transparency = 1, CastShadow = false, CanQuery = false },
}

function Kit.style(base, overrides)
	local result = table.clone(base)
	for key, value in overrides do
		result[key] = value
	end
	return result
end

function Kit.model(parent, name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Kit.folder(parent, name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

-- Peça definida por tamanho e CFrame.
function Kit.part(parent, name, size, cframe, style, className)
	local part = Instance.new(className or "Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	-- Sombras de peças pequenas custam caro e quase não aparecem.
	part.CastShadow = math.max(size.X, size.Y, size.Z) >= 3
	for key, value in style do
		part[key] = value
	end
	part.Parent = parent
	return part
end

-- Peça definida pelos limites em cada eixo: a forma mais direta de alinhar a planta.
function Kit.box(parent, name, x0, x1, y0, y1, z0, z1, style)
	assert(x1 > x0 and y1 > y0 and z1 > z0, `Limites invertidos em {name}`)
	return Kit.part(
		parent,
		name,
		Vector3.new(x1 - x0, y1 - y0, z1 - z0),
		CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		style
	)
end

--[[
	Parede de 1 stud ao longo de um eixo, com vãos.
	axis "X": corre em X, com Z = line.  axis "Z": corre em Z, com X = line.
	openings: { { At, Width, Top, Sill?, Glass? } }, em ordem crescente de At.
]]
function Kit.wall(parent, name, axis, line, from, to, style, openings)
	local model = Kit.model(parent, name)
	local function segment(a, b, y0, y1, segmentStyle, thickness)
		if b - a <= 0 or y1 - y0 <= 0 then
			return
		end
		local half = (thickness or 1) / 2
		if axis == "X" then
			Kit.box(model, "Wall", a, b, y0, y1, line - half, line + half, segmentStyle)
		else
			Kit.box(model, "Wall", line - half, line + half, y0, y1, a, b, segmentStyle)
		end
	end

	local cursor = from
	for _, opening in openings or {} do
		local a, b = opening.At - opening.Width / 2, opening.At + opening.Width / 2
		assert(a >= cursor and b <= to, `Vão fora da parede {name}`)
		segment(cursor, a, 0, Kit.WALL_HEIGHT, style)
		segment(a, b, opening.Top, Kit.WALL_HEIGHT, style)
		segment(a, b, 0, opening.Sill or 0, style)
		if opening.Glass then
			segment(a, b, opening.Sill, opening.Top, Kit.Styles.Glass, 0.2)
		end
		cursor = b
	end
	segment(cursor, to, 0, Kit.WALL_HEIGHT, style)
	return model
end

-- Texto em uma ou mais faces de uma peça.
function Kit.label(part, faces, text, options)
	for _, face in faces do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Label"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = options.LightInfluence or 1
		gui.Brightness = options.Brightness or 1
		gui.MaxDistance = options.MaxDistance or 120
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
		label.TextColor3 = options.Color or Color3.fromRGB(244, 246, 240)
		label.TextSize = options.TextSize
		label.TextWrapped = true
		label.Text = text
		label.Parent = gui
		gui.Parent = part
	end
end

-- Luminária controlada pelo LightService através do atributo Zone.
function Kit.fixture(parent, zone, size, cframe, color, light)
	local part = Kit.part(parent, "LightFixture", size, cframe, {
		Material = Material.Neon,
		Color = color,
		CastShadow = false,
		CanCollide = false,
	})
	part:SetAttribute("Zone", zone)
	part:AddTag(Tags.LightFixture)
	local source = Instance.new(light.Class)
	source.Range = light.Range
	source.Brightness = light.Brightness
	source.Color = color
	source.Shadows = light.Shadows == true
	if light.Class == "PointLight" then
		-- Abaixo da luminária, para a luz alcançar também o teto.
		local attachment = Instance.new("Attachment")
		attachment.Name = "LightPoint"
		attachment.CFrame = CFrame.new(0, -3, 0)
		attachment.Parent = part
		source.Parent = attachment
	else
		source.Face = Enum.NormalId.Bottom
		source.Angle = light.Angle
		source.Parent = part
	end
	return part
end

function Kit.ceilingLight(parent, zone, x, z, options)
	options = options or {}
	return Kit.fixture(
		parent,
		zone,
		Vector3.new(options.SizeX or 2, 0.2, options.SizeZ or 8),
		CFrame.new(x, Kit.WALL_HEIGHT - 0.1, z),
		options.Color or Color3.fromRGB(248, 250, 240),
		-- PointLight também ilumina teto e superfícies verticais, que a SurfaceLight deixa pretos.
		{ Class = "PointLight", Range = options.Range or 24, Brightness = options.Brightness or 0.5 }
	)
end

function Kit.markInteractable(instance, interactionType, attributes)
	instance:AddTag(Tags.Interactable)
	instance:SetAttribute("InteractionType", interactionType)
	for key, value in attributes do
		instance:SetAttribute(key, value)
	end
end

--[[
	Ponto invisível de interação, à frente do objeto e virado para quem interage.
	O servidor também usa a direção dele para saber onde um cliente deve parar.
]]
function Kit.promptAnchor(parent, position, normal)
	local style = Kit.style(Kit.Styles.Invisible, { CanCollide = false })
	return Kit.part(parent, "PromptAnchor", Vector3.new(0.5, 0.5, 0.5), CFrame.lookAt(position, position + normal), style)
end

-- Ponto invisível no chão, usado como referência de posição.
function Kit.marker(parent, name, x, z)
	local style = Kit.style(Kit.Styles.Invisible, { CanCollide = false })
	return Kit.part(parent, name, Vector3.new(1, 0.2, 1), CFrame.new(x, 0.1, z), style)
end

-- normal: direção para onde o interruptor aponta, por exemplo Vector3.new(0, 0, -1).
function Kit.lightSwitch(parent, zone, position, normal)
	local switch = Kit.part(
		parent,
		`Switch_{zone}`,
		Vector3.new(0.5, 0.8, 0.14),
		CFrame.lookAt(position, position + normal),
		Kit.Styles.White
	)
	Kit.part(switch, "Toggle", Vector3.new(0.18, 0.34, 0.1), switch.CFrame * CFrame.new(0, 0, -0.1), Kit.Styles.Black)
	Kit.markInteractable(switch, "LightSwitch", { Zone = zone })
	return switch
end

function Kit.document(part, documentId, labelKey)
	Kit.markInteractable(part, "Document", { DocumentId = documentId, LabelKey = labelKey })
end

--[[
	Porta de giro para um vão criado por Kit.wall.
	options: Name, Axis, Line, At, Width, Swing (+1/-1: lado para onde abre),
	         LabelKey, Double?, Glass?, Locked?, Style?
]]
function Kit.door(parent, options)
	local height = 8.9
	local door = Kit.model(parent, options.Name)
	door.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	door:AddTag(Tags.Door)

	local isX = options.Axis == "X"
	-- Converte (ao longo da parede, altura, através da parede) para o mundo.
	local function place(along, y, across)
		return if isX
			then CFrame.new(along, y, options.Line + across)
			else CFrame.new(options.Line + across, y, along)
	end
	local function sized(along, y, across)
		return if isX then Vector3.new(along, y, across) else Vector3.new(across, y, along)
	end
	local ghost = Kit.style(Kit.Styles.Invisible, { CanCollide = false })

	local function leaf(hingeAt, direction, width)
		local model = Kit.model(door, "Leaf")
		model:SetAttribute("OpenAngle", 90 * options.Swing * direction * (if isX then -1 else 1))
		model.PrimaryPart = Kit.part(model, "Hinge", Vector3.new(0.2, 0.2, 0.2), place(hingeAt, height / 2, 0), ghost)

		local center = hingeAt + direction * width / 2
		local style = options.Style or Kit.Styles.Steel
		if options.Glass then
			local frame = 0.35
			local inner = width - 2 * frame
			Kit.part(model, "Glass", sized(inner, height - 2 * frame, 0.12), place(center, height / 2, 0), Kit.Styles.Glass)
			for _, side in { -1, 1 } do
				local stile = place(center + side * (width - frame) / 2, height / 2, 0)
				local rail = place(center, height / 2 + side * (height - frame) / 2, 0)
				Kit.part(model, "Stile", sized(frame, height, 0.3), stile, style)
				Kit.part(model, "Rail", sized(inner, frame, 0.3), rail, style)
			end
		else
			Kit.part(model, "Panel", sized(width - 0.1, height, 0.3), place(center, height / 2, 0), style)
		end
		for _, side in { -1, 1 } do
			local handle = place(hingeAt + direction * (width - 0.65), 4.2, side * 0.28)
			Kit.part(model, "Handle", sized(0.16, 1.1, 0.2), handle, Kit.Styles.DarkMetal)
		end
		if not options.Locked then
			-- Para o cálculo de rotas, porta destrancada é passagem mesmo fechada.
			for _, part in model:GetChildren() do
				local modifier = Instance.new("PathfindingModifier")
				modifier.PassThrough = true
				modifier.Parent = part
			end
		end
	end

	local low, high = options.At - options.Width / 2, options.At + options.Width / 2
	if options.Double then
		leaf(low, 1, options.Width / 2)
		leaf(high, -1, options.Width / 2)
	else
		leaf(low, 1, options.Width)
	end

	Kit.part(door, "PromptAnchor", Vector3.new(0.5, 0.5, 0.5), place(options.At, 4.2, 0), ghost)
	Kit.markInteractable(door, "Door", { LabelKey = options.LabelKey, Open = false, Locked = options.Locked == true })
	return door
end

-- Números pseudoaleatórios com semente fixa: o mesmo mapa em toda geração.
function Kit.random(seed)
	local state = seed
	return function(low, high)
		state = (state * 16807) % 2147483647
		return low + (high - low) * (state / 2147483647)
	end
end

return Kit
