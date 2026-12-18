-- Testes dos módulos puros. Uso: lune run tests/unit
-- O task não existe como global no Lune, e o Signal depende dele.
local task = require("@lune/task")
local process = require("@lune/process")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local MODULES = "src/shared/Modules/"

local function load(name)
	local source = fs.readFile(MODULES .. name .. ".luau")
	return luau.load(source, { debugName = name, environment = { task = task }, injectGlobals = true })()
end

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

print(`\n{total - failures}/{total} testes passaram`)
process.exit(if failures == 0 then 0 else 1)
