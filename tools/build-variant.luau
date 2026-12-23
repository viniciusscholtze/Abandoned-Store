--[[
	Copia o jogo já montado e acrescenta scripts, sem mexer no arquivo principal.
	Uso, depois de montar o jogo:
	  lune run tools/build-variant stage1   build/TesteEtapa1.rbxl
	  lune run tools/build-variant stage2   build/TesteEtapa2.rbxl
	  lune run tools/build-variant stage3   build/TesteEtapa3.rbxl
	  lune run tools/build-variant stage5   build/TesteEtapa5.rbxl
	  lune run tools/build-variant stage6   build/TesteEtapa6.rbxl
	  lune run tools/build-variant stage7   build/TesteEtapa7.rbxl
	  lune run tools/build-variant stage8   build/TesteEtapa8.rbxl
	  lune run tools/build-variant sustos   build/AbandonedStoreSustos.rbxl: todos os jumpscares, em sequência
	  lune run tools/build-variant perf     build/TesteDesempenho.rbxl: o custo de cada parte
	  lune run tools/build-variant outside  build/TesteFora.rbxl: o Vigia e o gerador
	  lune run tools/build-variant impostor  build/TesteImpostor.rbxl: o cliente que não é gente
	  lune run tools/build-variant night 2  build/TesteNoite.rbxl: joga a noite 2 inteira
	  lune run tools/build-variant night4   build/AbandonedStoreNoite4.rbxl: começa na noite 4
	  lune run tools/build-variant hunt     build/AbandonedStoreCacada.rbxl: a caçada em menos de 1 min
	  lune run tools/build-variant multi 3  build/TesteMultijogador.rbxl: com 3 jogadores
	  lune run tools/build-variant rescue 2 build/TesteResgate.rbxl: só cair, resgatar e morrer
	  lune run tools/build-variant monstros build/TesteMonstros.rbxl: as criaturas em fila e os rostos dos sustos
	  lune run tools/build-variant remote   build/AbandonedStoreRemoto.rbxl: câmera para acesso remoto
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Enum = roblox.Instance, roblox.Enum

local function addScript(parent, className, name, path)
	local added = Instance.new(className)
	added.Name = name
	added.Source = fs.readFile(path)
	added.Parent = parent
	return added
end

local function addTests(scripts, stages)
	local folder = Instance.new("Folder")
	folder.Name = "InGameTests"
	addScript(folder, "ModuleScript", "Harness", "tests/ingame/Harness.luau")
	addScript(folder, "ModuleScript", "Bot", "tests/ingame/Bot.luau")
	for _, stage in stages do
		addScript(folder, "ModuleScript", stage, `tests/ingame/{stage}.luau`)
	end
	addScript(folder, "LocalScript", "Runner", "tests/ingame/Runner.client.luau")
	folder.Parent = scripts
end

local function addServerSide(game)
	addScript(game:GetService("ServerScriptService"), "Script", "TestServer", "tests/ingame/Server.server.luau")
end

-- Troca valores de um módulo de configuração; cada texto precisa aparecer uma única vez.
local function configure(game, moduleName, replacements)
	local config = game:GetService("ReplicatedStorage").Configs:FindFirstChild(moduleName)
	local source = config.Source
	for old, new in replacements do
		local from, to = string.find(source, old, 1, true)
		assert(from and not string.find(source, old, to, true), `{moduleName}: "{old}" não é único`)
		source = string.sub(source, 1, from - 1) .. new .. string.sub(source, to + 1)
	end
	config.Source = source
end

local function removeHorror(game)
	configure(game, "HorrorConfig", { ["Enabled = true"] = "Enabled = false" })
	configure(game, "HuntConfig", { ["Enabled = true"] = "Enabled = false" })
	configure(game, "OutsideConfig", { ["Enabled = true"] = "Enabled = false" })
	configure(game, "ImpostorConfig", { ["Enabled = true"] = "Enabled = false" })
end

-- O posto põe dinheiro no caixa sozinho e atrapalharia as contas dos outros testes.
local function removeFuel(game)
	configure(game, "FuelConfig", { ["Enabled = true"] = "Enabled = false" })
end

local function removeMesses(game)
	configure(game, "Messes", { ["MaxBase = 6"] = "MaxBase = 0", ["MaxPerPlayer = 2"] = "MaxPerPlayer = 0" })
end

local VARIANTS
VARIANTS = {
	stage1 = {
		Output = "build/TesteEtapa1.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage1" })
			removeHorror(game)
			removeFuel(game)
			addServerSide(game)
			configure(game, "CustomerConfig", { ["Enabled = true"] = "Enabled = false" })
			removeMesses(game)
		end,
	},
	stage2 = {
		Output = "build/TesteEtapa2.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage2" })
			removeHorror(game)
			removeFuel(game)
			addServerSide(game)
			configure(game, "NightConfig", {
				['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 3',
				['"Shift", Seconds = 270'] = '"Shift", Seconds = 900',
			})
			removeMesses(game)
		end,
	},
	-- Uma noite curta, inteira, com um script de servidor que dá dinheiro ao teste.
	stage3 = {
		Output = "build/TesteEtapa3.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage3" })
			removeHorror(game)
			removeFuel(game)
			addServerSide(game)
			configure(game, "NightConfig", {
				['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 120',
				['"Shift", Seconds = 270'] = '"Shift", Seconds = 120',
				['"Closing", Seconds = 90'] = '"Closing", Seconds = 15',
			})
			-- 11 bagunças no começo: uma rodada completa do sorteio, com todos os tipos.
			configure(game, "Messes", { ["InitialBase = 4"] = "InitialBase = 9", ["MaxBase = 6"] = "MaxBase = 9" })
		end,
	},
	-- Começa na noite 4. O diretor não age sozinho: cada susto é disparado pelo teste.
	stage5 = {
		Output = "build/TesteEtapa5.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage5" })
			addServerSide(game)
			removeMesses(game)
			configure(game, "GameConfig", { ["InitialNight = 1"] = "InitialNight = 4" })
			configure(game, "RulesConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "HorrorConfig", { ["FirstEventDelay = 20"] = "FirstEventDelay = 9999" })
			configure(game, "OutsideConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "ImpostorConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "HuntConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "FuelConfig", { ["Min = 100, Max = 140"] = "Min = 30, Max = 40" })
			configure(game, "CustomerConfig", { ["CarChance = 0.08"] = "CarChance = 0.4" })
			configure(game, "CustomerConfig", { ["PerPlayer = 1"] = "PerPlayer = 4" })
			configure(game, "FuelConfig", { ["NeedsHelpChance = 0.65"] = "NeedsHelpChance = 1" })
			configure(game, "NightConfig", { ['"Shift", Seconds = 270'] = '"Shift", Seconds = 900' })
		end,
	},
	-- Noite 2, com a caçada começando só quando o teste pede e menos ar nos armários.
	stage6 = {
		Output = "build/TesteEtapa6.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage6" })
			addServerSide(game)
			removeHorror(game)
			removeFuel(game)
			removeMesses(game)
			configure(game, "GameConfig", { ["InitialNight = 1"] = "InitialNight = 2" })
			configure(game, "SurvivalConfig", { ["HideSeconds = 22"] = "HideSeconds = 12" })
			configure(game, "CustomerConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "NightConfig", { ['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 900' })
		end,
	},
	-- Pistas, sala lacrada, câmeras, equipamento e salvamento (com um DataStore de mentira).
	stage7 = {
		Output = "build/TesteEtapa7.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage7" })
			addServerSide(game)
			configure(game, "HorrorConfig", { ["FirstEventDelay = 20"] = "FirstEventDelay = 9999" })
			configure(game, "HuntConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "OutsideConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "ImpostorConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "CustomerConfig", { ["Enabled = true"] = "Enabled = false" })
			removeFuel(game)
			removeMesses(game)
			configure(game, "NightConfig", { ['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 900' })
		end,
	},
	-- Noites com regra, corredor 7 e finais. O teste pula de noite e de fase (ver TestNight).
	stage8 = {
		Output = "build/TesteEtapa8.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage8" })
			addServerSide(game)
			configure(game, "HorrorConfig", { ["FirstEventDelay = 20"] = "FirstEventDelay = 9999" })
			configure(game, "HuntConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "OutsideConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "ImpostorConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "RulesConfig", {
				["Interval = { Min = 30, Max = 44 }"] = "Interval = { Min = 4, Max = 5 }",
				["DarkSeconds = 26"] = "DarkSeconds = 8",
			})
			removeFuel(game)
			removeMesses(game)
			configure(game, "NightConfig", { ['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 9000' })
		end,
	},
	-- Todos os jumpscares, um atrás do outro, sem clientes nem relógio.
	sustos = {
		Output = "build/AbandonedStoreSustos.rbxl",
		Apply = function(game, scripts)
			addScript(scripts, "LocalScript", "ScareShow", "tools/demo/ScareShow.client.luau")
			addScript(game:GetService("ServerScriptService"), "Script", "ScareShow", "tools/demo/ScareShow.server.luau")
			configure(game, "HorrorConfig", { ["FirstEventDelay = 20"] = "FirstEventDelay = 99999" })
			configure(game, "HuntConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "OutsideConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "ImpostorConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "CustomerConfig", { ["Enabled = true"] = "Enabled = false" })
			removeFuel(game)
			removeMesses(game)
			configure(game, "NightConfig", { ['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 90000' })
			-- O studio-test.ps1 sempre passa um número: aí o relatório diz se todos aconteceram.
			if process.args[2] then
				addServerSide(game)
			end
		end,
	},
	-- Mede quanto custa cada parte da imagem, com a loja cheia.
	perf = {
		Output = "build/TesteDesempenho.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Perf" })
			removeHorror(game)
			removeFuel(game)
			addServerSide(game)
			configure(game, "CustomerConfig", { ["PerPlayer = 1"] = "PerPlayer = 4" })
			configure(game, "NightConfig", {
				['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 3',
				['"Shift", Seconds = 270'] = '"Shift", Seconds = 900',
			})
		end,
	},
	-- O lado de fora, sem sustos sorteados nem caçada.
	outside = {
		Output = "build/TesteFora.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Outside" })
			addServerSide(game)
			configure(game, "HorrorConfig", { ["FirstEventDelay = 20"] = "FirstEventDelay = 9999" })
			configure(game, "HuntConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "CustomerConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "NightConfig", { ['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 900' })
		end,
	},
	-- O cliente que não é gente, um a cada três, e a volta dele logo depois.
	impostor = {
		Output = "build/TesteImpostor.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Impostor" })
			addServerSide(game)
			configure(game, "HorrorConfig", { ["FirstEventDelay = 20"] = "FirstEventDelay = 9999" })
			configure(game, "OutsideConfig", { ["Enabled = true"] = "Enabled = false" })
			configure(game, "ImpostorConfig", {
				["PerNight = { 1, 1, 1, 2 }"] = "PerNight = { 8 }",
				["First = { Min = 3, Max = 5 }"] = "First = { Min = 1, Max = 1 }",
				["Spacing = { Min = 4, Max = 6 }"] = "Spacing = { Min = 3, Max = 3 }",
				["ReturnDelay = { Min = 35, Max = 60 }"] = "ReturnDelay = { Min = 3, Max = 4 }",
				["CalmSeconds = 20"] = "CalmSeconds = 1",
			})
			configure(game, "CustomerConfig", { ["SpawnInterval = { Min = 10, Max = 18 }"] = "SpawnInterval = { Min = 5, Max = 6 }" })
			removeFuel(game)
			removeMesses(game)
			configure(game, "NightConfig", {
				['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 3',
				['"Shift", Seconds = 270'] = '"Shift", Seconds = 900',
			})
		end,
	},
	-- Para experimentar a caçada sem jogar uma noite: noite 2, com preparação e expediente curtos.
	hunt = {
		Output = "build/AbandonedStoreCacada.rbxl",
		Apply = function(game)
			configure(game, "GameConfig", { ["InitialNight = 1"] = "InitialNight = 2" })
			configure(game, "NightConfig", {
				['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 20',
				['"Shift", Seconds = 270'] = '"Shift", Seconds = 20',
			})
		end,
	},
	-- Uma noite de verdade, sem mudar nada, com um jogador automático trabalhando. O segundo
	-- argumento é a noite (padrão 1).
	night = {
		Output = "build/TesteNoite.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Night" })
			addServerSide(game)
			configure(game, "GameConfig", { ["InitialNight = 1"] = `InitialNight = {tonumber(process.args[2]) or 1}` })
		end,
	},
	-- Para jogar já com o terror avançado, sem passar pelas primeiras noites.
	night4 = {
		Output = "build/AbandonedStoreNoite4.rbxl",
		Apply = function(game)
			configure(game, "GameConfig", { ["InitialNight = 1"] = "InitialNight = 4" })
		end,
	},
	-- Vários clientes reais ao mesmo tempo; o segundo argumento é quantos (padrão 2).
	multi = {
		Output = "build/TesteMultijogador.rbxl",
		Apply = function(game, scripts)
			local folder = Instance.new("Folder")
			folder.Name = "InGameTests"
			addScript(folder, "ModuleScript", "Harness", "tests/ingame/Harness.luau")
			addScript(folder, "ModuleScript", "Bot", "tests/ingame/Bot.luau")
			addScript(folder, "LocalScript", "Multi", "tests/ingame/Multi.client.luau")
			folder.Parent = scripts
			local server = game:GetService("ServerScriptService")
			addScript(server, "Script", "MultiTest", "tests/ingame/Multi.server.luau")
			server:SetAttribute("TestPlayers", tonumber(process.args[2]) or 2)
			removeFuel(game)
			configure(game, "SurvivalConfig", { ["{ 45, 30, 18 }"] = "{ 60, 6, 6 }" })
			configure(game, "NightConfig", {
				['"Preparation", Seconds = 60'] = '"Preparation", Seconds = 200',
				['"Shift", Seconds = 270'] = '"Shift", Seconds = 260',
				['"Closing", Seconds = 90'] = '"Closing", Seconds = 15',
			})
		end,
	},
	-- Só a parte de cair, resgatar e morrer do teste com vários jogadores.
	rescue = {
		Output = "build/TesteResgate.rbxl",
		Apply = function(game, scripts)
			VARIANTS.multi.Apply(game, scripts)
			game:GetService("ServerScriptService"):SetAttribute("OnlyRescue", true)
		end,
	},
	-- Todas as criaturas em fila e os rostos dos sustos, para conferir medidas.
	monstros = {
		Output = "build/TesteMonstros.rbxl",
		Apply = function(game, scripts)
			removeHorror(game)
			addScript(scripts, "LocalScript", "Lineup", "tools/demo/Lineup.client.luau")
			addScript(game:GetService("ServerScriptService"), "Script", "Lineup", "tools/demo/Lineup.server.luau")
		end,
	},
	remote = {
		Output = "build/AbandonedStoreRemoto.rbxl",
		Apply = function(game, scripts)
			addScript(scripts, "LocalScript", "RemoteLook", "tools/remote/RemoteLook.client.luau")
			-- LockFirstPerson travaria o mouse antes mesmo de o script rodar.
			game:GetService("StarterPlayer").CameraMode = Enum.CameraMode.Classic
		end,
	},
}

local variant = VARIANTS[process.args[1]]
assert(variant, "informe a variante: stage1, stage2, stage3, stage5, stage6, stage7, stage8, sustos, monstros, outside, impostor, perf, hunt, night, night4, multi, rescue ou remote")

local game = roblox.deserializePlace(fs.readFile("build/AbandonedStore.rbxl"))
variant.Apply(game, game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"))
fs.writeFile(variant.Output, roblox.serializePlace(game))
print(`{variant.Output} pronto: abra no Studio e aperte F5`)
