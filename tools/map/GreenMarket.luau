--[[
	Planta do Green Market: loja de conveniência com posto. Frente da loja em Z = 0; o
	interior segue para -Z.

	  Z    0 a  -34   área de vendas (X -32 a 18) | segurança, banheiros e sala lacrada (X 18 a 32)
	  Z  -34 a  -42   corredor técnico
	  Z  -42 a  -70   depósito | câmara fria | funcionários | escritório
	                  o depósito é maior: X de STORAGE_X a 2 e Z até STORAGE_Z
	  Z    0 a  +85   calçada, posto (X -7 a 42) e vagas (X -58 a -22)
	  X  -46 a  -32   pátio lateral, com o quadro de energia
]]
local Kit = require("./Kit")
local Props = require("./Props")
local Decor = require("./Decor")
local Wear = require("./Wear")
local Tags = require("../../src/shared/Configs/Tags")

local roblox = Kit.roblox
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame
local Color3, Enum = roblox.Color3, roblox.Enum
local Styles = Kit.Styles

local HALF_TURN = CFrame.Angles(0, math.rad(180), 0)
local TOWARD_LEFT = CFrame.Angles(0, math.rad(90), 0) -- de frente para -X

-- Vagas e bombas: X de cada uma. Os carros param de frente para a loja (ver CarPath).
local PARKING, PARKING_Z = { -52, -40, -28 }, 46
local PUMPS, PUMP_Z = { 4, 20, 36 }, 32
local ISLAND_OFFSET = -8.6 -- a bomba fica do lado do motorista
local LANE_Z0, LANE_Z1 = 64, 76
-- Paredes da esquerda e do fundo do depósito, que passa do resto do prédio.
local STORAGE_X, STORAGE_Z = -38, -76

local function buildStructure(root)
	local walls = Kit.folder(root, "Walls")
	local function window(at, width)
		return { At = at, Width = width, Sill = 2, Top = 10, Glass = true }
	end
	local function doorway(at, width)
		return { At = at, Width = width, Top = 9 }
	end
	Kit.wall(walls, "Front", "X", 0, -32, 32, Styles.Wall, {
		window(-26.5, 8),
		doorway(-13, 10),
		window(0, 11),
		window(12.5, 8),
	})
	Kit.wall(walls, "SalesBack", "X", -34, -32, 32, Styles.Wall, { doorway(-13, 8) })
	Kit.wall(walls, "RoomsFront", "X", -42, -32, 32, Styles.ServiceWall, {
		doorway(-23.5, 6),
		doorway(7, 5),
		doorway(17, 5),
		doorway(27, 5),
	})
	Kit.wall(walls, "Back", "X", -70, 2, 32, Styles.ServiceWall)
	Kit.wall(walls, "StorageBack", "X", STORAGE_Z, STORAGE_X, 2, Styles.ServiceWall, { { At = -3, Width = 8, Top = 10 } })
	Kit.wall(walls, "StorageLeft", "Z", STORAGE_X, STORAGE_Z, -42, Styles.ServiceWall)
	Kit.wall(walls, "StorageFront", "X", -42, STORAGE_X, -32, Styles.ServiceWall)
	Kit.wall(walls, "Left", "Z", -32, -42, 0, Styles.Wall)
	Kit.wall(walls, "Right", "Z", 32, -70, 0, Styles.Wall)
	Kit.wall(walls, "SideRooms", "Z", 18, -34, 0, Styles.Wall, {
		doorway(-30, 5),
		doorway(-21.75, 5),
		doorway(-13.25, 5),
		doorway(-4.5, 5),
	})
	for _, z in { -9, -17.5, -26 } do
		Kit.wall(walls, "Partition", "X", z, 18, 32, Styles.Wall)
	end
	for _, x in { 2, 12, 22 } do
		Kit.wall(walls, "Partition", "Z", x, if x == 2 then STORAGE_Z else -70, -42, Styles.ServiceWall)
	end

	-- Faixa da marca ao redor da área de vendas.
	Kit.box(walls, "Band", -31.5, 17.5, 11, 12.2, -33.5, -33.4, Styles.Green)
	Kit.box(walls, "Band", -31.5, -31.4, 11, 12.2, -33.4, -0.5, Styles.Green)
	Kit.box(walls, "Band", 17.4, 17.5, 11, 12.2, -33.4, -0.5, Styles.Green)

	local floors = Kit.folder(root, "Floors")
	Kit.box(floors, "Sales", -32, 18, -1, 0, -34, 0, Styles.SalesFloor)
	Kit.box(floors, "Security", 18, 32, -1, 0, -9, 0, Styles.ServiceFloor)
	Kit.box(floors, "Bathrooms", 18, 32, -1, 0, -26, -9, Styles.BathroomFloor)
	Kit.box(floors, "Sealed", 18, 32, -1, 0, -34, -26, Styles.ServiceFloor)
	Kit.box(floors, "Corridor", -32, 32, -1, 0, -42, -34, Styles.ServiceFloor)
	Kit.box(floors, "Storage", STORAGE_X, 2, -1, 0, STORAGE_Z, -42, Styles.ServiceFloor)
	Kit.box(floors, "ColdRoom", 2, 12, -1, 0, -70, -42, Styles.ColdFloor)
	Kit.box(floors, "StaffAndOffice", 12, 32, -1, 0, -70, -42, Styles.SalesFloor)
	Kit.box(root, "Roof", -32.5, 32.5, Kit.WALL_HEIGHT, Kit.WALL_HEIGHT + 1, -70.5, 0.5, Styles.Ceiling)
	Kit.box(root, "Roof", STORAGE_X - 0.5, -32.5, Kit.WALL_HEIGHT, Kit.WALL_HEIGHT + 1, STORAGE_Z - 0.5, -41.5, Styles.Ceiling)
	Kit.box(root, "Roof", -32.5, 2.5, Kit.WALL_HEIGHT, Kit.WALL_HEIGHT + 1, STORAGE_Z - 0.5, -70.5, Styles.Ceiling)
end

local function buildDoors(root)
	local doors = Kit.folder(root, "Doors")
	for _, options in
		{
			{ Name = "Entrance", LabelKey = "object.entrance", Line = 0, At = -13, Width = 10, Double = true, Glass = true, Style = Styles.Green },
			{ Name = "StaffAccess", LabelKey = "object.staffDoor", Line = -34, At = -13, Width = 8, Double = true },
			{ Name = "Storage", LabelKey = "object.storage", Line = -42, At = -23.5, Width = 6, Double = true },
			{ Name = "ColdRoom", LabelKey = "object.coldRoom", Line = -42, At = 7, Width = 5, Style = Styles.White },
			{ Name = "StaffRoom", LabelKey = "object.staffRoom", Line = -42, At = 17, Width = 5, Style = Styles.Green },
			{ Name = "Office", LabelKey = "object.office", Line = -42, At = 27, Width = 5, Style = Styles.Wood },
		}
	do
		options.Axis, options.Swing = "X", -1
		local door = Kit.door(doors, options)
		if options.Name == "Entrance" then
			door:AddTag(Tags.CustomerEntrance)
		end
	end
	for _, options in
		{
			{ Name = "Security", LabelKey = "object.security", At = -4.5, Style = Styles.DarkMetal },
			{ Name = "BathroomA", LabelKey = "object.bathroomA", At = -13.25, Style = Styles.Green },
			{ Name = "BathroomB", LabelKey = "object.bathroomB", At = -21.75, Style = Styles.Green },
			{ Name = "Sealed", LabelKey = "object.sealedDoor", At = -30, Style = Styles.Rust, Locked = true },
		}
	do
		options.Axis, options.Swing, options.Line, options.Width = "Z", 1, 18, 5
		Kit.door(doors, options)
	end
