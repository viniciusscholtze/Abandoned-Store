-- Copia o jogo já montado e acrescenta os testes que rodam dentro dele.
-- Uso: lune run tools/build-test   (depois de bash tools/check.sh)
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local INPUT = "build/AbandonedStore.rbxl"
local OUTPUT = "build/AbandonedStoreTest.rbxl"

local game = roblox.deserializePlace(fs.readFile(INPUT))
local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local test = roblox.Instance.new("LocalScript")
test.Name = "Stage1Test"
test.Source = fs.readFile("tests/ingame/Stage1.client.luau")
test.Parent = scripts

fs.writeFile(OUTPUT, roblox.serializePlace(game))
print(`{OUTPUT} pronto: abra no Studio e aperte F5`)
