--[[
	Criaturas, de frente para -Z e com a raiz (Root) no ponto de apoio. Cada membro é um modelo
	com pivô na articulação; o CreatureController de cada cliente os anima em relação à raiz.
]]
local Kit = require("./Kit")
local Tags = require("../../src/shared/Configs/Tags")

local roblox = Kit.roblox
local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local Enum = roblox.Enum
local Material = Enum.Material

local function style(material, r, g, b, extra)
	local result = { Material = material, Color = Color3.fromRGB(r, g, b), CanCollide = false, CanQuery = false }
	for key, value in extra or {} do
		result[key] = value
	end
	return result
end

local SKIN = style(Material.Sand, 186, 176, 164)
local DEAD_SKIN = style(Material.Sand, 132, 124, 116)
-- Escura, para o rastejante não se confundir com o forro claro.
local CEILING_SKIN = style(Material.Sand, 58, 48, 45)
-- Sem Fabric nas cores escuras: os fios claros da textura viram pontinhos brancos.
local SUIT = style(Material.Rubber, 34, 34, 40)
local SHIRT = style(Material.Fabric, 176, 172, 160)
local TIE = style(Material.Fabric, 84, 18, 22)
local VEST = style(Material.Rubber, 30, 84, 50)
-- Fosco: plástico refletiria a luz e os olhos pareceriam de boneco.
local VOID = style(Material.Rubber, 4, 4, 5)
local EYE = style(Material.Neon, 236, 226, 190)
local BADGE = style(Material.SmoothPlastic, 226, 226, 216)

local function newCreature(root, name)
	local model = Kit.model(root, name)
	model:AddTag(Tags.Creature)
	-- Chega inteira aos clientes: sem isso, um membro atrasado ficaria sem animação.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = Kit.part(model, "Root", Vector3.new(1, 1, 1), CFrame.new(), { Transparency = 1, CanCollide = false, CanQuery = false })
	model.PrimaryPart = base
	return model
end

local function limb(model, name, x, y, z)
	local part = Kit.model(model, name)
	local pivot =
		Kit.part(part, "Pivot", Vector3.new(0.2, 0.2, 0.2), CFrame.new(x, y, z), { Transparency = 1, CanCollide = false, CanQuery = false })
	part.PrimaryPart = pivot
	return part
end

local function ball(parent, x, y, z, sx, sy, sz, look)
	local part = Kit.part(parent, "Flesh", Vector3.new(sx, sy, sz), CFrame.new(x, y, z), look)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Osso de um ponto a outro, mais fino na ponta de baixo.
local function bone(parent, from, to, thickness, look)
	local length = (to - from).Magnitude
	local part = Kit.part(
		parent,
		"Bone",
		Vector3.new(length, thickness, thickness),
		CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0),
		look
	)
	part.Shape = Enum.PartType.Cylinder
	ball(parent, from.X, from.Y, from.Z, thickness * 1.15, thickness * 1.15, thickness * 1.15, look)
	return part
end

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

-- Mão de dedos compridos, apontados para a direção dada.
local function hand(parent, at, direction, look)
	ball(parent, at.X, at.Y, at.Z, 0.5, 0.6, 0.4, look)
	for index = -1, 2 do
		local side = v(index * 0.14 - 0.07, 0, 0)
		bone(parent, at + side, at + side * 2 + direction * (1.1 + index % 2 * 0.25), 0.12, look)
	end
end

local function socketFace(parent, y, z, spread)
	for _, side in { -1, 1 } do
		ball(parent, side * spread, y, z, 0.42, 0.6, 0.3, VOID)
	end
end