end

local function buildLights(root)
	local lights = Kit.folder(root, "Lights")
	for column, x in { -24.25, -13, -1.75, 11 } do
		for row, z in { -6, -17.5, -28.5 } do
			if column == 1 and row == 2 then
				-- Queimada há anos, pendurada por um lado.
				local dead = Kit.style(Styles.White, { Color = Color3.fromRGB(104, 102, 92), CanCollide = false })
				Kit.part(lights, "DeadLight", Vector3.new(2, 0.2, 6), CFrame.new(x, 13, z) * CFrame.Angles(math.rad(13), 0, math.rad(6)), dead)
				continue
			end
			local light = Kit.ceilingLight(lights, "Sales", x, z, { SizeZ = 6, Brightness = 0.4, Range = 23 })
			if (column + row) % 3 == 0 then
				light:SetAttribute("Faulty", true)
			end
		end
	end
	for _, x in { -22, 0, 22 } do
		Kit.ceilingLight(lights, "Corridor", x, -39.5, { SizeX = 6, SizeZ = 1, Range = 20, Brightness = 0.45 })
	end
	-- Ao longo dos dois corredores de pilhas, e na doca.
	for _, at in { { -29.85, -54 }, { -29.85, -67 }, { -14.55, -54 }, { -14.55, -67 }, { -3, -59 } } do
		Kit.ceilingLight(lights, "Storage", at[1], at[2], { SizeX = 1, SizeZ = 6, Range = 22, Brightness = 0.55 })
	end
	Kit.ceilingLight(lights, "ColdRoom", 7, -56, { Color = Color3.fromRGB(206, 230, 244), Brightness = 0.5 })
	Kit.ceilingLight(lights, "StaffRoom", 17, -56, { SizeZ = 5 })
	Kit.ceilingLight(lights, "Office", 27, -56, { SizeZ = 5, Color = Color3.fromRGB(255, 232, 196) })
	Kit.ceilingLight(lights, "Security", 25, -4.5, { SizeZ = 3, Range = 16, Brightness = 0.3 })
	Kit.ceilingLight(lights, "BathroomA", 25, -13.25, { SizeZ = 3, Range = 16 })
	Kit.ceilingLight(lights, "BathroomB", 25, -21.75, { SizeZ = 3, Range = 16 })

	-- Só acendem sem energia (ver LightService).
	for _, at in { { -13, 10.6, -1 }, { -13, 10.6, -32.9 }, { 17, 10.6, -17 }, { -23.5, 10.6, -41 }, { 20, 10.6, -41 }, { -23.5, 10.6, -43 } } do
		Kit.fixture(
			lights,
			"Emergency",
			Vector3.new(1.4, 0.5, 0.5),
			CFrame.new(at[1], at[2], at[3]),
			Color3.fromRGB(255, 44, 30),
			{ Class = "PointLight", Range = 26, Brightness = 0.9 }
		)
	end

	-- Os interruptores ficam do lado de dentro, ao lado da porta de cada área.
	local switches = Kit.folder(root, "Switches")
	local height = 4.6
	local towardBack, towardRight = Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
	Kit.lightSwitch(switches, "Sales", Vector3.new(-18.4, height, -34.57), towardBack)
	Kit.lightSwitch(switches, "Corridor", Vector3.new(-7.6, height, -34.57), towardBack)
	Kit.lightSwitch(switches, "Storage", Vector3.new(-19.6, height, -42.57), towardBack)
	Kit.lightSwitch(switches, "ColdRoom", Vector3.new(10.6, height, -42.57), towardBack)
	Kit.lightSwitch(switches, "StaffRoom", Vector3.new(20.6, height, -42.57), towardBack)
	Kit.lightSwitch(switches, "Office", Vector3.new(30.6, height, -42.57), towardBack)
	Kit.lightSwitch(switches, "Security", Vector3.new(18.57, height, -1.2), towardRight)
	Kit.lightSwitch(switches, "BathroomA", Vector3.new(18.57, height, -16.4), towardRight)
	Kit.lightSwitch(switches, "BathroomB", Vector3.new(18.57, height, -25), towardRight)
end

local function buildSales(root)
	local sales = Kit.folder(root, "Sales")
	local z0, z1 = -28, -12
	-- Corredor 1: entre as geladeiras e a gôndola A. 2: entre A e B. 3: entre B e C.
	Props.coolers(sales, "Milk", -31.4, -29, 2, 4.5)
	Props.coolers(sales, "Cheese", -31.4, -20, 2, 4.5)
	Props.gondola(sales, "Gondola_A", -18.5, z0, z1, { "Soda", "Water" }, { "Cereal", "Rice", "Cookies" })
	Props.gondola(sales, "Gondola_B", -7.5, z0, z1, { "CannedCorn", "Sardines", "Bread" }, { "Detergent", "LaundrySoap" })
	Props.gondola(sales, "Gondola_C", 2.5, z0, z1, { "ToiletPaper", "Shampoo", "PetFood" }, { "Coffee", "Batteries", "Candles" })
	Props.gauge(sales, "object.gaugeFridge", Vector3.new(1, 5, -33.5), Vector3.new(0, 0, 1))
	for index, aisle in { { "Frios e bebidas", -24.25 }, { "Mercearia", -13 }, { "Limpeza e higiene", -1.75 } } do
		local x = aisle[2]
		local sign = Kit.box(sales, "AisleSign", x - 3.4, x + 3.4, 9.4, 11.2, -12.1, -11.9, Styles.Green)
		sign:AddTag(Tags.AisleSign)
		Kit.label(sign, { Enum.NormalId.Front, Enum.NormalId.Back }, `{index}  {aisle[1]}`, { TextSize = 30 })
		for _, offset in { -2.8, 2.7 } do
			Kit.box(sales, "Rod", x + offset, x + offset + 0.1, 11.2, Kit.WALL_HEIGHT, -12.05, -11.95, Styles.DarkMetal)
		end
	end
	for number, z in { -12, -27 } do
		Props.checkout(sales, number, 10.6, z, z + 9)
		Decor.candyRack(sales, 9.2, z + 3)
	end

	Kit.box(sales, "Mat", -17, -9, 0, 0.06, -7, -1, Styles.Black)
	for index = 0, 2 do
		local cart = Props.cart(sales, CFrame.new(-26.5 + index * 2.4, 0, -4))
		cart:AddTag(Tags.Cart)
	end

	-- Na parede de fora, ao lado da porta.
	local notice = Kit.box(sales, "Notice", -21.6, -18.9, 3.4, 7, 0.5, 0.65, Styles.White)
	Kit.label(notice, { Enum.NormalId.Back }, "ABERTO\n24 HORAS", { TextSize = 24, Color = Styles.Green.Color })
	Kit.document(notice, "EntranceNotice", "object.notice")

	local staffSign = Kit.box(sales, "StaffSign", -17, -9, 9.3, 10.5, -33.4, -33.2, Styles.White)
	Kit.label(staffSign, { Enum.NormalId.Back }, "Somente funcionários", { TextSize = 30, Color = Styles.Black.Color })
