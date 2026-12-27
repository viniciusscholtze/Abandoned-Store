-- Etapa 5: sons, luzes, energia, anomalias, criaturas, carros e o diretor do terror.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage.Configs.Sounds)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Harness = require(script.Parent.Harness)

local playerGui, character, camera = Harness.playerGui, Harness.character, Harness.camera
local test, waitUntil = Harness.test, Harness.waitUntil

local session = ReplicatedStorage.SessionState
local trigger = ReplicatedStorage:WaitForChild("TestTrigger")

local function expect(condition, message, timeout)
	assert(waitUntil(condition, timeout or 3), message)
end

-- Dispara sem esperar o fim; devolve uma função que espera e retorna o resultado.
local function start(eventId, target)
	local result = nil
	task.spawn(function()
		local ok, value = pcall(trigger.InvokeServer, trigger, eventId, target)
		result = { Ok = ok, Value = value }
	end)
	return function(timeout)
		expect(function()
			return result ~= nil
		end, `{eventId} não terminou`, timeout or 30)
		assert(result.Ok, result.Value)
		return result.Value
	end
end

local function standAt(position, target)
	character:PivotTo(CFrame.lookAt(position, Vector3.new(target.X, position.Y, target.Z)))
	camera.CFrame = CFrame.lookAt(position + Vector3.new(0, 1.5, 0), target)
	task.wait(1)
end

local function find(tag, predicate)
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:IsDescendantOf(workspace) and (not predicate or predicate(instance)) then
			return instance
		end
	end
	return nil
end

local function countLit(isEmergency)
	local lit = 0
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		local light = fixture:FindFirstChildWhichIsA("Light", true)
		if (fixture:GetAttribute("Zone") == "Emergency") == isEmergency and light and light.Enabled then
			lit += 1
		end
	end
	return lit
end

-- Um lugar livre com vista da criatura.
local function standInView(creature, distance)
	local focus = creature:GetPivot().Position + Vector3.new(0, 4, 0)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, creature }
	for step = 0, 23 do
		local angle = step * math.pi / 12
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		if not workspace:Raycast(focus, direction * (distance + 2), params) then
			standAt(Vector3.new(focus.X, 3.2, focus.Z) + direction * distance, focus)
			return
		end
	end
end

local scares = 0
ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function(name)
	scares += if name == "Scare" or name == "Jumpscare" then 1 else 0
end)

-- Dispara, espera a criatura, olha para ela até sumir e confere se o susto foi sentido.
local function testCreature(eventId, name, position, look, options)
	options = options or {}
	test(`{eventId}: a criatura aparece, é vista e assusta`, function()
		standAt(position, look)
		local before = scares
		local finish = start(eventId, options.Target)
		local creature = nil
		expect(function()
			creature = workspace.Creatures:GetChildren()[1]
			return creature ~= nil
		end, "não apareceu", 12)
		assert(not name or creature.Name == name, creature.Name)
		if options.Approach then
			standInView(creature, options.Approach)
		end
		local deadline = os.clock() + 45
		while os.clock() < deadline do
			creature = workspace.Creatures:GetChildren()[1]
			if not creature then
				task.wait(0.6)
				creature = workspace.Creatures:GetChildren()[1]
				if not creature then
					break
				end
			end
			local focus = creature:GetPivot().Position + Vector3.new(0, if creature.Name == "Crawler" then -2 else 5, 0)
			local flat = Vector3.new(focus.X, character:GetPivot().Position.Y, focus.Z)
			if (flat - character:GetPivot().Position).Magnitude > 0.5 then
				character:PivotTo(CFrame.lookAt(character:GetPivot().Position, flat))
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, focus)
			end
			RunService.RenderStepped:Wait()
		end
		assert(finish(20) == true, "ninguém viu")
		assert(scares > before or options.IsQuiet, "nenhum susto sentido")
		task.wait(1)
	end)
end

