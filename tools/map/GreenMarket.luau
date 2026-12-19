--[[
	Planta do Green Market. Frente da loja em Z = 0; o interior segue para -Z.

	  Z    0 a  -72   área de vendas (X -60 a 44) | segurança, banheiros e sala lacrada (X 44 a 60)
	  Z  -72 a  -82   corredor técnico
	  Z  -82 a -112   depósito | câmara fria | funcionários | escritório
	  Z    0 a  +85   calçada e estacionamento
]]
local Kit = require("./Kit")
local Props = require("./Props")
local Decor = require("./Decor")
local Tags = require("../../src/shared/Configs/Tags")

local roblox = Kit.roblox
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame
local Color3, Enum = roblox.Color3, roblox.Enum
local Styles = Kit.Styles

local HALF_TURN = CFrame.Angles(0, math.rad(180), 0)

local function buildStructure(root)
	local walls = Kit.folder(root, "Walls")
	local function window(at, width)
		return { At = at, Width = width, Sill = 2, Top = 10, Glass = true }
	end
	local function doorway(at, width)
		return { At = at, Width = width, Top = 9 }
	end
	Kit.wall(walls, "Front", "X", 0, -60, 60, Styles.Wall, {
		window(-51, 10),
		doorway(-36, 12),
		window(-18, 14),
		window(0, 14),
		window(18, 14),
		window(35, 12),
	})
	Kit.wall(walls, "SalesBack", "X", -72, -60, 60, Styles.Wall, { doorway(36, 8) })
	Kit.wall(walls, "RoomsFront", "X", -82, -60, 60, Styles.ServiceWall, {
		doorway(-30, 8),
		doorway(10, 6),
		doorway(30, 5),
		doorway(50, 5),
	})
	Kit.wall(walls, "Back", "X", -112, -60, 60, Styles.ServiceWall, { { At = -6, Width = 9, Top = 10 } })
	Kit.wall(walls, "Left", "Z", -60, -112, 0, Styles.Wall)
	Kit.wall(walls, "Right", "Z", 60, -112, 0, Styles.Wall)
	Kit.wall(walls, "SideRooms", "Z", 44, -72, 0, Styles.Wall, {
		doorway(-64, 5),
		doorway(-47, 5),
		doorway(-29, 5),
		doorway(-10, 5),
	})
	for _, z in { -20, -38, -56 } do
		Kit.wall(walls, "Partition", "X", z, 44, 60, Styles.Wall)
	end
	for _, x in { 0, 20, 40 } do
		Kit.wall(walls, "Partition", "Z", x, -112, -82, Styles.ServiceWall)
	end

	-- Faixa da marca ao redor da área de vendas.
	Kit.box(walls, "Band", -59.5, 43.5, 11, 12.2, -71.5, -71.4, Styles.Green)
	Kit.box(walls, "Band", -59.5, -59.4, 11, 12.2, -71.4, -0.5, Styles.Green)
	Kit.box(walls, "Band", 43.4, 43.5, 11, 12.2, -71.4, -0.5, Styles.Green)

	local floors = Kit.folder(root, "Floors")
	Kit.box(floors, "Sales", -60, 44, -1, 0, -72, 0, Styles.SalesFloor)
	Kit.box(floors, "Security", 44, 60, -1, 0, -20, 0, Styles.ServiceFloor)
	Kit.box(floors, "Bathrooms", 44, 60, -1, 0, -56, -20, Styles.BathroomFloor)
	Kit.box(floors, "Sealed", 44, 60, -1, 0, -72, -56, Styles.ServiceFloor)
	Kit.box(floors, "Corridor", -60, 60, -1, 0, -82, -72, Styles.ServiceFloor)
	Kit.box(floors, "Storage", -60, 0, -1, 0, -112, -82, Styles.ServiceFloor)
	Kit.box(floors, "ColdRoom", 0, 20, -1, 0, -112, -82, Styles.ColdFloor)
	Kit.box(floors, "StaffAndOffice", 20, 60, -1, 0, -112, -82, Styles.SalesFloor)
	Kit.box(root, "Roof", -60.5, 60.5, Kit.WALL_HEIGHT, Kit.WALL_HEIGHT + 1, -112.5, 0.5, Styles.Ceiling)