end

local function buildSideRooms(root)
	local security = Kit.folder(root, "Security")
	local console = Props.table(security, "Console", 21.5, 31, -8.4, -6.2, Styles.DarkMetal)
	Kit.box(console, "Keyboard", 23.2, 24.8, 3, 3.1, -7.1, -6.5, Styles.Black)
	Kit.promptAnchor(console, Vector3.new(24, 3.8, -6.4), Vector3.new(0, 0, 1))
	Kit.markInteractable(console, "CameraConsole", {})
	local log = Kit.box(security, "CameraLog", 28.2, 29.5, 3, 3.05, -7.4, -6.5, Styles.White)
	Kit.document(log, "CameraLog", "object.paper")
	for column = 0, 2 do
		for row = 0, 1 do
			local monitor = Props.monitor(security, CFrame.new(23 + column * 3.2, 4.1 + row * 2.2, -8.1), 3, 2)
			monitor:FindFirstChild("Screen"):AddTag(Tags.SecurityScreen)
		end
	end
	Props.chair(security, CFrame.new(26.2, 0, -4.2))

	for name, z0 in { BathroomA = -17.5, BathroomB = -26 } do
		local bathroom = Kit.folder(root, name)
		Kit.box(bathroom, "StallWall", 26.4, 26.6, 0.8, 7.5, z0 + 0.5, z0 + 4.6, Styles.Green)
		Kit.box(bathroom, "ToiletBase", 28.4, 30, 0, 1.6, z0 + 1.4, z0 + 3.5, Styles.White)
		Kit.box(bathroom, "ToiletTank", 28.2, 30.2, 1.6, 3.4, z0 + 0.6, z0 + 1.4, Styles.White)
		Kit.box(bathroom, "Counter", 29.2, 31.4, 2.6, 2.9, z0 + 5, z0 + 8, Styles.White)
		Kit.box(bathroom, "Cabinet", 29.6, 31.4, 0, 2.6, z0 + 5.2, z0 + 7.8, Styles.DarkMetal)
		local mirror = Kit.style(Styles.Steel, { Reflectance = 0.55 })
		Kit.box(bathroom, "Mirror", 31.3, 31.45, 3.8, 7.4, z0 + 5.2, z0 + 7.8, mirror)
	end

	-- A sala lacrada: uma cadeira virada para a porta e, nas paredes, quem já passou por aqui. O
	-- quadro Roster recebe os nomes de quem está jogando (ver InvestigationService).
	local sealed = Kit.folder(root, "Sealed")
	Props.chair(sealed, CFrame.new(25, 0, -30) * TOWARD_LEFT)
	Props.table(sealed, "Desk", 28.8, 31.3, -32.6, -27.6)
	Kit.document(Kit.box(sealed, "NetworkLetter", 29, 29.9, 3, 3.05, -29.4, -28.2, Styles.White), "NetworkLetter", "object.letter")
	Kit.document(Kit.box(sealed, "CorridorSeven", 29, 29.9, 3, 3.05, -32, -30.8, Styles.White), "CorridorSeven", "object.paper")
	Decor.bareBulb(sealed, 26, -30, 10)
	local roster = Kit.box(sealed, "Roster", 21.5, 27, 3.2, 8.2, -33.5, -33.42, Styles.White)
	Kit.label(roster, { Enum.NormalId.Back }, "", { TextSize = 24, Color = Color3.fromRGB(60, 18, 16) })
	local count = Kit.part(sealed, "Count", Vector3.new(9, 3, 0.03), CFrame.new(25, 11, -26.54), Kit.style(Styles.Invisible, { CanCollide = false }))
	Kit.label(count, { Enum.NormalId.Front }, "CONTE DE NOVO", { TextSize = 50, Color = Color3.fromRGB(92, 16, 14) })
	Props.keypad(sealed, 17.5, 4.6, -26.4)
	-- A passagem para o corredor 7: só aparece nas noites dele (ver CorridorService).
	local passage = Kit.model(sealed, "Passage")
	local hidden = { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }
	Kit.box(passage, "Void", 20.8, 25.2, 0, 8.4, -26.6, -26.5, Kit.style(Styles.Black, hidden)).Color = Color3.fromRGB(3, 3, 4)
	for _, x in { 20.5, 25.2 } do
		Kit.box(passage, "Frame", x, x + 0.3, 0, 8.7, -26.8, -26.5, Kit.style(Styles.Rust, hidden))
	end
	Kit.box(passage, "Frame", 20.8, 25.2, 8.4, 8.7, -26.8, -26.5, Kit.style(Styles.Rust, hidden))
	Kit.promptAnchor(passage, Vector3.new(23, 4, -27.3), Vector3.new(0, 0, -1))
	Kit.markInteractable(passage, "Passage", {})
end

-- Documentos da história que não pertencem a nenhum móvel (ver Configs/Documents), pontos onde os
-- papéis da senha podem estar, e de onde as câmeras filmam.
local function buildInvestigation(root)
	local folder = Kit.folder(root, "Investigation")
	local function paper(documentId, labelKey, ...)
		Kit.document(Kit.box(folder, documentId, ...), documentId, labelKey)
	end
	local old = Kit.style(Styles.White, { Color = Color3.fromRGB(206, 198, 172) })
	paper("CashierNote", "object.paper", 12, 12.05, 1.5, 2.6, -8.6, -7.7, old) -- sob o balcão do caixa 1
	paper("LockerLetter", "object.letter", 17.3, 18.2, 3.2, 4.4, -67.6, -67.54, old)
	paper("DeliverySlip", "object.paper", 1.44, 1.5, 4, 5.2, -71.6, -70.7, old)
	paper("MaintenanceReport", "object.paper", -32.58, -32.5, 4, 5.2, -19.4, -18.5, old)
	paper("ManagerDiary", "object.paper", 29.2, 30.1, 3, 3.05, -61.4, -60.2, old)

	for index, at in
		{
			{ 13.6, 3.03, -59.8 }, { 23.3, 0.03, -57.4 }, { 30.2, 2.93, -12 }, { 27.5, 0.03, -21 }, { 10.6, 0.03, -55 },
			{ -4.3, 0.03, -64.6 }, { 30, 0.03, -40.4 }, { -4.4, 0.03, -2 }, { 9, 0.03, -32.4 }, { 30.6, 0.03, -1.6 },
		}
	do
		local spot = Kit.marker(folder, `Scrap_{index}`, at[1], at[3])
		spot.CFrame = CFrame.new(at[1], at[2], at[3])
		spot:AddTag(Tags.ScrapSpot)
	end

	-- Quinze studs à frente de cada câmera o chão precisa estar livre (ver Horror/CameraFeed).
	for order, camera in
		{
			{ "Sales", Vector3.new(-30.6, 11.6, -2), Vector3.new(-10, 0, -14) },
			{ "Checkouts", Vector3.new(16.6, 11.6, -2), Vector3.new(2, 0, -18) },
			{ "Corridor", Vector3.new(-31, 11.2, -39.5), Vector3.new(-12, 0, -39.5) },
			{ "Storage", Vector3.new(0.8, 11.6, -46), Vector3.new(-22, 0, -48) },
			{ "Station", Vector3.new(6, 11, 1.6), Vector3.new(12, 0, 36) },
			{ "Yard", Vector3.new(-33.2, 10, -2), Vector3.new(-40, 0, -24) },
		}
	do
		local spot = Kit.marker(folder, camera[1], 0, 0)
		spot.CFrame = CFrame.lookAt(camera[2], camera[3])
		spot:AddTag(Tags.CameraSpot)
		spot:SetAttribute("Order", order)
	end
