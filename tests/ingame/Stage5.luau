-- Etapa 5: sons, luzes, energia, anomalias, criaturas, carros e o diretor do terror.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local CarPath = require(ReplicatedStorage.Modules.CarPath)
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
local function start(eventId)
	local result = nil
	task.spawn(function()
		local ok, value = pcall(trigger.InvokeServer, trigger, eventId)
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

-- Leva o jogador a um lugar com vista, dispara e espera a criatura aparecer e sumir.
local function testCreature(eventId, name, position, target, timeout)
	test(`{name} aparece e some depois de vista`, function()
		standAt(position, target)
		local finish = start(eventId)
		local creature = nil
		expect(function()
			creature = workspace.Creatures:FindFirstChild(name)
			return creature ~= nil
		end, "não apareceu", 8)
		local limb = creature:WaitForChild("Head")
		local first, moved = limb:GetPivot(), false
		local deadline = os.clock() + (timeout or 40)
		while creature.Parent and os.clock() < deadline do
			local focus = creature:GetPivot().Position + Vector3.new(0, if name == "Crawler" then -2 else 5, 0)
			local flat = Vector3.new(focus.X, character:GetPivot().Position.Y, focus.Z)
			character:PivotTo(CFrame.lookAt(character:GetPivot().Position, flat))
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, focus)
			moved = moved or (limb:GetPivot().Position - first.Position).Magnitude > 0.01
				or math.abs(limb:GetPivot().LookVector:Dot(first.LookVector) - 1) > 1e-5
			RunService.RenderStepped:Wait()
		end
		assert(not creature.Parent, "não sumiu")
		assert(moved, "ficou imóvel como uma estátua")
		assert(finish() == true, "o acontecimento não se confirmou")
	end)
end

return function()
	character:PivotTo(CFrame.new(5, 3.2, -45))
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
		standAt(Vector3.new(-25, 3.2, 12), Vector3.new(-25, 3, 60))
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
		local last, biggest, at = car:GetPivot().Position, 0, os.clock()
		local parked = false
		while car.Parent do
			local now = os.clock()
			local position = car:GetPivot().Position
			-- O quanto andou além do que a maior velocidade (50 studs/s) permitiria neste quadro.
			-- O primeiro trecho, ainda na rua escura, depende de quando o carro chega a este cliente.
			if last.X > -140 then
				biggest = math.max(biggest, (position - last).Magnitude - 55 * (now - at))
			end
			parked = parked or (car:GetAttribute("Route") == nil and math.abs(position.Z - CarPath.STALL_Z) < 0.1)
			last, at = position, now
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
		end, "a energia não caiu", 6)
		task.wait(0.5)
		assert(countLit(false) == 0, `{countLit(false)} luzes ainda acesas`)
		assert(countLit(true) == 6, `{countLit(true)} luzes de emergência`)
		assert(#CollectionService:GetTagged(Tags.Checkout) == 3, "caixas")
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

	test("placa e prateleira mudam quando ninguém olha, e voltam", function()
		standAt(Vector3.new(52, 3.2, -90), Vector3.new(52, 4, -108))
		local finishSign, finishShelf = start("SignChanges"), start("ShelfCorrupts")
		local sign, shelf = nil, nil
		expect(function()
			sign = find(Tags.AisleSign, function(candidate)
				return string.sub(candidate:FindFirstChildWhichIsA("TextLabel", true).Text, 1, 1) == "7"
			end)
			return sign ~= nil
		end, "nenhuma placa mudou")
		standAt(Vector3.new(-7.5, 3.2, -66), Vector3.new(-7.5, 4, -40))
		finishShelf = if finishShelf(40) then nil else start("ShelfCorrupts")
		assert(finishSign(70) == true, "a placa não voltou")
		assert(string.sub(sign:FindFirstChildWhichIsA("TextLabel", true).Text, 1, 1) ~= "7", "texto da placa")
		shelf = find(Tags.ProductShelf, function(candidate)
			return candidate:GetAttribute("Corrupted")
		end)
		if finishShelf then
			finishShelf(40)
		end
		assert(not find(Tags.ProductShelf, function(candidate)
			return candidate:GetAttribute("Corrupted")
		end), "a prateleira continuou alterada")
	end)

	test("um cliente chega de carro, e o sem rosto entra na loja", function()
		expect(function()
			return #workspace.Cars:GetChildren() > 0
		end, "nenhum cliente de carro", 120)
		local customer = nil
		expect(function()
			for _, model in workspace.Customers:GetChildren() do
				local head = model:FindFirstChild("Head")
				if head and head.TextureID == "" then
					customer = model
				end
			end
			return customer ~= nil
		end, "ninguém sem rosto", 90)
		local withFace = 0
		for _, model in workspace.Customers:GetChildren() do
			withFace += if model.Head.TextureID ~= "" then 1 else 0
		end
		assert(withFace == #workspace.Customers:GetChildren() - 1, `{withFace} com rosto`)
		local root = customer.PrimaryPart
		standAt(root.Position + root.CFrame.LookVector * 7, root.Position + Vector3.new(0, 1.5, 0))
		task.wait(3)
		expect(function()
			return customer:GetAttribute("State") ~= "Entering"
		end, "não entrou na loja", 60)
	end)

	testCreature("ManagerInOffice", "Manager", Vector3.new(50, 3.2, -85.5), Vector3.new(50, 5, -107), 75)
	testCreature("CargoThing", "Cargo", Vector3.new(-6, 3.2, -94), Vector3.new(-6, 3, -121))
	testCreature("CeilingCrawler", "Crawler", Vector3.new(10, 3.2, -77), Vector3.new(55, 10, -77))
	testCreature("Watcher", "Watcher", Vector3.new(0, 3.2, 10), Vector3.new(0, 5, 60), 60)
	testCreature("StockerSeen", "Stocker", Vector3.new(-38, 3.2, -24), Vector3.new(-38, 5, -50), 60)

	test("o diretor age sozinho", function()
		character:PivotTo(CFrame.new(5, 3.2, -45))
		local signals = 0
		ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function()
			signals += 1
		end)
		ReplicatedStorage.Remotes.PlaySound.OnClientEvent:Connect(function(name)
			if Sounds[name].Group == "Horror" then
				signals += 1
			end
		end)
		expect(function()
			return signals >= 2
		end, `só {signals} sinais`, 240)
	end)

	print(`[TESTE] tensão final {session:GetAttribute("Tension")}; opções na tela: {playerGui.MainHUD:FindFirstChild("MenuButton") ~= nil}`)
end