end

local function buildDoors(root)
	local doors = Kit.folder(root, "Doors")
	for _, options in
		{
			{ Name = "Entrance", LabelKey = "object.entrance", Line = 0, At = -36, Width = 12, Double = true, Glass = true, Style = Styles.Green },
			{ Name = "StaffAccess", LabelKey = "object.staffDoor", Line = -72, At = 36, Width = 8, Double = true },
			{ Name = "Storage", LabelKey = "object.storage", Line = -82, At = -30, Width = 8, Double = true },
			{ Name = "ColdRoom", LabelKey = "object.coldRoom", Line = -82, At = 10, Width = 6, Style = Styles.White },
			{ Name = "StaffRoom", LabelKey = "object.staffRoom", Line = -82, At = 30, Width = 5, Style = Styles.Green },
			{ Name = "Office", LabelKey = "object.office", Line = -82, At = 50, Width = 5, Style = Styles.Wood },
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
			{ Name = "Security", LabelKey = "object.security", At = -10, Style = Styles.DarkMetal },
			{ Name = "BathroomA", LabelKey = "object.bathroomA", At = -29, Style = Styles.Green },
			{ Name = "BathroomB", LabelKey = "object.bathroomB", At = -47, Style = Styles.Green },
			{ Name = "Sealed", LabelKey = "object.sealedDoor", At = -64, Style = Styles.Rust, Locked = true },
		}
	do
		options.Axis, options.Swing, options.Line, options.Width = "Z", 1, 44, 5
		Kit.door(doors, options)
	end
end

local function buildLights(root)
	local lights = Kit.folder(root, "Lights")
	for _, x in { -52, -37.5, -22.5, -7.5, 7.5, 22.5, 38 } do
		for _, z in { -11, -33, -55 } do
			Kit.ceilingLight(lights, "Sales", x, z, { Brightness = 0.4 })
		end
	end
	for _, x in { -45, -15, 15, 45 } do
		Kit.ceilingLight(lights, "Corridor", x, -77, { SizeX = 6, SizeZ = 1, Range = 20, Brightness = 0.5 })
	end
	for _, x in { -45, -15 } do
		for _, z in { -90, -103 } do
			Kit.ceilingLight(lights, "Storage", x, z, { SizeX = 6, SizeZ = 1, Range = 22, Brightness = 0.5 })
		end
	end
	Kit.ceilingLight(lights, "ColdRoom", 10, -97, { Color = Color3.fromRGB(206, 230, 244), Brightness = 0.5 })
	Kit.ceilingLight(lights, "StaffRoom", 30, -97, { SizeZ = 5 })
	Kit.ceilingLight(lights, "Office", 50, -97, { SizeZ = 5, Color = Color3.fromRGB(255, 232, 196) })
	Kit.ceilingLight(lights, "Security", 52, -10, { SizeZ = 4, Range = 18, Brightness = 0.3 })
	Kit.ceilingLight(lights, "BathroomA", 52, -29, { SizeZ = 4, Range = 18 })
	Kit.ceilingLight(lights, "BathroomB", 52, -47, { SizeZ = 4, Range = 18 })

	-- Só acendem sem energia (ver LightService).
	for _, at in { { -36, 10.6, -1 }, { -22, 10.6, -70.9 }, { 43, 10.6, -36 }, { -30, 10.6, -81 }, { 24, 10.6, -81 }, { -30, 10.6, -83 } } do
		Kit.fixture(
			lights,
			"Emergency",
			Vector3.new(1.4, 0.5, 0.5),
			CFrame.new(at[1], at[2], at[3]),
			Color3.fromRGB(255, 44, 30),
			{ Class = "PointLight", Range = 30, Brightness = 0.9 }
		)
	end
	Props.breaker(lights, -18, -72.5)

	-- Os interruptores ficam do lado de dentro, ao lado da porta de cada área.
	local switches = Kit.folder(root, "Switches")
	local height = 4.6
	local towardBack, towardRight = Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
	Kit.lightSwitch(switches, "Sales", Vector3.new(30, height, -72.57), towardBack)
	Kit.lightSwitch(switches, "Corridor", Vector3.new(42, height, -72.57), towardBack)
	Kit.lightSwitch(switches, "Storage", Vector3.new(-36, height, -82.57), towardBack)
	Kit.lightSwitch(switches, "ColdRoom", Vector3.new(15, height, -82.57), towardBack)
	Kit.lightSwitch(switches, "StaffRoom", Vector3.new(34.5, height, -82.57), towardBack)
	Kit.lightSwitch(switches, "Office", Vector3.new(54.5, height, -82.57), towardBack)
	Kit.lightSwitch(switches, "Security", Vector3.new(44.57, height, -5.5), towardRight)
	Kit.lightSwitch(switches, "BathroomA", Vector3.new(44.57, height, -24.5), towardRight)
	Kit.lightSwitch(switches, "BathroomB", Vector3.new(44.57, height, -42.5), towardRight)