end

-- Baú do caminhão encostado na doca. Só se vê com a porta aberta, e ninguém entra.
local function buildTruck(parent, random)
	local truck = Kit.model(parent, "Truck")
	local back = STORAGE_Z
	local metal = Kit.style(Styles.DarkMetal, { Color = Color3.fromRGB(44, 46, 46) })
	Kit.box(truck, "Floor", -7.1, 1.1, -0.4, 0, back - 15, back - 0.5, Styles.Wood)
	Kit.box(truck, "Roof", -7.1, 1.1, 10, 10.4, back - 15, back - 0.5, metal)
	Kit.box(truck, "Side", -7.5, -7.1, -0.4, 10.4, back - 15, back - 0.5, metal)
	Kit.box(truck, "Side", 1.1, 1.5, -0.4, 10.4, back - 15, back - 0.5, metal)
	Kit.box(truck, "End", -7.5, 1.5, -0.4, 10.4, back - 15.4, back - 15, metal)
	Kit.box(truck, "Barrier", -7.1, 1.1, 0, 10, back - 0.6, back - 0.4, Styles.Invisible)
	Props.boxes(truck, random, -6.9, -4.6, 0, back - 5, back - 2, nil)
	Props.boxes(truck, random, -6.9, -4.4, 0, back - 13, back - 9.5, nil)
	Props.boxes(truck, random, -1.4, 1, 0, back - 6, back - 3, nil)
end

local function buildBackRooms(root)
	local random = Kit.random(2209)

	local storage = Kit.folder(root, "Storage")
	-- Uma pilha por produto, na ordem dos corredores da loja. São dois corredores largos e retos, com
	-- pilhas dos dois lados: o da porta tem comida e bebida; o da devolução, o resto. As duas pontas são
	-- abertas, para dar a volta na ilha do meio.
	local pitch = 4.2
	for _, line in
		{
			{ X = -36, Side = 1, Z = -52, Products = { "Milk", "Cheese", "Soda", "Water", "Cereal" } },
			{ X = -23.65, Side = -1, Z = -52, Products = { "Rice", "Cookies", "CannedCorn", "Sardines", "Bread" } },
			{ X = -20.75, Side = 1, Z = -52, Products = { "Detergent", "LaundrySoap", "ToiletPaper", "Shampoo", "PetFood" } },
			{ X = -8.4, Side = -1, Z = -56.2, Products = { "Coffee", "Batteries", "Candles" } },
		}
	do
		for index, productId in line.Products do
			Props.stockCrate(storage, productId, line.X, line.Z - (index - 1) * pitch, line.Side)
		end
	end
	-- Divide a ilha, para não se ver de um corredor as placas do outro.
	Kit.box(storage, "Divider", -22.25, -22.15, 0, 5.7, -70.6, -50.2, Styles.DarkMetal)
	for _, lane in { { -29.85, "FRIOS, BEBIDAS\nE MERCEARIA" }, { -14.55, "LIMPEZA, HIGIENE\nE OUTROS" } } do
		local x = lane[1]
		local sign = Kit.box(storage, "LaneSign", x - 3, x + 3, 8.2, 10, -50.3, -50.1, Styles.Green)
		Kit.label(sign, { Enum.NormalId.Front, Enum.NormalId.Back }, lane[2], { TextSize = 26 })
		for _, offset in { -2.6, 2.5 } do
			Kit.box(storage, "Rod", x + offset, x + offset + 0.1, 10, Kit.WALL_HEIGHT, -50.25, -50.15, Styles.DarkMetal)
		end
	end
	Props.terminal(storage, -3.6, -42.5)
	Props.returnPoint(storage, -14, -42.5)
	local dock = Kit.box(storage, "DockDoor", -7, 1, 0, 10, STORAGE_Z + 0.5, STORAGE_Z + 0.8, Styles.Steel)
	dock:AddTag(Tags.DockDoor)
	Kit.label(dock, { Enum.NormalId.Back }, "DOCA", { TextSize = 60, Color = Styles.DarkMetal.Color })
	buildTruck(storage, random)
	Props.gauge(storage, "object.gaugeDock", Vector3.new(1.5, 4.8, -61), Vector3.new(-1, 0, 0))

	local coldRoom = Kit.folder(root, "ColdRoom")
	Props.gauge(coldRoom, "object.gaugeCold", Vector3.new(2.5, 4.8, -48), Vector3.new(1, 0, 0))
	local crate = Kit.style(Styles.White, { Color = Color3.fromRGB(190, 206, 212) })
	Props.rack(coldRoom, random, 2.8, 11.2, -69.3, -66.4, crate)
	Props.rack(coldRoom, random, 2.7, 6.2, -60, -57.4, crate)

	local staffRoom = Kit.folder(root, "StaffRoom")
	for index = 1, 4 do
		local x0 = 12.6 + (index - 1) * 1.48
		local locker = Kit.box(staffRoom, "Locker", x0, x0 + 1.44, 0, 7.2, -69.4, -67.6, Styles.Green)
		Kit.label(locker, { Enum.NormalId.Back }, string.format("%02d", index), { TextSize = 24 })
	end
	Props.hideSpot(staffRoom, "HideSpot_Staff", CFrame.new(20, 0, -68) * HALF_TURN)
	-- Encostada à esquerda, para a criatura também alcançar o fundo da sala.
	Props.table(staffRoom, "Table", 12.8, 16.6, -60.5, -57.5)
	Props.chair(staffRoom, CFrame.new(14.7, 0, -56))
	Props.chair(staffRoom, CFrame.new(14.7, 0, -62) * HALF_TURN)
	Kit.box(staffRoom, "BoardFrame", 12.5, 12.65, 3, 7, -54.5, -48, Styles.Wood)
	local board = Kit.box(staffRoom, "Board", 12.65, 12.7, 3.4, 6.6, -52.6, -50, Styles.White)
	Kit.label(board, { Enum.NormalId.Right }, "TURNO DA\nMADRUGADA", { TextSize = 18, Color = Styles.Black.Color })
	Kit.document(board, "NightShiftRules", "object.notice")

	local office = Kit.folder(root, "Office")
	Props.table(office, "Desk", 24, 30.4, -62, -58.6)
	Props.monitor(office, CFrame.new(25.6, 4.1, -60.4) * HALF_TURN, 2.4, 1.6)
	Kit.box(office, "MonitorStand", 25.3, 25.9, 3, 3.3, -60.7, -60.1, Styles.Black)
	Props.chair(office, CFrame.new(27, 0, -63.8) * HALF_TURN)
	for index = 0, 1 do
		local x0 = 28 + index * 1.75
		Kit.box(office, "Cabinet", x0, x0 + 1.65, 0, 5, -69.4, -67.2, Styles.DarkMetal)
	end
	local memo = Kit.box(office, "Memo", 27.6, 29, 3, 3.06, -61, -59.3, Styles.White)
	Kit.document(memo, "ManagerMemo", "object.memo")