local function buildManager(root)
	local model = newCreature(root, "Manager")
	local body = limb(model, "Body", 0, 5, 0)
	for _, side in { -1, 1 } do
		bone(body, v(side * 0.55, 5.2, 0), v(side * 0.6, 2.6, -0.25), 0.8, SUIT)
		bone(body, v(side * 0.6, 2.6, -0.25), v(side * 0.6, 0.1, 0.1), 0.62, SUIT)
		Kit.part(body, "Shoe", v(0.7, 0.35, 1.5), CFrame.new(side * 0.6, 0.18, -0.3), VOID)
	end
	Kit.part(body, "Hips", v(1.9, 1.2, 1.1), CFrame.new(0, 5.4, 0), SUIT)
	Kit.part(body, "Waist", v(1.7, 2.2, 1), CFrame.new(0, 6.9, -0.15) * CFrame.Angles(math.rad(-6), 0, 0), SUIT)
	Kit.part(body, "Chest", v(2.6, 2.2, 1.3), CFrame.new(0, 8.8, -0.5) * CFrame.Angles(math.rad(-14), 0, 0), SUIT)
	Kit.part(body, "Shirt", v(0.8, 3.6, 0.1), CFrame.new(0, 8, -0.98) * CFrame.Angles(math.rad(-10), 0, 0), SHIRT)
	Kit.part(body, "Tie", v(0.28, 3.1, 0.1), CFrame.new(0, 8, -1.08) * CFrame.Angles(math.rad(-10), 0, 0), TIE)
	-- Crachá em branco.
	Kit.part(body, "Badge", v(0.6, 0.38, 0.08), CFrame.new(-0.8, 8.9, -1.2) * CFrame.Angles(math.rad(-14), 0, 0), BADGE)
	for _, side in { -1, 1 } do
		local arm = limb(model, if side < 0 then "LeftArm" else "RightArm", side * 1.5, 9.6, -0.7)
		bone(arm, v(side * 1.5, 9.6, -0.7), v(side * 1.9, 6.4, -0.7), 0.62, SUIT)
		bone(arm, v(side * 1.9, 6.4, -0.7), v(side * 1.8, 3.3, -1.1), 0.5, SUIT)
		hand(arm, v(side * 1.8, 3.1, -1.1), v(0, -1, -0.1), SKIN)
	end
	local head = limb(model, "Head", 0, 9.9, -0.9)
	bone(head, v(0, 9.8, -0.8), v(0, 10.9, -1.25), 0.5, SKIN)
	ball(head, 0, 11.6, -1.4, 1.35, 1.95, 1.45, SKIN)
	socketFace(head, 11.75, -2, 0.3)
	ball(head, 0, 11, -1.98, 0.5, 0.28, 0.25, VOID)
end

local function buildStocker(root)
	local model = newCreature(root, "Stocker")
	local body = limb(model, "Body", 0, 3.6, 0)
	for _, side in { -1, 1 } do
		bone(body, v(side * 0.45, 3.8, 0), v(side * 0.5, 2, -0.3), 0.6, SUIT)
		bone(body, v(side * 0.5, 2, -0.3), v(side * 0.5, 0.1, 0.1), 0.48, SUIT)
		Kit.part(body, "Shoe", v(0.55, 0.3, 1.1), CFrame.new(side * 0.5, 0.15, -0.2), VOID)
	end
	Kit.part(body, "Hips", v(1.5, 0.9, 0.9), CFrame.new(0, 4, 0), SUIT)
	-- Costas curvas sob o colete.
	Kit.part(body, "Waist", v(1.4, 1.6, 0.9), CFrame.new(0, 5.1, 0.1) * CFrame.Angles(math.rad(-10), 0, 0), VEST)
	Kit.part(body, "Chest", v(2, 1.9, 1.15), CFrame.new(0, 6.5, -0.35) * CFrame.Angles(math.rad(-28), 0, 0), VEST)
	for index = 0, 4 do
		ball(body, 0, 4.9 + index * 0.55, 0.62 - index * 0.14, 0.3, 0.34, 0.3, DEAD_SKIN)
	end
	for _, side in { -1, 1 } do
		local arm = limb(model, if side < 0 then "LeftArm" else "RightArm", side * 1.15, 7.1, -0.8)
		bone(arm, v(side * 1.15, 7.1, -0.8), v(side * 1.7, 4, -0.9), 0.42, DEAD_SKIN)
		bone(arm, v(side * 1.7, 4, -0.9), v(side * 1.2, 1.2, -1.8), 0.34, DEAD_SKIN)
		hand(arm, v(side * 1.2, 1.1, -1.85), v(0, -0.55, -0.8), DEAD_SKIN)
	end
	local head = limb(model, "Head", 0, 7.3, -0.9)
	bone(head, v(0, 7.2, -0.8), v(0, 7.7, -1.35), 0.4, DEAD_SKIN)
	ball(head, 0, 8, -1.65, 1.1, 1.3, 1.3, DEAD_SKIN)
	socketFace(head, 8.05, -2.2, 0.26)
	-- Boca aberta até o peito.
	ball(head, 0, 7.45, -2.1, 0.46, 0.95, 0.4, VOID)
