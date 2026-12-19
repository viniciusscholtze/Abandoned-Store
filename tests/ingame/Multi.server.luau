--[[
	Etapa 4: vários jogadores de verdade na mesma loja, cada um em seu cliente.
	O servidor manda todos fazerem a mesma coisa no mesmo instante e confere se estoque,
	dinheiro e tarefas fecham, e se todos enxergam o mesmo que ele.
]]
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")

local CarriedBoxes = require(ReplicatedStorage.Modules.CarriedBoxes)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local ProductService = require(ServerScriptService.Services.ProductService)
local TaskService = require(ServerScriptService.Services.TaskService)

local EXPECTED = ServerScriptService:GetAttribute("TestPlayers")
local session = ReplicatedStorage.SessionState

local command, reply = Instance.new("RemoteEvent"), Instance.new("RemoteEvent")
command.Name, reply.Name = "TestCommand", "TestReply"
command.Parent, reply.Parent = ReplicatedStorage, ReplicatedStorage

local passed, failed, report = 0, 0, {}
local function log(line)
	print(`[TESTE] {line}`)
	table.insert(report, line)
end
local function test(name, body)
	local ok, err = pcall(body)
	if ok then
		passed += 1
		log(`ok    {name}`)
	else
		failed += 1
		log(`FALHA {name}: {err}`)
	end
end

local function waitUntil(condition, timeout)
	local deadline = os.clock() + timeout
	while not condition() do
		if os.clock() > deadline then
			return false
		end
		task.wait(0.05)
	end
	return true
end

local ready, replies, nextId = {}, {}, 0
reply.OnServerEvent:Connect(function(player, id, ok, result)
	if id == 0 then
		ready[player] = true
	else
		replies[id][player] = { Ok = ok, Result = result }
	end
end)

-- Manda a ação a cada jogador e espera todas as respostas.
local function ask(players, name, getArgument, timeout)
	nextId += 1
	local id = nextId
	replies[id] = {}
	for index, player in players do
		command:FireClient(player, id, name, getArgument and getArgument(player, index))
	end
	local results = {}
	local isComplete = waitUntil(function()
		for _, player in players do
			if not replies[id][player] then
				return false
			end
		end
		return true
	end, timeout or 90)
	assert(isComplete, `{name}: alguém não respondeu`)
	for player, answer in replies[id] do
		assert(answer.Ok, `{player.Name} em {name}: {answer.Result}`)
		results[player] = answer.Result
	end
	return results
end

-- Todos se aproximam do alvo e acionam juntos.
local function triggerTogether(target)
	ask(Players:GetPlayers(), "approach", function()
		return target
	end)
	local at = workspace:GetServerTimeNow() + 1
	ask(Players:GetPlayers(), "trigger", function()
		return { Target = target, At = at }
	end)
	task.wait(2)
end

local function requestTogether(kind, id)
	local at = workspace:GetServerTimeNow() + 1
	ask(Players:GetPlayers(), "request", function()
		return { Kind = kind, Id = id, At = at }
	end)
	task.wait(2)
end

local function find(predicate)
	for _, instance in CollectionService:GetTagged(Tags.Interactable) do
		if instance:IsDescendantOf(workspace) and predicate(instance) then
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
local function findType(interactionType)
	return find(function(instance)
		return instance:GetAttribute("InteractionType") == interactionType
	end)
end

local granted, spent = 0, 0
local function grant(amount)
	EconomyService.AddTeamMoney(amount)
	granted += amount
end

-- Nenhuma unidade criada ou perdida, e o caixa igual às vendas menos as compras.
local function checkBooks()
	local revenue, inHands = 0, {}
	for _, player in Players:GetPlayers() do
		for _, box in CarriedBoxes.decode(player:GetAttribute("CarriedBoxes")) do
			inHands[box.ProductId] = (inHands[box.ProductId] or 0) + box.Quantity
		end
	end
	for productId, product in Products do
		local entry = ProductService.GetEntry(productId)
		local total = entry.Storage + entry.InTransit + entry.Shelf + entry.Reserved + entry.Sold + entry.Discarded
		local expected = product.InitialStorage + product.InitialShelf + entry.Received
		assert(total == expected, `{productId}: {total} unidades, deveriam ser {expected}`)
		assert(entry.Shelf <= entry.ShelfCapacity, `{productId}: prateleira acima da capacidade`)
		assert(entry.InTransit == (inHands[productId] or 0), `{productId}: {entry.InTransit} em mãos no livro`)
		revenue += entry.Sold * product.Price
	end
	local money = session:GetAttribute("TeamMoney")
	assert(money == granted + revenue - spent, `caixa {money}, deveria ser {granted + revenue - spent}`)
end

