--[[
	Base dos testes que rodam dentro do jogo. tools/build-variant.luau coloca esta pasta em
	uma cópia do arquivo do jogo; ela nunca entra no arquivo principal.

	Leva o personagem até os objetos e aciona os prompts como um jogador faria. O relatório
	sai no Output com o prefixo [TESTE].
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local camera = workspace.CurrentCamera

local passed, failed = 0, 0

local Harness = {}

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

-- Pode haver dois ao mesmo tempo, com teclas diferentes.
local shownPrompts: { [ProximityPrompt]: boolean } = {}
ProximityPromptService.PromptShown:Connect(function(prompt)
	shownPrompts[prompt] = true
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	shownPrompts[prompt] = nil
end)

-- Mantém o olhar no alvo, como faria uma pessoa, até o personagem ir para outro lugar. Com
-- várias janelas do jogo abertas, o mouse do PC gira a câmera de todas.
local aim: BasePart? = nil
RunService:BindToRenderStep("HarnessAim", Enum.RenderPriority.Camera.Value + 1, function()
	if aim and (aim.Parent == nil or (aim.Position - root.Position).Magnitude > 12) then
		aim = nil
	end
	if aim then
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, aim.Position)
	end
end)

-- Procura um ponto livre, a pé no chão e com visão do alvo.
local function findStandingSpot(target: Instance, anchor: BasePart): Vector3?
	local params = RaycastParams.new()
	-- Pessoas não bloqueiam a interação no jogo (ver PromptSightController).
	local people = { workspace:FindFirstChild("Customers") or character }
	for _, other in Players:GetPlayers() do
		table.insert(people, other.Character)
	end
	params.FilterDescendantsInstances = { character, target, table.unpack(people) }
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = { character, table.unpack(people) }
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
	aim = anchor
	local isShown = waitUntil(function()
		return shownPrompts[prompt] == true
	end, 3)
	assert(isShown, `prompt não apareceu; visível: {(next(shownPrompts) or {} :: any).ObjectText}`)
	-- Sem esta espera o servidor ainda vê a posição antiga, e o acionamento se perde.
	task.wait(1)
	return prompt
end

-- Retorna true se o prompt chegou a disparar.
local function trigger(prompt: ProximityPrompt): boolean
	if prompt.HoldDuration == 0 then
		prompt:InputHoldBegin()
		task.wait()
		prompt:InputHoldEnd()
		return true
	end
	-- O Roblox solta a tecla se a janela perder o foco, então quem usa o PC pode interromper.
	local hasTriggered = false
	local connection = prompt.Triggered:Connect(function()
		hasTriggered = true
	end)
	for _ = 1, 3 do
		prompt:InputHoldBegin()
		waitUntil(function()
			return hasTriggered
		end, prompt.HoldDuration * 2.5 + 0.5) -- uma janela em segundo plano conta o tempo mais devagar
		prompt:InputHoldEnd()
		if hasTriggered then
			break
		end
		task.wait(0.3)
	end
	connection:Disconnect()
	return hasTriggered
end

-- Quem morre na caçada volta com outro corpo.
player.CharacterAdded:Connect(function(added)
	character = added
	humanoid = added:WaitForChild("Humanoid") :: Humanoid
	root = added:WaitForChild("HumanoidRootPart") :: BasePart
	Harness.character, Harness.humanoid, Harness.root = character, humanoid, root
end)

Harness.player, Harness.playerGui = player, playerGui
Harness.character, Harness.humanoid, Harness.root = character, humanoid, root
Harness.camera = camera
Harness.report, Harness.test, Harness.waitUntil = report, test, waitUntil
Harness.approach, Harness.trigger = approach, trigger
Harness.findStandingSpot = findStandingSpot

function Harness.isShown(prompt: ProximityPrompt): boolean
	return shownPrompts[prompt] == true
end

-- Fecha uma tela sem usar o botão, que só responde a entrada real.
function Harness.dismiss(screen: ScreenGui)
	screen.Enabled = false
	ProximityPromptService.Enabled = true
	task.wait(0.3)
end

function Harness.hasText(gui: Instance, text: string): boolean
	for _, descendant in gui:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Text == text then
			return true
		end
	end
	return false
end

-- Também encerra a sessão quando o teste foi aberto por tools/studio-test.ps1.
function Harness.finish()
	local summary = `fim: {passed} passaram, {failed} falharam`
	print(`[TESTE] {summary}`)
	game:GetService("ReplicatedStorage"):WaitForChild("TestFinish"):FireServer(summary)
end

return Harness