end

-- isDead: queimado; fica apagado a noite toda.
local function buildLamp(parent, x, z, isDead)
	local lamp = Kit.model(parent, "Lamp")
	Kit.box(lamp, "Foot", x - 0.8, x + 0.8, -0.3, 1, z - 0.8, z + 0.8, Styles.Sidewalk)
	Kit.box(lamp, "Pole", x - 0.25, x + 0.25, 1, 22, z - 0.25, z + 0.25, Styles.DarkMetal)
	Kit.box(lamp, "Head", x - 2, x + 2, 22, 22.5, z - 1, z + 1, Styles.DarkMetal)
	local bulb = Kit.fixture(
		lamp,
		"Parking",
		Vector3.new(3.4, 0.15, 1.4),
		CFrame.new(x, 21.9, z),
		Color3.fromRGB(255, 214, 160),
		{ Class = "SpotLight", Range = 40, Angle = 78, Brightness = 0.9, Shadows = true }
	)
	bulb:SetAttribute("Broken", if isDead then true else nil)
end

-- Cobertura, ilhas, bombas e o totem de preços.
local function buildStation(root)
	local station = Kit.folder(root, "Station")
	Kit.box(station, "Canopy", -7, 42, 15, 17, 21, 43, Styles.White)
	for _, edge in { { -7.2, 42.2, 20.8, 21 }, { -7.2, 42.2, 43, 43.2 }, { -7.2, -7, 21, 43 }, { 42, 42.2, 21, 43 } } do
		Kit.box(station, "CanopyBand", edge[1], edge[2], 15.2, 16.4, edge[3], edge[4], Styles.Green)
	end
	for number, x in PUMPS do
		local island = x + ISLAND_OFFSET
		Kit.box(station, "Island", island - 1.4, island + 1.4, -0.3, 0.1, PUMP_Z - 6, PUMP_Z + 6, Styles.Sidewalk)
		for _, z in { PUMP_Z - 5, PUMP_Z + 5 } do
			Kit.box(station, "Post", island - 0.4, island + 0.4, 0.1, 15, z - 0.4, z + 0.4, Styles.White)
		end
		Props.fuelPump(station, number, island, PUMP_Z)
		for _, z in { PUMP_Z - 5, PUMP_Z + 5 } do
			local bulb = Kit.fixture(
				station,
				"Station",
				Vector3.new(4, 0.15, 2),
				CFrame.new(x, 14.9, z),
				Color3.fromRGB(226, 240, 226),
				{ Class = "SpotLight", Range = 22, Angle = 96, Brightness = 0.85, Shadows = number == 2 }
			)
			-- Uma lâmpada boa por bomba: dá para abastecer, e o resto é escuro.
			bulb:SetAttribute("Broken", if z > PUMP_Z then true else nil)
		end
	end
	Decor.priceTotem(station, 50, 56)
end

local function buildExterior(root)
	local exterior = Kit.folder(root, "Exterior")
	Kit.box(exterior, "Surroundings", -300, 300, -3, -1.2, -300, 300, Styles.Grass)
	Kit.box(exterior, "Sidewalk", -62, 62, -1.2, 0, 0, 8.5, Styles.Sidewalk)
	Kit.box(exterior, "SideYard", -46, -32, -1.2, 0, -34, 0, Styles.Sidewalk)
	Kit.box(exterior, "ParkingLot", -62, 62, -1.2, -0.3, 8.5, 85, Styles.Asphalt)
	for index = 0, 3 do
		local x = -58 + index * 12
		Kit.box(exterior, "ParkingLine", x - 0.15, x + 0.15, -0.3, -0.27, PARKING_Z - 8, PARKING_Z + 8, Styles.White)
	end

	Kit.box(exterior, "Parapet", -32.5, 32.5, 15, 18, -0.5, 0.5, Styles.Green)
	Kit.box(exterior, "Awning", -20, -6, 9.6, 10.2, 0.5, 7.5, Styles.Green)
	Kit.fixture(
		exterior,
		"Entrance",
		Vector3.new(10, 0.15, 1),
		CFrame.new(-13, 9.5, 4),
		Color3.fromRGB(248, 250, 240),
		{ Class = "PointLight", Range = 17, Brightness = 0.6 }
	)
	local sign = Kit.box(exterior, "StoreSign", -31, 9, 11.5, 17, 0.5, 1.1, Styles.Green)
	Kit.label(sign, { Enum.NormalId.Back }, "GREEN MARKET", {
		TextSize = 160,
		LightInfluence = 0,
		Brightness = 0.55,
		MaxDistance = 400,
	})

	buildLamp(exterior, -57, 58, true)
	buildLamp(exterior, -16, 56)
	buildLamp(exterior, 50, 18, true)
	buildLamp(exterior, -34, 18)

	-- Grade visível de 8 studs, com barreira invisível acima para ninguém sair do mapa.
	local fence = Kit.folder(exterior, "Fence")
	local mesh = Kit.style(Styles.DarkMetal, { Transparency = 0.7, CastShadow = false })
	local function run(x0, x1, z0, z1)
		Kit.box(fence, "Mesh", x0, x1, -0.3, 8, z0, z1, mesh)
		Kit.box(fence, "Rail", x0, x1, 8, 8.2, z0, z1, Styles.DarkMetal)
		Kit.box(fence, "Barrier", x0, x1, 8.2, 50, z0, z1, Styles.Invisible)
	end
	run(-62, -46, 0.5, 0.7)
	run(-46.2, -46, -34, 0.5)
	run(-46, -32.5, -34.2, -34)
	run(32.5, 62, 0.5, 0.7)
	run(-62, 62, 84.8, 85)
	-- Vãos por onde os carros passam; para os jogadores há uma barreira invisível.
	for _, x in { -62, 61.8 } do
		run(x, x + 0.2, 0.7, LANE_Z0)
		run(x, x + 0.2, LANE_Z1, 84.8)
		Kit.box(fence, "Barrier", x, x + 0.2, -0.3, 50, LANE_Z0, LANE_Z1, Styles.Invisible)
	end
	Kit.box(exterior, "Road", -300, -62, -1.3, -0.3, LANE_Z0, LANE_Z1, Styles.Asphalt)
	Kit.box(exterior, "Road", 62, 300, -1.3, -0.3, LANE_Z0, LANE_Z1, Styles.Asphalt)

	local function addStall(kind, number, x, z)
		local stall = Kit.marker(exterior, `{kind}Stall_{number}`, x, z)
		stall.CFrame = CFrame.new(x, -0.3, z)
		stall:AddTag(Tags.ParkingStall)
		stall:SetAttribute("Kind", kind)
		stall:SetAttribute("Number", number)
	end
	for number, x in PARKING do
		addStall("Parking", number, x, PARKING_Z)
	end
	for number, x in PUMPS do
		addStall("Pump", number, x, PUMP_Z)
	end

	-- Religa-se a energia no próprio gerador, no escuro do pátio lateral.
	Decor.generator(exterior, -42, -20)
	Props.breaker(exterior, CFrame.new(-40.1, -1.6, -20) * CFrame.Angles(0, math.rad(-90), 0))
	Decor.beacon(exterior, Vector3.new(-40.1, 7, -20))
	Kit.fixture(
		exterior,
		"Yard",
		Vector3.new(0.5, 0.5, 1),
		CFrame.new(-32.8, 9, -14),
		Color3.fromRGB(255, 196, 120),
		{ Class = "PointLight", Range = 15, Brightness = 0.4 }
	)
