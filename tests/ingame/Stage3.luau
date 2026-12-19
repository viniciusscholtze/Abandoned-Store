-- Etapa 3: noite completa, tarefas, limpeza, pedidos, melhorias e recompensas.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local MovementConfig = require(ReplicatedStorage.Configs.MovementConfig)
local Messes = require(ReplicatedStorage.Configs.Messes)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Tasks = require(ReplicatedStorage.Configs.Tasks)
local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local Format = require(ReplicatedStorage.Modules.Format)
local SupplyRules = require(ReplicatedStorage.Modules.SupplyRules)
local Text = require(ReplicatedStorage.Modules.Text)
local Harness = require(script.Parent.Harness)

local player, playerGui, character = Harness.player, Harness.playerGui, Harness.character
local test, waitUntil = Harness.test, Harness.waitUntil
local approach, trigger, hasText = Harness.approach, Harness.trigger, Harness.hasText

local session = ReplicatedStorage.SessionState
local request = ReplicatedStorage.Remotes.ShopRequest

local function expect(condition, message, timeout)
	assert(waitUntil(condition, timeout or 3), message)
end

local function find(predicate)
	for _, instance in CollectionService:GetTagged(Tags.Interactable) do
		if predicate(instance) then
			return instance
		end
	end
	error("interativo não encontrado")
end

local function findProduct(interactionType, productId)
	return find(function(instance)
		return instance:GetAttribute("InteractionType") == interactionType
			and instance:GetAttribute("ProductId") == productId
	end)
end

local function progress(folder, taskId)
	local state = folder:FindFirstChild(taskId)
	return if state then state:GetAttribute("Progress") else nil
end

local function isPhase(phase)
	return function()
		return session:GetAttribute("Phase") == phase
	end
end

local function money()
	return session:GetAttribute("TeamMoney")
end

local function buy(kind, id)
	task.wait(0.3)
	request:FireServer(kind, id)
end

local function openTerminal()
	local terminal = find(function(instance)
		return instance:GetAttribute("InteractionType") == "Terminal"
	end)
	trigger(approach(terminal))
	expect(function()
		return playerGui.ShopUI.Enabled
	end, "a tela não abriu")
end

