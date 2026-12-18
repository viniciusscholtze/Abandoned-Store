-- Gera assets/maps/GreenMarket.rbxm. Uso: lune run tools/build-map
-- Sobrescreve o arquivo: não rode depois de editar o mapa à mão no Studio.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local buildGreenMarket = require("./map/GreenMarket")

local OUTPUT = "assets/maps/GreenMarket.rbxm"

local map = buildGreenMarket()
local parts = 0
for _, instance in map:GetDescendants() do
	if instance:IsA("BasePart") then
		parts += 1
	end
end
fs.writeFile(OUTPUT, roblox.serializeModel({ map }))
print(`{OUTPUT}: {parts} peças`)