end

local function buildSales(root)
	local sales = Kit.folder(root, "Sales")
	local aisles = {
		{ "Mercearia", "Cereal", "Rice" },
		{ "Enlatados", "CannedCorn", "Sardines" },
		{ "Padaria", "Bread", "Cookies" },
		{ "Bebidas", "Soda", "Water" },
		{ "Limpeza", "Detergent", "LaundrySoap" },
		{ "Higiene", "ToiletPaper", "Shampoo" },
	}
	for index, aisle in aisles do
		local name = aisle[1]
		local x = -45 + (index - 1) * 15
		Props.gondola(sales, `Gondola_{index}`, x, -60, -26, aisle[2], aisle[3])
		local sign = Kit.box(sales, "AisleSign", x - 3.2, x + 3.2, 9.4, 11.4, -27.1, -26.9, Styles.Green)
		sign:AddTag(Tags.AisleSign)
		Kit.label(sign, { Enum.NormalId.Front, Enum.NormalId.Back }, `{index}  {name}`, { TextSize = 46 })
		for _, offset in { -2.8, 2.7 } do
			local rodX = x + offset
			Kit.box(sales, "Rod", rodX, rodX + 0.1, 11.4, Kit.WALL_HEIGHT, -27.05, -26.95, Styles.DarkMetal)
		end
	end
	Props.coolers(sales, "Milk", -59.4, -66, 3, 7)
	Props.coolers(sales, "Cheese", -59.4, -45, 3, 7)
	local coolerSign = Kit.box(sales, "CoolerSign", -59.4, -59.2, 9.4, 10.8, -51, -39, Styles.White)
	Kit.label(coolerSign, { Enum.NormalId.Right }, "Frios e laticínios", { TextSize = 44, Color = Styles.Green.Color })
	Props.wallShelves(sales, "PetFood", { { -32.5, -13.5 }, { -13, 6 } }, -71.4)
	local random = Kit.random(417)
	for _, x in { -42, 14, 22 } do
		Props.pallet(sales, random, x, -68.7)
	end
	for number = 1, 3 do
		local x = -12 + (number - 1) * 16
		Props.checkout(sales, number, x, -19, -10)
		Decor.candyRack(sales, x - 1.4, -16)
	end

	Kit.box(sales, "Mat", -41, -31, 0, 0.06, -7.5, -1, Styles.Black)
	for index = 0, 4 do
		local cart = Props.cart(sales, CFrame.new(-56.5 + index * 2.5, 0, -4))
		cart:AddTag(Tags.Cart)
	end

	-- Na parede de fora, ao lado da porta: dentro da loja ela ficava no caminho dos clientes.
	local notice = Kit.box(sales, "Notice", -28.9, -26.1, 3.4, 7, 0.5, 0.65, Styles.White)
	Kit.label(notice, { Enum.NormalId.Back }, "ABERTO\n24 HORAS", { TextSize = 24, Color = Styles.Green.Color })
	Kit.document(notice, "EntranceNotice", "object.notice")

	local staffSign = Kit.box(sales, "StaffSign", 32, 40, 9.3, 10.5, -71.4, -71.2, Styles.White)
	Kit.label(staffSign, { Enum.NormalId.Back }, "Somente funcionários", { TextSize = 30, Color = Styles.Black.Color })