return function()
	character:PivotTo(CFrame.new(-13, 3.2, -10))
	task.wait(1)

	test("a noite começa na preparação, com fase e cronômetro no HUD", function()
		assert(isPhase("Preparation")(), tostring(session:GetAttribute("Phase")))
		assert(session:GetAttribute("Night") == 1, "noite")
		assert(hasText(playerGui.MainHUD, Text.get("hud.phase.Preparation")), "fase no HUD")
	end)

	test("3 tarefas individuais e 6 da equipe, com metas e nomes na tela", function()
		assert(#player.Tasks:GetChildren() == 3, `{#player.Tasks:GetChildren()} individuais`)
		assert(#session.TeamTasks:GetChildren() == 6, `{#session.TeamTasks:GetChildren()} da equipe`)
		for _, folder in { player.Tasks, session.TeamTasks } do
			for _, state in folder:GetChildren() do
				assert(state:GetAttribute("Goal") > 0, state.Name)
				assert(playerGui.TaskUI:FindFirstChild(state.Name, true), `{state.Name} fora da tela`)
			end
		end
		assert(session.TeamTasks.RestockTeam:GetAttribute("Goal") == 50, "meta da equipe com 1 jogador")
	end)

	test("sem dinheiro, o pedido e a melhoria são recusados", function()
		openTerminal()
		assert(progress(session.TeamTasks, "CheckStockTeam") == 1, "conferir o estoque não contou")
		buy("Order", "Cereal")
		expect(function()
			return hasText(playerGui.ShopUI, Text.get("notify.shop.NoMoney", { name = Products.Cereal.Name }))
		end, "sem aviso de falta de dinheiro")
		buy("Upgrade", "Scanner")
		task.wait(0.5)
		assert(money() == 0 and not session:GetAttribute("UpgradeScanner"), "comprou sem dinheiro")
	end)

	test("pedidos malformados são ignorados", function()
		for _, arguments in { { 1, 2 }, { "Order" }, { "Order", "Nada" }, { "Upgrade", "Nada" }, { {}, {} }, { "X", "Cereal" } } do
			buy(arguments[1], arguments[2])
		end
		task.wait(0.3)
		assert(money() == 0, "o dinheiro mudou")
	end)

	test("melhorias descontam o preço e fazem efeito", function()
		ReplicatedStorage.TestGrant:FireServer(3000, 1000)
		expect(function()
			return money() == 3000 and player:GetAttribute("Money") == 1000
		end, "a ajuda do teste não chegou")
		local spent = 0
		for _, id in { "Delivery", "Shelves", "Scanner" } do
			buy("Upgrade", id)
			spent += Upgrades[id].Prices[1]
			expect(function()
				return session:GetAttribute("Upgrade" .. id) == 1 and money() == 3000 - spent
			end, `{id}: nível ou preço errado`)
		end
		local shelf = findProduct("Shelf", "Cereal")
		expect(function()
			return shelf:GetAttribute("Capacity") == 30
		end, `capacidade {shelf:GetAttribute("Capacity")}`)
		buy("Upgrade", "Scanner")
		task.wait(0.5)
		assert(session:GetAttribute("UpgradeScanner") == 1, "passou do nível máximo")
		assert(money() == 3000 - spent, "cobrou além do máximo")

		for _, id in { "Speed", "Badge" } do
			buy("Upgrade", id)
			expect(function()
				return player:GetAttribute("Upgrade" .. id) == 1
			end, `{id} não comprada`)
		end
		assert(player:GetAttribute("Money") == 650, tostring(player:GetAttribute("Money")))
		expect(function()
			return math.abs(Harness.humanoid.WalkSpeed - MovementConfig.WalkSpeed * 1.06) < 0.01
		end, `velocidade {Harness.humanoid.WalkSpeed}`)
	end)

	test("o pedido é pago na hora e chega depois", function()
		local crate = findProduct("StockCrate", "Cereal")
		local before, storage = money(), crate:GetAttribute("Quantity")
		local units = SupplyRules.getUnits(Products.Cereal)
		buy("Order", "Cereal")
		expect(function()
			return money() == before - SupplyRules.getPrice(Products.Cereal) and crate:GetAttribute("Pending") == units
		end, "cobrança ou pendência errada")
		assert(crate:GetAttribute("Quantity") == storage, "chegou antes da hora")
		expect(function()
			return crate:GetAttribute("Quantity") == storage + units and crate:GetAttribute("Pending") == 0
		end, "não chegou em 10 s", 13)
	end)

	test("o depósito tem limite de pedidos", function()
		local before = money()
		for _ = 1, 4 do
			buy("Order", "PetFood")
		end
		task.wait(0.5)
		local ordered = (before - money()) / SupplyRules.getPrice(Products.PetFood)
		assert(ordered == 2, `aceitou {ordered} pedidos`) -- 40 iniciais, limite 80, 20 por pedido
	end)

	test("longe do computador, nada é vendido", function()
		Harness.dismiss(playerGui.ShopUI)
		character:PivotTo(CFrame.new(-13, 3.2, -10))
		task.wait(1)
		local before = money()
		buy("Order", "Milk")
		buy("Upgrade", "Advertising")
		task.wait(0.5)
		assert(money() == before, "vendeu à distância")
	end)

	test("repor avança as tarefas na quantidade certa", function()
		local before = progress(session.TeamTasks, "RestockTeam")
		trigger(approach(findProduct("StockCrate", "Cereal")))
		trigger(approach(findProduct("Shelf", "Cereal")))
		expect(function()
			return progress(session.TeamTasks, "RestockTeam") == before + 12
		end, `equipe em {progress(session.TeamTasks, "RestockTeam")}`)
		local own = progress(player.Tasks, "RestockOwn")
		assert(own == nil or own == 12, `individual em {own}`)
	end)

	test("limpar cada tipo de bagunça faz ela sumir", function()
		local cleaned, kinds, sawHoldBar = 0, {}, false
		for _, mess in workspace.Messes:GetChildren() do
			local kind = mess:GetAttribute("Kind")
			local shelf = if kind == "Expired" then findProduct("Shelf", mess:GetAttribute("ProductId")) else nil
			local stock = if shelf then shelf:GetAttribute("Quantity") else 0
			local prompt = approach(mess)
			assert(math.abs(prompt.HoldDuration - Messes.Kinds[kind].HoldDuration) < 0.01, `{kind}: tempo {prompt.HoldDuration}`)
			task.delay(0.3, function()
				sawHoldBar = sawHoldBar or playerGui.InteractionUI.HoldBar.Visible
			end)
			trigger(prompt)
			expect(function()
				return mess.Parent == nil
			end, `{kind} não sumiu`)
			if shelf then
				assert(shelf:GetAttribute("Quantity") == stock - Messes.ExpiredUnits, "o vencido não saiu da prateleira")
			end
			cleaned += 1
			kinds[kind] = true
		end
		for kind in Messes.Kinds do
			assert(kinds[kind], `{kind} não apareceu`)
		end
		assert(sawHoldBar, "a barra de progresso não apareceu")
		local names = {}
		for kind in kinds do
			table.insert(names, kind)
		end
		print(`[TESTE] limpou {cleaned}: {table.concat(names, ", ")}`)
		expect(function()
			return progress(session.TeamTasks, "TidyTeam") == 1
		end, "a loja não ficou organizada")
	end)

	test("nenhum cliente entra antes do expediente", function()
		if isPhase("Preparation")() then
			assert(#workspace.Customers:GetChildren() == 0, "há clientes na preparação")
		end
		expect(isPhase("Shift"), "o expediente não começou", 120)
	end)

	test("atender com leitor duplo conta para a equipe e rende dinheiro", function()
		local checkout = nil
		expect(function()
			for _, model in CollectionService:GetTagged(Tags.Checkout) do
				if model:GetAttribute("Items") then
					checkout = model
				end
			end
			return checkout ~= nil
		end, "nenhum cliente chegou ao caixa", 100)
		local count = #checkout:GetAttribute("Items"):split(",")
		local before = money()
		local prompt = approach(checkout)
		local presses = 0
		repeat
			trigger(prompt)
			presses += 1
			task.wait(0.4)
		until money() > before or presses > 10
		assert(presses == math.ceil(count / 2) + 1, `{presses} toques para {count} itens`)
		expect(function()
			return progress(session.TeamTasks, "ServeTeam") == 1
		end, "o atendimento não contou")
	end)

	character:PivotTo(CFrame.new(-13, 3.2, -4))
	local frames, started, slowest = 0, os.clock(), 0
	while os.clock() - started < 6 do
		slowest = math.max(slowest, RunService.RenderStepped:Wait())
		Harness.camera.CFrame = CFrame.lookAt(Harness.camera.CFrame.Position, Vector3.new(-4, 4, -34))
		frames += 1
	end
	print(
		string.format(
			"[TESTE] desempenho com %d clientes e %d bagunças: %.0f FPS em média, pior quadro %.1f ms",
			#workspace.Customers:GetChildren(),
			#workspace.Messes:GetChildren(),
			frames / (os.clock() - started),
			slowest * 1000
		)
	)

	test("no encerramento não entram clientes novos", function()
		expect(isPhase("Closing"), "o encerramento não começou", 120)
		local known = {}
		for _, model in workspace.Customers:GetChildren() do
			known[model] = true
		end
		task.wait(8)
		for _, model in workspace.Customers:GetChildren() do
			assert(known[model], "entrou um cliente novo")
		end
	end)

	test("o pagamento bate com as tarefas e a tela de resultados aparece", function()
		local before = player:GetAttribute("Money")
		expect(isPhase("Results"), "a noite não terminou", 30)
		expect(function()
			return playerGui.ResultsUI.Enabled
		end, "a tela de resultados não abriu")
		local tasks = 0
		for _, folder in { player.Tasks, session.TeamTasks } do
			for _, definition in Tasks.Definitions do
				local state = folder:FindFirstChild(definition.Id)
				if state and state:GetAttribute("Progress") >= state:GetAttribute("Goal") then
					tasks += definition.Reward
				end
			end
		end
		local received = player:GetAttribute("Money") - before
		local base = EconomyConfig.Participation + EconomyConfig.Survival + tasks
		local least = math.round(base * 1.1)
		local most = math.round((base + EconomyConfig.MaxPerformance) * 1.1)
		assert(received > least and received <= most, `recebeu {received}, esperado entre {least} e {most}`)
		assert(hasText(playerGui.ResultsUI, Format.money(received)), "o total da tela não é o recebido")
		print(`[TESTE] recebeu {received}, dos quais {tasks} por tarefas`)
	end)

	test("a noite 2 começa com tarefas novas e mantém o dinheiro da equipe", function()
		local before = money()
		expect(function()
			return session:GetAttribute("Night") == 2 and isPhase("Preparation")()
		end, "a noite 2 não começou", 20)
		expect(function()
			return not playerGui.ResultsUI.Enabled
		end, "os resultados continuaram abertos")
		expect(function()
			return progress(session.TeamTasks, "RestockTeam") == 0 and #player.Tasks:GetChildren() == 3
		end, "as tarefas não recomeçaram")
		assert(money() == before, "o dinheiro da equipe mudou")
		assert(session:GetAttribute("ClockMinutes") < 22 * 60 + 30, "o relógio não voltou às 22h")
	end)
end
