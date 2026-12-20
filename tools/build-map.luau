-- Gera assets/maps/GreenMarket.rbxm e os modelos de assets/*.rbxm. Uso: lune run tools/build-map
-- Sobrescreve os arquivos: não rode depois de editar o mapa à mão no Studio.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local buildGreenMarket = require("./map/GreenMarket")
local buildMesses = require("./map/Messes")
local buildCreatures = require("./map/Creatures")
local buildVehicles = require("./map/Vehicles")
local buildCorridor = require("./map/Corridor")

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

fs.writeFile("assets/Messes.rbxm", roblox.serializeModel({ buildMesses() }))
fs.writeFile("assets/Creatures.rbxm", roblox.serializeModel({ buildCreatures() }))
fs.writeFile("assets/Corridor.rbxm", roblox.serializeModel({ buildCorridor() }))
fs.writeFile("assets/Vehicles.rbxm", roblox.serializeModel({ buildVehicles() }))
