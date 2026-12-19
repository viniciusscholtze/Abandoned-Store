-- Carros dos clientes, de frente para -Z, com a raiz no chão. As peças "Paint" recebem a cor
-- sorteada, e as "Lamp" acendem com os faróis.
local Kit = require("./Kit")
local Tags = require("../../src/shared/Configs/Tags")

local roblox = Kit.roblox
local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local Enum = roblox.Enum
local Styles = Kit.Styles

local PAINT = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(150, 150, 150), Reflectance = 0.12 }
local GLASS = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(16, 20, 24), Reflectance = 0.2 }
local RUBBER = { Material = Enum.Material.Slate, Color = Color3.fromRGB(22, 22, 22) }
local HEADLIGHT = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 240, 206) }
local TAILLIGHT = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(190, 20, 20) }

-- Cunha com a parte alta virada para trás (+Z) ou para a frente.
local function wedge(model, name, x, y0, y1, zLow, zHigh, width, style)
	local length = math.abs(zHigh - zLow)
	local center = CFrame.new(x, (y0 + y1) / 2, (zLow + zHigh) / 2)
	-- A WedgePart do Roblox é mais alta no lado +Z.
	local facing = if zHigh > zLow then center else center * CFrame.Angles(0, math.rad(180), 0)
	return Kit.part(model, name, Vector3.new(width, y1 - y0, length), facing, style, "WedgePart")
end

local function newVehicle(root, name)
	local model = Kit.model(root, name)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:AddTag(Tags.Car)
	local base = Kit.part(model, "Root", Vector3.new(1, 0.2, 1), CFrame.new(), Kit.style(Styles.Invisible, { CanCollide = false }))
	model.PrimaryPart = base
	return model
end

local function addWheels(model, half, front, back, radius)
	for _, x in { -half, half } do
		for _, z in { front, back } do
			local tire = Kit.part(model, "Tire", Vector3.new(0.8, radius * 2, radius * 2), CFrame.new(x, radius, z), RUBBER)
			tire.Shape = Enum.PartType.Cylinder
			local hub = Kit.part(model, "Hub", Vector3.new(0.84, radius, radius), CFrame.new(x, radius, z), Styles.Steel)
			hub.Shape = Enum.PartType.Cylinder
		end
	end
end

local function addLights(model, half, y, front, back)
	for _, side in { -1, 1 } do
		local x = side * (half - 0.8)
		local lamp = Kit.box(model, "Lamp", x - 0.55, x + 0.55, y - 0.25, y + 0.25, front - 0.06, front + 0.1, HEADLIGHT)
		local beam = Instance.new("SpotLight")
		beam.Face = Enum.NormalId.Front
		beam.Angle, beam.Range, beam.Brightness = 55, 46, 2.2
		beam.Color = Color3.fromRGB(255, 236, 200)
		beam.Enabled = false
		beam.Parent = lamp
		Kit.box(model, "Lamp", x - 0.5, x + 0.5, y - 0.22, y + 0.22, back - 0.1, back + 0.06, TAILLIGHT)
	end
	Kit.box(model, "Plate", -0.7, 0.7, y - 0.75, y - 0.4, back, back + 0.08, Styles.White)
	Kit.box(model, "Plate", -0.7, 0.7, y - 0.75, y - 0.4, front - 0.08, front, Styles.White)
end

local function buildSedan(root)
	local model = newVehicle(root, "Sedan")
	Kit.box(model, "Paint", -3, 3, 0.8, 2.5, -6.8, 6.8, PAINT)
	wedge(model, "Paint", 0, 2.5, 2.9, -6.8, -2.6, 5.8, PAINT)
	Kit.box(model, "Paint", -2.9, 2.9, 2.5, 2.9, -2.6, 6.7, PAINT)
	wedge(model, "Glass", 0, 2.9, 4.6, -3.2, -1, 5, GLASS)
	Kit.box(model, "Glass", -2.5, 2.5, 2.9, 4.5, -1, 3, GLASS)
	wedge(model, "Glass", 0, 2.9, 4.6, 5, 3, 5, GLASS)
	Kit.box(model, "Paint", -2.4, 2.4, 4.5, 4.7, -1.1, 3.1, PAINT)
	for _, z in { -1, 1.1, 3 } do
		for _, x in { -2.5, 2.4 } do
			Kit.box(model, "Paint", x, x + 0.1, 2.9, 4.6, z - 0.12, z + 0.12, PAINT)
		end
	end
	Kit.box(model, "Bumper", -3.05, 3.05, 0.75, 1.35, -7, -6.6, Styles.Black)
	Kit.box(model, "Bumper", -3.05, 3.05, 0.75, 1.35, 6.6, 7, Styles.Black)
	Kit.box(model, "Grille", -1.4, 1.4, 1.5, 2.1, -6.86, -6.7, Styles.Black)
	addWheels(model, 2.75, -4.3, 4.3, 1.1)
	addLights(model, 3, 1.9, -6.8, 6.8)
end

local function buildPickup(root)
	local model = newVehicle(root, "Pickup")
	Kit.box(model, "Paint", -3.1, 3.1, 1.2, 3, -7.2, 7.2, PAINT)
	Kit.box(model, "Paint", -3, 3, 3, 3.4, -7, -2.6, PAINT)
	wedge(model, "Glass", 0, 3.2, 5.4, -3, -1.6, 5.2, GLASS)
	Kit.box(model, "Glass", -2.6, 2.6, 3, 5.3, -1.6, 1, GLASS)
	Kit.box(model, "Paint", -2.6, 2.6, 5.3, 5.55, -1.7, 1.1, PAINT)
	Kit.box(model, "Paint", -2.65, 2.65, 3, 5.4, 0.9, 1.1, PAINT)
	for _, x in { -3.1, 2.9 } do
		Kit.box(model, "Paint", x, x + 0.2, 3, 4, 1.1, 7.2, PAINT)
	end
	Kit.box(model, "Paint", -2.9, 2.9, 3, 4, 7, 7.2, PAINT)
	Kit.box(model, "Bumper", -3.15, 3.15, 1, 1.6, -7.45, -7.1, Styles.Steel)
	Kit.box(model, "Bumper", -3.15, 3.15, 1, 1.6, 7.1, 7.45, Styles.Steel)
	Kit.box(model, "Grille", -1.6, 1.6, 1.9, 2.7, -7.28, -7.1, Styles.Black)
	addWheels(model, 2.8, -4.6, 4.5, 1.35)
	addLights(model, 3.1, 2.4, -7.2, 7.2)
end

return function()
	local root = Instance.new("Folder")
	root.Name = "Vehicles"
	buildSedan(root)
	buildPickup(root)
	return root
end