end

local function buildSideRooms(root)
	local security = Kit.folder(root, "Security")
	Props.table(security, "Console", 49, 59, -19.3, -16.5, Styles.DarkMetal)
	for column = 0, 2 do
		for row = 0, 1 do
			local monitor = Props.monitor(security, CFrame.new(50.8 + column * 3.2, 4.1 + row * 2.2, -19), 3, 2)
			monitor:FindFirstChild("Screen"):AddTag(Tags.SecurityScreen)
		end
	end
	Props.chair(security, CFrame.new(54, 0, -14.5))

	for name, z0 in { BathroomA = -38, BathroomB = -56 } do
		local bathroom = Kit.folder(root, name)
		Kit.box(bathroom, "StallWall", 53.4, 53.6, 0.8, 7.5, z0 + 0.5, z0 + 6, Styles.Green)
		Kit.box(bathroom, "ToiletBase", 56, 57.6, 0, 1.6, z0 + 1.6, z0 + 3.8, Styles.White)
		Kit.box(bathroom, "ToiletTank", 55.8, 57.8, 1.6, 3.4, z0 + 0.6, z0 + 1.5, Styles.White)
		Kit.box(bathroom, "Counter", 57, 59.4, 2.6, 2.9, z0 + 10, z0 + 16, Styles.White)
		Kit.box(bathroom, "Cabinet", 57.4, 59.4, 0, 2.6, z0 + 10.3, z0 + 15.7, Styles.DarkMetal)
		local mirror = Kit.style(Styles.Steel, { Reflectance = 0.55 })
		Kit.box(bathroom, "Mirror", 59.3, 59.45, 3.8, 7.4, z0 + 10.4, z0 + 15.6, mirror)
	end

	-- A sala lacrada ainda não é acessível: só uma cadeira virada para a porta.
	local sealed = Kit.folder(root, "Sealed")
	Props.chair(sealed, CFrame.new(54, 0, -64) * CFrame.Angles(0, math.rad(90), 0))
end

-- Baú do caminhão encostado na doca. Só se vê com a porta aberta, e ninguém entra.
local function buildTruck(parent, random)
	local truck = Kit.model(parent, "Truck")
	local metal = Kit.style(Styles.DarkMetal, { Color = Color3.fromRGB(44, 46, 46) })
	Kit.box(truck, "Floor", -10.6, -1.4, -0.4, 0, -127, -112.5, Styles.Wood)
	Kit.box(truck, "Roof", -10.6, -1.4, 10, 10.4, -127, -112.5, metal)
	Kit.box(truck, "Side", -11, -10.6, -0.4, 10.4, -127, -112.5, metal)
	Kit.box(truck, "Side", -1.4, -1, -0.4, 10.4, -127, -112.5, metal)
	Kit.box(truck, "End", -11, -1, -0.4, 10.4, -127.4, -127, metal)
	Kit.box(truck, "Barrier", -10.6, -1.4, 0, 10, -112.6, -112.4, Styles.Invisible)
	Props.boxes(truck, random, -10.4, -7.6, 0, -117, -114, nil)
	Props.boxes(truck, random, -10.4, -7.4, 0, -125, -121, nil)
	Props.boxes(truck, random, -4.4, -1.6, 0, -118, -115, nil)
	Props.boxes(truck, random, -10.4, -7.6, 2, -117, -114.4, nil)
end

