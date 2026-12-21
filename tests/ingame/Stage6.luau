-- Etapa 6: armários, rádios, o Funcionário, cair, a segunda chance e a noite fracassada.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local SurvivalConfig = require(ReplicatedStorage.Configs.SurvivalConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Harness = require(script.Parent.Harness)

local player, playerGui = Harness.player, Harness.playerGui
local character, root, camera = Harness.character, Harness.root, Harness.camera
local test, waitUntil = Harness.test, Harness.waitUntil

local session = ReplicatedStorage.SessionState
local hunt = ReplicatedStorage:WaitForChild("TestHunt")

-- Cantos opostos do mapa, sem vista um para o outro.
local CORNERS = { CFrame.new(-38, 3.2, -28), CFrame.new(29, 3.2, -50), CFrame.new(9.5, 3.2, -66) }

local function expect(condition, message, timeout)
	assert(waitUntil(condition, timeout or 3), message)
end

local function find(name)
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target.Name == name then
			return target
		end
	end
	error(`não achei {name}`)
end

local function getHunter()
	return workspace.Creatures:FindFirstChild(HuntConfig.CreatureId)
end

local function getState()
	local hunter = getHunter()
	return hunter and hunter:GetAttribute("State")
end

local function flatDistance(a, b)
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Para o canto mais longe da criatura.
local function flee()
	local hunter = getHunter()
	local best, bestDistance = CORNERS[1], -1
	for _, corner in CORNERS do
		local distance = if hunter then flatDistance(corner.Position, hunter.Root.Position) else 0
		if distance > bestDistance and flatDistance(corner.Position, root.Position) > 5 then
			best, bestDistance = corner, distance
		end
	end
	character:PivotTo(best)
end

-- Fica à frente da criatura, à vista dela, em um lugar com chão.
local function standBefore(distance)
	local hunterRoot = getHunter().Root
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, workspace.Creatures }
	for _, turn in { 0, 20, -20, 40, -40 } do
		local direction = (hunterRoot.CFrame * CFrame.Angles(0, math.rad(turn), 0)).LookVector
		local eye = hunterRoot.Position + Vector3.new(0, 5, 0)
		if not workspace:Raycast(eye, direction * (distance + 2), params) then
			local spot = hunterRoot.Position + direction * distance
			character:PivotTo(CFrame.lookAt(spot + Vector3.new(0, 3.2, 0), hunterRoot.Position + Vector3.new(0, 3.2, 0)))
			return true
		end
	end
	return false
end

-- Aparece para a criatura até ela começar a perseguir.
local function provoke(distance)
	expect(function()
		local state = getState()
		if state == "Chase" or state == "Attack" then
			return true
		elseif state ~= "Detect" then
			standBefore(distance)
		end
		task.wait(0.15)
		return false
	end, "não perseguiu", 60)
	assert(getHunter():GetAttribute("TargetId") == player.UserId, "o alvo não sou eu")
end

local function calmDown()
	flee()
	expect(function()
		local state = getState()
		return state == "Patrol" or state == "Idle"
	end, `não se acalmou: {getState()}`, 60)
end

