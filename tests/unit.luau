-- Testes dos módulos puros. Uso: lune run tests/unit
-- O task não existe como global no Lune, e o Signal depende dele.
local task = require("@lune/task")
local process = require("@lune/process")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local function load(name, folder)
	local source = fs.readFile((folder or "src/shared/Modules/") .. name .. ".luau")
	return luau.load(source, { debugName = name, environment = { task = task }, injectGlobals = true })()
end

local CheckoutOrder = load("CheckoutOrder", "src/server/Data/")
local CarriedBoxes = load("CarriedBoxes")
local StockLedger = load("StockLedger", "src/server/Data/")
local Products = load("Products", "src/shared/Configs/")
local Format = load("Format")
local InteractionRules = load("InteractionRules")
local Lifecycle = load("Lifecycle")
local RateLimiter = load("RateLimiter")
local Signal = load("Signal")
local Stamina = load("Stamina")

local failures, total = 0, 0

local function test(name, body)
	total += 1
	local ok, err = pcall(body)
	if not ok then
		failures += 1
	end
	print(if ok then `ok    {name}` else `FALHA {name}\n      {err}`)
end

local function equal(actual, expected)
	if actual ~= expected then
		error(`esperado {expected}, obtido {actual}`, 2)
	end
end

test("Format.clock formata e passa da meia-noite", function()
	equal(Format.clock(22 * 60), "22:00")
	equal(Format.clock(24 * 60 + 5), "00:05")
	equal(Format.clock(90.9), "01:30")
end)

test("Format.money agrupa milhares", function()
	equal(Format.money(0), "$0")
	equal(Format.money(999), "$999")
	equal(Format.money(1000), "$1.000")
	equal(Format.money(1234567), "$1.234.567")
	equal(Format.money(-123456), "-$123.456")
end)

test("Format.template substitui valores e preserva chaves desconhecidas", function()
	equal(Format.template("NOITE {night}", { night = 2 }), "NOITE 2")
	equal(Format.template("{a} {b}", { a = 1 }), "1 {b}")
	equal(Format.template("sem variáveis"), "sem variáveis")
end)

test("RateLimiter respeita o intervalo por chave", function()
	local now = 0
	local limiter = RateLimiter.new(1, function()
		return now
	end)
	equal(limiter:Allow("a"), true)
	equal(limiter:Allow("a"), false)
	equal(limiter:Allow("b"), true)
	now = 1
	equal(limiter:Allow("a"), true)
	limiter:Clear("a")
	equal(limiter:Allow("a"), true)
end)

test("InteractionRules recusa morto, desativado, distante e NaN", function()
	local function check(overrides)
		local request = { IsAlive = true, IsEnabled = true, Distance = 5, MaxDistance = 8, Tolerance = 4 }
		for key, value in overrides do
			request[key] = value
		end
		return InteractionRules.getRejection(request)
	end
	equal(check({}), nil)
	equal(check({ Distance = 12 }), nil)
	equal(check({ Distance = 12.1 }), "TooFar")
	equal(check({ Distance = 0 / 0 }), "TooFar")
	equal(check({ IsAlive = false }), "NotAlive")
	equal(check({ IsEnabled = false }), "Disabled")
end)

local STAMINA = { DrainPerSecond = 0.5, RegenPerSecond = 0.25, RegenDelay = 1, RecoverThreshold = 0.3 }

test("Stamina esgota, bloqueia a corrida e libera após recuperar", function()
	local stamina = Stamina.new(STAMINA)
	equal(stamina:Step(1, true), true)
	equal(stamina.Value, 0.5)
	equal(stamina:Step(1, true), true)
	equal(stamina.IsExhausted, true)
	equal(stamina:Step(0.5, true), false)
	equal(stamina.Value, 0) -- ainda no atraso de recuperação
	equal(stamina:Step(1, true), false)
	equal(stamina.Value, 0.25)
	equal(stamina.IsExhausted, true)
	stamina:Step(1, false)
	equal(stamina.IsExhausted, false)
	equal(stamina:Step(0.1, true), true)
end)

test("Stamina nunca sai de 0 a 1", function()
	local stamina = Stamina.new(STAMINA)
	stamina:Step(100, true)
	equal(stamina.Value, 0)
	stamina:Step(100, false)
	equal(stamina.Value, 1)
end)

test("Signal dispara, desconecta e aceita desconexão durante o disparo", function()
	local signal = Signal.new()
	local count = 0
	local disconnect
	disconnect = signal:Connect(function(amount)
		count += amount
		disconnect()
	end)
	signal:Connect(function(amount)
		count += amount
	end)
	signal:Fire(2)
	equal(count, 4)
	signal:Fire(2)
	equal(count, 6)
end)

test("Lifecycle roda todos os Init antes dos Start e propaga erro de Init", function()
	local log = {}
	local function module(name)
		return {
			Name = name,
			Module = {
				Init = function()
					table.insert(log, `init {name}`)
				end,
				Start = function()
					table.insert(log, `start {name}`)
				end,
			},
		}
	end
	Lifecycle.run({ module("A"), module("B") })
	equal(table.concat(log, ", "), "init A, init B, start A, start B")

	local ok, err = pcall(Lifecycle.run, {
		{
			Name = "Quebrado",
			Module = {
				Init = function()
					error("x")
				end,
			},
		},
	})
	equal(ok, false)
	equal(string.find(tostring(err), "Quebrado", 1, true) ~= nil, true)
end)

