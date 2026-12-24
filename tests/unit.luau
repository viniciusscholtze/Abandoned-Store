-- Testes dos módulos puros. Uso: lune run tests/unit
-- O task não existe como global no Lune, e o Signal depende dele.
local task = require("@lune/task")
local process = require("@lune/process")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local Enum = require("@lune/roblox").Enum

local function load(name, folder)
	local source = fs.readFile((folder or "src/shared/Modules/") .. name .. ".luau")
	return luau.load(source, { debugName = name, environment = { task = task, Enum = Enum }, injectGlobals = true })()
end

local CheckoutOrder = load("CheckoutOrder", "src/server/Data/")
local CarriedBoxes = load("CarriedBoxes")
local HorrorModel = load("HorrorModel", "src/server/Data/")
local HunterBrain = load("HunterBrain", "src/server/Data/")
local HuntConfig = load("HuntConfig", "src/shared/Configs/")
local MovementConfig = load("MovementConfig", "src/shared/Configs/")
local CarPath = load("CarPath")
local HorrorConfig = load("HorrorConfig", "src/shared/Configs/")
local ImpostorConfig = load("ImpostorConfig", "src/shared/Configs/")
local ImpostorPlan = load("ImpostorPlan", "src/server/Data/")
local OmenConfig = load("OmenConfig", "src/shared/Configs/")
local HorrorEvents = load("HorrorEvents", "src/shared/Configs/")
local Sounds = load("Sounds", "src/shared/Configs/")
local NightClock = load("NightClock", "src/server/Data/")
local RewardCalculator = load("RewardCalculator", "src/server/Data/")
local TaskBoard = load("TaskBoard", "src/server/Data/")
local EconomyConfig = load("EconomyConfig", "src/shared/Configs/")
local NightConfig = load("NightConfig", "src/shared/Configs/")
local Tasks = load("Tasks", "src/shared/Configs/")
local Upgrades = load("Upgrades", "src/shared/Configs/")
local UpgradeRules = load("UpgradeRules")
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