-- Compara o que cada cliente enxerga com o servidor. Os clientes compram o tempo todo, então
-- tenta de novo se algo mudou entre a foto e a conferência.
local function checkSync()
	local problem = nil
	for _ = 1, 4 do
		problem = nil
		for player, seen in ask(Players:GetPlayers(), "snapshot") do
			local function compare(name, actual, expected)
				if actual ~= expected then
					problem = `{player.Name} vê {name} = {actual}, e o servidor, {expected}`
				end
			end
			for _, name in { "TeamMoney", "Night", "Phase" } do
				compare(name, seen[name], session:GetAttribute(name))
			end
			for productId in Products do
				compare(productId, seen.Stock[productId], ProductService.GetEntry(productId).Shelf)
			end
			for _, state in session.TeamTasks:GetChildren() do
				local expected = `{state:GetAttribute("Progress")}/{state:GetAttribute("Goal")}`
				compare(state.Name, seen.Tasks[state.Name], expected)
			end
			compare("colegas", seen.Teammates, #Players:GetPlayers() - 1)
		end
		if not problem then
			return
		end
		task.wait(0.5)
	end
	error(problem, 0)
end

-- Conta clientes que tentam andar e não saem do lugar.
local stalls, movingSamples, stallSpots = 0, 0, {}
local watched = {}
local function watchCustomers()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.5 or not workspace:FindFirstChild("Customers") then
			return
		end
		elapsed = 0
		for _, model in workspace.Customers:GetChildren() do
			local humanoid, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
			if humanoid and root then
				local last = watched[model]
				-- MoveDirection fica zerado no servidor para quem anda por MoveTo.
				local goal = humanoid.WalkToPoint
				local toGoal = Vector2.new(goal.X - root.Position.X, goal.Z - root.Position.Z)
				local isMoving = toGoal.Magnitude > 1.5
				movingSamples += if isMoving then 1 else 0
				if last and last.IsMoving and isMoving and (root.Position - last.Position).Magnitude < 0.3 then
					stalls += 1
					table.insert(stallSpots, `({math.round(root.Position.X)}, {math.round(root.Position.Z)})`)
				end
				watched[model] = { Position = root.Position, IsMoving = isMoving }
			end
		end
	end)
end

