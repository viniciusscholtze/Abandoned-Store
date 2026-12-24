--[[
	Verifica o arquivo montado pelo Rojo, sem abrir o Studio.
	Uso: lune run tests/place   (depois de rojo build -o build/AbandonedStore.rbxl)

	Cobre os contratos entre mapa e código (tags, atributos, textos, documentos) e a
	circulação: um personagem precisa conseguir andar do spawn até cada área.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Documents = require("../src/shared/Configs/Documents")
local GameConfig = require("../src/shared/Configs/GameConfig")
local InteractionConfig = require("../src/shared/Configs/InteractionConfig")
local Messes = require("../src/shared/Configs/Messes")
local Products = require("../src/shared/Configs/Products")
local Tags = require("../src/shared/Configs/Tags")
local Texts = require("../src/shared/Configs/Texts")

local game = roblox.deserializePlace(fs.readFile("build/AbandonedStore.rbxl"))
local map = game:GetService("Workspace"):FindFirstChild("Map"):FindFirstChild("GreenMarket")
local descendants = map:GetDescendants()

local failures, total = 0, 0

local function test(name, body)
	total += 1
	local ok, err = pcall(body)
	if not ok then
		failures += 1
	end
	print(if ok then `ok    {name}` else `FALHA {name}\n      {err}`)
end

local function tagged(tag)
	local result = {}
	for _, instance in descendants do
		if instance:HasTag(tag) then
			table.insert(result, instance)
		end
	end
	return result
end

test("a estrutura de pastas do projeto existe", function()
	for _, path in
		{
			"ReplicatedStorage/Modules",
			"ReplicatedStorage/Configs",
			"ReplicatedStorage/Remotes/Notify",
			"ReplicatedStorage/Remotes/ShowDocument",
			"ReplicatedStorage/Remotes/NightResults",
			"ReplicatedStorage/Remotes/OpenShop",
			"ReplicatedStorage/Remotes/ShopRequest",
			"ReplicatedStorage/SessionState",
			"ServerScriptService/ServerMain",
			"ServerScriptService/Services/InteractionService",
			"ServerScriptService/GameManager/GameService",
			"StarterPlayer/StarterPlayerScripts/ClientController/Controllers",
			"StarterPlayer/StarterPlayerScripts/ClientController/UI",
			"StarterGui/MainHUD",
			"StarterGui/TaskUI",
			"StarterGui/InteractionUI",
			"StarterGui/InvestigationUI",
			"StarterGui/ShopUI",
			"StarterGui/ResultsUI",
			"StarterGui/MenuUI",
			"StarterGui/JournalUI",
			"StarterGui/StoryUI",
			"ServerStorage/Corridor",
			"ReplicatedStorage/Remotes/ShowEnding",
			"ReplicatedStorage/Remotes/StareRequest",
			"StarterGui/KeypadUI",
			"StarterGui/CameraUI",
			"ReplicatedStorage/Remotes/OpenKeypad",
			"ReplicatedStorage/Remotes/InvestigationRequest",
			"ReplicatedStorage/Remotes/OpenCameras",
			"ReplicatedStorage/Remotes/CameraRequest",
			"ReplicatedStorage/Remotes/EquipmentRequest",
			"ReplicatedStorage/Remotes/PlaySound",
			"ReplicatedStorage/Remotes/AdminRequest",
			"ReplicatedStorage/Remotes/HorrorCue",
			"ServerScriptService/Horror/HorrorDirector",
		}
	do
		local current = game
		for name in string.gmatch(path, "[^/]+") do
			current = current:FindFirstChild(name)
			assert(current, `faltando: {path}`)
		end
	end
end)

test("primeira pessoa e streaming estão configurados", function()
	assert(game:GetService("StarterPlayer").CameraMode == roblox.Enum.CameraMode.LockFirstPerson)
	assert(game:GetService("Workspace").StreamingEnabled == true)
end)

test("todas as peças do mapa estão ancoradas", function()
	for _, instance in descendants do
		if instance:IsA("BasePart") then
			assert(instance.Anchored, instance:GetFullName())
		end
	end
end)

test("cada interativo tem tipo, âncora, rótulo e dados válidos", function()
	local zones = {}
	for _, fixture in tagged(Tags.LightFixture) do
		zones[fixture:GetAttribute("Zone")] = true
	end
	local interactables = tagged(Tags.Interactable)
	local byType = {}
	for _, target in interactables do
		local kind = target:GetAttribute("InteractionType")
		byType[kind] = (byType[kind] or 0) + 1
	end
	for kind, expected in { Door = 10, LightSwitch = 9, Document = 11, Keypad = 1, CameraConsole = 1, Gauge = 3, Passage = 1, Shelf = 18, StockCrate = 18, Checkout = 2, ReturnPoint = 1, Terminal = 1, Breaker = 1, Pump = 3, Hide = 4, Radio = 3 } do
		assert(byType[kind] == expected, `{kind}: esperados {expected}, há {byType[kind]}`)
	end
	for _, target in interactables do
		local name = target:GetFullName()
		local kind = target:GetAttribute("InteractionType")
		assert(InteractionConfig.Types[kind], `{name}: tipo {kind}`)
		assert(target:IsA("BasePart") or target:FindFirstChild("PromptAnchor"), `{name}: sem âncora`)
		if kind == "LightSwitch" then
			local zone = target:GetAttribute("Zone")
			assert(zones[zone], `{name}: zona {zone} sem luminárias`)
			assert(Texts["zone." .. zone], `{name}: zona {zone} sem texto`)
		elseif kind == "Door" or kind == "Document" or kind == "Gauge" then
			assert(Texts[target:GetAttribute("LabelKey")], `{name}: LabelKey sem texto`)
		end
		if kind == "Document" then
			assert(Documents[target:GetAttribute("DocumentId")], `{name}: documento inexistente`)
		end
	end
end)

test("cada porta tem folhas com eixo e ângulo", function()
	local doors = tagged(Tags.Door)
	assert(#doors == 10, `esperadas 10 portas, há {#doors}`)
	for _, door in doors do
		local leaves = 0
		for _, child in door:GetChildren() do
			if child.Name == "Leaf" then
				leaves += 1
				assert(child.PrimaryPart and child.PrimaryPart.Name == "Hinge", `{door.Name}: folha sem eixo`)
				assert(math.abs(child:GetAttribute("OpenAngle")) == 90, `{door.Name}: ângulo`)
			end
		end
		assert(leaves > 0, `{door.Name}: sem folhas`)
	end
end)

test("cada produto tem uma prateleira e uma pilha no depósito", function()
	for _, tag in { Tags.ProductShelf, Tags.StockCrate } do
		local found = {}
		for _, instance in tagged(tag) do
			local productId = instance:GetAttribute("ProductId")
			assert(Products[productId], `{instance.Name}: produto {productId} inexistente`)
			assert(not found[productId], `{tag} repetida para {productId}`)
			found[productId] = true
		end
		for productId in Products do
			assert(found[productId], `{productId} sem {tag}`)
		end
	end
end)

test("cada tipo de bagunça tem modelo interativo e pontos suficientes no mapa", function()
	local models = game:GetService("ServerStorage"):FindFirstChild("Messes")
	local spots, total = {}, 0
	for _, spot in tagged(Tags.MessSpot) do
		local kind = spot:GetAttribute("Kind")
		assert(Messes.Kinds[kind], `{spot.Name}: tipo {kind} inexistente`)
		assert(kind ~= "Expired" or Products[spot:GetAttribute("ProductId")], "ponto de vencidos sem produto")
		spots[kind] = (spots[kind] or 0) + 1
		total += 1
	end
	for kind, mess in Messes.Kinds do
		assert(spots[kind], `{kind}: sem pontos`)
		assert(Texts[mess.ActionKey] and Texts[mess.ObjectKey], `{kind}: sem texto`)
		local model = models:FindFirstChild(kind)
		assert(model and model:HasTag(Tags.Interactable), `{kind}: sem modelo interativo`)
		assert(model:GetAttribute("InteractionType") == "Mess", `{kind}: tipo de interação`)
		assert(model:FindFirstChild("PromptAnchor"), `{kind}: sem âncora`)
		local base = model.PrimaryPart
		assert(base and base.CFrame.Position.Magnitude == 0, `{kind}: sem pivô na origem, afundaria no piso`)
		for _, part in model:GetDescendants() do
			assert(not part:IsA("BasePart") or part.Anchored, `{kind}: peça solta`)
		end
	end
	local most = Messes.MaxBase + Messes.MaxPerPlayer * GameConfig.MaxPlayers
	assert(total >= most, `{total} pontos para até {most} bagunças`)
end)

test("criaturas, carros e lugares do terror estão completos", function()
	local storage = game:GetService("ServerStorage")
	local spots = {}
	for _, spot in tagged(Tags.HorrorSpot) do
		local kind = spot:GetAttribute("Kind")
		spots[kind] = (spots[kind] or 0) + 1
	end
	for _, kind in { "Noise", "Watcher", "Window", "Manager", "Cargo", "CrawlStart", "CrawlEnd", "AisleCrawl", "Forbidden" } do
		assert(spots[kind], `{kind}: sem lugar no mapa`)
	end
	for _, name in { "Manager", "Cargo", "Stocker", "Crawler", "Watcher", "Employee", "Queue" } do
		local creature = storage.Creatures:FindFirstChild(name)
		assert(creature and creature:HasTag(Tags.Creature), `{name}: sem modelo`)
		assert(creature.PrimaryPart.CFrame.Position.Magnitude == 0, `{name}: raiz fora da origem`)
		local limbs = 0
		for _, child in creature:GetChildren() do
			if child:IsA("Model") then
				assert(child.PrimaryPart, `{name}: {child.Name} sem articulação`)
				limbs += 1
			end
		end
		assert(limbs >= 3, `{name}: {limbs} membros`)
	end
	for _, car in storage.Vehicles:GetChildren() do
		assert(car:HasTag(Tags.Car) and car.PrimaryPart.Name == "Root", `{car.Name}: raiz`)
	end
	local stalls = { Parking = 0, Pump = 0 }
	for _, stall in tagged(Tags.ParkingStall) do
		stalls[stall:GetAttribute("Kind")] += 1
	end
	assert(stalls.Parking >= 2 and stalls.Pump == #tagged(Tags.FuelPump), "vagas ou bombas")
	assert(#tagged(Tags.Cart) >= 3 and #tagged(Tags.AisleSign) == 3, "carrinhos ou placas")
	assert(#tagged(Tags.SecurityScreen) == 6 and #tagged(Tags.DockDoor) == 1, "monitores ou doca")
end)

test("todo documento está no mapa uma vez, e há câmeras e lugares para a senha", function()
	local placed = {}
	for _, target in tagged(Tags.Interactable) do
		local id = target:GetAttribute("DocumentId")
		if id then
			assert(not placed[id], `{id} repetido`)
			placed[id] = true
		end
	end
	local orders = {}
	for id, document in Documents do
		assert((placed[id] == true) == (document.Place == nil), `{id}: no mapa, {placed[id] == true}`)
		assert(not orders[document.Order], `{id}: ordem repetida`)
		orders[document.Order] = true
	end
	assert(#tagged(Tags.ScrapSpot) >= 8, "poucos lugares para os papéis da senha")
	local cameras = tagged(Tags.CameraSpot)
	assert(#cameras == #tagged(Tags.SecurityScreen), "uma câmera por monitor")
	for _, spot in cameras do
		assert(Texts["camera." .. spot.Name] and spot:GetAttribute("Order"), `{spot.Name}: sem nome ou ordem`)
	end
end)

test("o corredor 7 tem saída, os dois objetivos, lâmpadas e etiquetas, sem peça solta", function()
	local corridor = game:GetService("ServerStorage"):FindFirstChild("Corridor")
	local kinds, names, parts = {}, {}, 0
	for _, instance in corridor:GetDescendants() do
		names[instance.Name] = (names[instance.Name] or 0) + 1
		if instance:IsA("BasePart") then
			parts += 1
			assert(instance.Anchored, `{instance.Name}: solta`)
		end
		local kind = instance:GetAttribute("InteractionType")
		if kind then
			kinds[`{kind}{instance:GetAttribute("Goal") or ""}`] = true
			assert(InteractionConfig.Types[kind] and instance:FindFirstChild("PromptAnchor"), kind)
		end
	end
	for _, kind in { "CorridorExit", "CorridorGoalBook", "CorridorGoalSwitch" } do
		assert(kinds[kind], `falta {kind}`)
	end
	assert(names.Lamp >= 10 and names.NameTag >= 6, "lâmpadas ou etiquetas")
	assert(parts < 380, `{parts} peças`)
end)

test("há um ponto de entrada por jogador", function()
	local count = 0
	for _, instance in descendants do
		if instance:IsA("SpawnLocation") then
			count += 1
		end
	end
	assert(count >= GameConfig.MaxPlayers, `{count} pontos`)
end)

test("o total de peças cabe no orçamento de performance", function()
	local parts = 0
	for _, instance in descendants do
		if instance:IsA("BasePart") then
			parts += 1
		end
	end
	assert(parts <= 2260, `{parts} peças`)
end)

--[[
	Circulação: marca as células ocupadas por peças sólidas na altura do corpo e expande
	a partir do spawn. Com as portas abertas, toda área destrancada deve ser alcançada.
]]
local CELL = 0.5
local BODY_RADIUS = 1
local BODY_LOW, BODY_HIGH = 1, 5

local function cellKey(cx, cz)
	return cx * 100000 + cz
end

local function buildObstacles()
	local blocked = {}
	for _, part in descendants do
		if not (part:IsA("BasePart") and part.CanCollide) then
			continue
		end
		local door = part:FindFirstAncestor("Leaf")
		if door and not door.Parent:GetAttribute("Locked") then
			continue
		end
		local size, position = part.Size, part.CFrame.Position
		local right, up, look = part.CFrame.RightVector, part.CFrame.UpVector, part.CFrame.LookVector
		local function extent(axis)
			return (math.abs(right[axis]) * size.X + math.abs(up[axis]) * size.Y + math.abs(look[axis]) * size.Z) / 2
		end
		local halfY = extent("Y")
		if position.Y + halfY <= BODY_LOW or position.Y - halfY >= BODY_HIGH then
			continue
		end
		local halfX, halfZ = extent("X") + BODY_RADIUS, extent("Z") + BODY_RADIUS
		for cx = math.ceil((position.X - halfX) / CELL), math.floor((position.X + halfX) / CELL) do
			for cz = math.ceil((position.Z - halfZ) / CELL), math.floor((position.Z + halfZ) / CELL) do
				blocked[cellKey(cx, cz)] = true
			end
		end
	end
	return blocked
end

local function flood(blocked, x, z)
	local reached = {}
	local queue = { { x / CELL, z / CELL } }
	reached[cellKey(queue[1][1], queue[1][2])] = true
	local head = 1
	while queue[head] do
		local cx, cz = queue[head][1], queue[head][2]
		head += 1
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = cx + step[1], cz + step[2]
			local key = cellKey(nx, nz)
			if not blocked[key] and not reached[key] then
				assert(math.abs(nx * CELL) < 95 and nz * CELL < 90, "é possível sair do mapa")
				reached[key] = true
				table.insert(queue, { nx, nz })
			end
		end
	end
	return reached
end

test("todas as áreas são alcançáveis a pé e a sala lacrada não é", function()
	local reached = flood(buildObstacles(), -13, 17)
	local unreached = {}
	local function isReached(x, z)
		return reached[cellKey(x / CELL, z / CELL)] == true
	end
	for name, point in
		{
			["entrada"] = { -13, -8 },
			["corredor 1"] = { -24, -20 },
			["corredor 2"] = { -13, -20 },
			["corredor 3"] = { -2, -20 },
			["operador do caixa 1"] = { 14, -7 },
			["operador do caixa 2"] = { 14, -22 },
			["fundo da área de vendas"] = { -4, -31 },
			["corredor técnico"] = { -24, -40 },
			["depósito"] = { -14, -50 },
			["fundo do depósito"] = { -20, -77 },
			["câmara fria"] = { 9, -65 },
			["funcionários"] = { 20, -53 },
			["escritório"] = { 27, -53 },
			["segurança"] = { 21, -3 },
			["banheiro A"] = { 22, -13 },
			["banheiro B"] = { 22, -21 },
			["bomba 2"] = { 15.5, 32 },
			["pátio do quadro de energia"] = { -36, -20 },
		}
	do
		if not isReached(point[1], point[2]) then
			table.insert(unreached, name)
		end
	end
	assert(#unreached == 0, `inalcançável: {table.concat(unreached, ", ")}`)
	assert(not isReached(25, -30), "a sala lacrada está acessível")

	local function isNearReach(position)
		for dx = -5, 5, 0.5 do
			for dz = -5, 5, 0.5 do
				if dx * dx + dz * dz <= 25 and isReached(math.round((position.X + dx) / CELL) * CELL, math.round((position.Z + dz) / CELL) * CELL) then
					return true
				end
			end
		end
		return false
	end
	for _, target in descendants do
		if target:HasTag(Tags.ScrapSpot) then
			assert(isNearReach(target.CFrame.Position), `papel da senha inalcançável: {target.Name}`)
		end
	end

	-- Onde jogadores e clientes param: diante de cada prateleira, pilha e posição de fila.
	local function snap(value)
		return math.round(value / CELL) * CELL
	end
	for _, target in descendants do
		if target.Name == "PromptAnchor" and not target.Parent:HasTag(Tags.Door) and target.Parent.Name ~= "Passage" then
			local spot = target.CFrame.Position + target.CFrame.LookVector * 2
			assert(isReached(snap(spot.X), snap(spot.Z)), `ponto inalcançável: {target.Parent.Name}`)
		elseif target:HasTag(Tags.PatrolPoint) then
			local spot = target.CFrame.Position
			assert(isReached(snap(spot.X), snap(spot.Z)), `patrulha inalcançável: {target.Name} em {spot}`)
		elseif target:HasTag(Tags.CustomerSpawn) or string.match(target.Name, "^Queue_") then
			local spot = target.CFrame.Position
			assert(isReached(snap(spot.X), snap(spot.Z)), `ponto inalcançável: {target:GetFullName()}`)
		elseif target:HasTag(Tags.MessSpot) then
			-- Alguns ficam sobre móveis: basta alcançar um lugar ao lado.
			local position = target.CFrame.Position
			local found = false
			for dx = -3, 3, 0.5 do
				for dz = -3, 3, 0.5 do
					found = found or isReached(snap(position.X + dx), snap(position.Z + dz))
				end
			end
			assert(found, `bagunça inalcançável: {target.Name} em {position}`)
		end
	end
end)

print(`\n{total - failures}/{total} verificações passaram`)
process.exit(if failures == 0 then 0 else 1)
