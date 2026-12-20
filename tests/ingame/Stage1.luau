-- Etapa 1: entrada, movimento, HUD, portas, luzes, documentos e desempenho.
-- A loja roda sem clientes nesta variante, para ninguém mexer na porta durante o teste.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Documents = require(ReplicatedStorage.Configs.Documents)
local Format = require(ReplicatedStorage.Modules.Format)
local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local MovementConfig = require(ReplicatedStorage.Configs.MovementConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local Harness = require(script.Parent.Harness)

local player, playerGui = Harness.player, Harness.playerGui
local character, humanoid, root, camera = Harness.character, Harness.humanoid, Harness.root, Harness.camera
local report, test, waitUntil = Harness.report, Harness.test, Harness.waitUntil
local approach, trigger, hasText = Harness.approach, Harness.trigger, Harness.hasText

local function getLeafAngle(door: Instance): number
	local leaf = DoorMotion.getLeaves(door)[1]
	local relative = (leaf:GetAttribute("ClosedPivot") :: CFrame):ToObjectSpace(leaf:GetPivot())
	local _, y = relative:ToEulerAnglesYXZ()
	return math.deg(y)
end

local function testDoor(door: Instance)
	local prompt = approach(door)
	if door:GetAttribute("Locked") then
		trigger(prompt)
		local label = playerGui.InteractionUI.Notification
		assert(
			waitUntil(function()
				return label.Text == Text.get("notify.doorLocked") and label.TextTransparency < 0.1
			end, 3),
			"aviso de porta trancada não apareceu"
		)
		assert(not door:GetAttribute("Open"), "porta trancada abriu")
		return
	end
	local expected = DoorMotion.getLeaves(door)[1]:GetAttribute("OpenAngle") :: number
	for _, shouldOpen in { true, false } do
		trigger(prompt)
		assert(
			waitUntil(function()
				return door:GetAttribute("Open") == shouldOpen
			end, 3),
			`Open não virou {shouldOpen}`
		)
		task.wait(0.9)
		local angle = getLeafAngle(door)
		local target = if shouldOpen then expected else 0
		assert(math.abs(angle - target) < 1, `ângulo {angle}, esperado {target}`)
		local action = Text.get(if shouldOpen then "action.close" else "action.open")
		assert(prompt.ActionText == action, `texto "{prompt.ActionText}"`)
	end
end

local function testSwitch(switch: Instance)
	local prompt = approach(switch)
	local zone = switch:GetAttribute("Zone")
	local function allFixturesAre(isOn: boolean): boolean
		for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
			local light = fixture:FindFirstChildWhichIsA("Light", true)
			if fixture:GetAttribute("Zone") == zone and (not light or light.Enabled ~= isOn) then
				return false
			end
		end
		return true
	end
	assert(allFixturesAre(true), "a zona deveria começar acesa")
	for _, isOn in { false, true } do
		trigger(prompt)
		assert(
			waitUntil(function()
				return allFixturesAre(isOn)
			end, 3),
			`luzes não ficaram {isOn}`
		)
		task.wait(0.3)
	end
end

local function testDocument(target: Instance)
	local prompt = approach(target)
	local screen = playerGui.InvestigationUI
	trigger(prompt)
	assert(
		waitUntil(function()
			return screen.Enabled
		end, 3),
		"o leitor não abriu"
	)
	local document = Documents[target:GetAttribute("DocumentId") :: string]
	local foundTitle = false
	for _, descendant in screen:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Text == document.Title then
			foundTitle = true
		end
	end
	assert(foundTitle, "título errado")
	-- O botão só responde a entrada real; o fechamento é conferido à mão.
	Harness.dismiss(screen)
end

return function()
	test("personagem nasce de pé em frente à loja, em primeira pessoa", function()
		assert(player.CameraMode == Enum.CameraMode.LockFirstPerson, "câmera não travada")
		assert(humanoid.FloorMaterial ~= Enum.Material.Air, "sem chão")
		assert(root.Position.Z > 15 and root.Position.Z < 30, tostring(root.Position))
		assert((camera.CFrame.Position - root.Position).Magnitude < 4, "câmera longe da cabeça")
		assert(camera.CFrame.LookVector.Z < -0.7, "não está olhando para a loja")
	end)

	test("velocidade e pulo vêm da configuração", function()
		assert(humanoid.WalkSpeed == MovementConfig.WalkSpeed, tostring(humanoid.WalkSpeed))
		assert(math.abs(humanoid.JumpHeight - MovementConfig.JumpHeight) < 0.01, tostring(humanoid.JumpHeight))
	end)

	test("HUD mostra noite, horário e dinheiro do servidor", function()
		assert(hasText(playerGui.MainHUD, "NOITE 1"), "noite")
		local minutes = ReplicatedStorage.SessionState:GetAttribute("ClockMinutes")
		assert(minutes < 22 * 60 + 30 and hasText(playerGui.MainHUD, Format.clock(minutes)), "horário")
		assert(hasText(playerGui.MainHUD, "$0"), "dinheiro")
		assert(hasText(playerGui.TaskUI, Text.get("hud.tasks")), "tarefas")
	end)

	test("a versão do arquivo aparece na tela", function()
		local version = ReplicatedStorage:FindFirstChild("BuildVersion")
		assert(version and #version.Value > 0, "o arquivo não tem versão")
		assert(hasText(playerGui.MainHUD, Text.get("hud.version", { date = version.Value })), "não aparece")
	end)

	test("HUD acompanha mudanças de dinheiro", function()
		-- Muda só a cópia local do atributo.
		player:SetAttribute("Money", 999999)
		assert(hasText(playerGui.MainHUD, "$999.999"), "HUD não reagiu")
		player:SetAttribute("Money", 0)
	end)

	local testers: { [string]: (Instance) -> () } = {
		Door = testDoor,
		LightSwitch = testSwitch,
		Document = testDocument,
	}

	-- Com streaming, os objetos distantes só chegam ao cliente perto deles; o mapa é pequeno,
	-- mas a lista é fechada depois de passar pelo centro da loja.
	character:PivotTo(CFrame.new(-13, 3.2, -10))
	task.wait(2)
	local targets = {}
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		local document = Documents[target:GetAttribute("DocumentId") or ""]
		if testers[target:GetAttribute("InteractionType")] and not (document and document.MinNight) then
			table.insert(targets, target)
		end
	end
	report("os 26 interativos da etapa chegaram ao cliente", #targets == 26, #targets)
	for _, target in targets do
		test(`{target:GetAttribute("InteractionType")} {target.Name}`, function()
			testers[target:GetAttribute("InteractionType") :: string](target)
		end)
	end

	test("as portas se fecham sozinhas quando o jogador se afasta; a da frente não", function()
		local opened = {}
		for _, door in CollectionService:GetTagged(Tags.Door) do
			if door:GetAttribute("Locked") then
				continue
			end
			trigger(approach(door))
			assert(waitUntil(function()
				return door:GetAttribute("Open") == true
			end, 3), `{door.Name} não abriu`)
			if door.Name == "Office" then
				character:PivotTo(CFrame.new((door :: any).PromptAnchor.Position + Vector3.new(0, 0, 4)))
				task.wait(4.5)
				assert(door:GetAttribute("Open"), "fechou com o jogador na passagem")
			end
			table.insert(opened, door)
		end
		character:PivotTo(CFrame.new(-13, 3.2, 20))
		task.wait(6)
		for _, door in opened do
			local isFront = door:HasTag(Tags.CustomerEntrance)
			assert((door:GetAttribute("Open") == true) == isFront, `{door.Name}: aberta {door:GetAttribute("Open")}`)
			if not isFront then
				assert(math.abs(getLeafAngle(door)) < 1, `{door.Name}: folha não fechou`)
			end
		end
	end)

	-- Desempenho no ponto com mais luzes e peças à vista.
	character:PivotTo(CFrame.lookAt(Vector3.new(-13, 3.2, -4), Vector3.new(-4, 3.2, -34)))
	local function lookAtStore()
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, Vector3.new(-4, 4, -34))
	end
	for _ = 1, 60 do
		lookAtStore()
		task.wait()
	end
	local frames, started, slowest = 0, os.clock(), 0
	while os.clock() - started < 5 do
		slowest = math.max(slowest, RunService.RenderStepped:Wait())
		lookAtStore()
		frames += 1
	end
	local average = frames / (os.clock() - started)
	print(string.format("[TESTE] desempenho: %.0f FPS em média, pior quadro %.1f ms", average, slowest * 1000))
end