end

local function buildCustomerPoints(root)
	-- Nas pontas escuras da calçada, para ninguém ver o cliente surgir.
	local points = Kit.folder(root, "CustomerSpawns")
	for index, x in { -59, 59 } do
		Kit.marker(points, `CustomerSpawn_{index}`, x, 4):AddTag(Tags.CustomerSpawn)
	end
end

-- Onde cada tipo de bagunça pode aparecer (ver Configs/Messes). Altura 0 é o chão.
local function buildMessSpots(root)
	local spots = Kit.folder(root, "MessSpots")
	local function add(kind, x, z, options)
		options = options or {}
		local spot = Kit.marker(spots, `{kind}Spot`, x, z)
		spot.CFrame = CFrame.new(x, options.Y or 0, z) * CFrame.Angles(0, math.rad(options.Turn or 0), 0)
		spot:AddTag(Tags.MessSpot)
		spot:SetAttribute("Kind", kind)
		spot:SetAttribute("ProductId", options.ProductId)
	end
	for index, at in { { -24, -18 }, { -13, -24 }, { -2, -16 }, { 14.6, -15 }, { 2, -38 }, { 23, -13 }, { -24, -31 } } do
		add("Stain", at[1], at[2], { Turn = index * 50 })
	end
	-- Nada do lado de fora: lá só se vai para abastecer.
	add("Stain", -20, -45, { Turn = 40 })
	add("Stain", 27, -50, { Turn = 110 })
	for index, at in { { -27, -9 }, { -6, -31 }, { 15, -24 }, { 2, -8 }, { 14, -52 }, { 23, -3 } } do
		add("Trash", at[1], at[2], { Turn = index * 70 })
	end
	add("Trash", 8, -47, { Turn = 20 })
	add("Trash", -10, -38, { Turn = 160 })
	for index, at in { { -3, -55 }, { -8.4, -51.5 }, { -14.6, -74 }, { -4, -39 }, { 12, -37 }, { -2, -30.5 }, { 14.8, -9 }, { -26, -32 } } do
		add("EmptyBox", at[1], at[2], { Turn = index * 35 })
	end
	add("Cart", -19, -38, { Turn = 80 })
	add("Cart", 24, -38, { Turn = -70 })
	add("Cart", 7, -31, { Turn = 100 })
	-- Sobre o tampo de mesas e pias.
	add("Equipment", 14.7, -58.8, { Y = 3 })
	add("Equipment", 26.2, -7, { Y = 3 })
	add("Equipment", 30.2, -11, { Y = 2.9 })
	add("Equipment", 30.2, -19.6, { Y = 2.9 })
	-- Nas cabeceiras das gôndolas, com um produto de cada.
	add("Expired", -18.5, -29.4, { ProductId = "Water" })
	add("Expired", -18.5, -10.6, { ProductId = "Cookies" })
	add("Expired", -7.5, -29.4, { ProductId = "CannedCorn" })
	add("Expired", -7.5, -10.6, { ProductId = "Bread" })
end

-- Onde ruídos e aparições acontecem (ver Horror/Noises e Horror/Visitors).
local function buildHorrorSpots(root)
	local spots = Kit.folder(root, "HorrorSpots")
	local function add(kind, x, y, z, turn)
		local spot = Kit.marker(spots, kind, x, z)
		spot.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn or 0), 0)
		spot:AddTag(Tags.HorrorSpot)
		spot:SetAttribute("Kind", kind)
	end
	for _, at in
		{ { -28, 3, -58 }, { 7, 4, -64 }, { 27, 3, -50 }, { 26, 3, -13 }, { 26, 3, -22 }, { -29, 4, -38 }, { 29, 4, -38 }, { 26, 4, -30 }, { -10, 14, -18 }, { -40, 2, -25 }, { 44, 2, 12 }, { -10, 2, 76 } }
	do
		add("Noise", at[1], at[2], at[3])
	end
	-- turn: 0 olha para -Z; 90, para -X; -90, para +X; 180, para +Z.
	add("Watcher", -16, -0.3, 60, 0)
	add("Watcher", -56, -0.3, 30, 0)
	add("Watcher", 48, -0.3, 44, 0)
	add("Watcher", 46, -0.3, 14, 0)
	add("Watcher", -42, 0, -6, 180)
	-- Colado ao vidro, do lado de fora.
	add("Window", -26.5, 0, 1.6, 0)
	add("Window", -4, 0, 1.6, 0) -- ao lado do letreiro e das revistas
	add("Window", 12.5, 0, 1.6, 0)
	add("Manager", 27, 0, -65.8, 180)
	add("Cargo", -3, 0, STORAGE_Z - 10, 180)
	add("CrawlStart", -30, 13.9, -39.5)
	add("CrawlEnd", 30, 13.9, -39.5)
	for _, x in { -24.25, -13, -1.75 } do
		add("AisleCrawl", x, 13.9, -32)
	end
	add("Forbidden", -26.5, 0, -39.5, -90)
	add("Forbidden", 5, 0, -50, 180)
	add("Forbidden", 19.5, 0, -65.6, 0)
	add("Forbidden", 0, 0, -46.5, 90)
	add("Forbidden", 29, 0, -39.5, 90)
end

-- Esconderijos, rádios e o caminho da caçada (ver HuntConfig).
local function buildHunt(root)
	local hunt = Kit.folder(root, "Hunt")
	local towardRight = CFrame.Angles(0, math.rad(-90), 0) -- de frente para +X
	Props.hideSpot(hunt, "HideSpot_Sales", CFrame.new(-30.1, 0, -31.9) * towardRight)
	Props.hideSpot(hunt, "HideSpot_Corridor", CFrame.new(-30.1, 0, -38) * towardRight)
	Props.hideSpot(hunt, "HideSpot_Storage", CFrame.new(-11, 0, STORAGE_Z + 2) * CFrame.Angles(0, math.rad(180), 0)) -- no fundo, no fim do segundo corredor
	-- O quarto fica no vestiário (ver buildBackRooms).
	Props.radio(hunt, "Radio_Sales", CFrame.new(17, 3.9, -17.8) * TOWARD_LEFT)
	Props.radio(hunt, "Radio_Storage", CFrame.new(1.1, 3.9, -48) * TOWARD_LEFT)
	Props.radio(hunt, "Radio_Staff", CFrame.new(21.1, 3.9, -52) * TOWARD_LEFT)

	for index, at in
		{
			{ -24.25, -9 }, { -13, -9 }, { -1.75, -9 }, { -24.25, -31 }, { -13, -31 }, { -1.75, -31 }, { 14.5, -14 }, { 14.5, -27 },
			{ -22, -39.5 }, { -13, -39.5 }, { 2, -39.5 }, { 20, -39.5 },
			{ -21, -45 }, { -7, -47 }, { -0.7, -60 }, { -29.85, -61 }, { -14.55, -61 }, { 8, -50 }, { 17, -50 }, { 19, -62 }, { 27, -52 },
			{ 22, -4.5 }, { 22, -13.25 }, { 22, -21.75 },
			{ -13, 8 }, { 14, 12 }, { -30, 14 }, { -5, 24 }, { 28, 24 },
		}
	do
		local point = Kit.marker(hunt, `Patrol_{index}`, at[1], at[2])
		if at[2] > 8.5 then
			point.CFrame -= Vector3.new(0, 0.3, 0) -- o asfalto é mais baixo que a calçada
		end
		point:AddTag(Tags.PatrolPoint)
	end