return function()
	character:PivotTo(CFrame.new(-13, 3.2, -10))
	task.wait(1)
	-- O primeiro cliente da noite, para o teste dele não depender da fila.
	trigger:InvokeServer("FacelessCustomer")

	test(`os sons do jogo carregam`, function()
		local pending, missing = 0, {}
		for name, sound in Sounds do
			pending += 1
			task.spawn(function()
				local probe = Instance.new("Sound")
				probe.SoundId, probe.Volume, probe.Parent = `rbxassetid://{sound.Id}`, 0, SoundService
				if not waitUntil(function()
					return probe.IsLoaded and probe.TimeLength > 0
				end, 40) then
					table.insert(missing, name)
				end
				probe:Destroy()
				pending -= 1
			end)
		end
		expect(function()
			return pending == 0
		end, "demorou demais", 45)
		assert(#missing == 0, table.concat(missing, ", "))
	end)

	test("o ambiente da loja toca: zumbido, geladeiras e tensão", function()
		for _, name in { "StoreHum", "Tension" } do
			local sound = SoundService:FindFirstChild(name)
			assert(sound and sound.Playing and sound.Volume > 0.05, `{name}: {sound and sound.Volume}`)
		end
		local fridge = find(Tags.LightFixture, function(fixture)
			return fixture:FindFirstChild("Fridge") ~= nil
		end)
		assert(fridge and fridge.Fridge.Playing, "geladeiras mudas")
		assert(session:GetAttribute("Tension") >= 30, `tensão {session:GetAttribute("Tension")} na noite 4`)
	end)

	test("as luzes piscam e voltam ao normal", function()
		local before, lowest = countLit(false), math.huge
		local finish = start("LightFlicker")
		local deadline = os.clock() + 5
		while os.clock() < deadline do
			lowest = math.min(lowest, countLit(false))
			task.wait()
		end
		assert(finish() == true, "não aconteceu")
		assert(lowest < before, "nenhuma luz piscou")
		assert(countLit(false) == before, `ficaram {countLit(false)} de {before} acesas`)
	end)

	test("um carro chega sem saltos, para na vaga e vai embora", function()
		standAt(Vector3.new(-40, 3.2, 14), Vector3.new(-40, 3, 60))
		local known = {}
		for _, other in workspace.Cars:GetChildren() do
			known[other] = true
		end
		local finish = start("EmptyCar")
		local car = nil
		expect(function()
			for _, other in workspace.Cars:GetChildren() do
				car = if known[other] then car else other
			end
			return car ~= nil
		end, "nenhum carro", 5)
		local last, biggest, at, lastStep = car:GetPivot().Position, 0, os.clock(), 0
		local parked = false
		while car.Parent do
			local now = os.clock()
			local position = car:GetPivot().Position
			-- O quanto andou além do que a maior velocidade (50 studs/s) permitiria neste quadro.
			-- O primeiro trecho, ainda na rua escura, depende de quando o carro chega a este cliente.
			if last.X > -125 then
				-- Conta também o quadro anterior: a medida pode cair antes ou depois do movimento.
				biggest = math.max(biggest, (position - last).Magnitude - 55 * (now - at + lastStep))
			end
			parked = parked or (car:GetAttribute("Route") == nil and math.abs(position.Z - 46) < 0.1)
			last, at, lastStep = position, now, now - at
			RunService.RenderStepped:Wait()
		end
		assert(parked, "não parou na vaga")
		assert(biggest < 3, `saltou {biggest} studs`)
		assert(finish() == true, "não se confirmou")
	end)

	test("sem energia a loja apaga, e o quadro a religa", function()
		local before = countLit(false)
		start("Blackout")
		expect(function()
			return session:GetAttribute("Power") == false
		end, "a energia não caiu", 20)
		task.wait(0.5)
		assert(countLit(false) == 0, `{countLit(false)} luzes ainda acesas`)
		assert(countLit(true) == 6, `{countLit(true)} luzes de emergência`)
		assert(#CollectionService:GetTagged(Tags.Checkout) == 2, "caixas")
		local breaker = find(Tags.Interactable, function(target)
			return target:GetAttribute("InteractionType") == "Breaker"
		end)
		Harness.trigger(Harness.approach(breaker))
		expect(function()
			return session:GetAttribute("Power") == true
		end, "a energia não voltou", 8)
		task.wait(0.5)
		assert(countLit(false) == before and countLit(true) == 0, `voltaram {countLit(false)} de {before}`)
	end)

	test("a loja muda sem ninguém ver, fica mudada, e volta ao amanhecer", function()
		standAt(Vector3.new(27, 3.2, -46), Vector3.new(27, 4, -66))
		local function snapshot()
			local texts, products = {}, {}
			for _, tag in { Tags.AisleSign, Tags.Poster } do
				for _, part in CollectionService:GetTagged(tag) do
					texts[part] = part:FindFirstChildWhichIsA("TextLabel", true).Text
				end
			end
			for _, shelf in CollectionService:GetTagged(Tags.ProductShelf) do
				products[shelf] = shelf:GetAttribute("ProductId")
			end
			return texts, products
		end
		local function count(before, after)
			local changed = 0
			for key, value in before do
				changed += if after[key] ~= value then 1 else 0
			end
			return changed
		end
		local texts, products = snapshot()
		for index = 1, 4 do
			assert(ReplicatedStorage.TestTrigger:InvokeServer("StoreChanges") == true, `mudança {index}`)
		end
		assert(ReplicatedStorage.TestTrigger:InvokeServer("StoreChanges") == false, "um tipo se repetiu")
		task.wait(0.5)
		local newTexts, newProducts = snapshot()
		assert(count(texts, newTexts) == 2, `{count(texts, newTexts)} textos`)
		assert(count(products, newProducts) == 2, `{count(products, newProducts)} prateleiras`)
		assert(workspace:FindFirstChild("DoorThatWasNot"), "sem a porta")
		local phase = session:GetAttribute("Phase")
		ReplicatedStorage.TestNight:InvokeServer(session:GetAttribute("Night"), "Preparation")
		task.wait(0.5)
		newTexts, newProducts = snapshot()
		assert(count(texts, newTexts) == 0 and count(products, newProducts) == 0, "algo continuou mudado")
		assert(not workspace:FindFirstChild("DoorThatWasNot"), "a porta ficou")
		ReplicatedStorage.TestNight:InvokeServer(session:GetAttribute("Night"), phase)
	end)

	test("um cliente chega de carro, e o sem rosto entra na loja", function()
		expect(function()
			return #workspace.Cars:GetChildren() > 0
		end, "nenhum cliente de carro", 120)
		local customer = nil
		expect(function()
			for _, model in workspace.Customers:GetChildren() do
				local head = model:FindFirstChild("Head")
				if head and head:FindFirstChild("BlankFace") then
					customer = model
				end
			end
			return customer ~= nil
		end, "ninguém sem rosto", 90)
		local withFace = 0
		for _, model in workspace.Customers:GetChildren() do
			withFace += if not model.Head:FindFirstChild("BlankFace") then 1 else 0
		end
		assert(withFace == #workspace.Customers:GetChildren() - 1, `{withFace} com rosto`)
		local root = customer.PrimaryPart
		standAt(root.Position + root.CFrame.LookVector * 7, root.Position + Vector3.new(0, 1.5, 0))
		task.wait(3)
		expect(function()
			return customer:GetAttribute("State") ~= "Entering"
		end, "não entrou na loja", 60)
	end)

	testCreature("ManagerInOffice", "Manager", Vector3.new(27, 3.2, -46), Vector3.new(27, 5, -66))
	testCreature("CargoThing", "Cargo", Vector3.new(-3, 3.2, -62), Vector3.new(-3, 3, -86))
	testCreature("CeilingCrawler", "Crawler", Vector3.new(0, 3.2, -38), Vector3.new(30, 8, -38))
	testCreature("CeilingCrawler", "Crawler", Vector3.new(-13, 3.2, -24), Vector3.new(-13, 8, -2))
	testCreature("FloorCrawler", "Crawler", Vector3.new(-13, 3.2, -24), Vector3.new(-13, 4, -2))
	local checkout = find(Tags.Checkout, function(candidate)
		return candidate:GetAttribute("CheckoutNumber") == 1
	end)
	testCreature("CheckoutCrawler", "Crawler", Vector3.new(14, 3.2, -6), Vector3.new(8, 4, -6), { Target = checkout })
	testCreature("WindowKnock", "Watcher", Vector3.new(0, 3.2, -9.5), Vector3.new(0, 5, 2))
	testCreature("LightsChase", "Manager", Vector3.new(-13, 3.2, -24), Vector3.new(-13, 5, -2))
	testCreature("InYourFace", nil, Vector3.new(-13, 3.2, -30), Vector3.new(-13, 5, -5))
	testCreature("BehindYou", "Watcher", Vector3.new(-13, 3.2, -14), Vector3.new(-13, 5, -33))
	local office = find(Tags.Door, function(door)
		return door.Name == "Office"
	end)
	testCreature("DoorAmbush", "Stocker", Vector3.new(27, 3.2, -37.5), Vector3.new(27, 5, -46), { Target = office })

	test("os passos dos clientes são ouvidos", function()
		local heard = nil
		expect(function()
			for _, model in workspace.Customers:GetChildren() do
				local steps = model:FindFirstChild("Footsteps", true)
				if steps and steps.IsPlaying and steps.PlaybackLoudness > 5 then
					heard = steps
				end
			end
			return heard ~= nil
		end, "nenhum cliente andando com som", 90)
		print(`[TESTE] passos: volume {heard.Volume}, intensidade {math.round(heard.PlaybackLoudness)}, tom {heard.PlaybackSpeed}`)
	end)

	test("abastecer: só enche com alguém por perto, e o pagamento entra no caixa", function()
		local pump = nil
		expect(function()
			pump = find(Tags.FuelPump, function(candidate)
				return candidate:GetAttribute("State") == "Waiting"
			end)
			return pump ~= nil
		end, "nenhum motorista pediu ajuda", 90)
		local amount, money = pump:GetAttribute("Amount"), session:GetAttribute("TeamMoney")
		assert(pump.PromptAnchor.PumpMarker.Enabled, "sem aviso flutuante")
		Harness.trigger(Harness.approach(pump))
		expect(function()
			return pump:GetAttribute("State") == "Filling" and pump:GetAttribute("Progress") > 0.1
		end, "não começou a encher", 5)
		character:PivotTo(CFrame.new(-13, 3.2, 12))
		expect(function()
			return pump:GetAttribute("State") == "Paused"
		end, "continuou enchendo sozinha", 5)
		Harness.trigger(Harness.approach(pump))
		expect(function()
			return pump:GetAttribute("State") == "Ready"
		end, "não terminou de encher", 20)
		assert(session:GetAttribute("TeamMoney") == money, "recebeu antes da hora")
		Harness.trigger(Harness.approach(pump))
		expect(function()
			return session:GetAttribute("TeamMoney") >= money + amount
		end, "o pagamento não entrou")
		assert(session.TeamTasks.FuelTeam:GetAttribute("Progress") == 1, "não contou na tarefa")
	end)

	print(`[TESTE] tensão final {session:GetAttribute("Tension")}; opções na tela: {playerGui.MainHUD:FindFirstChild("MenuButton") ~= nil}`)
end
