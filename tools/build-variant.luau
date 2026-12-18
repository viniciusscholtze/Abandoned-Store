--[[
	Copia o jogo já montado e acrescenta um script, sem mexer no arquivo principal.
	Uso, depois de montar o jogo:
	  lune run tools/build-variant test     build/AbandonedStoreTest.rbxl: testes dentro do jogo
	  lune run tools/build-variant remote   build/AbandonedStoreRemoto.rbxl: câmera para acesso remoto
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local VARIANTS = {
	test = {
		Output = "build/AbandonedStoreTest.rbxl",
		ScriptName = "Stage1Test",
		Source = "tests/ingame/Stage1.client.luau",
	},
	remote = {
		Output = "build/AbandonedStoreRemoto.rbxl",
		ScriptName = "RemoteLook",
		Source = "tools/remote/RemoteLook.client.luau",
		-- LockFirstPerson travaria o mouse antes mesmo de o script rodar.
		CameraMode = roblox.Enum.CameraMode.Classic,
	},
}

local variant = VARIANTS[process.args[1]]
assert(variant, "informe a variante: test ou remote")

local game = roblox.deserializePlace(fs.readFile("build/AbandonedStore.rbxl"))
local starterPlayer = game:GetService("StarterPlayer")
if variant.CameraMode then
	starterPlayer.CameraMode = variant.CameraMode
end
local added = roblox.Instance.new("LocalScript")
added.Name = variant.ScriptName
added.Source = fs.readFile(variant.Source)
added.Parent = starterPlayer:FindFirstChild("StarterPlayerScripts")

fs.writeFile(variant.Output, roblox.serializePlace(game))
print(`{variant.Output} pronto: abra no Studio e aperte F5`)
