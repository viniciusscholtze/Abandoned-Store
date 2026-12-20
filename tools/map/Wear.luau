--[[
	O tempo sobre a loja: reboco caído, infiltração, forro faltando, ferrugem, piso trincado e
	remendos. Só peças finas, sem colisão e sem sombra, sorteadas com semente fixa.
]]
local Kit = require("./Kit")

local roblox = Kit.roblox
local Instance = roblox.Instance
local Vector3, CFrame, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local Material = Enum.Material

local Wear = {}

local THIN = 0.04

local function look(material, r, g, b, transparency, extra)
	local style = {
		Material = material,
		Color = Color3.fromRGB(r, g, b),
		Transparency = transparency or 0,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	}
	for key, value in extra or {} do
		style[key] = value
	end
	return style
end

local PLASTER_GONE = look(Material.Concrete, 112, 106, 94)
local BRICK = look(Material.Brick, 104, 70, 56)
local DAMP = look(Material.Slate, 74, 60, 36, 0.62)
local MOLD = look(Material.Slate, 30, 36, 24, 0.45)
local GRIME = look(Material.Slate, 34, 30, 22, 0.55)
local CRACK = look(Material.SmoothPlastic, 26, 24, 20)
local RUST = look(Material.CorrodedMetal, 112, 66, 38)
local HOLE = look(Material.SmoothPlastic, 7, 7, 7)
local CABLE = look(Material.SmoothPlastic, 18, 18, 18)
local BARE_FLOOR = look(Material.Concrete, 84, 80, 72)
local PUDDLE = look(Material.SmoothPlastic, 30, 32, 28, 0.45, { Reflectance = 0.22 })
local PAPER = look(Material.SmoothPlastic, 168, 160, 138)
local TAPE = look(Material.SmoothPlastic, 150, 142, 116, 0.12)
local WEED = look(Material.Grass, 58, 70, 38)

--[[
	Um plano de parede: origin é um ponto do chão na face visível, along corre pela parede e normal
	aponta para fora dela. at(a, y, d) devolve o CFrame a "a" studs de origin, com a face para fora.
]]
local function wallPlane(origin, along, normal)
	local base = CFrame.lookAt(origin, origin + normal)
	-- O eixo X local pode apontar contra along.
	local sign = if base.RightVector:Dot(along) > 0 then 1 else -1
	return function(a, y, depth)
		return base * CFrame.new(a * sign, y, -(depth or 0.03))
	end
end

-- Mancha sem cantos: uma esfera achatada contra a superfície.
local function smear(parent, name, size, cframe, style)
	local part = Kit.part(parent, name, size, cframe, style)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Contorno irregular: várias manchas sobrepostas.
local function blotch(parent, name, random, cframe, width, height, style)
	for index = 0, 2 do
		local shift = CFrame.new(random(-0.3, 0.3) * width, random(-0.3, 0.3) * height, 0)
		local size = Vector3.new(width * random(0.55, 1), height * random(0.55, 1), THIN + index * 0.012)
		smear(parent, name, size, cframe * shift * CFrame.Angles(0, 0, random(0, 3)), style)
	end
end

-- Trinca em zigue-zague, do ponto dado para baixo (ou para onde cframe apontar o seu -Y).
local function crack(parent, random, cframe, length, thickness)
	local x, y = 0, 0
	local remaining = length
	while remaining > 0.2 do
		local step = math.min(remaining, random(0.5, 1.4))
		local angle = random(-0.75, 0.75)
		local dx, dy = math.sin(angle) * step, -math.cos(angle) * step
		local at = cframe * CFrame.new(x + dx / 2, y + dy / 2, 0) * CFrame.Angles(0, 0, angle)
		Kit.part(parent, "Crack", Vector3.new(thickness * random(0.5, 1), step + 0.05, THIN), at, CRACK)
		x, y = x + dx, y + dy
		remaining -= step
	end
end

