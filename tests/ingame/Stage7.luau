-- Etapa 7: pistas, senha, sala lacrada, câmeras e equipamento. O salvamento é testado em
-- tests/unit, com um DataStore de mentira: o de verdade só existe com o jogo publicado.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local Equipment = require(ReplicatedStorage.Configs.Equipment)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Journal = require(ReplicatedStorage.Modules.Journal)
local Harness = require(script.Parent.Harness)

local player, playerGui, camera = Harness.player, Harness.playerGui, Harness.camera
local test, waitUntil = Harness.test, Harness.waitUntil
local session, Remotes = ReplicatedStorage.SessionState, ReplicatedStorage.Remotes

local function findTargets(interactionType)
	local result = {}
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == interactionType then
			table.insert(result, target)
		end
	end
	return result
end

local function expect(condition, message, seconds)
	assert(waitUntil(condition, seconds or 4), message)
end

local function read(id)
	for _, target in findTargets("Document") do
		if target:GetAttribute("DocumentId") == id then
			Harness.trigger(Harness.approach(target))
			expect(function()
				return playerGui.InvestigationUI.Enabled
			end, `{id} não abriu`)
			Harness.dismiss(playerGui.InvestigationUI)
			return
		end
	end
	error(`{id} não está no mapa`)
end

return function()
	local jumpscares = 0
	Remotes.HorrorCue.OnClientEvent:Connect(function(name)
		jumpscares += if name == "Jumpscare" then 1 else 0
	end)
	Harness.character:PivotTo(CFrame.new(-13, 3.2, -10))
	task.wait(2)

	test("os papéis de noites futuras ainda não estão no lugar", function()
		for _, target in findTargets("Document") do
			if target:GetAttribute("DocumentId") == "DeliverySlip" then
				assert(target.Transparency == 1 and not target.InteractionPrompt.Enabled, "já dá para ler")
				return
			end
		end
		error("não está no mapa")
	end)

	test("os quatro papéis da senha estão ao alcance, e cada um revela um número", function()
		local scraps = findTargets("Scrap")
		assert(#scraps == 4, `{#scraps} papéis`)
		for _, scrap in scraps do
			local index = scrap:GetAttribute("Position")
			assert(session:GetAttribute("Code" .. index) == nil, "número revelado antes da hora")
			Harness.trigger(Harness.approach(scrap))
			expect(function()
				return session:GetAttribute("Code" .. index) ~= nil
			end, `papel {index}, em {scrap.Parent and scrap.Position}, não foi recolhido`)
		end
	end)

	-- Só depois de recolhidos: um papel no lugar taparia o próprio ponto.
	test("todo lugar em que um papel da senha pode estar dá para ver e alcançar", function()
		local spots = CollectionService:GetTagged(Tags.ScrapSpot)
		assert(#spots == 10, `{#spots} lugares`)
		local bad = {}
		for _, spot in spots do
			if not Harness.findStandingSpot(spot, spot) then
				table.insert(bad, `{spot.Name} em {spot.Position}`)
			end
		end
		assert(#bad == 0, table.concat(bad, "; "))
	end)

	local code = ""
	for index = 1, Journal.CODE_LENGTH do
		code ..= tostring(session:GetAttribute("Code" .. index))
	end

	test("a senha só vale diante do teclado, e só a certa abre", function()
		Harness.character:PivotTo(CFrame.new(-13, 3.2, -10))
		task.wait(1)
		Remotes.InvestigationRequest:FireServer("Code", code)
		task.wait(2)
		assert(not session:GetAttribute("SealedOpen"), "abriu de longe")
		Harness.trigger(Harness.approach(findTargets("Keypad")[1]))
		expect(function()
			return playerGui.KeypadUI.Enabled
		end, "o teclado não abriu")
		Harness.dismiss(playerGui.KeypadUI)
		for _, wrong in { code:reverse(), "12", 1234, {} } do
			Remotes.InvestigationRequest:FireServer("Code", wrong)
			task.wait(1.7)
		end
		assert(not session:GetAttribute("SealedOpen"), "abriu com a senha errada")
		local before = player:GetAttribute("Money")
		Remotes.InvestigationRequest:FireServer("Code", code)
		expect(function()
			return session:GetAttribute("SealedOpen") == true
		end, "a senha certa não abriu")
		expect(function()
			return player:GetAttribute("Money") == before + EconomyConfig.SealedReward
		end, "recompensa errada")
	end)

	test("ler guarda no diário e paga uma vez só", function()
		local before = player:GetAttribute("Money")
		for _, id in { "NetworkLetter", "CorridorSeven", "CashierNote", "LockerLetter" } do
			read(id)
		end
		read("CashierNote")
		expect(function()
			return Journal.count(player:GetAttribute("Clues")) == 4
		end, `diário: {player:GetAttribute("Clues")}`)
		assert(player:GetAttribute("Money") == before + 4 * EconomyConfig.ClueReward, "pagou errado")
	end)

	test("na sala lacrada estão os nomes da equipe, e alguém barra a saída", function()
		local roster = workspace.Map:FindFirstChild("Roster", true)
		assert(roster.Label:FindFirstChildOfClass("TextLabel").Text:find(player.DisplayName, 1, true), "sem o nome")
		local before = jumpscares
		Harness.character:PivotTo(CFrame.lookAt(Vector3.new(27, 3.2, -30), Vector3.new(19, 3.2, -29)))
		expect(function()
			return jumpscares > before
		end, "ninguém apareceu", 90)
		task.wait(4)
	end)

	test("as câmeras mostram a loja, e às vezes alguém que só existe nelas", function()
		Harness.trigger(Harness.approach(findTargets("CameraConsole")[1]))
		expect(function()
			return playerGui.CameraUI.Enabled and camera.CameraType == Enum.CameraType.Scriptable
		end, "a imagem não abriu")
		local spots = CollectionService:GetTagged(Tags.CameraSpot)
		assert(#spots == 6, `{#spots} câmeras`)
		expect(function()
			for _, spot in spots do
				if spot:GetAttribute("Order") == 1 and (spot.Position - camera.CFrame.Position).Magnitude < 1 then
					return true
				end
			end
			return false
		end, "a visão não está na câmera 1")
		local ghost, part = nil, nil
		for _ = 1, 80 do
			Remotes.CameraRequest:FireServer(1)
			task.wait(0.35)
			for _, creature in workspace.Creatures:GetChildren() do
				ghost = if creature:GetAttribute("CameraOnly") then creature else ghost
			end
			part = ghost and ghost:FindFirstChildWhichIsA("BasePart", true)
			if part then
				break
			end
		end
		assert(part, "ninguém apareceu em 80 trocas")
		task.wait(0.2)
		assert(part.LocalTransparencyModifier == 0, "invisível para quem assiste")
		-- Sair da tela é por tecla ou botão; aqui, como quem foi derrubado.
		player:SetAttribute("State", "Teste")
		expect(function()
			return not playerGui.CameraUI.Enabled and camera.CameraType == Enum.CameraType.Custom
		end, "a visão não voltou")
		player:SetAttribute("State", "Active")
		task.wait(0.2)
		assert(part.Parent == nil or part.LocalTransparencyModifier == 1, "visível fora das câmeras")
		expect(function()
			return ghost.Parent == nil
		end, "não sumiu", 8)
	end)

	test("equipamento: exigências, compra única, lanterna e bateria", function()
		ReplicatedStorage:WaitForChild("TestGrant"):FireServer(0, 1000)
		Harness.approach(findTargets("Terminal")[1])
		local before = player:GetAttribute("Money")
		for _, id in { "Decoy", "Flashlight", "Flashlight", "MedKit", "Inexistente" } do
			Remotes.ShopRequest:FireServer("Equipment", id)
			task.wait(0.4)
		end
		assert(player:GetAttribute("OwnDecoy") == nil, "vendeu o rádio antes da noite 2")
		assert(player:GetAttribute("OwnFlashlight") and player:GetAttribute("OwnMedKit"), "não vendeu")
		local items = Equipment.Items
		assert(player:GetAttribute("Money") == before - items.Flashlight.Price - items.MedKit.Price, "cobrou errado")
		Remotes.EquipmentRequest:FireServer("Decoy")
		Remotes.ShopRequest:FireServer("Upgrade", "Badge")
		task.wait(0.4)
		assert(workspace:FindFirstChild("Decoy") == nil, "usou o que não tem")
		assert(player:GetAttribute("UpgradeBadge") == nil, "vendeu o crachá antes da noite 3")

		Remotes.EquipmentRequest:FireServer("Flashlight")
		expect(function()
			return player:GetAttribute("FlashlightOn") == true and workspace:FindFirstChild("FlashlightBeam") ~= nil
		end, "a lanterna não acendeu")
		expect(function()
			return player:GetAttribute("Battery") < 0.97
		end, "a bateria não gasta", 6)
		Remotes.EquipmentRequest:FireServer("Flashlight")
		expect(function()
			return not player:GetAttribute("FlashlightOn") and workspace:FindFirstChild("FlashlightBeam") == nil
		end, "a lanterna não apagou")
	end)

	test("o kit de socorros levanta mais uma vez quem está sozinho", function()
		for _ = 1, 2 do
			assert(ReplicatedStorage.TestHunt:InvokeServer("down"), "não caiu")
			expect(function()
				return player:GetAttribute("State") == "Active"
			end, "não se levantou", 12)
			task.wait(6) -- logo depois, ninguém o derruba
		end
	end)
end