local function buildBackRooms(root)
	local random = Kit.random(2209)

	local storage = Kit.folder(root, "Storage")
	-- Uma pilha por produto, na ordem dos corredores da loja.
	local stock = {
		{ "Cereal", "Rice", "CannedCorn", "Sardines", "Bread", "Cookies", "Soda", "Water", "PetFood" },
		{ "Detergent", "LaundrySoap", "ToiletPaper", "Shampoo", "Milk", "Cheese" },
	}
	for index, productId in stock[1] do
		Props.stockCrate(storage, productId, -56 + (index - 1) * 4.8, -109)
	end
	for index, productId in stock[2] do
		Props.stockCrate(storage, productId, -53 + (index - 1) * 4.8, -98)
	end
	Props.rack(storage, random, -58, -44, -86.3, -83.2)
	Props.terminal(storage, -20.5, -82.5)
	Props.returnPoint(storage, -13.5, -82.5)
	Props.pallet(storage, random, -16, -98)
	Props.pallet(storage, random, -8, -90)
	local dock = Kit.box(storage, "DockDoor", -10.5, -1.5, 0, 10, -111.5, -111.2, Styles.Steel)
	dock:AddTag(Tags.DockDoor)
	buildTruck(storage, random)
	Kit.label(dock, { Enum.NormalId.Back }, "DOCA", { TextSize = 60, Color = Styles.DarkMetal.Color })

	local coldRoom = Kit.folder(root, "ColdRoom")
	local crate = Kit.style(Styles.White, { Color = Color3.fromRGB(190, 206, 212) })
	Props.rack(coldRoom, random, 1.2, 18.8, -111.2, -108, crate)
	Props.rack(coldRoom, random, 1.2, 8, -101, -98, crate)

	local staffRoom = Kit.folder(root, "StaffRoom")
	for index = 1, 6 do
		local x0 = 21.5 + (index - 1) * 2.6
		local locker = Kit.box(staffRoom, "Locker", x0, x0 + 2.5, 0, 7.2, -111.4, -109.4, Styles.Green)
		Kit.label(locker, { Enum.NormalId.Back }, string.format("%02d", index), { TextSize = 30 })
	end
	Props.table(staffRoom, "Table", 25, 33, -102, -98)
	for _, x in { 27, 31 } do
		Props.chair(staffRoom, CFrame.new(x, 0, -96.6))
		Props.chair(staffRoom, CFrame.new(x, 0, -103.4) * HALF_TURN)
	end
	Kit.box(staffRoom, "BoardFrame", 20.5, 20.65, 3, 7, -95, -88, Styles.Wood)
	local board = Kit.box(staffRoom, "Board", 20.65, 20.7, 3.4, 6.6, -92.8, -90.2, Styles.White)
	Kit.label(board, { Enum.NormalId.Right }, "TURNO DA\nMADRUGADA", { TextSize = 18, Color = Styles.Black.Color })
	Kit.document(board, "NightShiftRules", "object.notice")

	local office = Kit.folder(root, "Office")
	Props.table(office, "Desk", 45, 54, -103, -99)
	Props.monitor(office, CFrame.new(47.5, 4.1, -101) * HALF_TURN, 2.6, 1.7)
	Kit.box(office, "MonitorStand", 47.2, 47.8, 3, 3.3, -101.3, -100.7, Styles.Black)
	Props.chair(office, CFrame.new(49.5, 0, -105) * HALF_TURN)
	for index = 0, 2 do
		local x0 = 54 + index * 1.8
		Kit.box(office, "Cabinet", x0, x0 + 1.7, 0, 5, -111.4, -109, Styles.DarkMetal)
	end
	local memo = Kit.box(office, "Memo", 50.6, 52, 3, 3.06, -101.6, -99.8, Styles.White)
	Kit.document(memo, "ManagerMemo", "object.memo")
end

local function buildLamp(parent, x, z)
	local lamp = Kit.model(parent, "Lamp")
	Kit.box(lamp, "Foot", x - 0.8, x + 0.8, -0.3, 1, z - 0.8, z + 0.8, Styles.Sidewalk)
	Kit.box(lamp, "Pole", x - 0.25, x + 0.25, 1, 22, z - 0.25, z + 0.25, Styles.DarkMetal)
	Kit.box(lamp, "Head", x - 2, x + 2, 22, 22.5, z - 1, z + 1, Styles.DarkMetal)
	Kit.fixture(
		lamp,
		"Parking",
		Vector3.new(3.4, 0.15, 1.4),
		CFrame.new(x, 21.9, z),
		Color3.fromRGB(255, 214, 160),
		{ Class = "SpotLight", Range = 46, Angle = 120, Brightness = 2, Shadows = true }
	)
end