-- spans: trechos { de, até } ao longo da parede em que cabe desgaste.
function Wear.wall(parent, random, origin, along, normal, spans, density)
	local at = wallPlane(origin, along, normal)
	for _, span in spans do
		local length = span[2] - span[1]
		for _ = 1, math.max(1, math.floor(length * density / 8 + 0.5)) do
			local a = random(span[1] + 0.8, span[2] - 0.8)
			local pick = random(0, 1)
			if pick < 0.34 then
				-- Reboco caído, com o tijolo à mostra no meio.
				local y, width, height = random(1.5, 9), random(1, 2.4), random(0.9, 2.2)
				blotch(parent, "Plaster", random, at(a, y), width, height, PLASTER_GONE)
				smear(parent, "Brick", Vector3.new(width * 0.6, height * 0.5, THIN + 0.07), at(a, y), BRICK)
			elseif pick < 0.68 then
				-- Infiltração que escorre do teto.
				local height = random(3, 7.5)
				for strip = 0, 1 do
					local long = height * random(0.5, 1)
					local x = a + strip * random(0.4, 0.9)
					-- O centro fica no teto, e só a metade de baixo aparece.
					smear(parent, "Damp", Vector3.new(random(0.7, 1.5), long * 2, THIN + strip * 0.012), at(x, 14), DAMP)
				end
				blotch(parent, "Mold", random, at(a, 13, 0.05), random(1.2, 2.2), random(0.7, 1.4), MOLD)
			else
				crack(parent, random, at(a, random(7, 13)), random(3, 6), 0.07)
			end
		end
		-- Sujeira que sobe do chão, com o centro na linha do piso.
		local x = span[1]
		while x < span[2] do
			local width = random(4, 8)
			smear(parent, "Grime", Vector3.new(width, random(0.8, 2.4), THIN), at(math.min(x + width * 0.4, span[2] - 0.6), 0), GRIME)
			x += width * 0.75
		end
	end
end

-- Placas do forro que caíram, com fios pendurados. Cada ponto é o centro de uma placa.
function Wear.ceilingHoles(parent, random, y, size, points)
	for index, point in points do
		local x, z = point[1], point[2]
		Kit.box(parent, "Hole", x - size / 2, x + size / 2, y - 0.05, y - 0.02, z - size / 2, z + size / 2, HOLE)
		blotch(parent, "Damp", random, CFrame.new(x + size * 0.6, y - 0.07, z) * CFrame.Angles(math.rad(90), 0, 0), size * 0.8, size * 0.7, DAMP)
		for _ = 1, 3 do
			local length = random(0.8, 3.2)
			local cx, cz = x + random(-0.35, 0.35) * size, z + random(-0.35, 0.35) * size
			Kit.part(parent, "Cable", Vector3.new(0.06, length, 0.06), CFrame.new(cx, y - length / 2, cz) * CFrame.Angles(random(-0.12, 0.12), 0, random(-0.12, 0.12)), CABLE)
		end
		if index % 2 == 1 then
			-- A placa ficou presa por um canto.
			local tile = look(Material.Plaster, 138, 134, 112)
			Kit.part(parent, "Tile", Vector3.new(size * 0.94, 0.1, size * 0.94), CFrame.new(x - size * 0.2, y - size * 0.36, z) * CFrame.Angles(0, 0, math.rad(48)), tile)
		end
	end
end

function Wear.ceilingStains(parent, random, y, points)
	for _, point in points do
		local radius = random(1.4, 2.8)
		for index, scale in { 1, 0.6 } do
			local ring = Kit.part(parent, "Stain", Vector3.new(0.02, radius * 2 * scale, radius * 2 * scale * random(0.75, 1)), CFrame.new(point[1], y - 0.03 - index * 0.012, point[2]) * CFrame.Angles(0, random(0, 3), math.rad(90)), DAMP)
			ring.Shape = Enum.PartType.Cylinder
		end
	end
end

