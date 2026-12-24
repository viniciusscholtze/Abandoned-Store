--!strict
--[[
	Transforma o Rastejante em aranha: patas longas de joelho alto, abdômen com pelos, presas e um
	punhado de olhos acesos. É o que mais assusta em aranhas, segundo os estudos citados em
	docs/MONSTROS.md. As patas são membros SpiderLeg1 a SpiderLeg8, com o Pivot no quadril.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpiderShape = require(ReplicatedStorage.Modules.SpiderShape)

local SpiderParts = {}

local SHELL, BELLY = Color3.fromRGB(20, 16, 16), Color3.fromRGB(30, 21, 21)
local FANG, GLOW = Color3.fromRGB(62, 43, 30), Color3.fromRGB(255, 34, 22)
-- Olhos: posição em relação ao centro do rosto, em alturas dele, e tamanho em studs.
local EYES = {
	{ Vector3.new(-0.16, 0.3, -0.27), 0.1 },
	{ Vector3.new(0.05, 0.36, -0.22), 0.075 },
	{ Vector3.new(0.25, 0.26, -0.28), 0.105 },
	{ Vector3.new(-0.26, 0.12, -0.24), 0.07 },
	{ Vector3.new(0.35, 0.08, -0.24), 0.075 },
	{ Vector3.new(0.05, 0.18, -0.38), 0.055 },
}
local BRISTLES = 14

local function piece(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, cframe
	part.Color, part.Material = color, material
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Massless, part.CastShadow = true, false
	-- Esticada, a esfera vira um gomo que afina nas pontas.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = parent
	return part
end

local function addLegs(model: Model)
	for index, leg in SpiderShape.Legs do
		local limb = Instance.new("Model")
		limb.Name = `SpiderLeg{index}`
		local pivot = Instance.new("Part")
		pivot.Name, pivot.Size, pivot.Transparency = "Pivot", Vector3.one * 0.2, 1
		pivot.CFrame = CFrame.new(leg.Hip)
		pivot.Anchored, pivot.CanCollide, pivot.CanQuery, pivot.CanTouch = true, false, false, false
		pivot.Parent = limb
		limb.PrimaryPart = pivot
		local femur, tibia, tarsus = SpiderShape.solve(leg.Hip, leg.Foot, -Vector3.yAxis)
		piece("Femur", SpiderShape.Sizes.Femur, femur, SHELL, Enum.Material.Slate, limb)
		piece("Tibia", SpiderShape.Sizes.Tibia, tibia, BELLY, Enum.Material.Slate, limb)
		piece("Tarsus", SpiderShape.Sizes.Tarsus, tarsus, SHELL, Enum.Material.Slate, limb)
		limb.Parent = model
	end
end

local function addAbdomen(body: Instance)
	local center, size = CFrame.new(0, -2.75, 2.5) * CFrame.Angles(math.rad(-14), 0, 0), Vector3.new(2.3, 2.1, 3.3)
	piece("Abdomen", size, center, BELLY, Enum.Material.Slate, body)
	piece("AbdomenMark", size * Vector3.new(0.5, 0.35, 0.6), center * CFrame.new(0, -size.Y * 0.36, 0), Color3.fromRGB(74, 12, 12), Enum.Material.Slate, body)
	local random = Random.new(8)
	for _ = 1, BRISTLES do
		local direction = random:NextUnitVector()
		direction = Vector3.new(direction.X, -math.abs(direction.Y), direction.Z) -- do lado de fora
		local at = (center * CFrame.new(direction * size * 0.47)).Position
		local out = center:VectorToWorldSpace(direction) + Vector3.new(0, 0, 0.5)
		local length = random:NextNumber(0.5, 1)
		piece("Bristle", Vector3.new(0.06, 0.06, length), CFrame.lookAt(at, at + out) * CFrame.new(0, 0, -length * 0.4), SHELL, Enum.Material.Slate, body)
	end
end

-- face: o centro do rosto, de pé e de frente para -Z.
local function addFace(face: CFrame, height: number, head: Instance)
	for _, eye in EYES do
		local at, size = eye[1] :: Vector3, eye[2] :: number
		piece("Eye", Vector3.one * size, face * CFrame.new(at * height), GLOW, Enum.Material.Neon, head)
	end
	for _, side in { -1, 1 } do
		local root = face * CFrame.new(side * height * 0.2, -height * 0.2, -height * 0.32)
		local base = root * CFrame.Angles(math.rad(62), 0, side * math.rad(8))
		piece("Fang", Vector3.new(0.3, 0.3, 0.75), base * CFrame.new(0, 0, -0.25), SHELL, Enum.Material.Slate, head)
		local tip = base * CFrame.new(0, 0, -0.52) * CFrame.Angles(math.rad(-128), side * math.rad(14), 0)
		piece("Fang", Vector3.new(0.13, 0.13, 0.8), tip * CFrame.new(0, 0, -0.34), FANG, Enum.Material.SmoothPlastic, head)
	end
end

-- model com a raiz na origem, já com o corpo esculpido.
function SpiderParts.add(model: Model, head: Instance, body: Instance, face: CFrame, faceHeight: number)
	addLegs(model)
	addAbdomen(body)
	addFace(face, faceHeight, head)
end

return SpiderParts