local function buildExterior(root)
	local exterior = Kit.folder(root, "Exterior")
	Kit.box(exterior, "Surroundings", -300, 300, -3, -1.2, -300, 300, Styles.Grass)
	Kit.box(exterior, "Sidewalk", -90, 90, -1.2, 0, 0, 8.5, Styles.Sidewalk)
	Kit.box(exterior, "ParkingLot", -90, 90, -1.2, -0.3, 8.5, 85, Styles.Asphalt)
	for index = 0, 10 do
		local x = -50 + index * 10
		Kit.box(exterior, "ParkingLine", x - 0.15, x + 0.15, -0.3, -0.27, 42, 60, Styles.White)
	end

	Kit.box(exterior, "Parapet", -60.5, 60.5, 15, 18, -0.5, 0.5, Styles.Green)
	Kit.box(exterior, "Awning", -44, -28, 9.6, 10.2, 0.5, 7.5, Styles.Green)
	Kit.fixture(
		exterior,
		"Entrance",
		Vector3.new(12, 0.15, 1),
		CFrame.new(-36, 9.5, 4),
		Color3.fromRGB(248, 250, 240),
		{ Class = "PointLight", Range = 22, Brightness = 1 }
	)
	local sign = Kit.box(exterior, "StoreSign", -24, 24, 11.5, 17.5, 0.5, 1.1, Styles.Green)
	Kit.label(sign, { Enum.NormalId.Back }, "GREEN MARKET", {
		TextSize = 190,
		LightInfluence = 0,
		Brightness = 2,
		MaxDistance = 400,
	})

	buildLamp(exterior, -62, 50)
	buildLamp(exterior, 0, 66)
	buildLamp(exterior, 62, 50)
	buildLamp(exterior, -8, 24)

	-- Grade visível de 8 studs, com barreira invisível acima para ninguém sair do mapa.
	local fence = Kit.folder(exterior, "Fence")
	local mesh = Kit.style(Styles.DarkMetal, { Transparency = 0.7, CastShadow = false })
	local function run(x0, x1, z0, z1)
		Kit.box(fence, "Mesh", x0, x1, -0.3, 8, z0, z1, mesh)
		Kit.box(fence, "Rail", x0, x1, 8, 8.2, z0, z1, Styles.DarkMetal)
		Kit.box(fence, "Barrier", x0, x1, 8.2, 50, z0, z1, Styles.Invisible)
	end
	run(-90, -60.5, 0.5, 0.7)
	run(60.5, 90, 0.5, 0.7)
	run(-90, 90, 84.8, 85)
	-- Vãos por onde os carros passam; para os jogadores há uma barreira invisível.
	for _, x in { -90, 89.8 } do
		run(x, x + 0.2, 0.7, 66)
		run(x, x + 0.2, 78, 84.8)
		Kit.box(fence, "Barrier", x, x + 0.2, -0.3, 50, 66, 78, Styles.Invisible)
	end
	Kit.box(exterior, "Road", -300, -90, -1.3, -0.3, 66, 78, Styles.Asphalt)
	Kit.box(exterior, "Road", 90, 300, -1.3, -0.3, 66, 78, Styles.Asphalt)
	-- Uma vaga sim, outra não: o motorista precisa de espaço para descer.
	for _, x in { -45, -25, -5, 15 } do
		local stall = Kit.marker(exterior, "ParkingStall", x, 51)
		stall.CFrame = CFrame.new(x, -0.3, 51)
		stall:AddTag(Tags.ParkingStall)
	end
end

