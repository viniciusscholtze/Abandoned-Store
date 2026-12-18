--[[
	Copia o jogo já montado e acrescenta scripts, sem mexer no arquivo principal.
	Uso, depois de montar o jogo:
	  lune run tools/build-variant stage1   build/TesteEtapa1.rbxl
	  lune run tools/build-variant stage2   build/TesteEtapa2.rbxl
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
	for _, stage in stages do
		addScript(folder, "ModuleScript", stage, `tests/ingame/{stage}.luau`)
	end
	addScript(folder, "LocalScript", "Runner", "tests/ingame/Runner.client.luau")
	folder.Parent = scripts
end

local VARIANTS = {
	stage1 = {
		Output = "build/TesteEtapa1.rbxl",
		Apply = function(game, scripts)
			addTests(scripts, { "Stage1" })
			local config = game:GetService("ReplicatedStorage").Configs.CustomerConfig
			local source, count = string.gsub(config.Source, "Enabled = true", "Enabled = false")
			assert(count == 1, "CustomerConfig.Enabled não encontrado")
			config.Source = source
		end,
	},
	stage2 = {
		Output = "build/TesteEtapa2.rbxl",
		Apply = function(_, scripts)
			addTests(scripts, { "Stage2" })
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
assert(variant, "informe a variante: stage1, stage2 ou remote")

local game = roblox.deserializePlace(fs.readFile("build/AbandonedStore.rbxl"))
variant.Apply(game, game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"))
fs.writeFile(variant.Output, roblox.serializePlace(game))
print(`{variant.Output} pronto: abra no Studio e aperte F5`)