local function newLedger()
	return StockLedger.new({ Milk = { InitialStorage = 20, InitialShelf = 4, ShelfCapacity = 10 } })
end

test("StockLedger leva do depósito à venda e devolve o que moveu", function()
	local ledger = newLedger()
	local milk = ledger:Get("Milk")
	equal(ledger:TakeFromStorage("Milk", 12), 12)
	equal(ledger:PlaceOnShelf("Milk", 12), 6) -- só cabem 6
	equal(milk.InTransit, 6)
	equal(ledger:ReturnToStorage("Milk", 6), 6)
	equal(ledger:Reserve("Milk", 2), 2)
	equal(ledger:Sell("Milk", 2), 2)
	equal(milk.Storage, 14)
	equal(milk.Shelf, 8)
	equal(milk.Sold, 2)
end)

test("StockLedger limita ao que existe e conta o que faltou", function()
	local ledger = newLedger()
	equal(ledger:TakeFromStorage("Milk", 50), 20)
	equal(ledger:TakeFromStorage("Milk", 1), 0)
	equal(ledger:Reserve("Milk", 6), 4)
	equal(ledger:Get("Milk").Missing, 2)
	equal(ledger:Sell("Milk", 9), 4)
end)

test("StockLedger manda a desistência para o depósito se a prateleira encheu", function()
	local ledger = newLedger()
	ledger:Reserve("Milk", 4)
	ledger:TakeFromStorage("Milk", 8)
	ledger:PlaceOnShelf("Milk", 8)
	ledger:Release("Milk", 4)
	equal(ledger:Get("Milk").Shelf, 10)
	equal(ledger:Get("Milk").Storage, 14)
	equal(ledger:Get("Milk").Reserved, 0)
end)

test("StockLedger recusa quantidade negativa, fracionada e produto inexistente", function()
	local ledger = newLedger()
	equal(pcall(ledger.TakeFromStorage, ledger, "Milk", -1), false)
	equal(pcall(ledger.TakeFromStorage, ledger, "Milk", 1.5), false)
	equal(pcall(ledger.TakeFromStorage, ledger, "Nada", 1), false)
end)

test("StockLedger nunca cria nem perde unidades em 5000 operações aleatórias", function()
	local ledger = newLedger()
	local milk = ledger:Get("Milk")
	local operations =
		{ "TakeFromStorage", "ReturnToStorage", "PlaceOnShelf", "Reserve", "Release", "Sell" }
	for _ = 1, 5000 do
		ledger[operations[math.random(#operations)]](ledger, "Milk", math.random(0, 5))
		equal(milk.Storage + milk.InTransit + milk.Shelf + milk.Reserved + milk.Sold, 24)
		assert(milk.Shelf <= milk.ShelfCapacity, "prateleira acima da capacidade")
		for _, value in milk do
			assert(value >= 0, "quantidade negativa")
		end
	end
end)

test("CarriedBoxes codifica, soma por produto e esvazia as caixas mais novas primeiro", function()
	local boxes = CarriedBoxes.decode("Milk:12,Bread:5,Milk:12")
	equal(#boxes, 3)
	equal(CarriedBoxes.count(boxes, "Milk"), 24)
	CarriedBoxes.remove(boxes, "Milk", 15)
	equal(CarriedBoxes.encode(boxes), "Milk:9,Bread:5")
	CarriedBoxes.remove(boxes, "Milk", 9)
	equal(CarriedBoxes.encode(boxes), "Bread:5")
	equal(pcall(CarriedBoxes.remove, boxes, "Bread", 6), false)
	equal(#CarriedBoxes.decode(nil), 0)
end)

test("CheckoutOrder registra um a um e soma o total", function()
	local order = CheckoutOrder.new({ Milk = 2, Bread = 1 }, { Milk = 5, Bread = 4 })
	equal(#order.Units, 3)
	equal(order:Scan(), true)
	equal(order.Subtotal, 4)
	equal(order:IsFullyScanned(), false)
	order:Scan()
	order:Scan()
	equal(order:IsFullyScanned(), true)
	equal(order.Subtotal, 14)
	equal(order:Scan(), false)
	equal(order.Subtotal, 14)
	equal(pcall(CheckoutOrder.new, {}, {}), false)
end)

test("o catálogo tem de 10 a 15 produtos coerentes", function()
	local count = 0
	for id, product in Products do
		count += 1
		assert(product.Price > 0 and product.Price % 1 == 0, `{id}: preço`)
		assert(product.InitialShelf <= product.ShelfCapacity, `{id}: prateleira inicial`)
		assert(product.BoxSize <= product.ShelfCapacity, `{id}: a caixa não cabe na prateleira`)
		assert(product.Visual.Height <= 1.45, `{id}: alto demais para a prateleira`)
	end
	assert(count >= 10 and count <= 15, `{count} produtos`)
end)

print(`\n{total - failures}/{total} testes passaram`)
process.exit(if failures == 0 then 0 else 1)
