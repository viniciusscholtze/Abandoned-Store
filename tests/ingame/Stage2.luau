-- Etapa 2: produtos, reposição, clientes e caixa.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local Harness = require(script.Parent.Harness)

local player, playerGui, character = Harness.player, Harness.playerGui, Harness.character
local report, test, waitUntil = Harness.report, Harness.test, Harness.waitUntil
local approach, trigger = Harness.approach, Harness.trigger

local session = ReplicatedStorage.SessionState

local function find(tag, productId)
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:GetAttribute("ProductId") == productId then
			return instance
		end
	end
	error(`{tag} de {productId} não encontrado`)
end

local function quantity(instance)
	return instance:GetAttribute("Quantity")
end

local function expect(condition, message, timeout)
	assert(waitUntil(condition, timeout or 3), message)
end

local function expectNotice(key, values)
	local text = Text.get(key, values)
	local label = playerGui.InteractionUI.Notification
	expect(function()
		return label.Text == text
	end, `aviso "{text}" não apareceu; está "{label.Text}"`)
end

local function isCarrying(expected)
	return function()
		return player:GetAttribute("CarriedBoxes") == expected
	end
end

local function countPileBoxes()
	local pile = workspace.CarriedBoxes:FindFirstChild("CarriedPile")
	return if pile then #pile:GetChildren() else 0
end

local function findReturnPoint()
	for _, instance in CollectionService:GetTagged(Tags.Interactable) do
		if instance:GetAttribute("InteractionType") == "ReturnPoint" then
			return instance
		end
	end
	error("ponto de devolução não encontrado")
end

-- Produto com espaço para uma caixa inteira, para o resultado não depender dos clientes.
local function testRestock(productId)
	local product = Products[productId]
	local crate, shelf = find(Tags.StockCrate, productId), find(Tags.ProductShelf, productId)

	local storage = quantity(crate)
	trigger(approach(crate))
	expect(isCarrying(`{productId}:{product.BoxSize}`), "não pegou a caixa")
	assert(quantity(crate) == storage - product.BoxSize, "o depósito não diminuiu")
	assert(playerGui.MainHUD.Carried.Visible, "indicador de carga não apareceu")
	assert(countPileBoxes() == 1, "a caixa não aparece nas mãos")

	local before = quantity(shelf)
	trigger(approach(shelf))
	expect(isCarrying(nil), "continuou com a caixa")
	-- Um cliente pode ter levado até 2 unidades neste intervalo.
	local gained = quantity(shelf) - before
	assert(gained <= product.BoxSize and gained >= product.BoxSize - 2, `a prateleira ganhou {gained}`)
	assert(countPileBoxes() == 0, "a caixa continuou nas mãos")
end

return function()
		local id, count = carried()
		return id == productId and count == amount
	end
end

