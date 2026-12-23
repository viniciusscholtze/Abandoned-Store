-- Do lado de fora: postes que se apagam, o Vigia que chega mesmo sendo olhado, e o gerador.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OutsideConfig = require(ReplicatedStorage.Configs.OutsideConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Harness = require(script.Parent.Harness)

local character, root, camera = Harness.character, Harness.root, Harness.camera
local test, waitUntil = Harness.test, Harness.waitUntil
local session = ReplicatedStorage.SessionState

local function getStalker()
	for _, creature in workspace.Creatures:GetChildren() do
		-- Os vultos que atravessam correndo já nascem com MoveTo.
		if creature.Name == "Watcher" and not creature:GetAttribute("MoveTo") and creature.PrimaryPart then
			return creature
		end
	end
	return nil
end

local function countBroken()
	local count = 0
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		count += if fixture:GetAttribute("Broken") then 1 else 0
	end
	return count
end

local function flatDistance(a, b)
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

return function()
	local jumpscares, runners = 0, 0
	local alwaysBroken = countBroken() -- lâmpadas queimadas de propósito
	ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function(name)
		jumpscares += if name == "Jumpscare" then 1 else 0
	end)
	workspace.Creatures.ChildAdded:Connect(function(creature)
		runners += if creature:GetAttribute("MoveTo") then 1 else 0
	end)

	test("lá fora os postes se apagam e o Vigia vem, mesmo com a pessoa olhando para ele", function()
		assert(getStalker() == nil, "veio antes de alguém entrar na loja")
		character:PivotTo(CFrame.new(-13, 3.2, -10))
		task.wait(1)
		character:PivotTo(CFrame.new(20, 3, 50))
		local startedAt = os.clock()
		assert(waitUntil(function()
			return getStalker() ~= nil
		end, 15), "não surgiu")
		local first = flatDistance(getStalker().PrimaryPart.Position, root.Position)
		print(`[TESTE] surgiu após {math.round(os.clock() - startedAt)} s, a {math.round(first)} studs`)
		local mostBroken, nearest = 0, first
		assert(waitUntil(function()
			mostBroken = math.max(mostBroken, countBroken() - alwaysBroken)
			local stalker = getStalker()
			if stalker and jumpscares == 0 then
				local at = stalker.PrimaryPart.Position
				nearest = math.min(nearest, flatDistance(at, root.Position))
				local flat = Vector3.new(at.X, character:GetPivot().Position.Y, at.Z)
				character:PivotTo(CFrame.lookAt(character:GetPivot().Position, flat))
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, at + Vector3.new(0, 7, 0))
			end
			return jumpscares > 0
		end, 75), `não chegou: a {math.round(nearest)} studs`)
		print(`[TESTE] pegou após {math.round(os.clock() - startedAt)} s olhando para ele; {mostBroken} postes apagados, {runners} vultos`)
		assert(os.clock() - startedAt > 12, "rápido demais para dar tempo de abastecer")
		assert(mostBroken >= 1, "nenhum poste apagou")
		assert(waitUntil(function()
			return root.Position.Z < 0
		end, 6), "não acordou dentro da loja")
		assert(waitUntil(function()
			return countBroken() == alwaysBroken and getStalker() == nil
		end, 6), "o lado de fora não voltou ao normal")
	end)

	test("sem energia, o gerador lá fora continua com a luz fraca e religa tudo", function()
		ReplicatedStorage:WaitForChild("TestTrigger")
		task.spawn(function()
			ReplicatedStorage.TestTrigger:InvokeServer("Blackout")
		end)
		assert(waitUntil(function()
			return session:GetAttribute("Power") == false
		end, 20), "a energia não caiu")
		local breaker = nil
		for _, target in CollectionService:GetTagged(Tags.Interactable) do
			breaker = if target:GetAttribute("InteractionType") == "Breaker" then target else breaker
		end
		assert(breaker.PromptAnchor.Position.X < -33, "o gerador não está do lado de fora")
		local bulb = workspace.Map:FindFirstChild("Bulb", true)
		assert(bulb and bulb:FindFirstChildOfClass("PointLight").Enabled, "sem luz no gerador")
		assert(flatDistance(bulb.Position, breaker.PromptAnchor.Position) < 4, "luz longe do gerador")
		Harness.trigger(Harness.approach(breaker))
		assert(waitUntil(function()
			return session:GetAttribute("Power") == true
		end, 8), "não religou")
		character:PivotTo(CFrame.new(-13, 3.2, -10))
	end)
	print(`[TESTE] descanso configurado: {OutsideConfig.CooldownSeconds} s`)
end
