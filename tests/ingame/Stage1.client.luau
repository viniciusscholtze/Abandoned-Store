--[[
	Teste da Etapa 1 dentro do jogo. tools/build-variant.luau coloca este script em uma cópia
	do arquivo do jogo; ele nunca entra no arquivo principal.

	Leva o personagem até cada interativo, aciona o prompt como um jogador faria e confere
	o resultado que voltou do servidor. O relatório sai no Output com o prefixo [TESTE].
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Documents = require(ReplicatedStorage.Configs.Documents)
local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local MovementConfig = require(ReplicatedStorage.Configs.MovementConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local camera = workspace.CurrentCamera

local passed, failed = 0, 0

local function report(name: string, ok: boolean, detail: any?)
	if ok then
		passed += 1
		print(`[TESTE] ok    {name}`)
	else
		failed += 1
		warn(`[TESTE] FALHA {name}: {detail}`)
	end
end

local function test(name: string, body: () -> ())
	local ok, err = pcall(body)
	report(name, ok, err)
end

local function waitUntil(condition: () -> boolean, timeout: number): boolean
	local deadline = os.clock() + timeout
	while not condition() do
		if os.clock() > deadline then
			return false
		end
		task.wait()
	end
	return true
end

local shownPrompt: ProximityPrompt? = nil
ProximityPromptService.PromptShown:Connect(function(prompt)
	shownPrompt = prompt
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if shownPrompt == prompt then
		shownPrompt = nil
	end
end)

-- Procura um ponto livre, a pé no chão e com visão do alvo.
local function findStandingSpot(target: Instance, anchor: BasePart): Vector3?
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, target }
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = { character }
	for _, distance in { 4, 3, 5 } do
		for step = 0, 7 do
			local angle = step * math.pi / 4
			local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
			local spot = Vector3.new(anchor.Position.X, 3.2, anchor.Position.Z) + offset
			local isBlocked = false
			for _, part in workspace:GetPartBoundsInBox(CFrame.new(spot), Vector3.new(2, 4.5, 2), overlap) do
				if part.CanCollide then
					isBlocked = true
					break
				end
			end
			local eye = spot + Vector3.new(0, 1.5, 0)
			if not isBlocked and not workspace:Raycast(eye, anchor.Position - eye, params) then
				return spot
			end
		end
	end
	return nil
end

-- Retorna o prompt do alvo, já visível para o jogador.
local function approach(target: Instance): ProximityPrompt
	local anchor = (target:FindFirstChild("PromptAnchor") or target) :: BasePart
	local prompt = anchor:WaitForChild("InteractionPrompt", 5) :: ProximityPrompt
	assert(prompt, "o servidor não criou o prompt")
	local spot = findStandingSpot(target, anchor)
	assert(spot, "nenhum ponto livre com visão do alvo")
	local flat = Vector3.new(anchor.Position.X, spot.Y, anchor.Position.Z)
	character:PivotTo(CFrame.lookAt(spot, flat))
	local isShown = waitUntil(function()
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, anchor.Position)
		return shownPrompt == prompt
	end, 3)
	assert(isShown, `prompt não apareceu; visível: {shownPrompt and shownPrompt.ObjectText}`)
	-- O servidor mede a distância; sem esta espera ele ainda vê a posição antiga e recusa.
	task.wait(0.5)
	return prompt
end

local function trigger(prompt: ProximityPrompt)
	prompt:InputHoldBegin()
	task.wait()
	prompt:InputHoldEnd()
end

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
	screen.Enabled = false
	ProximityPromptService.Enabled = true
	task.wait(0.3)
end

local function hasText(gui: Instance, text: string): boolean
	for _, descendant in gui:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Text == text then
			return true
		end
	end
	return false
end

task.wait(3)
print("[TESTE] início")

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
	assert(hasText(playerGui.MainHUD, "22:00"), "horário")
	assert(hasText(playerGui.MainHUD, "$0"), "dinheiro")
	assert(hasText(playerGui.TaskUI, Text.get("hud.noTasks")), "tarefas")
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
character:PivotTo(CFrame.new(5, 3.2, -45))
task.wait(2)
local targets = CollectionService:GetTagged(Tags.Interactable)
report(`22 interativos chegaram ao cliente`, #targets == 22, #targets)
for _, target in targets do
	test(`{target:GetAttribute("InteractionType")} {target.Name}`, function()
		testers[target:GetAttribute("InteractionType") :: string](target)
	end)
end

-- Desempenho no ponto com mais luzes e peças à vista.
character:PivotTo(CFrame.lookAt(Vector3.new(-36, 3.2, -10), Vector3.new(0, 3.2, -60)))
local function lookAtStore()
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, Vector3.new(0, 4, -60))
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
print(`[TESTE] fim: {passed} passaram, {failed} falharam`)
