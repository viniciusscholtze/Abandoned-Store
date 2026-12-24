-- Mostra, um atrás do outro, o susto de cada criatura e depois as situações em que elas aparecem.
-- Entra só na variante "sustos" (ver tools/build-variant).
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
character:WaitForChild("HumanoidRootPart")
local show = ReplicatedStorage:WaitForChild("ScareShow")

local PAUSE = 4
local AISLE = { Vector3.new(-13, 3.2, -8), Vector3.new(-13, 5, -30) }

local CREATURES = {
	{ "Stocker", "REPOSITOR" },
	{ "Watcher", "VIGIA" },
	{ "Manager", "GERENTE" },
	{ "Crawler", "RASTEJANTE" },
	{ "Employee", "FUNCIONÁRIO" },
	{ "Impostor", "O CLIENTE FALSO" },
	{ "Cargo", "CARGA" },
	{ "Queue", "A FILA" },
}

-- Nome do susto, título, dica, onde ficar e para onde olhar.
local SITUATIONS = {
	{ "DoorAmbush", "Atrás da porta", "", Vector3.new(-23.5, 3.2, -39.5), Vector3.new(-23.5, 5, -50), "Storage" },
	{ "CheckoutCrawler", "Por cima do caixa", "", Vector3.new(14, 3.2, -8), Vector3.new(8, 4, -8) },
	{ "CeilingCrawler", "Pelo teto", "", AISLE[1], AISLE[2] },
	{ "FloorCrawler", "Pelo chão", "", AISLE[1], AISLE[2] },
	{ "WindowKnock", "Na janela", "Olhe para o vidro", Vector3.new(-4, 3.2, -8), Vector3.new(-4, 6, 1.6) },
	{ "LightsChase", "As luzes", "", Vector3.new(-13, 3.2, -14), AISLE[2] },
	{ "InYourFace", "Na sua frente", "", AISLE[1], AISLE[2] },
	{ "BehindYou", "Atrás de você", "Escute, e depois vire-se", Vector3.new(-13, 3.2, -22), AISLE[2] },
	{ "ManagerInOffice", "A sala do chefe", "", Vector3.new(27, 3.2, -49), Vector3.new(27, 6, -69) },
	{ "CargoThing", "O caminhão", "", Vector3.new(-3, 3.2, -69), Vector3.new(-3, 5, -89) },
	{ "SealedGuest", "A sala lacrada", "", Vector3.new(27, 3.2, -30), Vector3.new(19, 5, -29) },
}

local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn, gui.DisplayOrder = false, 2000
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 70)
label.Size = UDim2.fromOffset(700, 90)
label.BackgroundTransparency = 1
label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
label.TextSize = 30
label.TextColor3 = Color3.new(1, 1, 1)
label.TextStrokeTransparency = 0.3
label.TextWrapped = true
label.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function stand(position, target)
	character = player.Character
	character:PivotTo(CFrame.lookAt(position, Vector3.new(target.X, position.Y, target.Z)))
	for _ = 1, 3 do
		workspace.CurrentCamera.CFrame = CFrame.lookAt(position + Vector3.new(0, 1.5, 0), target)
		task.wait()
	end
end

-- A contagem some antes do susto, para não o estragar.
local function announce(text, hint)
	label.Text = if hint ~= "" then `{text}\n{hint}` else text
	task.wait(PAUSE)
	label.Text = ""
end

label.Text = "Montando as criaturas…"
while not show:InvokeServer("isReady") do
	task.wait(1)
end

local isTest = ReplicatedStorage:FindFirstChild("TestFinish") ~= nil
while true do
	local failures = {}
	for index, creature in CREATURES do
		stand(AISLE[1], AISLE[2])
		announce(`{index} de {#CREATURES}: {creature[2]}`, "")
		-- Uma vez para cada cena: elas se revezam (ver JumpscareActs).
		for _ = 1, 3 do
			show:InvokeServer("creature", creature[1])
			task.wait(3)
		end
	end
	for index, situation in SITUATIONS do
		stand(situation[4], situation[5])
		announce(`Situação {index} de {#SITUATIONS}: {situation[2]}`, situation[3])
		if isTest and situation[1] == "BehindYou" then
			task.delay(2, stand, situation[4], situation[4] + Vector3.new(0, 1, 20))
		end
		if not show:InvokeServer("event", situation[1], situation[6]) then
			table.insert(failures, situation[1])
		end
		task.wait(3)
	end
	if isTest then
		local summary = `fim: {#CREATURES} criaturas, {#SITUATIONS - #failures} de {#SITUATIONS} situações; faltou {table.concat(failures, ", ")}`
		print(`[TESTE] {summary}`)
		ReplicatedStorage.TestFinish:FireServer(summary)
	end
	label.Text = "Fim. Recomeça em 10 segundos."
	task.wait(10)
end