end

local function buildWatcher(root)
	local model = newCreature(root, "Watcher")
	local coat = style(Material.Rubber, 18, 18, 22)
	local body = limb(model, "Body", 0, 4, 0)
	Kit.part(body, "Coat", v(1.7, 4.4, 1.1), CFrame.new(0, 2.5, 0), coat)
	Kit.part(body, "Waist", v(1.5, 1.8, 1), CFrame.new(0, 5.3, 0), coat)
	Kit.part(body, "Chest", v(2.2, 1.9, 1.15), CFrame.new(0, 7, 0), coat)
	for _, side in { -1, 1 } do
		bone(body, v(side * 0.4, 0.6, 0), v(side * 0.4, 0, 0), 0.4, VOID)
		local arm = limb(model, if side < 0 then "LeftArm" else "RightArm", side * 1.25, 7.6, 0)
		bone(arm, v(side * 1.25, 7.6, 0), v(side * 1.4, 4.9, 0), 0.5, coat)
		bone(arm, v(side * 1.4, 4.9, 0), v(side * 1.35, 2.2, -0.15), 0.4, coat)
		hand(arm, v(side * 1.35, 2, -0.15), v(0, -1, 0), DEAD_SKIN)
	end
	local head = limb(model, "Head", 0, 8, 0)
	bone(head, v(0, 7.8, 0), v(0, 8.6, -0.1), 0.4, DEAD_SKIN)
	ball(head, 0, 9.2, -0.15, 1.1, 1.5, 1.2, DEAD_SKIN)
end

-- Dobrado entre as caixas: muitos braços e uma cabeça baixa demais.
local function buildCargo(root)
	local model = newCreature(root, "Cargo")
	local body = limb(model, "Body", 0, 1.5, 0)
	ball(body, 0, 2.2, 1, 3.4, 3.2, 3, DEAD_SKIN)
	for index = -2, 2 do
		bone(body, v(index * 0.6, 3.3, 0.4), v(index * 0.75, 1, -0.6), 0.22, SKIN)
	end
	for index, arm in
		{
			{ v(-1.4, 2.8, 0), v(-3.2, 5.4, -0.8), v(-3.4, 1.6, -2.4) },
			{ v(1.4, 2.8, 0), v(3.3, 5.9, -0.4), v(3.1, 2.2, -2.6) },
			{ v(-1.1, 1.6, -0.6), v(-2.2, 3.4, -2), v(-1.4, 0.3, -3.6) },
			{ v(1.1, 1.6, -0.6), v(2, 3.6, -1.8), v(1.5, 0.3, -3.4) },
		}
	do
		local part = limb(model, `Arm{index}`, arm[1].X, arm[1].Y, arm[1].Z)
		bone(part, arm[1], arm[2], 0.5, DEAD_SKIN)
		bone(part, arm[2], arm[3], 0.36, DEAD_SKIN)
		hand(part, arm[3], v(0, -0.3, -0.9), DEAD_SKIN)
	end
	local head = limb(model, "Head", 0, 2.6, -0.6)
	bone(head, v(0, 2.6, -0.4), v(0.3, 2.1, -1.6), 0.5, DEAD_SKIN)
	ball(head, 0.35, 2.1, -2, 1.4, 1.3, 1.5, DEAD_SKIN)
	for _, side in { -1, 1 } do
		ball(head, 0.35 + side * 0.32, 2.25, -2.68, 0.16, 0.16, 0.1, EYE)
	end
	ball(head, 0.35, 1.65, -2.6, 0.8, 0.22, 0.3, VOID)