local function run()
	assert(waitUntil(function()
		local count = 0
		for _ in ready do
			count += 1
		end
		return count == EXPECTED
	end, 420), "nem todos os jogadores entraram")
	watchCustomers()
	task.wait(2)
	log(`{EXPECTED} jogadores conectados`)

	test("todos entram ativos, com tarefas próprias e sem colidir entre si", function()
		assert(not PhysicsService:CollisionGroupsAreCollidable("Players", "Players"), "jogadores colidem")
		for _, player in Players:GetPlayers() do
			assert(player:GetAttribute("State") == "Active", `{player.Name} sem estado`)
			assert(#player.Tasks:GetChildren() == 3, `{player.Name}: {#player.Tasks:GetChildren()} tarefas`)
		end
		local goal = session.TeamTasks.RestockTeam:GetAttribute("Goal")
		assert(goal == 30 + 20 * EXPECTED, `meta da equipe em {goal}`)
	end)

	-- O primeiro pedido espera também o cliente mais lento terminar de carregar.
	ask(Players:GetPlayers(), "snapshot", nil, 120)
	test("todos enxergam o mesmo que o servidor", checkSync)

	test("todos pegam caixas da mesma pilha ao mesmo tempo", function()
		local before = ProductService.GetEntry("Cereal").Storage
		triggerTogether(findProduct("StockCrate", "Cereal"))
		for _, player in Players:GetPlayers() do
			assert(player:GetAttribute("CarriedBoxes") == "Cereal:12", `{player.Name}: {player:GetAttribute("CarriedBoxes")}`)
		end
		assert(ProductService.GetEntry("Cereal").Storage == before - 12 * EXPECTED, "depósito errado")
		checkBooks()
	end)

	test("cada um vê as caixas e os braços erguidos dos colegas", function()
		task.wait(0.5)
		for player, seen in ask(Players:GetPlayers(), "snapshot") do
			assert(seen.Piles == EXPECTED, `{player.Name} vê {seen.Piles} pilhas`)
			assert(seen.TeamVisible, `{player.Name} não vê a lista da equipe`)
		end
		for player, missing in ask(Players:GetPlayers(), "arms") do
			assert(missing == "", `{player.Name} não vê os braços de {missing}`)
		end
	end)

	test("todos repõem a mesma prateleira, que nunca passa da capacidade", function()
		local entry = ProductService.GetEntry("Cereal")
		local before = TaskService.GetTeamSummary().Work.Restock or 0
		local space = entry.ShelfCapacity - entry.Shelf
		triggerTogether(findProduct("Shelf", "Cereal"))
		local placed = math.min(space, 12 * EXPECTED)
		assert(entry.Shelf == entry.ShelfCapacity - space + placed, `prateleira com {entry.Shelf}`)
		assert(TaskService.GetTeamSummary().Work.Restock - before == placed, "a tarefa da equipe não bate")
		checkBooks()
	end)

	test("várias pessoas na mesma sujeira: só uma recebe o crédito", function()
		triggerTogether(findType("ReturnPoint"))
		local mess = workspace.Messes:GetChildren()[1]
		assert(mess, "nenhuma bagunça")
		local function count()
			local work = TaskService.GetTeamSummary().Work
			return (work.Clean or 0) + (work.TidyBox or 0)
		end
		local before, messes = count(), #workspace.Messes:GetChildren()
		triggerTogether(mess)
		assert(mess.Parent == nil, "a bagunça continua lá")
		assert(count() == before + 1, `{count() - before} créditos`)
		assert(#workspace.Messes:GetChildren() == messes - 1, "sumiu mais de uma")
	end)

	test("compra simultânea com dinheiro para uma só cobra uma vez", function()
		local terminal = findType("Terminal")
		ask(Players:GetPlayers(), "approach", function()
			return terminal
		end)
		local price = Upgrades.Shelves.Prices[1]
		grant(price + 50)
		requestTogether("Upgrade", "Shelves")
		spent += price
		assert(session:GetAttribute("UpgradeShelves") == 1, `nível {session:GetAttribute("UpgradeShelves")}`)
		assert(session:GetAttribute("TeamMoney") == 50, `sobrou {session:GetAttribute("TeamMoney")}`)
		checkBooks()
	end)

	test("todos no mesmo caixa: a venda entra uma vez só", function()
		local checkout = nil
		assert(waitUntil(function()
			for _, model in CollectionService:GetTagged(Tags.Checkout) do
				checkout = if model:GetAttribute("Items") then model else checkout
			end
			return checkout ~= nil
		end, 320), "nenhum cliente no caixa")
		local total = 0
		for _, productId in checkout:GetAttribute("Items"):split(",") do
			total += Products[productId].Price
		end
		local before = session:GetAttribute("TeamMoney")
		for _ = 1, 10 do
			if session:GetAttribute("TeamMoney") == before then
				triggerTogether(checkout)
			end
		end
		assert(session:GetAttribute("TeamMoney") == before + total, "valor errado")
		assert(TaskService.GetTeamSummary().Work.Serve == 1, `{TaskService.GetTeamSummary().Work.Serve} atendimentos`)
		checkBooks()
	end)

	test("trabalho livre de todos por 60 s: as contas fecham e todos veem o mesmo", function()
		local deadline = workspace:GetServerTimeNow() + 60
		local done, missed = 0, 0
		for _, result in ask(Players:GetPlayers(), "work", function()
			return deadline
		end, 200) do
			done += result.Done
			missed += result.Missed
		end
		checkBooks()
		checkSync()
		local work, own = TaskService.GetTeamSummary().Work, {}
		for _, player in Players:GetPlayers() do
			for kind, amount in TaskService.GetSummary(player).Work do
				own[kind] = (own[kind] or 0) + amount
			end
		end
		for kind, amount in work do
			assert(own[kind] == amount, `{kind}: equipe {amount}, soma dos jogadores {own[kind]}`)
		end
		log(`{done} serviços feitos e {missed} perdidos para um colega; {work.Restock or 0} repostos, {work.Serve or 0} atendidos`)
	end)

	test("quem sai devolve as caixas, e a meta da equipe diminui", function()
		local leaver = Players:GetPlayers()[EXPECTED]
		local crate = findProduct("StockCrate", "PetFood")
		ask({ leaver }, "approach", function()
			return crate
		end)
		ask({ leaver }, "trigger", function()
			return { Target = crate, At = 0 }
		end)
		assert(waitUntil(function()
			return leaver:GetAttribute("CarriedBoxes") ~= nil
		end, 10), "não pegou a caixa")
		local goal = session.TeamTasks.RestockTeam:GetAttribute("Goal")
		leaver:Kick("fim do teste")
		assert(waitUntil(function()
			return #Players:GetPlayers() == EXPECTED - 1
		end, 10), "não saiu")
		task.wait(1)
		checkBooks()
		assert(session.TeamTasks.RestockTeam:GetAttribute("Goal") == goal - 20, "a meta não diminuiu")
		checkSync()
	end)

	test("no fim da noite cada um recebe o seu e vê os resultados", function()
		local before = {}
		for _, player in Players:GetPlayers() do
			before[player] = player:GetAttribute("Money")
		end
		assert(waitUntil(function()
			return session:GetAttribute("Phase") == "Results"
		end, 260), "a noite não acabou")
		task.wait(1)
		for player, seen in ask(Players:GetPlayers(), "snapshot") do
			assert(player:GetAttribute("Money") > before[player], `{player.Name} não recebeu`)
			assert(seen.Results, `{player.Name} não viu os resultados`)
		end
	end)

	log(`clientes parados no caminho: {stalls} vezes em {movingSamples} amostras {table.concat(stallSpots, " ")}`)
end

local ok, err = pcall(run)
if not ok then
	failed += 1
	log(`FALHA geral: {err}`)
end
log(`fim: {passed} passaram, {failed} falharam`)
pcall(StudioTestService.EndTest, StudioTestService, "\n[TESTE] " .. table.concat(report, "\n[TESTE] "))