local function buildCustomerPoints(root)
	-- Nas pontas escuras da calçada, para ninguém ver o cliente surgir.
	local points = Kit.folder(root, "CustomerSpawns")
	for index, x in { -86, 86 } do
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
	for index, at in
		{ { -37.5, -34 }, { -22.5, -50 }, { -7.5, -38 }, { 7.5, -52 }, { 22.5, -32 }, { -51.5, -48 }, { -10, -77 }, { 50, -30 } }
	do
		add("Stain", at[1], at[2], { Turn = index * 50 })
	end
	for index, at in
		{ { -33, -21 }, { -48, -14 }, { 31, -21 }, { 36, -13 }, { -20, -64 }, { 41, -64 }, { 36, -88 }, { 48, -7 } }
	do
		add("Trash", at[1], at[2], { Turn = index * 70 })
	end
	for index, at in
		{ { -24, -92 }, { -42, -90 }, { -12, -104 }, { -50, -78.5 }, { 20, -79 }, { -35, -64 }, { 8.5, -64 }, { 37, -45 } }
	do
		add("EmptyBox", at[1], at[2], { Turn = index * 35 })
	end
	add("Cart", -52, -20, { Turn = 25 })
	add("Cart", 36, -25, { Turn = -30 })
	add("Cart", -20, 14, { Y = -0.3, Turn = 70 })
	add("Cart", -52, 15, { Y = -0.3, Turn = -50 })
	-- Sobre o tampo de mesas e pias.
	add("Equipment", 29, -99.2, { Y = 3 })
	add("Equipment", 54, -17.6, { Y = 3 })
	add("Equipment", 58, -25, { Y = 2.9 })
	add("Equipment", 58, -43, { Y = 2.9 })
	-- Nas cabeceiras das gôndolas, com o produto de um dos lados.
	add("Expired", -45, -24.4, { ProductId = "Cereal" })
	add("Expired", -30, -61.6, { ProductId = "CannedCorn" })
	add("Expired", -15, -61.6, { ProductId = "Bread" })
	add("Expired", 15, -61.6, { ProductId = "Detergent" })
	add("Expired", 30, -24.4, { ProductId = "ToiletPaper" })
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
		{ { -55, 3, -104 }, { 10, 4, -108 }, { 56, 3, -90 }, { 54, 3, -24 }, { 54, 3, -42 }, { -57, 4, -77 }, { 57, 4, -77 }, { 54, 4, -64 }, { 0, 14, -40 }, { -40, 14, -66 }, { 30, 3, -66 } }
	do
		add("Noise", at[1], at[2], at[3])
	end
	-- turn: 0 olha para -Z; 90, para -X; -90, para +X; 180, para +Z.
	add("Watcher", 3.5, -0.3, 63, 0)
	add("Watcher", -60, -0.3, 45, 0)
	add("Watcher", 60, -0.3, 45, 0)
	add("Watcher", 18, 0, 7, 0)
	add("Stocker", -41, 0, -50, 90)
	add("Stocker", -34, 0, -36, -90)
	add("Stocker", 19.4, 0, -54, 90)
	add("Stocker", -24, 0, -105.6, 0)
	add("Stocker", 13, 0, -105.6, 0)
	add("Stocker", 55, 0, -43, -90)
	add("Manager", 49.5, 0, -107.6, 180)
	add("Cargo", -5.6, 0, -121.5, 180)
	add("CrawlStart", -56, 13.9, -77)
	add("CrawlEnd", 56, 13.9, -77)
	add("Forbidden", -56, 0, -77, -90)
	add("Forbidden", 15, 0, -89, 180)
	add("Forbidden", 36, 0, -107, 0)
	add("Forbidden", -4, 0, -85.5, 90)
end

