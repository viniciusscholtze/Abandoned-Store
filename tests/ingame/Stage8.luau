-- Etapa 8: noites com regra, o corredor 7, a Fila, os finais e as tarefas novas. O teste pula de
-- noite e de fase (ver TestNight em Server.server.luau).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CorridorConfig = require(ReplicatedStorage.Configs.CorridorConfig)
local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Journal = require(ReplicatedStorage.Modules.Journal)
local Harness = require(script.Parent.Harness)

local player, playerGui, camera = Harness.player, Harness.playerGui, Harness.camera
local test, waitUntil = Harness.test, Harness.waitUntil
local session, Remotes = ReplicatedStorage.SessionState, ReplicatedStorage.Remotes
local jumpscares = {}

local function expect(condition, message, seconds)
	assert(waitUntil(condition, seconds or 4), message)
end

local function go(night, phase)
	assert(ReplicatedStorage:WaitForChild("TestNight"):InvokeServer(night, phase))
	task.wait(0.5)
end

local function find(interactionType)
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == interactionType and target:IsDescendantOf(workspace) then
			return target
		end
	end
	return nil
end

local function getRoot()
	return Harness.root
end

local function isInside()
	return player:GetAttribute("InCorridor") == true and getRoot().Position.Y < -40
end

-- Anda de verdade até um Z do corredor, com o jogador controlando o próprio corpo.
local function runTo(z, speed)
	local humanoid = Harness.humanoid
	local deadline = os.clock() + 25
	while math.abs(getRoot().Position.Z - z) > 2 and os.clock() < deadline and player:GetAttribute("InCorridor") do
		local dt = task.wait()
		local direction = math.sign(z - getRoot().Position.Z)
		Harness.character:PivotTo(CFrame.new(CorridorConfig.X, CorridorConfig.Y + 3.2, getRoot().Position.Z + direction * speed * dt))
		humanoid:Move(Vector3.zero)
	end
end

-- A saída fica debaixo da loja, onde o Harness não procura lugar para ficar.
local function leave()
	local anchor = workspace.Corridor.Exit.PromptAnchor
	local prompt = anchor:WaitForChild("InteractionPrompt", 5)
	Harness.character:PivotTo(CFrame.lookAt(anchor.Position + Vector3.new(0, -0.8, -4), anchor.Position))
	for _ = 1, 10 do
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, anchor.Position)
		task.wait()
	end
	task.wait(0.6)
	Harness.trigger(prompt)
end

local function enter()
	expect(function()
		local passage = find("Passage")
		return passage and passage.PromptAnchor.InteractionPrompt.Enabled
	end, "a passagem não abriu")
	Harness.character:PivotTo(CFrame.new(23, 3.2, -30))
	task.wait(1)
	Harness.trigger(Harness.approach(find("Passage")))
	expect(isInside, "não entrou", 6)
	task.wait(1.5)
end

local function take(kind)
	runTo(CorridorConfig.StartZ - CorridorConfig.SegmentLength * CorridorConfig.Segments + 10, 40)
	local goal = find("CorridorGoal")
	assert(goal and goal:GetAttribute("Goal") == kind, `objetivo errado: {goal and goal:GetAttribute("Goal")}`)
	local prompt = goal.PromptAnchor:WaitForChild("InteractionPrompt", 5)
	Harness.character:PivotTo(CFrame.lookAt(goal.PromptAnchor.Position + Vector3.new(0, -0.6, 4), goal.PromptAnchor.Position))
	for _ = 1, 10 do
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, goal.PromptAnchor.Position)
		task.wait()
	end
	task.wait(1)
	assert(Harness.trigger(prompt), "não acionou")
end