end

-- Uma loja que ninguém conserta há muito tempo (ver Wear).
local function buildWear(root)
	local wear = Kit.folder(root, "Wear")
	local random = Kit.random(5150)
	local x, z = Vector3.new(1, 0, 0), Vector3.new(0, 0, 1)

	-- Área de vendas, corredor técnico, depósito e banheiros. Os trechos pulam portas e móveis.
	Wear.wall(wear, random, Vector3.new(0, 0, -0.5), x, -z, { { -22, -18.5 }, { -7.5, -6 }, { 6, 8 } }, 1.3)
	Wear.wall(wear, random, Vector3.new(0, 0, -33.5), x, z, { { -28, -23.5 }, { -20, -17.5 }, { -2.5, 2.5 }, { 5.5, 11 } }, 1.5)
	Wear.wall(wear, random, Vector3.new(17.5, 0, 0), z, -x, { { -34, -33 }, { -27.4, -24.4 }, { -10.6, -9.6 }, { -1.9, -0.6 } }, 1.6)
	Wear.wall(wear, random, Vector3.new(0, 0, -34.5), x, -z, { { -28, -19.5 }, { -7, 30 } }, 0.9)
	Wear.wall(wear, random, Vector3.new(0, 0, -41.5), x, z, { { -31, -27 }, { -20, -10 }, { -8, 1 }, { 20, 24 } }, 1.1)
	Wear.wall(wear, random, Vector3.new(STORAGE_X + 0.5, 0, 0), z, x, { { -75, -44 } }, 0.9)
	Wear.wall(wear, random, Vector3.new(0, 0, STORAGE_Z + 0.5), x, z, { { -37, -13.5 } }, 0.8)
	Wear.wall(wear, random, Vector3.new(31.5, 0, 0), z, -x, { { -69, -43 }, { -25.5, -22 }, { -9.5, -9.1 } }, 0.8)

	Wear.ceilingHoles(wear, random, Kit.WALL_HEIGHT, 3.4, { { -7.5, -22 }, { 14, -9 }, { -28, -31 }, { 8, -38 }, { -16, -57 } })
	Wear.ceilingStains(wear, random, Kit.WALL_HEIGHT, { { -19, -9 }, { -3, -30 }, { 6, -15 }, { -28, -14 }, { -10, -38 }, { 25, -38 }, { -26, -50 }, { -5, -60 }, { 25, -14 } })

	Wear.floor(wear, random, -28, 16, -32, -2, 0, { Cracks = 7, Missing = 9, Puddles = 2, Papers = 8 })
	Wear.floor(wear, random, -26, 30, -41, -35, 0, { Cracks = 5, Puddles = 2, Papers = 4 })
	Wear.floor(wear, random, -36, 0, -74, -44, 0, { Cracks = 6, Puddles = 2, Papers = 5 })

	Wear.rust(wear, random, {
		{ Vector3.new(-27.35, 0, -29), z, x, 18 }, -- geladeiras
		{ Vector3.new(-17, 0, -34.52), x, -z, 8 },
		{ Vector3.new(-26.5, 0, -41.48), x, z, 6 },
	}, 0.9)
	for _, pump in PUMPS do
		local side = pump + ISLAND_OFFSET
		Wear.rust(wear, random, { { Vector3.new(side - 1, 0.1, PUMP_Z - 1.06), x, -z, 2 }, { Vector3.new(side - 1, 0.1, PUMP_Z + 1.06), x, z, 2 } }, 1.8)
	end
	Wear.glass(wear, random, 12.4, 6.4, -0.16)
	Wear.glass(wear, random, -27.6, 5, -0.16)

	Wear.note(wear, CFrame.new(-28.3, 5.6, -7.5) * CFrame.Angles(0, math.rad(-90), 0), "QUEBRADO\ndesde março")
	Wear.note(wear, CFrame.new(-13, 6.2, -33.05) * HALF_TURN, "NÃO ANDE\nSOZINHO")
	Wear.note(wear, CFrame.new(7, 6, -41.4) * HALF_TURN, "FECHE\nSEMPRE")

	-- Do lado de fora: mato no asfalto, lixo e o que deixaram para trás.
	Wear.floor(wear, random, -58, 60, 10, 84, -0.3, { Cracks = 6, Puddles = 3, Papers = 4, Weeds = 8 })
	Wear.floor(wear, random, -60, 60, 1, 8, 0, { Cracks = 5, Papers = 4, Weeds = 7 })
	Wear.floor(wear, random, -45, -34, -33, -2, 0, { Cracks = 3, Puddles = 1, Weeds = 6 })
	Wear.bags(wear, random, 46, 4, 6)
	Wear.bags(wear, random, -43, -5, 4)
	Wear.wall(wear, random, Vector3.new(0, 0, 0.5), x, z, { { -32, -31 }, { 18.5, 32 } }, 1.4)
	Wear.wall(wear, random, Vector3.new(-32.5, 0, 0), z, -x, { { -33, -1 } }, 0.9)
	local warning = Kit.part(wear, "Graffiti", Vector3.new(9, 3.4, 0.03), CFrame.new(-32.56, 5.4, -10) * TOWARD_LEFT, Kit.style(Styles.Invisible, { CanCollide = false }))
	Kit.label(warning, { Enum.NormalId.Front }, "ELE NÃO ANDA\nSE VOCÊ OLHAR", { TextSize = 44, Color = Color3.fromRGB(92, 16, 14) })
end