-- O que faz a loja parecer usada.
local function buildDecor(root)
	local decor = Kit.folder(root, "Decor")
	local random = Kit.random(88)
	local dado = Kit.style(Styles.Wall, { Color = Color3.fromRGB(74, 96, 74) })
	local skirting = Kit.style(Styles.Black, { CastShadow = false })

	-- Barrado escuro nas paredes da área de vendas, com vãos nas portas.
	for _, span in { { -60, 32 }, { 40, 44 } } do
		Kit.box(decor, "Dado", span[1], span[2], 0, 3.2, -71.5, -71.42, dado)
		Kit.box(decor, "Skirting", span[1], span[2], 0, 0.5, -71.42, -71.36, skirting)
	end
	for _, span in { { -71.5, -66.5 }, { -61.5, -49.5 }, { -44.5, -31.5 }, { -26.5, -12.5 }, { -7.5, -0.5 } } do
		Kit.box(decor, "Dado", 43.42, 43.5, 0, 3.2, span[1], span[2], dado)
		Kit.box(decor, "Skirting", 43.36, 43.42, 0, 0.5, span[1], span[2], skirting)
	end
	Decor.ceilingGrid(decor, -59.5, 43.5, -71.5, -0.5, Kit.WALL_HEIGHT, 6)
	Decor.wornTiles(decor, random, -56, 40, -70, -2, 46)

	-- Interior
	Decor.atm(decor, CFrame.new(-58.3, 0, -14) * CFrame.Angles(0, math.rad(-90), 0))
	Decor.baskets(decor, -44.5, -12)
	Decor.coffeeStation(decor, CFrame.new(42.2, 0, -20) * CFrame.Angles(0, math.rad(90), 0))
	Decor.magazineRack(decor, CFrame.new(35, 0, -1.4))
	Decor.trashBin(decor, 41.8, -15)
	Decor.trashBin(decor, -28, -2.4)
	Decor.neonOpen(decor, CFrame.new(-18, 8.4, -0.75))
	for _, at in { { -46, "LEVE 3\nPAGUE 2" }, { -38, "PROIBIDO\nFUMAR" }, { 12, "OFERTA\nDA SEMANA" }, { 28, "SORRIA\nVOCÊ ESTÁ\nSENDO\nFILMADO" } } do
		Decor.poster(decor, CFrame.new(at[1], 6, -71.4) * HALF_TURN, at[2])
	end
	Decor.poster(decor, CFrame.new(43.36, 6, -38) * CFrame.Angles(0, math.rad(90), 0), "DESAPARECIDO\n\nVISTO PELA\nÚLTIMA VEZ\nNESTA LOJA")
	Decor.poster(decor, CFrame.new(43.36, 6, -55.5) * CFrame.Angles(0, math.rad(90), 0), "CONTRATA-SE\n\nTURNO DA\nMADRUGADA")
	Decor.extinguisher(decor, CFrame.new(30.6, 0, -71) * HALF_TURN)
	Decor.extinguisher(decor, CFrame.new(-8, 0, -81.2))
	Decor.camera(decor, Vector3.new(-58, 12.4, -2), Vector3.new(-20, 0, -40))
	Decor.camera(decor, Vector3.new(42.4, 12.4, -2), Vector3.new(0, 0, -40))
	Decor.camera(decor, Vector3.new(42.4, 12.4, -70), Vector3.new(0, 0, -30))
	Decor.camera(decor, Vector3.new(-2, 12.4, -84), Vector3.new(-40, 0, -108))

	-- Corredor técnico e depósito
	Decor.pipes(decor, -59, 59, 12.6, -74.4)
	Decor.pipes(decor, -59, -1, 12.8, -111)
	Decor.trashBin(decor, 57.5, -74.5)

	-- Lado de fora
	Decor.vendingMachine(decor, CFrame.new(45, 0, 1.8) * HALF_TURN, "REFRESCO", Color3.fromRGB(150, 34, 32))
	Decor.vendingMachine(decor, CFrame.new(49, 0, 1.8) * HALF_TURN, "LANCHES", Color3.fromRGB(38, 74, 120))
	Decor.iceBox(decor, CFrame.new(55, 0, 1.9) * HALF_TURN)
	Decor.trashBin(decor, -44, 1.8)
	Decor.dumpster(decor, 74, 4)
	for index = 0, 13 do
		local side = if index % 2 == 0 then -1 else 1
		Decor.tree(decor, side * (104 + index * 6), random(10, 130), random(20, 30))
	end
	for index = 0, 9 do
		Decor.tree(decor, -110 + index * 25, random(96, 125), random(20, 32))
	end
	-- Manchas de óleo nas vagas.
	for _, x in { -45, -25, -5, 15, 35 } do
		local stain = Kit.part(decor, "Oil", Vector3.new(0.03, random(2, 4), random(2, 4)), CFrame.new(x + random(-1, 1), -0.28, 50) * CFrame.Angles(0, 0, math.rad(90)), {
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
		local cframe = CFrame.new(-43.5 + (index - 1) * 3, -0.2, 22)
		local spawn = Kit.part(spawns, `Spawn_{index}`, Vector3.new(2.5, 0.2, 2.5), cframe, style, "SpawnLocation")
		spawn.Duration = 0
		spawn.Neutral = true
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
	buildExterior(root)
	buildMessSpots(root)
	buildHorrorSpots(root)
	buildDecor(root)
	buildSpawns(root)
	buildCustomerPoints(root)
	return root
end