-- Piso: trincas, peças que faltam, poças e papéis pisados.
function Wear.floor(parent, random, x0, x1, z0, z1, y, counts)
	local function spot()
		return random(x0, x1), random(z0, z1)
	end
	for _ = 1, counts.Cracks or 0 do
		local x, z = spot()
		crack(parent, random, CFrame.new(x, y + 0.02, z) * CFrame.Angles(0, random(0, 6.2), 0) * CFrame.Angles(math.rad(90), 0, 0), random(2, 5.5), 0.06)
	end
	for _ = 1, counts.Missing or 0 do
		local x, z = spot()
		x, z = math.floor(x / 2) * 2 + 1, math.floor(z / 2) * 2 + 1
		Kit.box(parent, "BareFloor", x - 1, x + 1, y + 0.005, y + 0.018, z - 1, z + 1, BARE_FLOOR)
	end
	for _ = 1, counts.Puddles or 0 do
		local x, z = spot()
		for _ = 1, 3 do
			local radius = random(0.6, 1.5)
			local puddle = Kit.part(parent, "Puddle", Vector3.new(0.02, radius * 2, radius * 2 * random(0.6, 1)), CFrame.new(x + random(-0.9, 0.9), y + 0.025, z + random(-0.9, 0.9)) * CFrame.Angles(0, random(0, 3), math.rad(90)), PUDDLE)
			puddle.Shape = Enum.PartType.Cylinder
		end
	end
	for _ = 1, counts.Papers or 0 do
		local x, z = spot()
		Kit.part(parent, "Paper", Vector3.new(0.6, 0.02, 0.85), CFrame.new(x, y + 0.03, z) * CFrame.Angles(0, random(0, 6.2), random(-0.05, 0.05)), PAPER)
	end
	for _ = 1, counts.Weeds or 0 do
		local x, z = spot()
		for _ = 1, 3 do
			local tall = random(0.4, 1.2)
			Kit.part(parent, "Weed", Vector3.new(0.07, tall, 0.16), CFrame.new(x + random(-0.3, 0.3), y + tall / 2 - 0.05, z + random(-0.3, 0.3)) * CFrame.Angles(random(-0.4, 0.4), random(0, 3), random(-0.4, 0.4)), WEED)
		end
	end
end

-- Ferrugem na base e nos cantos de algo metálico: cada face é { origem, ao longo, normal, largura }.
function Wear.rust(parent, random, faces, height)
	for _, face in faces do
		local at = wallPlane(face[1], face[2], face[3])
		local x = 0
		while x < face[4] do
			local width = math.min(random(0.3, 1.1), face[4] - x)
			local tall = random(0.15, 1) * height
			smear(parent, "Rust", Vector3.new(width * 1.6, tall * 2, THIN), at(x + width / 2, 0), RUST)
			x += width + random(0.2, 1.2)
		end
	end
end

-- Vidro trincado e remendado com fita, do lado de dentro.
function Wear.glass(parent, random, x, y, z)
	for index = 0, 4 do
		crack(parent, random, CFrame.new(x, y, z) * CFrame.Angles(0, 0, index * 1.26 + random(-0.2, 0.2)), random(1.2, 3), 0.035)
	end
	for _, angle in { 38, -44 } do
		Kit.part(parent, "Tape", Vector3.new(4.6, 0.28, 0.03), CFrame.new(x, y, z - 0.04) * CFrame.Angles(0, 0, math.rad(angle)), TAPE)
	end
end

-- Aviso escrito à mão, preso com fita. cframe de frente para -Z.
function Wear.note(parent, cframe, text)
	local paper = Kit.part(parent, "Note", Vector3.new(1.5, 1, 0.03), cframe * CFrame.Angles(0, 0, math.rad(-5)), PAPER)
	Kit.label(paper, { Enum.NormalId.Front }, text, { TextSize = 13, Color = Color3.fromRGB(120, 22, 18) })
	Kit.part(parent, "Tape", Vector3.new(0.5, 0.16, 0.035), cframe * CFrame.new(0, 0.5, -0.01), TAPE)
end

function Wear.bags(parent, random, x, z, count)
	local bag = look(Material.SmoothPlastic, 16, 17, 18, 0, { Reflectance = 0.05 })
	for _ = 1, count do
		local size = random(1.4, 2.3)
		local part = Kit.part(parent, "Bag", Vector3.new(size, size * 0.8, size * 0.9), CFrame.new(x + random(-1.6, 1.6), size * 0.36 - 0.3, z + random(-1.4, 1.4)) * CFrame.Angles(0, random(0, 3), 0), bag)
		part.Shape = Enum.PartType.Ball
	end
end

return Wear