-- O que faz a loja parecer usada.
local function buildDecor(root)
	local decor = Kit.folder(root, "Decor")
	local random = Kit.random(88)
	local dado = Kit.style(Styles.Wall, { Color = Color3.fromRGB(74, 96, 74) })
	local skirting = Kit.style(Styles.Black, { CastShadow = false })

	-- Barrado escuro nas paredes da área de vendas, com vãos nas portas.
	for _, span in { { -31.5, -17 }, { -9, 17.5 } } do
		Kit.box(decor, "Dado", span[1], span[2], 0, 3.2, -33.5, -33.42, dado)
		Kit.box(decor, "Skirting", span[1], span[2], 0, 0.5, -33.42, -33.36, skirting)
	end
	for _, span in { { -27.5, -24.25 }, { -19.25, -15.75 }, { -10.75, -7 }, { -2, -0.5 } } do
		Kit.box(decor, "Dado", 17.42, 17.5, 0, 3.2, span[1], span[2], dado)
		Kit.box(decor, "Skirting", 17.36, 17.42, 0, 0.5, span[1], span[2], skirting)
	end
	Decor.ceilingGrid(decor, -31.5, 17.5, -33.5, -0.5, Kit.WALL_HEIGHT, 6)
	Decor.wornTiles(decor, random, -28, 16, -32, -2, 12)

	-- Interior
	Decor.atm(decor, CFrame.new(-30.4, 0, -7.5) * CFrame.Angles(0, math.rad(-90), 0))
	Decor.baskets(decor, -19.6, -2.6)
	Decor.coffeeStation(decor, CFrame.new(13.6, 0, -32.1) * HALF_TURN)
	Decor.magazineRack(decor, CFrame.new(0.4, 0, -1.4))
	Decor.trashBin(decor, 16, -8.6)
	Decor.trashBin(decor, -6.4, -2.2)
	Decor.neonOpen(decor, CFrame.new(0, 8.4, -0.75))
	for _, at in { { -27, "LEVE 3\nPAGUE 2" }, { -21, "PROIBIDO\nFUMAR" }, { -4, "OFERTA\nDA SEMANA" }, { 4, "SORRIA\nVOCÊ ESTÁ\nSENDO\nFILMADO" } } do
		Decor.poster(decor, CFrame.new(at[1], 6, -33.4) * HALF_TURN, at[2])
	end
	Decor.poster(decor, CFrame.new(17.36, 6, -9) * TOWARD_LEFT, "DESAPARECIDO\n\nVISTO PELA\nÚLTIMA VEZ\nNESTA LOJA")
	Decor.poster(decor, CFrame.new(17.36, 6, -17.5) * TOWARD_LEFT, "CONTRATA-SE\n\nTURNO DA\nMADRUGADA")
	Decor.extinguisher(decor, CFrame.new(-7.2, 0, -33) * HALF_TURN)
	Decor.extinguisher(decor, CFrame.new(2, 0, -41.2))
	Decor.camera(decor, Vector3.new(-30.6, 12.4, -2), Vector3.new(-10, 0, -20))
	Decor.camera(decor, Vector3.new(16.6, 12.4, -2), Vector3.new(-4, 0, -20))
	Decor.camera(decor, Vector3.new(0.8, 12.4, -44), Vector3.new(-22, 0, -66))

	-- Corredor técnico e depósito
	Decor.pipes(decor, -31, 31, 12.6, -36.4)
	Decor.pipes(decor, -37, 1, 12.8, STORAGE_Z + 1)
	Decor.trashBin(decor, 30.4, -35.8)

	-- Lado de fora
	Decor.vendingMachine(decor, CFrame.new(20.5, 0, 1.8) * HALF_TURN, "REFRESCO", Color3.fromRGB(150, 34, 32))
	Decor.vendingMachine(decor, CFrame.new(24.5, 0, 1.8) * HALF_TURN, "LANCHES", Color3.fromRGB(38, 74, 120))
	Decor.iceBox(decor, CFrame.new(29.5, 0, 1.9) * HALF_TURN)
	Decor.trashBin(decor, -6.6, 1.8)
	Decor.dumpster(decor, 52, 4)
	for index = 0, 15 do
		local side = if index % 2 == 0 then -1 else 1
		Decor.tree(decor, side * (74 + index * 5), random(-20, 60), random(20, 30))
	end
	for index = 0, 9 do
		Decor.tree(decor, -100 + index * 22, random(94, 120), random(20, 32))
	end
	for index = 0, 5 do
		Decor.tree(decor, -72 + index * 4 - index % 2 * 10, -44 - index * 8, random(20, 30))
	end
	-- Manchas de óleo nas vagas e nas bombas.
	for _, at in { { -52, PARKING_Z }, { -28, PARKING_Z }, { 5, PUMP_Z }, { 20, PUMP_Z + 2 }, { 36, PUMP_Z } } do
		local stain = Kit.part(decor, "Oil", Vector3.new(0.03, random(2, 4), random(2, 4)), CFrame.new(at[1], -0.28, at[2]) * CFrame.Angles(0, 0, math.rad(90)), {
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(26, 26, 28),
			CanCollide = false,
			CastShadow = false,
		})
		stain.Shape = Enum.PartType.Cylinder
	end
end

local function buildSpawns(root)
	local spawns = Kit.folder(root, "PlayerSpawns")
	local style = Kit.style(Styles.Invisible, { CanCollide = false })
	for index = 1, 6 do
		local cframe = CFrame.new(-20.5 + (index - 1) * 3, -0.2, 17)
		local spawn = Kit.part(spawns, `Spawn_{index}`, Vector3.new(2.5, 0.2, 2.5), cframe, style, "SpawnLocation")
		spawn.Duration = 0
		spawn.Neutral = true
	end
end

-- O corredor dos funcionários fica mais largo empurrando para trás tudo o que vem depois dele:
-- depósito, câmara fria, vestiário, escritório e caminhão. O que fica no caminho da linha Z = -40,4,
-- como as paredes laterais, o teto e o piso do corredor, é esticado. Só dentro do prédio.
local CORRIDOR_EXTRA = 3
local function widenCorridor(root)
	local line = -40.4
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local size, cframe = part.Size, part.CFrame
		local function extent(axis)
			return (math.abs(cframe.RightVector[axis]) * size.X + math.abs(cframe.UpVector[axis]) * size.Y + math.abs(cframe.LookVector[axis]) * size.Z) / 2
		end
		local center = cframe.Position
		local halfX, halfZ = extent("X"), extent("Z")
		if center.X - halfX < STORAGE_X - 1.5 or center.X + halfX > 33.5 then
			continue
		end
		if center.Z + halfZ <= line then
			part.CFrame = cframe - Vector3.new(0, 0, CORRIDOR_EXTRA)
		elseif center.Z - halfZ < line then
			if math.abs(cframe.LookVector.Z) > 0.999 then
				part.Size = size + Vector3.new(0, 0, CORRIDOR_EXTRA)
				part.CFrame = cframe - Vector3.new(0, 0, CORRIDOR_EXTRA / 2)
			elseif center.Z < line then
				-- Torta, como um papel no chão: vai para o lado em que está o centro.
				part.CFrame = cframe - Vector3.new(0, 0, CORRIDOR_EXTRA)
			end
		end
	end
end

return function()
	local root = Instance.new("Model")
	root.Name = "GreenMarket"
	root:SetAttribute("StoreId", "GreenMarket")
	buildStructure(root)
	buildDoors(root)
	buildLights(root)
	buildSales(root)
	buildSideRooms(root)
	buildBackRooms(root)
	buildInvestigation(root)
	buildExterior(root)
	buildStation(root)
	buildMessSpots(root)
	buildHorrorSpots(root)
	buildHunt(root)
	buildDecor(root)
	buildWear(root)
	buildSpawns(root)
	buildCustomerPoints(root)
	widenCorridor(root)
	return root
end