return function()
	local openedDoors = {}
	for _, door in CollectionService:GetTagged(Tags.Door) do
		door:GetAttributeChangedSignal("Open"):Connect(function()
			if door:GetAttribute("Open") and getHunter() then
				openedDoors[door.Name] = flatDistance(door.PromptAnchor.Position, getHunter().Root.Position)
			end
		end)
	end

	test("armário: entra, só alcança a porta dele, sai pela frente", function()
		local spot = find("HideSpot_Storage")
		local inside = spot.Inside.Position
		Harness.trigger(Harness.approach(spot))
		expect(function()
			return player:GetAttribute("Hidden") and flatDistance(root.Position, inside) < 0.5
		end, "não entrou")
		assert(spot:GetAttribute("OccupantId") == player.UserId, "ocupante")
		task.wait(1)
		Harness.trigger(spot.PromptAnchor.InteractionPrompt)
		expect(function()
			return not player:GetAttribute("Hidden") and flatDistance(root.Position, inside) > 2.5
		end, "não saiu")
		expect(function()
			return not root.Anchored
		end, "continuou preso")
	end)

	test("armário: o ar acaba", function()
		local spot = find("HideSpot_Staff")
		Harness.trigger(Harness.approach(spot))
		expect(function()
			return player:GetAttribute("Hidden")
		end, "não entrou")
		expect(function()
			return not player:GetAttribute("Hidden")
		end, "nunca saiu", SurvivalConfig.HideSeconds + 3)
		assert(not spot:GetAttribute("OccupantId"), "ficou ocupado")
	end)

	flee()
	hunt:InvokeServer("run", 330)

	test("a caçada começa: aviso, criatura longe de mim e em patrulha", function()
		expect(function()
			return session:GetAttribute("Hunt") and getHunter() ~= nil and getHunter():FindFirstChild("Root") ~= nil
		end, "não apareceu", 8)
		assert(flatDistance(getHunter().Root.Position, root.Position) > 30, "nasceu perto demais")
		expect(function()
			return getState() == "Patrol"
		end, "não patrulhou", 10)
		local from = getHunter().Root.Position
		task.wait(3)
		local moved = flatDistance(getHunter().Root.Position, from)
		assert(moved > 6, `andou só {moved} studs em 3 s`)
	end)

	test("as pernas andam e o corpo acompanha a raiz sem saltos", function()
		local hunter = getHunter()
		local leg, biggest, last, range = hunter.LeftLeg, 0, nil, 0
		local deadline = os.clock() + 4
		while os.clock() < deadline do
			RunService.RenderStepped:Wait()
			local position = leg:GetPivot().Position
			if last then
				biggest = math.max(biggest, (position - last).Magnitude)
			end
			last = position
			range = math.max(range, math.abs((hunter.Body:GetPivot():ToObjectSpace(leg:GetPivot())).LookVector.Y))
			assert(flatDistance(position, hunter.Root.Position) < 3.5, "o corpo ficou para trás")
		end
		assert(biggest < 2, `saltou {biggest} studs em um quadro`)
		assert(range > 0.1, "as pernas não se mexeram")
	end)

	test("o rádio a atrai, e ela o quebra", function()
		local radio = find("Radio_Storage")
		Harness.trigger(Harness.approach(radio))
		expect(function()
			return radio:GetAttribute("State") == "Playing"
		end, "não tocou")
		flee()
		expect(function()
			return radio:GetAttribute("State") == "Broken"
		end, "não quebrou", 20)
		-- De longe, ele pode acabar antes; ela vai até lá do mesmo jeito.
		local nearest = math.huge
		waitUntil(function()
			nearest = math.min(nearest, flatDistance(getHunter().Root.Position, radio.PromptAnchor.Position))
			return nearest < 7
		end, 12)
		assert(nearest < 7, `ela só chegou a {math.round(nearest)} studs`)
	end)

	test("me vê, persegue, me perde de vista, procura e desiste", function()
		calmDown()
		local wasDowned = false
		player:GetAttributeChangedSignal("State"):Once(function()
			wasDowned = true
		end)
		provoke(26)
		-- Some na hora, e muda de lugar depois que ela deixou de saber para onde.
		flee()
		task.wait(1)
		flee()
		local throb = SoundService:FindFirstChild("ChaseThrob")
		expect(function()
			return throb.IsPlaying and throb.Volume > 0.2
		end, "sem som de perseguição")
		local trace = {}
		local nextAt = 0
		local hasSearched = waitUntil(function()
			if os.clock() > nextAt and getHunter() then
				nextAt = os.clock() + 1.5
				local at = getHunter().Root.Position
				table.insert(trace, `{getState()} ({math.round(at.X)}, {math.round(at.Z)})`)
			end
			return getState() == "Search"
		end, 15)
		local here = root.Position
		assert(hasSearched, `não procurou; eu em ({math.round(here.X)}, {math.round(here.Z)}): {table.concat(trace, " ")}`)
		expect(function()
			-- A busca pode passar por aqui: sai da frente, como faria uma pessoa.
			local hunter = getHunter()
			if hunter and flatDistance(hunter.Root.Position, root.Position) < 16 then
				flee()
				task.wait(0.5)
			end
			return getState() == "Patrol" or getState() == "Idle"
		end, "não voltou à patrulha", 40)
		expect(function()
			return not throb.IsPlaying
		end, "o som não parou", 5)
		assert(not wasDowned, "fui derrubado neste teste")
	end)

	test("escondido sem ser visto, não é achado", function()
		calmDown()
		local spot = find("HideSpot_Corridor")
		Harness.trigger(Harness.approach(spot))
		expect(function()
			return player:GetAttribute("Hidden")
		end, "não entrou")
		local deadline = os.clock() + SurvivalConfig.HideSeconds - 4
		while os.clock() < deadline do
			local state = getState()
			assert(state ~= "Chase" and state ~= "Attack", "foi achado")
			task.wait(0.2)
		end
		Harness.trigger(spot.PromptAnchor.InteractionPrompt)
		expect(function()
			return not player:GetAttribute("Hidden") and not root.Anchored
		end, "não saiu")
		task.wait(0.5)
	end)

	test("esconder-se à vista dela não adianta: arranca do armário e derruba; sozinho, há uma segunda chance", function()
		calmDown()
		local spot = find("HideSpot_Staff") -- sem prateleiras por perto, que também têm aviso
		Harness.approach(spot)
		-- Parado diante do armário até ela aparecer e vir atrás.
		expect(function()
			return getState() == "Chase"
		end, `não veio: {getState()}`, 90)
		local prompt = spot.PromptAnchor.InteractionPrompt
		local distance = flatDistance(getHunter().Root.Position, root.Position)
		local isShown = Harness.isShown(prompt)
		Harness.trigger(prompt)
		expect(function()
			return player:GetAttribute("Hidden") or player:GetAttribute("State") == "Downed"
		end, "não entrou")
		local wasHidden = player:GetAttribute("Hidden") == true
		print(`[TESTE] ela me viu a {math.round(distance)} studs; aviso visível: {isShown}; entrei: {wasHidden}`)
		expect(function()
			return player:GetAttribute("State") == "Downed"
		end, `não me derrubou: {getState()}`, 25)
		assert(not player:GetAttribute("Hidden") and not spot:GetAttribute("OccupantId"), "continuou no armário")
		local panel = playerGui.MainHUD.Survival
		expect(function()
			return panel.Visible and root.Anchored
		end, "sem aviso na tela")
		task.wait(0.5)
		assert(math.abs(root.CFrame.UpVector.Y) < 0.1, "não está deitado")
		assert(camera.CFrame.Position.Y < 3, `câmera a {camera.CFrame.Position.Y} studs do chão`)
		expect(function()
			return player:GetAttribute("State") == "Active"
		end, "não se levantou", SurvivalConfig.SoloRecoverSeconds + 3)
		task.wait(0.6)
		assert(root.CFrame.UpVector.Y > 0.95 and not root.Anchored, "não ficou de pé")
		assert(not panel.Visible, "o aviso ficou na tela")
	end)

	test("fecha-portas não a detêm", function()
		local count, farthest = 0, 0
		for name, distance in openedDoors do
			count += 1
			farthest = math.max(farthest, distance)
			print(`[TESTE] abriu {name} a {math.round(distance * 10) / 10} studs`)
		end
		assert(count > 0, "nenhuma porta aberta por ela")
	end)

	local frames, startedAt = 0, os.clock()
	while os.clock() - startedAt < 4 do
		RunService.RenderStepped:Wait()
		frames += 1
	end
	print(`[TESTE] desempenho durante a caçada: {math.round(frames / 4)} FPS`)

	test("a segunda queda encerra a noite, que se repete", function()
		local night = session:GetAttribute("Night")
		local results = nil
		ReplicatedStorage.Remotes.NightResults.OnClientEvent:Connect(function(data)
			results = data
		end)
		calmDown()
		provoke(12)
		expect(function()
			if getState() == "Search" then
				standBefore(10)
			end
			return player:GetAttribute("State") ~= "Active"
		end, "não me derrubou de novo", 25)
		expect(function()
			return player:GetAttribute("State") == "Dead"
		end, "não morri", SurvivalConfig.TeamDownSeconds + 3)
		expect(function()
			return results ~= nil and session:GetAttribute("Phase") == "Results"
		end, "a noite não acabou", 5)
		assert(results.HasFailed and results.Reward.Survival == 0, "pagamento de quem sobreviveu")
		expect(function()
			return session:GetAttribute("Phase") == "Preparation"
		end, "não recomeçou", 16)
		assert(session:GetAttribute("Night") == night, "a noite não se repetiu")
		expect(function()
			local body = player.Character
			local newRoot = body and body:FindFirstChild("HumanoidRootPart")
			return player:GetAttribute("State") == "Active" and newRoot and not newRoot.Anchored and body ~= character
		end, "não voltei inteiro", 10)
		assert(not getHunter() and not session:GetAttribute("Hunt"), "a caçada continuou")
		expect(function()
			return player.CameraMode == Enum.CameraMode.LockFirstPerson
		end, "fora da primeira pessoa")
	end)
end