-- Produto com espaço para uma caixa inteira, para o resultado não depender dos clientes.
local function testRestock(productId)
	local product = Products[productId]
	local crate, shelf = find(Tags.StockCrate, productId), find(Tags.ProductShelf, productId)

	local storage = quantity(crate)
	trigger(approach(crate))
	expect(isCarrying(productId, product.BoxSize), "não pegou a caixa")
	assert(quantity(crate) == storage - product.BoxSize, "o depósito não diminuiu")
	assert(playerGui.MainHUD.Carried.Visible, "indicador de carga não apareceu")
	assert(#workspace.CarriedBoxes:GetChildren() == 1, "a caixa não aparece nas mãos")

	local before = quantity(shelf)
	trigger(approach(shelf))
	expect(function()
		return carried() == nil
	end, "continuou com a caixa")
	-- Um cliente pode ter levado até 2 unidades neste intervalo.
	local gained = quantity(shelf) - before
	assert(gained <= product.BoxSize and gained >= product.BoxSize - 2, `a prateleira ganhou {gained}`)
	assert(#workspace.CarriedBoxes:GetChildren() == 0, "a caixa continuou nas mãos")
end

return function()
	character:PivotTo(CFrame.new(5, 3.2, -45))
	task.wait(2)

	test("15 prateleiras, 15 pilhas e 3 caixas chegaram com estoque", function()
		for tag, expected in { [Tags.ProductShelf] = 15, [Tags.StockCrate] = 15, [Tags.Checkout] = 3 } do
			local count = #CollectionService:GetTagged(tag)
			assert(count == expected, `{tag}: {count}`)
		end
		for productId in Products do
			assert(quantity(find(Tags.ProductShelf, productId)), `{productId} sem Quantity`)
		end
	end)

	test("a prateleira mostra itens na proporção do estoque", function()
		assert(#workspace.ShelfItems:GetChildren() > 100, `{#workspace.ShelfItems:GetChildren()} itens`)
	end)

	test("sem caixa, a prateleira avisa o que buscar", function()
		trigger(approach(find(Tags.ProductShelf, "Cereal")))
		expectNotice("notify.needBox", { product = Products.Cereal.Name })
	end)

	for _, productId in { "Cereal", "Milk", "PetFood" } do
		test(`reposição completa de {productId}`, function()
			testRestock(productId)
		end)
	end

	test("três caixas de produtos diferentes, e a quarta é recusada", function()
		local detergent, shampoo = find(Tags.StockCrate, "Detergent"), find(Tags.StockCrate, "Shampoo")
		local storage = { quantity(detergent), quantity(shampoo) }
		local prompt = approach(detergent)
		trigger(prompt)
		expect(isCarrying("Detergent:12"), "não pegou a 1ª caixa")
		task.wait(0.3)
		trigger(prompt)
		expect(isCarrying("Detergent:12,Detergent:12"), "não pegou a 2ª caixa")
		prompt = approach(shampoo)
		trigger(prompt)
		expect(isCarrying("Detergent:12,Detergent:12,Shampoo:12"), "não pegou a 3ª caixa")
		assert(countPileBoxes() == 3, `{countPileBoxes()} caixas nas mãos`)
		task.wait(0.3)
		trigger(prompt)
		expectNotice("notify.handsFull", { count = 3 })
		assert(quantity(shampoo) == storage[2] - 12, "a 4ª caixa saiu do depósito")

		trigger(approach(find(Tags.ProductShelf, "Bread")))
		expectNotice("notify.wrongShelf", { product = Products.Bread.Name })
		trigger(approach(find(Tags.ProductShelf, "Shampoo")))
		expect(isCarrying("Detergent:12,Detergent:12"), "a prateleira levou as caixas erradas")
		trigger(approach(findReturnPoint()))
		expect(isCarrying(nil), "não devolveu")
		expect(function()
			return quantity(detergent) == storage[1]
		end, "a devolução não bateu")
		trigger(approach(findReturnPoint()))
		expectNotice("notify.nothingToReturn")
	end)

	test("prateleira cheia recusa e o resto fica na mão", function()
		local product = Products.LaundrySoap
		local crate, shelf = find(Tags.StockCrate, "LaundrySoap"), find(Tags.ProductShelf, "LaundrySoap")
		local prompt = approach(crate)
		for _ = 1, 3 do
			trigger(prompt)
			task.wait(0.4)
		end
		trigger(approach(shelf))
		expect(function()
			return quantity(shelf) >= product.ShelfCapacity - 2
		end, `não encheu: {quantity(shelf)}`)
		assert(quantity(shelf) <= product.ShelfCapacity, `passou da capacidade: {quantity(shelf)}`)
		assert(player:GetAttribute("CarriedBoxes"), "o resto sumiu das mãos")
		trigger(approach(findReturnPoint()))
		expect(isCarrying(nil), "não devolveu o resto")
	end)

	local checkout = nil
	test("um cliente entra, escolhe e chega ao caixa", function()
		expect(function()
			return workspace:FindFirstChild("Customers") ~= nil and #workspace.Customers:GetChildren() > 0
		end, "nenhum cliente apareceu", 40)
		expect(function()
			for _, model in CollectionService:GetTagged(Tags.Checkout) do
				if model:GetAttribute("Items") then
					checkout = model
					return true
				end
			end
			return false
		end, "nenhum cliente chegou ao caixa", 120)
	end)

	test("registrar e cobrar soma o valor certo ao caixa da equipe", function()
		assert(checkout, "sem cliente no caixa")
		local units = checkout:GetAttribute("Items"):split(",")
		local total = 0
		for _, productId in units do
			total += Products[productId].Price
		end
		local before = session:GetAttribute("TeamMoney")
		local prompt = approach(checkout)
		for scanned = 1, #units do
			trigger(prompt)
			expect(function()
				return checkout:GetAttribute("Scanned") == scanned
			end, `item {scanned} não foi registrado`)
			task.wait(0.25)
		end
		assert(checkout:GetAttribute("Subtotal") == total, `subtotal {checkout:GetAttribute("Subtotal")} de {total}`)
		assert(session:GetAttribute("TeamMoney") == before, "recebeu antes da cobrança")
		trigger(prompt)
		expect(function()
			return session:GetAttribute("TeamMoney") == before + total
		end, `o caixa da equipe não recebeu {total}`)
		print(`[TESTE] venda de {#units} itens por {total}`)
	end)

	test("o cliente atendido vai embora e a loja continua recebendo", function()
		expect(function()
			for _, model in workspace.Customers:GetChildren() do
				if model:GetAttribute("State") == "Leaving" then
					return true
				end
			end
			return false
		end, "ninguém saiu", 15)
	end)

	character:PivotTo(CFrame.new(-36, 3.2, -12))
	for _ = 1, 60 do
		Harness.camera.CFrame = CFrame.lookAt(Harness.camera.CFrame.Position, Vector3.new(0, 4, -60))
		task.wait()
	end
	local frames, started, slowest = 0, os.clock(), 0
	while os.clock() - started < 10 do
		slowest = math.max(slowest, RunService.RenderStepped:Wait())
		Harness.camera.CFrame = CFrame.lookAt(Harness.camera.CFrame.Position, Vector3.new(0, 4, -60))
		frames += 1
	end
	print(
		string.format(
			"[TESTE] desempenho com %d clientes: %.0f FPS em média, pior quadro %.1f ms",
			#workspace.Customers:GetChildren(),
			frames / (os.clock() - started),
			slowest * 1000
		)
	)
	report("os clientes ficaram dentro do limite", #workspace.Customers:GetChildren() <= 8)
end