return function()
	Remotes.HorrorCue.OnClientEvent:Connect(function(name, body)
		if name == "Jumpscare" then
			table.insert(jumpscares, if typeof(body) == "Instance" then body.Name else "?")
		end
	end)
	local ending = nil
	Remotes.ShowEnding.OnClientEvent:Connect(function(id)
		ending = id
	end)
	Harness.character:PivotTo(CFrame.new(-13, 3.2, -10))
	task.wait(2)

	test("cada noite se apresenta, e a regra fica na tela", function()
		go(3, "Preparation")
		local rule = Story.Rules.Faceless.Name
		expect(function()
			return playerGui.StoryUI.Reminder.Visible and Harness.hasText(playerGui.StoryUI, rule)
		end, "a regra não aparece")
		expect(function()
			return playerGui.StoryUI.NightTitle.GroupTransparency < 0.1
		end, "o título não aparece")
		go(1, "Preparation")
		assert(not playerGui.StoryUI.Reminder.Visible, "regra em noite comum")
	end)

	test("na noite dos sem rosto todos são altos, e encarar um dá susto; olhar para o chão, não", function()
		go(3, "Shift")
		local customer = nil
		expect(function()
			for _, model in workspace.Customers:GetChildren() do
				if model.PrimaryPart and model.PrimaryPart.Position.Z < -3 then
					customer = model
				end
			end
			return customer ~= nil
		end, "ninguém entrou", 60)
		assert(customer:GetAttribute("Faceless") and math.abs(customer:GetScale() - RulesConfig.Faceless.Scale) < 0.01, "não é alto ou tem rosto")
		local head = customer.Head.Position.Y
		assert(head > 5.6 and head < 8.5, `cabeça a {head} studs`)
		print(`[TESTE] cabeça do cliente a {math.round(head * 10) / 10} studs; olhos do jogador a 4,7`)
		-- A 7 studs, de um lado em que nada fique entre os olhos e o rosto.
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { workspace.Customers, Harness.character }
		local function findSpot(at)
			for _, offset in { Vector3.new(0, 0, -7), Vector3.new(7, 0, 0), Vector3.new(-7, 0, 0), Vector3.new(0, 0, 7) } do
				local here = Vector3.new(at.X, 3.2, at.Z) + offset
				local eye = here + Vector3.new(0, 1.5, 0)
				if not workspace:Raycast(eye, customer.Head.Position - eye, params) then
					return here
				end
			end
			return Vector3.new(at.X, 3.2, at.Z) + Vector3.new(0, 0, -7)
		end
		-- Logo depois da câmera padrão, que senão desfaz o olhar a cada quadro.
		local fill = playerGui.StoryUI.Reminder:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("Frame")
		local highest = 0
		local function look(aimAt, seconds)
			local RunService = game:GetService("RunService")
			local here = findSpot(customer.PrimaryPart.Position)
			RunService:BindToRenderStep("StareTest", Enum.RenderPriority.Camera.Value + 2, function()
				if customer.PrimaryPart then
					camera.CFrame = CFrame.lookAt(camera.CFrame.Position, aimAt())
				end
			end)
			local deadline = os.clock() + seconds
			while os.clock() < deadline and customer.PrimaryPart do
				local at = customer.PrimaryPart.Position
				here = if (Vector3.new(here.X, 0, here.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude > 9 then findSpot(at) else here
				Harness.character:PivotTo(CFrame.lookAt(here, Vector3.new(at.X, 3.2, at.Z)))
				highest = math.max(highest, fill.Size.X.Scale)
				RunService.RenderStepped:Wait()
			end
			RunService:UnbindFromRenderStep("StareTest")
		end
		look(function()
			return customer.PrimaryPart.Position - Vector3.new(0, 1.5, 0)
		end, 4)
		assert(#jumpscares == 0, "susto sem encarar")
		look(function()
			return customer.Head.Position
		end, 3.5)
		expect(function()
			return #jumpscares == 1
		end, `encarar não deu susto; a barra chegou a {math.round(highest * 100)}%`)
		assert(jumpscares[1] == "Watcher", jumpscares[1])
		task.wait(4)
	end)

	test("na noite de silêncio, andar pode e correr não", function()
		go(6, "Shift")
		table.clear(jumpscares)
		local humanoid = Harness.humanoid
		local function walk(speed, seconds)
			Harness.character:PivotTo(CFrame.new(-28, 3.2, -38))
			task.wait(0.5)
			local deadline, direction = os.clock() + seconds, 1
			while os.clock() < deadline do
				humanoid.WalkSpeed = speed
				if getRoot().Position.X > 24 then
					direction = -1
				elseif getRoot().Position.X < -26 then
					direction = 1
				end
				-- O MovementController repõe a velocidade a cada passo; a física, não.
				getRoot().AssemblyLinearVelocity = Vector3.new(direction * speed, 0, 0)
				task.wait()
			end
		end
		walk(15, 5)
		assert(#jumpscares == 0, "susto ao andar")
		walk(23, 7)
		expect(function()
			return #jumpscares >= 1
		end, `correr não deu susto; barra {player:GetAttribute("RuleMeter")}`)
		assert(jumpscares[1] == "Crawler", jumpscares[1])
		task.wait(4)
	end)

	test("na meia-luz, acender a tempo evita o susto, e deixar no escuro não", function()
		table.clear(jumpscares)
		Harness.character:PivotTo(CFrame.new(-13, 3.2, -10))
		go(4, "Shift")
		local function getDark()
			for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
				local zone = fixture:GetAttribute("Zone")
				if table.find(RulesConfig.Lights.Zones, zone) and fixture:GetAttribute("Lit") == false and not fixture:GetAttribute("Broken") then
					return zone
				end
			end
			return nil
		end
		expect(function()
			return getDark() ~= nil
		end, "nenhuma área apagou", 10)
		local zone = getDark()
		for _, target in CollectionService:GetTagged(Tags.Interactable) do
			if target:GetAttribute("InteractionType") == "LightSwitch" and target:GetAttribute("Zone") == zone then
				Harness.trigger(Harness.approach(target))
			end
		end
		expect(function()
			return getDark() == nil
		end, `não acendeu {zone}`)
		assert(#jumpscares == 0, "susto mesmo acendendo")
		expect(function()
			return #jumpscares == 1
		end, "deixar no escuro não deu susto", 25)
		-- Outra área pode se apagar logo depois; o que importa é a que causou o susto.
		local punished = getDark()
		local function isLit()
			for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
				if fixture:GetAttribute("Zone") == punished and fixture:GetAttribute("Lit") == false and not fixture:GetAttribute("Broken") then
					return false
				end
			end
			return true
		end
		expect(isLit, `{punished} não voltou`, 8)
		go(1, "Preparation")
	end)

	test("os aparelhos e a ronda das câmeras contam como trabalho", function()
		local gauges = 0
		for _, target in CollectionService:GetTagged(Tags.Interactable) do
			if target:GetAttribute("InteractionType") == "Gauge" then
				gauges += 1
				local prompt = Harness.approach(target)
				-- Um toque logo depois de chegar pode se perder no caminho até o servidor.
				for _ = 1, 3 do
					Harness.trigger(prompt)
					if waitUntil(function()
						return not prompt.Enabled
					end, 2) then
						break
					end
				end
				assert(not prompt.Enabled, `{target:GetAttribute("LabelKey")}: dá para conferir de novo`)
				assert(player:GetAttribute("Activity") == "Inspect", "não contou")
			end
		end
		assert(gauges == 3, `{gauges} aparelhos`)
		Harness.approach(find("CameraConsole"))
		for index = 1, 6 do
			Remotes.CameraRequest:FireServer(index)
			task.wait(0.4)
		end
		expect(function()
			return player:GetAttribute("Activity") == "Patrol"
		end, "a ronda não contou")
		task.wait(5) -- uma aparição nas câmeras pode ter começado
	end)

	test("o corredor só existe nas noites dele, e tem fila, nomes e saída", function()
		assert(not find("Passage").PromptAnchor.InteractionPrompt.Enabled, "passagem em noite comum")
		assert(workspace:FindFirstChild("Corridor") == nil, "corredor em noite comum")
		go(5, "Closing")
		assert(session:GetAttribute("SealedOpen"), "a sala lacrada não abriu")
		enter()
		local corridor = workspace.Corridor
		local tag = corridor:WaitForChild("NameTag", 5)
		assert(tag.Label:FindFirstChildOfClass("TextLabel").Text == player.DisplayName, "etiqueta sem o nome")
		expect(function()
			local count = 0
			for _, model in workspace:GetChildren() do
				count += if model:IsA("Model") and model:GetAttribute("Faceless") then 1 else 0
			end
			return count == CorridorConfig.QueuePeople
		end, "a fila não se formou", 20)
	end)

	test("pegar o livro solta a Fila; correndo se escapa, com a recompensa e o documento", function()
		take("Book")
		expect(function()
			return Journal.decode(player:GetAttribute("Clues")).LastShift == true
		end, "o livro não foi para o diário")
		table.clear(jumpscares)
		local before = player:GetAttribute("Money")
		runTo(CorridorConfig.StartZ - 4, 23)
		assert(workspace.Creatures:FindFirstChild("Queue"), "a Fila não veio")
		leave()
		expect(function()
			return not player:GetAttribute("InCorridor") and getRoot().Position.Y > 0
		end, "não voltou", 6)
		expect(function()
			return player:GetAttribute("Money") == before + CorridorConfig.EscapeReward
		end, "sem recompensa")
		assert(#jumpscares == 0, "foi alcançado correndo")
		go(5, "Results")
		expect(function()
			return workspace:FindFirstChild("Corridor") == nil
		end, "o corredor não se desfez", 8)
		assert(ending == nil, "final antes da hora")
	end)

	test("quem fica para trás é alcançado e acorda na sala lacrada; a noite 7 sem desligar dá um final", function()
		go(7, "Closing")
		enter()
		take("Switch")
		table.clear(jumpscares)
		expect(function()
			return #jumpscares == 1 and jumpscares[1] == "Queue"
		end, "não alcançou", 8)
		expect(function()
			return getRoot().Position.Y > 0 and not player:GetAttribute("InCorridor")
		end, "não acordou", 5)
		task.wait(4)
		go(7, "Results")
		expect(function()
			return ending == "Open" and playerGui.StoryUI.Ending.Visible
		end, `final: {ending}`)
		playerGui.StoryUI.Ending.Visible = false
	end)

	test("desligar o corredor e voltar dá o outro final, e os dois ficam guardados", function()
		go(7, "Closing")
		enter()
		take("Switch")
		runTo(CorridorConfig.StartZ - 4, 23)
		leave()
		expect(function()
			return not player:GetAttribute("InCorridor")
		end, "não voltou", 6)
		go(7, "Results")
		expect(function()
			return ending == "Closed"
		end, `final: {ending}`)
		assert(player:GetAttribute("Endings") == "Closed,Open", tostring(player:GetAttribute("Endings")))
	end)
end