end

-- Pendurado no teto: a raiz fica no teto e o corpo, abaixo dela.
local function buildCrawler(root)
	local model = newCreature(root, "Crawler")
	local body = limb(model, "Body", 0, -1.6, 0)
	ball(body, 0, -1.7, 0, 1.5, 1, 3.4, CEILING_SKIN)
	for index = 0, 5 do
		ball(body, 0, -2.2, -1.4 + index * 0.5, 0.26, 0.34, 0.26, SKIN)
	end
	for index, leg in
		{
			{ v(-0.6, -1.6, -1.3), v(-2.3, -2.8, -2), v(-2.9, -0.1, -2.8) },
			{ v(0.6, -1.6, -1.3), v(2.3, -2.8, -2), v(2.9, -0.1, -2.8) },
			{ v(-0.6, -1.6, 1.3), v(-2.2, -2.8, 1.8), v(-2.8, -0.1, 2.9) },
			{ v(0.6, -1.6, 1.3), v(2.2, -2.8, 1.8), v(2.8, -0.1, 2.9) },
		}
	do
		local part = limb(model, `Arm{index}`, leg[1].X, leg[1].Y, leg[1].Z)
		bone(part, leg[1], leg[2], 0.38, CEILING_SKIN)
		bone(part, leg[2], leg[3], 0.28, CEILING_SKIN)
	end
	local head = limb(model, "Head", 0, -1.8, -1.6)
	ball(head, 0, -2.2, -2.2, 1, 1.2, 1.1, SKIN)
	socketFace(head, -2.3, -2.7, 0.24)
	ball(head, 0, -1.8, -2.7, 0.4, 0.5, 0.25, VOID)
end

-- O Funcionário: avental da loja, crachá do corredor 7, boné sobre os olhos e dentes demais.
-- É o único que anda, então as pernas são membros separados do corpo.
local function buildEmployee(root)
	local model = newCreature(root, "Employee")
	local apron = style(Material.Rubber, 26, 92, 54)
	local shirt = style(Material.Sand, 150, 146, 132)
	local tooth = style(Material.SmoothPlastic, 226, 218, 190)
	local body = limb(model, "Body", 0, 3.7, 0)
	Kit.part(body, "Hips", v(1.5, 0.9, 0.9), CFrame.new(0, 3.9, 0), SUIT)
	Kit.part(body, "Waist", v(1.5, 1.6, 0.9), CFrame.new(0, 5, 0), shirt)
	Kit.part(body, "Chest", v(2.1, 1.7, 1.1), CFrame.new(0, 6.4, -0.12) * CFrame.Angles(math.rad(-10), 0, 0), shirt)
	Kit.part(body, "Apron", v(1.6, 3.9, 0.12), CFrame.new(0, 4.7, -0.56) * CFrame.Angles(math.rad(-3), 0, 0), apron)
	Kit.part(body, "Strap", v(1.2, 1, 0.12), CFrame.new(0, 6.9, -0.72) * CFrame.Angles(math.rad(-10), 0, 0), apron)
	local badge = Kit.part(body, "Badge", v(0.62, 0.4, 0.08), CFrame.new(0.42, 6.3, -0.8) * CFrame.Angles(math.rad(-10), 0, 0), BADGE)
	Kit.label(badge, { Enum.NormalId.Front }, "7", { TextSize = 15, Color = VOID.Color })
	for _, side in { -1, 1 } do
		local name = if side < 0 then "Left" else "Right"
		local leg = limb(model, name .. "Leg", side * 0.45, 3.7, 0)
		bone(leg, v(side * 0.45, 3.7, 0), v(side * 0.5, 1.9, -0.18), 0.66, SUIT)
		bone(leg, v(side * 0.5, 1.9, -0.18), v(side * 0.5, 0.2, 0.08), 0.52, SUIT)
		Kit.part(leg, "Shoe", v(0.6, 0.32, 1.2), CFrame.new(side * 0.5, 0.16, -0.22), VOID)
		local arm = limb(model, name .. "Arm", side * 1.2, 7, -0.2)
		bone(arm, v(side * 1.2, 7, -0.2), v(side * 1.45, 4.7, -0.1), 0.5, shirt)
		bone(arm, v(side * 1.45, 4.7, -0.1), v(side * 1.4, 2.5, -0.45), 0.34, DEAD_SKIN)
		hand(arm, v(side * 1.4, 2.3, -0.5), v(0, -1, -0.15), DEAD_SKIN)
	end
	local head = limb(model, "Head", 0, 7.2, -0.25)
	bone(head, v(0, 7.1, -0.2), v(0, 7.7, -0.45), 0.42, DEAD_SKIN)
	ball(head, 0, 8.15, -0.6, 1.2, 1.45, 1.25, DEAD_SKIN)
	-- A boca vai de orelha a orelha.
	ball(head, 0, 7.85, -1.05, 1.02, 0.5, 0.5, VOID)
	for index = -3, 3 do
		local x = index * 0.125
		local z = -1.28 + math.abs(index) * 0.035
		Kit.part(head, "Tooth", v(0.1, 0.17, 0.06), CFrame.new(x, 7.95 + math.abs(index) * 0.02, z), tooth)
		Kit.part(head, "Tooth", v(0.1, 0.15, 0.06), CFrame.new(x, 7.76 + math.abs(index) * 0.03, z), tooth)
	end
	-- Boné enterrado até onde deveriam estar os olhos.
	ball(head, 0, 8.55, -0.55, 1.36, 0.95, 1.42, apron)
	Kit.part(head, "Peak", v(1.15, 0.1, 0.8), CFrame.new(0, 8.36, -1.4) * CFrame.Angles(math.rad(-14), 0, 0), apron)