test("Format.countdown mostra minutos e segundos", function()
	equal(Format.countdown(0), "0:00")
	equal(Format.countdown(95), "1:35")
	equal(Format.countdown(360), "6:00")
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
		local request = { IsAlive = true, IsEnabled = true, Distance = 5, MaxDistance = 8, Tolerance = 4, HoldDuration = 0, HeldFor = 0, HoldTolerance = 0.3 }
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
	equal(check({ HoldDuration = 1.6, HeldFor = 1.4 }), nil)
	equal(check({ HoldDuration = 1.6, HeldFor = 0.1 }), "HoldTooShort")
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

test("Stamina gasta menos com a melhoria de fôlego", function()
	local stamina = Stamina.new(STAMINA)
	stamina:Step(1, true, 0.6)
	equal(stamina.Value, 0.7)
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

test("StockLedger enche a prateleira com mercadoria nova, sem tirar do depósito", function()
	local ledger = newLedger()
	local entry = ledger:Get("Milk")
	assert(ledger:FillShelf("Milk") == 6 and entry.Shelf == 10)
	assert(entry.Storage == 20 and entry.Received == 6)
	assert(ledger:FillShelf("Milk") == 0)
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
		{ "TakeFromStorage", "ReturnToStorage", "PlaceOnShelf", "Reserve", "Release", "Sell", "Discard", "Receive" }
	for _ = 1, 5000 do
		ledger[operations[math.random(#operations)]](ledger, "Milk", math.random(0, 5))
		local total = milk.Storage + milk.InTransit + milk.Shelf + milk.Reserved + milk.Sold + milk.Discarded
		equal(total, 24 + milk.Received)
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

test("o catálogo tem de 10 a 20 produtos coerentes", function()
	local count = 0
	for id, product in Products do
		count += 1
		assert(product.Price > 0 and product.Price % 1 == 0, `{id}: preço`)
		assert(product.InitialShelf <= product.ShelfCapacity, `{id}: prateleira inicial`)
		assert(product.BoxSize <= product.ShelfCapacity, `{id}: a caixa não cabe na prateleira`)
		assert(product.Visual.Height <= 1.45, `{id}: alto demais para a prateleira`)
	end
	assert(count >= 10 and count <= 20, `{count} produtos`)
end)

test("NightClock divide a noite em fases e leva o relógio de 22:00 a 06:00", function()
	equal(NightClock.getDuration(NightConfig), 420)
	local function at(elapsed, phase, remaining)
		local id, left = NightClock.getPhase(NightConfig, elapsed)
		equal(id, phase)
		equal(left, remaining)
	end
	at(0, "Preparation", 60)
	at(59, "Preparation", 1)
	at(60, "Shift", 270)
	at(330, "Closing", 90)
	at(420, nil, 0)
	equal(Format.clock(NightClock.getClockMinutes(NightConfig, 0)), "22:00")
	equal(Format.clock(NightClock.getClockMinutes(NightConfig, 210)), "02:00")
	equal(Format.clock(NightClock.getClockMinutes(NightConfig, 9999)), "06:00")
end)

test("TaskBoard soma, para na meta e deixa um estado voltar atrás", function()
	local board = TaskBoard.new({
		{ Id = "A", Work = "Restock", Goal = 10, GoalPerPlayer = 5, Reward = 30 },
		{ Id = "B", Work = "Tidy", Goal = 1, Reward = 20 },
		{ Id = "C", Work = "AllTeamTasks", Goal = 2, Reward = 40 },
	}, 2)
	equal(board.Tasks[1].Goal, 20)
	board:Add("Restock", 12)
	equal(board.Tasks[1].Progress, 12)
	equal(board:GetCompleted(), 0)
	board:Add("Restock", 12)
	equal(board.Tasks[1].Progress, 20)
	board:Set("Tidy", 1)
	equal(board:GetCompleted("AllTeamTasks"), 2)
	board:Set("AllTeamTasks", 2)
	equal(select(2, board:GetCompleted()), 90)
	board:Set("Tidy", 0)
	equal(board.Tasks[2].Progress, 0)
	equal(board:GetCompleted("AllTeamTasks"), 1)
end)

test("TaskBoard diminui a meta quando alguém sai e só aumenta se permitido", function()
	local board = TaskBoard.new({ { Id = "A", Work = "Restock", Goal = 30, GoalPerPlayer = 20, Reward = 30 } }, 3)
	equal(board.Tasks[1].Goal, 90)
	board:Add("Restock", 80)
	board:Resize(5, false)
	equal(board.Tasks[1].Goal, 90)
	equal(board:GetCompleted(), 0)
	board:Resize(2, false)
	equal(board.Tasks[1].Goal, 70)
	equal(board.Tasks[1].Progress, 70)
	equal(board:GetCompleted(), 1)
	board:Resize(4, true)
	equal(board.Tasks[1].Goal, 110)
	equal(board.Tasks[1].Progress, 70)
end)

test("a meta de concluir tudo é igual ao número de tarefas da equipe", function()
	local team, individual, ids = 0, 0, {}
	for _, definition in Tasks.Definitions do
		assert(not ids[definition.Id], `{definition.Id} repetida`)
		ids[definition.Id] = true
		assert(definition.Name ~= "" and definition.Description ~= "" and definition.Reward > 0, definition.Id)
		if definition.Type == "Individual" then
			individual += 1
		elseif definition.Work ~= "AllTeamTasks" then
			team += 1
		end
	end
	equal(ids.AllTeam, true)
	for _, definition in Tasks.Definitions do
		if definition.Work == "AllTeamTasks" then
			equal(definition.Goal, team)
		end
	end
	assert(individual >= Tasks.IndividualPerNight, "faltam tarefas individuais")
end)

local function reward(overrides)
	local input = {
		Actions = 10,
		Work = { Restock = 40, Serve = 5 },
		IndividualReward = 55,
		TeamReward = 90,
		HasSurvived = true,
		Multiplier = 1,
	}
	for key, value in overrides do
		input[key] = value
	end
	return RewardCalculator.calculate(EconomyConfig, input)
end

test("RewardCalculator soma participação, tarefas, sobrevivência e desempenho", function()
	local result = reward({})
	equal(result.Performance, 25) -- 40 * 0,25 + 5 * 3
	equal(result.Total, 30 + 55 + 90 + 20 + 25)
	equal(reward({ HasSurvived = false }).Total, 200)
	equal(reward({}).Loss, 0)
	equal(reward({ Work = { Serve = 999 } }).Performance, EconomyConfig.MaxPerformance)
	equal(reward({ Multiplier = 1.1 }).Bonus, 22)
	equal(reward({ Multiplier = 1.1 }).Total, 242)
end)

test("RewardCalculator não paga participação nem bônus da equipe a quem ficou parado", function()
	local result = reward({ Actions = EconomyConfig.MinActions - 1, IndividualReward = 0 })
	equal(result.IsActive, false)
	equal(result.Total, 0)
end)

test("cada melhoria tem um preço por nível e efeito crescente", function()
	for id, upgrade in Upgrades do
		equal(#upgrade.Prices, #upgrade.Values)
		equal(UpgradeRules.getValue(upgrade, 0), upgrade.Base)
		equal(UpgradeRules.getValue(upgrade, 99), upgrade.Values[#upgrade.Values])
		equal(UpgradeRules.getNextPrice(upgrade, #upgrade.Values), nil)
		for level, price in upgrade.Prices do
			assert(price > (upgrade.Prices[level - 1] or 0), `{id}: preço do nível {level}`)
			assert(upgrade.Values[level] ~= (upgrade.Values[level - 1] or upgrade.Base), `{id}: nível {level} sem efeito`)
		end
	end
end)

test("os testes que rodam no Studio não têm erro de sintaxe", function()
	for _, name in fs.readDir("tests/ingame") do
		luau.compile(fs.readFile(`tests/ingame/{name}`))
	end
end)

test("cada produto tem forma detalhada que cabe na prateleira", function()
	local shapes = load("ProductShapes", "src/shared/Configs/")
	for id, product in Products do
		local pieces = assert(shapes[id], `{id} sem forma`)
		assert(#pieces >= 4, `{id}: só {#pieces} peças`)
		for _, piece in pieces do
			assert(#piece.Color == 6 and #piece.Size == 3 and #piece.At == 3, `{id}: peça malformada`)
			local isTurned = piece.Turn ~= nil and (piece.Turn[1] ~= 0 or piece.Turn[3] ~= 0)
			local height = if isTurned then math.max(piece.Size[1], piece.Size[3]) else piece.Size[2]
			assert(piece.At[2] + height / 2 <= 1.56, `{id}: alto demais`)
			local width = if isTurned and piece.Turn[3] ~= 0 then piece.Size[2] else piece.Size[1]
			assert(math.abs(piece.At[1]) + width / 2 <= product.Visual.Width / 2 + 0.16, `{id}: largo demais`)
		end
	end
end)

test("as cores das caixas são bem diferentes entre si", function()
	local function channels(hex)
		return { tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16) }
	end
	for id, product in Products do
		assert(#product.BoxColor == 6, `{id}: cor inválida`)
		for other, rival in Products do
			if id < other then
				local a, b, distance = channels(product.BoxColor), channels(rival.BoxColor), 0
				for index = 1, 3 do
					distance += (a[index] - b[index]) ^ 2
				end
				assert(math.sqrt(distance) > 55, `{id} e {other} têm caixas parecidas`)
			end
		end
	end
end)

local Documents = load("Documents", "src/shared/Configs/")
local Equipment = load("Equipment", "src/shared/Configs/")
local PlayerProfile = load("PlayerProfile", "src/server/Data/")
local Journal = load("Journal")
local Unlocks = load("Unlocks")
local Story = load("Story", "src/shared/Configs/")
local NightPlan = load("NightPlan")
local RulesConfig = load("RulesConfig", "src/shared/Configs/")
local CorridorConfig = load("CorridorConfig", "src/shared/Configs/")

test("cada noite da história tem capítulo, título e uma ameaça só", function()
	for night = 1, 60 do
		local plan = NightPlan.get(Story, night)
		assert(Story.Chapters[plan.Chapter] and #plan.Title > 0, `noite {night}: capítulo ou título`)
		assert(not (plan.Rule and plan.Corridor), `noite {night}: regra e corredor juntos`)
		local reminder = NightPlan.getReminder(plan)
		assert(reminder == nil or Story.Rules[reminder], `noite {night}: aviso {reminder} sem texto`)
		assert(plan.Rule == nil or RulesConfig[plan.Rule], `noite {night}: regra {plan.Rule} sem valores`)
	end
	equal(NightPlan.get(Story, 1).Rule, nil)
	equal(NightPlan.get(Story, 3).Rule, "Faceless")
	equal(NightPlan.get(Story, Story.LastNight).Corridor, "Switch")
	equal(NightPlan.get(Story, 8).Title, Story.Later[1].Title)
	equal(NightPlan.get(Story, 8 + #Story.Later).Title, Story.Later[1].Title)
end)

test("andar não quebra o silêncio, e correr sim", function()
	local speeds = Upgrades.Speed.Values
	assert(MovementConfig.WalkSpeed * speeds[#speeds] < RulesConfig.Silence.Speed, "andar com a melhoria conta como correr")
	assert(MovementConfig.SprintSpeed > RulesConfig.Silence.Speed, "correr não conta")
end)

test("da Fila se escapa correndo, e não andando", function()
	local length = CorridorConfig.SegmentLength * CorridorConfig.Segments
	-- Do balcão até alcançar a porta; ela sai 3 studs atrás, depois da espera.
	local function arrives(speed)
		local distance = length - 8 - 8
		local lead = CorridorConfig.ChaseDelay * speed + 4
		local closing = CorridorConfig.ChaseSpeed - speed
		return closing <= 0 or (lead - CorridorConfig.CatchDistance) / closing > (distance - CorridorConfig.ChaseDelay * speed) / speed
	end
	assert(not arrives(MovementConfig.WalkSpeed), "dá para escapar andando")
	assert(arrives(MovementConfig.SprintSpeed), "nem correndo dá")
end)

test("Journal guarda os documentos sem repetir e só mostra os números achados", function()
	equal(Journal.encode(Journal.decode("B,A,B")), "A,B")
	equal(Journal.count("A,B"), 2)
	equal(Journal.count(nil), 0)
	equal(Journal.describeCode({ [1] = 4, [3] = 7 }), "4 _ 7 _")
	for _ = 1, 200 do
		local code, seen = Journal.createCode(math.random), {}
		equal(#code, Journal.CODE_LENGTH)
		for _, digit in code do
			assert(digit >= 0 and digit <= 9 and not seen[digit], "número repetido ou inválido")
			seen[digit] = true
		end
	end
end)

test("Unlocks diz o que falta, e nada quando não há exigência", function()
	equal(Unlocks.getMissing({}, 0, 0), nil)
	equal(Unlocks.getMissing({ UnlockNight = 2 }, 1, 99), "unlock.night")
	equal(Unlocks.getMissing({ UnlockNight = 2 }, 2, 0), nil)
	equal(Unlocks.getMissing({ UnlockClues = 4 }, 9, 3), "unlock.clues")
	for id, item in Equipment.Items do
		assert(item.Price > 0 and (item.UnlockClues or 0) < 11, `{id}: impossível de liberar`)
	end
end)

local catalog = { Personal = { Speed = 2 }, Team = { Scanner = 1 }, Equipment = Equipment.Items, Documents = Documents, Endings = Story.Endings }

test("PlayerProfile aproveita o que é válido e descarta o resto", function()
	for _, garbage in { false, 7, "x", {}, { Money = "muito", Store = 3, Clues = 1, Upgrades = "a", Equipment = 2 } } do
		local profile = PlayerProfile.sanitize(garbage, catalog)
		equal(profile.Money, 0)
		equal(profile.Store.Night, 1)
	end
	local profile = PlayerProfile.sanitize({
		Money = 120.9,
		BestNight = 0 / 0,
		Clues = "ManagerMemo,Apagado,ManagerMemo,EntranceNotice",
		Endings = "Open,Inventado",
		Upgrades = { Speed = 9, Antiga = 1 },
		Equipment = { Flashlight = true, Espingarda = true },
		Store = { Night = 4, TeamMoney = -5, Upgrades = { Scanner = 1 } },
	}, catalog)
	equal(profile.Money, 120)
	equal(profile.BestNight, 0)
	equal(profile.Clues, "EntranceNotice,ManagerMemo")
	equal(profile.Endings, "Open")
	equal(profile.Upgrades.Speed, 2)
	equal(profile.Upgrades.Antiga, nil)
	equal(profile.Equipment.Flashlight, true)
	equal(profile.Equipment.Espingarda, nil)
	equal(profile.Store.Night, 4)
	equal(profile.Store.TeamMoney, 0)
	equal(profile.Store.Upgrades.Scanner, 1)
end)

test("a trava vale para outro servidor até expirar", function()
	local record = { Lock = { Server = "A", At = 1000 } }
	equal(PlayerProfile.canLock(nil, "B", 1000), true)
	equal(PlayerProfile.canLock(record, "A", 1001), true)
	equal(PlayerProfile.canLock(record, "B", 1001), false)
	equal(PlayerProfile.canLock(record, "B", 1001 + PlayerProfile.LOCK_SECONDS), true)
end)

-- Um servidor de mentira com o PlayerDataService de verdade. database é o DataStore, dividido entre
-- os servidores; nil é um lugar sem acesso a ele.
local function holder(values)
	return {
		Values = values,
		GetAttribute = function(self, name)
			return self.Values[name]
		end,
		SetAttribute = function(self, name, value)
			self.Values[name] = value
		end,
	}
end
local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, inner in value do
		result[key] = copy(inner)
	end
	return result
end

local function startServer(jobId, database)
	local server = { Session = holder({ Night = 1, TeamMoney = 0 }), Present = {}, Notices = {} }
	local events = { PlayerAdded = {}, PlayerRemoving = {} }
	local function event(name)
		return {
			Connect = function(_, callback)
				table.insert(events[name], callback)
			end,
		}
	end
	server.Players = {
		PlayerAdded = event("PlayerAdded"),
		PlayerRemoving = event("PlayerRemoving"),
		GetPlayers = function()
			return table.clone(server.Present)
		end,
	}
	local services = {
		Players = server.Players,
		RunService = { IsStudio = function() return true end },
		ServerScriptService = { Data = { PlayerProfile = PlayerProfile } },
		ReplicatedStorage = {
			SessionState = server.Session,
			Remotes = { Notify = { FireClient = function(_, _, key) table.insert(server.Notices, key) end } },
			Configs = { Documents = Documents, Equipment = Equipment, GameConfig = { InitialNight = 1 }, Story = Story, Upgrades = Upgrades },
			Modules = { Journal = Journal, UpgradeRules = UpgradeRules },
		},
		DataStoreService = {
			GetDataStore = function()
				assert(database, "lugar não publicado")
				return {
					GetAsync = function() return nil end,
					UpdateAsync = function(_, key, transform)
						assert(not database.IsDown, "fora do ar")
						local result = transform(copy(database[key]))
						if result ~= nil then
							database[key] = copy(result)
						end
						return result
					end,
				}
			end,
		},
	}
	local instantTask = table.clone(task)
	instantTask.wait = function()
		return task.wait(0) -- sem as esperas de verdade
	end
	local service = luau.load(fs.readFile("src/server/Services/PlayerDataService.luau"), {
		environment = {
			game = {
				JobId = jobId,
				BindToClose = function() end,
				GetService = function(_, name) return services[name] end,
			},
			require = function(module) return module end,
			task = instantTask,
			warn = function() end,
		},
		injectGlobals = true,
	})()
	service.Init()
	local thread = task.spawn(service.Start)
	function server.join(userId)
		local player = holder({ Money = 0 })
		player.UserId, player.Parent = userId, server.Players
		table.insert(server.Present, player)
		for _, callback in events.PlayerAdded do
			callback(player)
		end
		return player
	end
	function server.leave(player)
		table.remove(server.Present, table.find(server.Present, player))
		player.Parent = nil
		for _, callback in events.PlayerRemoving do
			callback(player)
		end
	end
	function server.stop()
		task.cancel(thread)
	end
	server.Service = service
	return server
end

test("o progresso passa de um servidor para outro, com a loja junto", function()
	local database = {}
	local first = startServer("A", database)
	local player = first.join(7)
	equal(player.Values.Money, 0)
	player.Values.Money, player.Values.Clues, player.Values.UpgradeSpeed = 320, "ManagerMemo", 2
	player.Values.OwnFlashlight, player.Values.BestNight = true, 3
	player.Values.Endings = "Closed"
	first.Session.Values.Night, first.Session.Values.TeamMoney, first.Session.Values.UpgradeScanner = 4, 900, 1
	first.leave(player)
	first.stop()

	local second = startServer("B", database)
	local back = second.join(7)
	equal(back.Values.Money, 320)
	equal(back.Values.Clues, "ManagerMemo")
	equal(back.Values.UpgradeSpeed, 2)
	equal(back.Values.OwnFlashlight, true)
	equal(back.Values.BestNight, 3)
	equal(back.Values.Endings, "Closed")
	equal(second.Session.Values.Night, 4)
	equal(second.Session.Values.TeamMoney, 900)
	equal(second.Session.Values.UpgradeScanner, 1)
	local stranger = second.join(8)
	equal(stranger.Values.Money, 0)
	second.stop()
end)

test("visitar uma loja mais atrasada não custa a própria", function()
	local database = {}
	local home = startServer("A", database)
	local veteran = home.join(7)
	home.Session.Values.Night, home.Session.Values.TeamMoney = 8, 500
	home.leave(veteran)
	home.stop()

	local friends = startServer("B", database)
	local host = friends.join(8)
	veteran = friends.join(7)
	equal(friends.Session.Values.Night, 1)
	friends.Session.Values.Night = 3
	veteran.Values.Money += 50
	friends.leave(veteran)
	friends.leave(host)
	friends.stop()
	equal(database.user_7.Profile.Store.Night, 8)
	equal(database.user_7.Profile.Store.TeamMoney, 500)
	equal(database.user_7.Profile.Money, 50)
	equal(database.user_8.Profile.Store.Night, 3)
end)

test("quem ainda está preso em outro servidor joga, mas nada dele é gravado", function()
	local database = {}
	local first = startServer("A", database)
	local player = first.join(7)
	player.Values.Money = 100
	equal(first.Service.Save(player, false), true) -- salva e continua com a trava
	local second = startServer("B", database)
	local double = second.join(7)
	equal(double.Values.Money, 0)
	equal(second.Notices[1], "notify.save.failed")
	double.Values.Money = 5000
	second.leave(double)
	equal(database.user_7.Profile.Money, 100)
	-- Liberado o primeiro, o segundo carrega o verdadeiro, e não o que jogou sem salvar.
	first.leave(player)
	equal(second.join(7).Values.Money, 100)
	first.stop()
	second.stop()
end)

test("com o DataStore fora do ar ou sem ele, quem cai e volta não perde nada", function()
	local database = {}
	local server = startServer("A", database)
	local player = server.join(7)
	player.Values.Money = 80
	database.IsDown = true
	server.leave(player)
	database.IsDown = nil
	equal(server.join(7).Values.Money, 80)
	server.stop()

	local offline = startServer("", nil)
	local alone = offline.join(7)
	alone.Values.Money, alone.Values.OwnMedKit = 60, true
	offline.leave(alone)
	local back, stranger = offline.join(7), offline.join(8)
	equal(back.Values.Money, 60)
	equal(back.Values.OwnMedKit, true)
	equal(stranger.Values.Money, 0)
	equal(#offline.Notices, 0)
	offline.stop()
end)

test("a tensão sobe na noite e de uma noite para a outra, e o alívio a derruba", function()
	local function tension(night, progress, players, relief)
		return HorrorModel.getTension(HorrorConfig, night, progress, players or 1, relief or 0)
	end
	equal(tension(1, 0), HorrorConfig.Nights[1].From)
	equal(tension(1, 1), HorrorConfig.Nights[1].To)
	for night = 2, 6 do
		assert(tension(night, 0.5) >= tension(night - 1, 0.5), `noite {night} mais calma que a anterior`)
		assert(tension(night, 1) > tension(night, 0), `noite {night} não cresce`)
	end
	equal(tension(9, 1), 100)
	assert(tension(2, 0.5, 6) > tension(2, 0.5, 1), "equipe maior deveria ter mais tensão")
	equal(tension(2, 0.5, 1, 1000), 0)
	assert(HorrorModel.getInterval(HorrorConfig, 100) < HorrorModel.getInterval(HorrorConfig, 0), "intervalo")
end)

local function horrorState(overrides)
	local state = {
		Tension = 50, Night = 2, Phase = "Shift", StoreId = "GreenMarket", Now = 1000,
		LastId = nil, LastAt = {}, Counts = {}, LastNight = {},
	}
	for key, value in overrides do
		state[key] = value
	end
	return state
end

test("acontecimentos respeitam tensão, noite, fase, intervalo e limite por noite", function()
	local function can(id, overrides)
		for _, event in HorrorEvents do
			if event.Id == id then
				return HorrorModel.canHappen(event, horrorState(overrides))
			end
		end
		error(id)
	end
	equal(can("ForbiddenVisitor", {}), true)
	equal(can("ForbiddenVisitor", { Tension = 10 }), false)
	equal(can("ForbiddenVisitor", { Phase = "Preparation" }), false)
	equal(can("ForbiddenVisitor", { LastAt = { ForbiddenVisitor = 990 } }), false)
	equal(can("Blackout", { Night = 1, Tension = 52 }), false)
	equal(can("Blackout", { Night = 2, Tension = 60 }), true)
	equal(can("Blackout", { Night = 2, Tension = 60, Counts = { Blackout = 1 } }), false)
	equal(HorrorModel.canHappen(
		{ Id = "X", Min = 0, MinNight = 1, Cooldown = 0, Weight = 1, Stores = { "SuperCenter" } },
		horrorState({})
	), false)
end)

test("a escolha varia, não repete o último e nunca sai do permitido em 3000 sorteios", function()
	local state, seen = horrorState({ Night = 5, Tension = 90 }), {}
	for step = 1, 3000 do
		state.Now += 30
		local event = HorrorModel.pick(HorrorEvents, state, math.random())
		if event then
			assert(event.Id ~= state.LastId, `{event.Id} repetido`)
			assert(event.Trigger == nil, `{event.Id} só deveria responder a {event.Trigger}`)
			assert(HorrorModel.canHappen(event, state), `{event.Id} fora das regras`)
			seen[event.Id] = true
			state.LastId, state.LastAt[event.Id] = event.Id, state.Now
			state.Counts[HorrorModel.getKey(event)] = (state.Counts[HorrorModel.getKey(event)] or 0) + 1
		end
		if step % 20 == 0 then
			state.Counts = {}
		end
		state.Phase = if step % 20 < 12 then "Shift" else "Closing"
	end
	for _, event in HorrorEvents do
		assert(event.Trigger or seen[event.Id], `{event.Id} nunca aconteceu`)
	end
	equal(HorrorModel.pick(HorrorEvents, horrorState({ Tension = -1 }), 0.5), nil)
end)

test("cada ação do jogador rende o susto dela, já na primeira noite", function()
	for trigger, id in { Door = "DoorAmbush", Delivery = "CargoThing", Overdue = "InYourFace" } do
		local event = HorrorModel.pick(HorrorEvents, horrorState({ Night = 1, Tension = 20 }), 0.5, trigger)
		equal(event and event.Id, id)
	end
	equal(HorrorModel.pick(HorrorEvents, horrorState({}), 0.5, "Nada"), nil)
end)

test("quando falta susto, só sustos são sorteados, e a noite 1 tem vários", function()
	local found = {}
	for _ = 1, 400 do
		local event = HorrorModel.pick(HorrorEvents, horrorState({ Night = 1, Tension = 30 }), math.random(), nil, true)
		assert(event and event.Major, "veio algo que não é susto")
		found[event.Id] = true
	end
	local count = 0
	for _ in found do
		count += 1
	end
	assert(count >= 6, `só {count} sustos diferentes na noite 1`)
end)

test("uma noite inteira rende alguns sustos, com respiro entre eles", function()
	-- Simula o ritmo do diretor, sem as reações ao jogador, supondo que metade não é vista.
	local duration = NightClock.getDuration(NightConfig)
	local shortest, longest = math.huge, 0
	for night = 1, 3 do
		local total = 0
		for _ = 1, 60 do
			local state = horrorState({ Night = night, Now = 0 })
			local nextAt, lastScareAt, hasDoubled = HorrorConfig.FirstEventDelay, 0, false
			local dueAt = HorrorModel.drawGap(HorrorConfig.Gaps, math.random(), math.random(), false)
			local rest = HorrorConfig.MinSecondsBetweenScares
			while nextAt < duration do
				state.Now = nextAt
				state.Phase = NightClock.getPhase(NightConfig, nextAt)
				state.Tension = HorrorModel.getTension(HorrorConfig, night, nextAt / duration, 1, 0)
				local calm = nextAt - lastScareAt
				local event = if nextAt > dueAt + HorrorConfig.OverdueSeconds
					then HorrorModel.pick(HorrorEvents, state, math.random(), "Overdue")
					else nil
				local isSure = event ~= nil
				event = event
					or HorrorModel.pick(HorrorEvents, state, math.random(), nil, nextAt >= dueAt)
				if not event then
					nextAt += 3
				elseif event.Major and not isSure and math.random() < 0.5 then
					state.LastAt[event.Id] = nextAt
					nextAt += 28
				else
					state.LastAt[event.Id], state.LastId = nextAt, event.Id
					state.Counts[HorrorModel.getKey(event)] = (state.Counts[HorrorModel.getKey(event)] or 0) + 1
					if event.Major then
						total += 1
						assert(lastScareAt == 0 or calm >= rest - 0.01, "sem respiro")
						if lastScareAt > 0 then
							shortest, longest = math.min(shortest, calm), math.max(longest, calm)
						end
						local gap, kind = HorrorModel.drawGap(HorrorConfig.Gaps, math.random(), math.random(), not hasDoubled)
						hasDoubled = hasDoubled or kind.IsDouble == true
						rest = if kind.IsDouble then gap elseif kind.IsLull then gap * HorrorConfig.LullQuiet else HorrorConfig.MinSecondsBetweenScares
						lastScareAt, dueAt = nextAt, nextAt + gap
						nextAt += rest
					else
						nextAt = math.clamp(dueAt, nextAt + 3, nextAt + HorrorModel.getInterval(HorrorConfig, state.Tension))
					end
				end
			end
		end
		local average = total / 60
		assert(average >= 3 and average <= 6.5, `noite {night}: {average} sustos sorteados em média`)
	end
	assert(shortest < 20 and longest > 110, `o ritmo dá para adivinhar: de {shortest} a {longest} s`)
end)

test("toda criatura com aviso existe na lista, e os sons dos avisos são só delas", function()
	local sounds = {}
	for name, omen in OmenConfig.Creatures do
		assert(Sounds[omen.Sound], `{name}: som inexistente`)
		assert(not sounds[omen.Sound], `{name}: som repetido`)
		sounds[omen.Sound] = true
	end
	for _, event in HorrorEvents do
		assert(event.Omen == nil or OmenConfig.Creatures[event.Omen], `{event.Id}: sem aviso para {event.Omen}`)
		assert(event.ArmedChance == nil or event.ArmedChance > event.Chance, `{event.Id}: o aviso não aumenta a chance`)
	end
end)

test("quem não é gente vem na conta certa, sempre com um sinal que dá para notar", function()
	for night = 1, 9 do
		local seen = {}
		for _ = 1, 300 do
			local count = 0
			for at in ImpostorPlan.drawArrivals(ImpostorConfig, night, math.random) do
				count += 1
				assert(at >= ImpostorConfig.First.Min, `noite {night}: cedo demais`)
			end
			equal(count, ImpostorConfig.PerNight[math.min(night, #ImpostorConfig.PerNight)])
			local tells = ImpostorPlan.drawTells(ImpostorConfig, night, true, math.random)
			equal(#tells, ImpostorConfig.TellCount[math.min(night, #ImpostorConfig.TellCount)])
			assert(tells[1] ~= tells[2], "sinal repetido")
			assert(#tells > 1 or tells[1] ~= ImpostorConfig.NeverAlone, "sinal que não basta sozinho")
			for _, tell in tells do
				seen[tell] = true
			end
			assert(not table.find(ImpostorPlan.drawTells(ImpostorConfig, night, false, math.random), "Echo"), "eco sem frase")
		end
		assert(night > 1 or not (seen.Silent or seen.Echo), "sinal difícil na primeira noite")
	end
end)

test("o repositor é raro, e as três vindas do rastejante contam como uma", function()
	local function find(id)
		for _, event in HorrorEvents do
			if event.Id == id then
				return event
			end
		end
		error(id)
	end
	local door = find("DoorAmbush")
	equal(door.MaxPerNight, 1)
	equal(HorrorModel.canHappen(door, horrorState({ Night = 3, LastNight = { DoorAmbush = 2 } })), false)
	equal(HorrorModel.canHappen(door, horrorState({ Night = 4, LastNight = { DoorAmbush = 2 } })), true)
	for _, id in { "CeilingCrawler", "FloorCrawler", "CheckoutCrawler" } do
		equal(HorrorModel.canHappen(find(id), horrorState({})), true)
		equal(HorrorModel.canHappen(find(id), horrorState({ Counts = { Crawler = 1 } })), false)
	end
end)

test("o carro anda sem saltos, para na vaga e vai embora", function()
	for _, at in { { -52, 46 }, { -28, 46 }, { 4, 32 }, { 36, 32 } } do
		local stallX, stallZ = at[1], at[2]
		for _, route in { "Arrive", "Leave" } do
			local duration = CarPath.getDuration(route, stallZ)
			local last = CarPath.getPose(route, stallX, stallZ, 0)
			for step = 1, math.ceil(duration * 60) do
				local pose = CarPath.getPose(route, stallX, stallZ, step / 60)
				local moved = math.sqrt((pose.X - last.X) ^ 2 + (pose.Z - last.Z) ^ 2)
				assert(moved < 1.2, `{route}: salto de {moved} studs`)
				assert(math.abs(pose.Heading - last.Heading) < 0.1, `{route}: virada brusca`)
				last = pose
			end
		end
		local parked = CarPath.getPose("Arrive", stallX, stallZ, 99)
		equal(parked.X, stallX)
		assert(math.abs(parked.Z - stallZ) < 1e-6 and parked.Heading == 0, "não parou na vaga")
		local leaving = CarPath.getPose("Leave", stallX, stallZ, 0)
		assert(math.abs(leaving.Z - parked.Z) < 1e-6 and leaving.X == stallX, "a saída não começa na vaga")
		equal(CarPath.getPose("Leave", stallX, stallZ, 99).X, CarPath.EDGE_X)
	end
end)

test("RewardCalculator desconta as mortes: menos para a equipe desfalcada, mais para a noite perdida", function()
	local whole = reward({}).Total
	local partial = reward({ HasCasualties = true })
	equal(partial.Total, math.round(whole * EconomyConfig.CasualtyFactor))
	equal(partial.Loss, partial.Total - whole)
	local failed = reward({ HasCasualties = true, HasFailed = true, HasSurvived = false })
	assert(failed.Total < reward({ HasCasualties = true, HasSurvived = false }).Total, "fracassar deveria custar mais")
	assert(failed.Total > 0, "o trabalho feito ainda vale algo")
end)

-- Cada passo com o que a criatura percebe; o que faltar é "não percebeu nada".
local function runBrain(brain, seconds, senses)
	local states = {}
	for _ = 1, math.round(seconds / 0.1) do
		local full = { CanSee = false, Distance = 20, Target = nil, Noise = nil, HasArrived = false }
		for key, value in senses do
			full[key] = value
		end
		if HunterBrain.step(brain, HuntConfig, full, 0.1) then
			table.insert(states, brain.State)
		end
	end
	return table.concat(states, " ")
end

test("a criatura patrulha, percebe, persegue, perde de vista, procura e volta", function()
	local brain = HunterBrain.new()
	equal(brain.State, "Idle")
	equal(runBrain(brain, 2, {}), "Patrol")
	equal(runBrain(brain, 0.1, { HasArrived = true }), "Idle")
	runBrain(brain, 2, {})
	equal(runBrain(brain, 3, { CanSee = true, Target = "alvo" }), "Detect Chase")
	equal(brain.Goal, "alvo")
	equal(runBrain(brain, HuntConfig.LoseSeconds - 0.5, {}), "")
	equal(runBrain(brain, 1, {}), "Search")
	equal(brain.Goal, "alvo") -- procura onde o viu por último
	-- Perdido de vista, o alvo muda de lugar sem que ela saiba.
	local fooled = HunterBrain.new()
	runBrain(fooled, 3, { CanSee = true, Target = "esquina" })
	runBrain(fooled, HuntConfig.TrackSeconds - 0.1, { Target = "esquina" })
	runBrain(fooled, 0.2, { Target = "esquina" })
	runBrain(fooled, 4, { Target = "armário" })
	equal(fooled.State, "Search")
	equal(fooled.Goal, "esquina")
	equal(runBrain(brain, HuntConfig.SearchSeconds + 0.2, {}), "Return")
	equal(runBrain(brain, 0.2, { HasArrived = true }), "Idle")
end)

test("passar depressa pela vista da criatura não basta para ser perseguido", function()
	local brain = HunterBrain.new()
	equal(runBrain(brain, 0.5, { CanSee = true, Distance = 40, Target = "alvo" }), "Detect")
	equal(runBrain(brain, 2, {}), "Search")
	-- De perto, é bem mais rápido.
	local near, far = HunterBrain.new(), HunterBrain.new()
	runBrain(near, 0.8, { CanSee = true, Distance = 6, Target = "alvo" })
	runBrain(far, 0.8, { CanSee = true, Distance = 45, Target = "alvo" })
	equal(near.State, "Chase")
	equal(far.State, "Detect")
end)

test("um golpe que acerta a satisfaz por um tempo; um que erra não a faz desistir", function()
	local seen = { CanSee = true, Distance = 3, Target = "alvo" }
	local brain = HunterBrain.new()
	equal(runBrain(brain, 1, seen), "Detect Chase Attack")
	equal(runBrain(brain, HuntConfig.AttackSeconds + 0.1, { Target = "alvo" }), "Chase")
	runBrain(brain, 0.1, seen)
	equal(brain.State, "Attack")
	HunterBrain.satisfy(brain, HuntConfig)
	equal(runBrain(brain, HuntConfig.AttackSeconds + 0.1, seen), "Return")
	-- Ignora quem passar na frente, e barulhos, até o tempo acabar.
	equal(runBrain(brain, HuntConfig.GraceSeconds - 2, { CanSee = true, Distance = 3, Target = "alvo", Noise = "porta" }), "")
	assert(runBrain(brain, 3, seen):find("Detect"), "deveria voltar a perceber")
end)

test("um barulho desvia a patrulha, mas não uma perseguição", function()
	local brain = HunterBrain.new()
	runBrain(brain, 2, {})
	equal(runBrain(brain, 0.1, { Noise = "rádio" }), "Search")
	equal(brain.Goal, "rádio")
	local chasing = HunterBrain.new()
	runBrain(chasing, 3, { CanSee = true, Target = "alvo" })
	equal(runBrain(chasing, 1, { CanSee = true, Target = "alvo", Noise = "rádio" }), "")
	equal(chasing.Goal, "alvo")
end)

test("dá para escapar correndo, e não andando", function()
	assert(HuntConfig.Speed.Chase > MovementConfig.WalkSpeed, "andando, ninguém deveria escapar")
	assert(HuntConfig.Speed.Chase < MovementConfig.SprintSpeed, "correndo, deveria dar para escapar")
	assert(HuntConfig.SprintSpeed > MovementConfig.WalkSpeed * Upgrades.Speed.Values[#Upgrades.Speed.Values], "andar não faz barulho")
	local durations = {}
	for _, phase in NightConfig.Phases do
		durations[phase.Id] = phase.Seconds
	end
	for _, hunt in HuntConfig.Hunts do
		assert(hunt.MinNight >= 2, "a primeira noite é para aprender")
		assert(hunt.Delay + hunt.Seconds + 12 <= durations[hunt.Phase], `{hunt.Phase}: não cabe na fase`)
	end
end)

test("todo som pedido pelo código existe em Sounds", function()
	local used = 0
	local function scan(folder)
		for _, name in fs.readDir(folder) do
			local path = `{folder}/{name}`
			if fs.isDir(path) then
				scan(path)
			else
				local source = fs.readFile(path)
				for _, pattern in { 'Audio%w*%.%w+%("(%w+)"', 'Audio%w*%.PlayTo%(%w+, "(%w+)"' } do
					for sound in string.gmatch(source, pattern) do
						assert(Sounds[sound], `{path}: som inexistente "{sound}"`)
						used += 1
					end
				end
			end
		end
	end
	scan("src")
	assert(used > 10, `só {used} usos encontrados`)
	for name, sound in Sounds do
		assert(sound.Id > 0 and sound.Volume > 0 and sound.Volume <= 0.7, `{name}: alto demais ou inválido`)
	end
end)

test("todo texto pedido pelo código existe em Texts", function()
	local Texts = load("Texts", "src/shared/Configs/")
	local count = 0
	local function scan(folder)
		for _, name in fs.readDir(folder) do
			local path = `{folder}/{name}`
			if fs.isDir(path) then
				scan(path)
			elseif name ~= "Texts.luau" then
				-- Chaves têm a forma "grupo.nome"; as terminadas em ponto são completadas no código.
				for group, rest in string.gmatch(fs.readFile(path), '"(%l+)%.([%w%.]+)"') do
					if Texts[`{group}.{rest}`] then
						count += 1
					else
						local isPrefix = string.sub(rest, -1) == "."
						assert(isPrefix or group == "src", `{path}: chave inexistente "{group}.{rest}"`)
					end
				end
			end
		end
	end
	scan("src")
	assert(count > 40, `só {count} chaves encontradas`)
	for _, key in
		{
			"notify.phase.Preparation", "notify.phase.Shift", "notify.phase.Closing", "notify.phase.Results",
			"hud.phase.Preparation", "hud.phase.Shift", "hud.phase.Closing", "hud.phase.Results",
			"notify.shop.Ordered", "notify.shop.StorageFull", "notify.shop.NoMoney", "notify.shop.Bought",
			"notify.shop.MaxLevel", "shop.tab.Order", "shop.tab.Team", "shop.tab.Personal", "shop.tab.Equipment",
			"notify.shop.Locked", "unlock.night", "unlock.clues",
			"results.Participation", "results.Individual", "results.Team", "results.Survival",
			"results.Performance", "results.Bonus", "team.activity.Restock", "team.activity.Serve",
			"team.activity.Clean", "team.activity.TidyBox", "team.activity.CheckStock", "team.activity.Fuel",
			"pump.marker.Waiting", "pump.marker.Paused", "pump.marker.Ready",
		}
	do
		assert(Texts[key], `falta {key}`)
	end
end)

print(`\n{total - failures}/{total} testes passaram`)
process.exit(if failures == 0 then 0 else 1)