end

-- A Fila: um corpo largo com várias cabeças. Simples, porque só aparece se o CreatureBuilder falhar.
local function buildQueue(root)
	local model = newCreature(root, "Queue")
	local coat = style(Material.Rubber, 60, 54, 46)
	local body = limb(model, "Body", 0, 4, 0)
	Kit.part(body, "Trunk", v(3, 4, 2), CFrame.new(0, 6, 0) * CFrame.Angles(math.rad(-12), 0, 0), coat)
	for index, at in { { -1.2, 7.8, -0.9 }, { 1.3, 7.6, -0.8 }, { -0.6, 6.2, -1.3 }, { 0.8, 5.6, -1.3 } } do
		local extra = limb(model, "ExtraHead" .. index, at[1], at[2], at[3] + 0.5)
		ball(extra, at[1], at[2], at[3], 1, 1.3, 1, DEAD_SKIN)
		ball(extra, at[1], at[2] - 0.25, at[3] - 0.4, 0.5, 0.6, 0.4, VOID)
	end
	for _, side in { -1, 1 } do
		local name = if side < 0 then "Left" else "Right"
		local leg = limb(model, name .. "Leg", side * 0.8, 4, 0)
		bone(leg, v(side * 0.8, 4, 0), v(side * 0.9, 0.2, 0), 0.8, SUIT)
		local arm = limb(model, name .. "Arm", side * 1.6, 7.4, -0.3)
		bone(arm, v(side * 1.6, 7.4, -0.3), v(side * 1.9, 3.4, -1.4), 0.45, DEAD_SKIN)
		hand(arm, v(side * 1.9, 3.2, -1.5), v(0, -1, -0.3), DEAD_SKIN)
	end
	local head = limb(model, "Head", 0, 8.2, -0.4)
	ball(head, 0, 9, -0.9, 1.2, 1.5, 1.2, DEAD_SKIN)
	ball(head, 0, 8.6, -1.35, 0.6, 0.8, 0.5, VOID)
end

return function()
	local root = Instance.new("Folder")
	root.Name = "Creatures"
	buildManager(root)
	buildStocker(root)
	buildWatcher(root)
	buildCargo(root)
	buildCrawler(root)
	buildEmployee(root)
	buildQueue(root)
	return root
end
