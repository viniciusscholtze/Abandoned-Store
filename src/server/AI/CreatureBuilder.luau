--!strict
--[[
	Refaz as criaturas de ServerStorage/Creatures com corpos humanos deformados (ver
	Data/CreatureLooks), no começo do servidor. Se um corpo não carregar, fica o modelo simples que
	veio no mapa.

	Cada criatura continua sendo um modelo por membro, com o Pivot na junta: é assim que o
	CreatureController de cada cliente a anima. FaceHeight diz a altura do rosto.
]]
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local CreatureLooks = require(ServerScriptService.Data.CreatureLooks)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local CreatureDresser = require(script.Parent.CreatureDresser)

type Look = CreatureLooks.Look
type Joint = { Name: string, Parent: string, Child: string }

local CreatureBuilder = {}

local ATTEMPTS = 3
local VOID = Color3.fromRGB(4, 3, 4)
local TOOTH = Color3.fromRGB(198, 182, 132)
local GUM = Color3.fromRGB(70, 18, 20)
local BLOOD = Color3.fromRGB(52, 6, 8)
local BRUISE = Color3.fromRGB(44, 22, 34)
local GRIME = Color3.fromRGB(26, 22, 16)

-- Do quadril para fora, para cada peça já encontrar a anterior no lugar.
local JOINTS: { Joint } = {
	{ Name = "Waist", Parent = "LowerTorso", Child = "UpperTorso" },
	{ Name = "Neck", Parent = "UpperTorso", Child = "Head" },
}
for _, side in { "Left", "Right" } do
	for _, joint in
		{
			{ "Shoulder", "UpperTorso", "UpperArm" },
			{ "Elbow", "UpperArm", "LowerArm" },
			{ "Wrist", "LowerArm", "Hand" },
			{ "Hip", "LowerTorso", "UpperLeg" },
			{ "Knee", "UpperLeg", "LowerLeg" },
			{ "Ankle", "LowerLeg", "Foot" },
		}
	do
		local isTorso = joint[2]:find("Torso") ~= nil
		table.insert(JOINTS, {
			Name = side .. joint[1],
			Parent = if isTorso then joint[2] else side .. joint[2],
			Child = side .. joint[3],
		})
	end
end

local function getRig(outfitId: number): Model
	local problem: any = nil
	for attempt = 1, ATTEMPTS do
		local ok, result = pcall(function()
			local description = Players:GetHumanoidDescriptionFromOutfitIdAsync(outfitId)
			return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
		end)
		if ok then
			return result
		end
		problem = result
		task.wait(attempt)
	end
	error(problem)
end

local function getScale(look: Look, part: string): Vector3
	local scale = look.Scale
	local group = if part == "Head"
		then scale.Head
		elseif part:find("Torso") then scale.Torso
		elseif part:find("Hand") then scale.Hands
		elseif part:find("Arm") then scale.Arms
		else scale.Legs
	return group or Vector3.one
end

local function getColor(look: Look, part: string): Color3
	local colors = look.Colors
	return Color3.fromHex(
		if part == "Head"
			then colors.Head
			elseif part:find("Torso") then colors.Torso
			elseif part:find("UpperArm") then colors.Sleeves
			elseif part:find("Hand") then (if look.Tie then colors.Head else colors.Arms)
			elseif part:find("Arm") then colors.Arms
			elseif part:find("Foot") then colors.Feet
			else colors.Legs
	)
end

local function toAngles(degrees: Vector3?): CFrame
	local angles = degrees or Vector3.zero
	return CFrame.Angles(0, math.rad(angles.Y), 0)
		* CFrame.Angles(0, 0, math.rad(angles.Z))
		* CFrame.Angles(math.rad(angles.X), 0, 0)
end

-- A que membro da criatura cada peça pertence.
local function getLimbName(look: Look, part: string): string
	local side = if part:find("Left") then "Left" else "Right"
	if part == "Head" then
		return "Head"
	elseif part:find("Torso") then
		return "Body"
	elseif part:find("Hand") or part:find("Arm") then
		return side .. "Arm"
	end
	-- O controlador balança "Leg"; no teto, as quatro patas se mexem como braços.
	return if look.OnCeiling then side .. "ArmBack" else side .. "Leg"
end

local function prepare(part: BasePart)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Massless = true
end

local function ball(size: Vector3, color: Color3, cframe: CFrame, parent: Instance, material: Enum.Material?): BasePart
	local part = Instance.new("Part")
	part.Name = "Feature"
	part.Size, part.Color, part.CFrame = size, color, cframe
	part.Material = material or Enum.Material.Sand
	part.CastShadow = false
	prepare(part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = parent
	return part
end

local function block(size: Vector3, color: Color3, cframe: CFrame, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "Feature"
	part.Size, part.Color, part.CFrame = size, color, cframe
	part.Material = Enum.Material.SmoothPlastic
	part.CastShadow = false
	prepare(part)
	part.Parent = parent
	return part
end

-- Peças da boca: o susto de tela inteira as afasta para abri-la (ver JumpscareController).
local function mouthBall(size: Vector3, color: Color3, cframe: CFrame, parent: Instance, isWet: boolean?)
	local part = ball(size, color, cframe, parent, if isWet then Enum.Material.SmoothPlastic else nil)
	part.Reflectance = if isWet then 0.06 else 0
	part:SetAttribute("Mouth", true)
end

-- Dentes finos e tortos, em arco, que nascem de dentro da gengiva.
local function addTeeth(head: CFrame, center: Vector3, width: number, height: number, count: number, length: number, parent: Instance)
	local random = Random.new(count * 31)
	for _, direction in { 1, -1 } do
		for index = 1, count do
			if random:NextNumber() < 0.1 then
				continue -- falta um
			end
			local across = (index - (count + 1) / 2) / ((count - 1) / 2)
			local arch = math.sqrt(math.max(0.08, 1 - across * across * 0.92))
			local tall = length * random:NextNumber(0.7, 1.7)
			local size = Vector3.new(width / count * random:NextNumber(0.75, 1.05), tall, 0.085)
			local position = center
				+ Vector3.new(across * width * 0.47, direction * (height * 0.5 * arch - tall * 0.3), math.abs(across) ^ 2 * 0.16)
			local tilt = CFrame.Angles(direction * 0.22, -across * 0.7, random:NextNumber(-0.22, 0.22))
			local shade = random:NextNumber(0.6, 1)
			local color = Color3.new(TOOTH.R * shade, TOOTH.G * shade * 0.97, TOOTH.B * shade * 0.82)
			mouthBall(size, color, head * CFrame.new(position) * tilt, parent, true)
		end
	end
end

-- Fios de pele que ainda prendem o maxilar, e sangue seco escorrido.
local function addStrands(look: Look, head: CFrame, center: Vector3, width: number, height: number, parent: Instance)
	local random = Random.new(77)
	local skin = Color3.fromHex(look.Colors.Head)
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			local x = side * width * (0.53 - index * 0.075)
			local size = Vector3.new(0.035, height * random:NextNumber(0.7, 0.98), 0.035)
			mouthBall(size, skin:Lerp(GUM, 0.35 + index * 0.15), head * CFrame.new(center + Vector3.new(x, 0, 0.05)) * CFrame.Angles(0, 0, side * 0.1), parent)
		end
	end
	for _ = 1, 5 do
		local size = Vector3.new(random:NextNumber(0.05, 0.11), random:NextNumber(0.2, 0.5), 0.05)
		local at = center + Vector3.new(random:NextNumber(-0.4, 0.4) * width, -height * 0.5 - size.Y * 0.4, 0.06)
		mouthBall(size, BLOOD, head * CFrame.new(at), parent, true)
	end
end

local function addMouth(look: Look, head: CFrame, size: Vector3, center: Vector3, width: number, height: number, teeth: number, parent: Instance)
	local inside = center + Vector3.new(0, 0, size.Z * 0.04)
	mouthBall(Vector3.new(width * 1.2, height * 1.14, size.Z * 0.4), GUM, head * CFrame.new(inside), parent, true)
	mouthBall(Vector3.new(width, height, size.Z * 0.46), VOID, head * CFrame.new(center), parent)
	-- Língua, no fundo.
	local tongue = center + Vector3.new(0, -height * 0.26, -size.Z * 0.17)
	mouthBall(Vector3.new(width * 0.5, height * 0.2, size.Z * 0.2), BLOOD:Lerp(GUM, 0.4), head * CFrame.new(tongue), parent, true)
	addTeeth(head, center + Vector3.new(0, 0, -size.Z * 0.2), width, height, teeth, size.Y * 0.12, parent)
	addStrands(look, head, center + Vector3.new(0, 0, -size.Z * 0.16), width, height, parent)
end

local function addEyes(look: Look, head: CFrame, size: Vector3, front: number, parent: Instance)
	local skin = Color3.fromHex(look.Colors.Head)
	for _, side in { -1, 1 } do
		-- Um olho um pouco mais baixo e maior que o outro.
		local scale = if side < 0 then 1.12 else 0.94
		local at = head * CFrame.new(side * size.X * 0.21, size.Y * (if side < 0 then 0.05 else 0.08), front)
		ball(Vector3.new(size.X * 0.4, size.Y * 0.28, size.Z * 0.2) * scale, skin:Lerp(BRUISE, 0.75), at * CFrame.new(0, 0, size.Z * 0.02), parent)
		ball(Vector3.new(size.X * 0.29, size.Y * 0.2, size.Z * 0.24) * scale, VOID, at, parent)
		if look.Face.Eyes == "Pinpoints" then
			local glow = at * CFrame.new(0, 0, -size.Z * 0.115)
			ball(Vector3.one * size.X * 0.05, Color3.fromRGB(236, 226, 190), glow, parent, Enum.Material.Neon)
		else
			-- Escorreu.
			local tear = at * CFrame.new(0, -size.Y * 0.19, size.Z * 0.02)
			ball(Vector3.new(size.X * 0.06, size.Y * 0.3, size.Z * 0.1), VOID:Lerp(BLOOD, 0.5), tear, parent)
		end
	end
end

local function addFace(look: Look, head: CFrame, size: Vector3, parent: Instance)
	local front = -size.Z * 0.43
	if look.Face.Eyes ~= "None" then
		addEyes(look, head, size, front, parent)
	end
	if look.Face.Mouth == "Scream" then
		-- O maxilar caiu muito além do que deveria.
		addMouth(look, head, size, Vector3.new(0, -size.Y * 0.4, front + size.Z * 0.02), size.X * 0.52, size.Y * 0.62, 9, parent)
	elseif look.Face.Mouth == "Grin" then
		addMouth(look, head, size, Vector3.new(0, -size.Y * 0.16, front + size.Z * 0.06), size.X * 0.94, size.Y * 0.34, 15, parent)
	end
end

-- Sujeira e sangue na roupa, sempre nos mesmos lugares para cada criatura.
local function addStains(frames: { [string]: CFrame }, parts: { [string]: BasePart }, look: Look, body: Model)
	local random = Random.new(look.Body % 9973 + #look.Colors.Torso)
	for _, name in { "UpperTorso", "LowerTorso" } do
		local size = parts[name].Size * getScale(look, name)
		for _ = 1, 4 do
			local extent = Vector3.new(random:NextNumber(0.2, 0.55), random:NextNumber(0.25, 0.8), 0.12)
			local side = if random:NextNumber() < 0.75 then -1 else 1
			local at = Vector3.new(random:NextNumber(-0.32, 0.32) * size.X, random:NextNumber(-0.35, 0.35) * size.Y, side * size.Z * 0.44)
			local stain = ball(extent, if random:NextNumber() < 0.6 then BLOOD else GRIME, frames[name] * CFrame.new(at), body)
			stain.Name = "Stain"
		end
	end
end

local function addHair(look: Look, source: Model, head: CFrame, parent: Instance)
	local original = source:FindFirstChild("Head") :: BasePart
	local scale = look.HairScale or 1
	for _, accessory in source:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			local weld = handle:FindFirstChild("AccessoryWeld")
			local offset = if weld and weld:IsA("Weld")
				then weld.C1 * weld.C0:Inverse()
				else original.CFrame:ToObjectSpace(handle.CFrame)
			local hair = handle:Clone()
			hair:ClearAllChildren()
			for _, child in handle:GetChildren() do
				if child:IsA("SpecialMesh") then
					local mesh = child:Clone()
					mesh.Scale *= scale
					mesh.TextureId = ""
					mesh.Parent = hair
				end
			end
			if hair:IsA("MeshPart") then
				hair.TextureID = ""
				hair.Size *= scale
			end
			hair.Name = "Hair"
			hair.Color = Color3.fromHex(look.HairColor or "101010")
			hair.Material = Enum.Material.Sand
			prepare(hair)
			hair.CFrame = head * (offset.Rotation + offset.Position * scale)
			hair.Parent = parent
		end
	end
end

local function getLimb(model: Model, name: string): Model
	local limb = model:FindFirstChild(name)
	if limb and limb:IsA("Model") then
		return limb
	end
	local created = Instance.new("Model")
	created.Name = name
	created.Parent = model
	return created
end

local function setPivot(limb: Model, position: Vector3)
	local pivot = Instance.new("Part")
	pivot.Name = "Pivot"
	pivot.Size = Vector3.one * 0.2
	pivot.Transparency = 1
	pivot.CFrame = CFrame.new(position)
	prepare(pivot)
	pivot.Parent = limb
	limb.PrimaryPart = pivot
end

-- Posição de cada peça e de cada junta, com o corpo esticado e na pose pedida.
local function solve(look: Look, parts: { [string]: BasePart }): ({ [string]: CFrame }, { [string]: Vector3 })
	local base = if look.OnCeiling then CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.pi / 2, 0, 0) else CFrame.identity
	local frames: { [string]: CFrame } = { LowerTorso = base }
	local joints: { [string]: Vector3 } = { LowerTorso = Vector3.zero }
	for _, joint in JOINTS do
		local name = joint.Name .. "RigAttachment"
		local from = parts[joint.Parent]:FindFirstChild(name) :: Attachment
		local to = parts[joint.Child]:FindFirstChild(name) :: Attachment
		local lift = if joint.Name == "Neck" then look.NeckLength or 0 else 0
		local socket = frames[joint.Parent]
			* CFrame.new(from.Position * getScale(look, joint.Parent) + Vector3.new(0, lift, 0))
		frames[joint.Child] = socket
			* toAngles(look.Pose[joint.Name])
			* CFrame.new(-to.Position * getScale(look, joint.Child))
		joints[joint.Child] = socket.Position
	end
	-- Pés no chão, ou mãos e pés no teto.
	local edge = if look.OnCeiling then -math.huge else math.huge
	for name, part in parts do
		if name:find("Foot") or name:find("Hand") then
			local frame, half = frames[name], part.Size * getScale(look, name) / 2
			local reach = math.abs(frame.RightVector.Y) * half.X
				+ math.abs(frame.UpVector.Y) * half.Y
				+ math.abs(frame.LookVector.Y) * half.Z
			if look.OnCeiling then
				edge = math.max(edge, frame.Position.Y + reach)
			elseif name:find("Foot") then
				edge = math.min(edge, frame.Position.Y - reach)
			end
		end
	end
	local shift = Vector3.new(0, -edge, 0)
	for name, frame in frames do
		frames[name] = frame + shift
		joints[name] += shift
	end
	return frames, joints
end

local function addClothes(look: Look, frames: { [string]: CFrame }, parts: { [string]: BasePart }, body: Model)
	local chest = frames.UpperTorso
	local size = parts.UpperTorso.Size * getScale(look, "UpperTorso")
	if look.Tie then
		block(Vector3.new(size.X * 0.34, size.Y * 0.8, 0.06), Color3.fromRGB(168, 162, 148), chest * CFrame.new(0, size.Y * 0.06, -size.Z * 0.5), body)
		block(Vector3.new(size.X * 0.13, size.Y * 0.95, 0.06), Color3.fromRGB(74, 10, 14), chest * CFrame.new(0, 0, -size.Z * 0.54), body)
	end
	if look.Badge then
		local badge = block(Vector3.new(0.5, 0.34, 0.06), Color3.fromRGB(224, 222, 210), chest * CFrame.new(size.X * 0.24, size.Y * 0.16, -size.Z * 0.52), body)
		local gui = Instance.new("SurfaceGui")
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 60
		gui.Face = Enum.NormalId.Front
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text, label.TextSize = look.Badge, 22
		label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
		label.Parent = gui
		gui.Parent = badge
	end
	if look.NeckLength then
		local from = chest * CFrame.new(0, size.Y * 0.38, 0)
		-- Até a base da cabeça: no meio dela, apareceria dentro de uma boca aberta.
		local headHeight = parts.Head.Size.Y * getScale(look, "Head").Y
		local to = (frames.Head * CFrame.new(0, -headHeight * 0.42, headHeight * 0.1)).Position
		local neck = Instance.new("Part")
		neck.Name = "Neck"
		neck.Shape = Enum.PartType.Cylinder
		neck.Size = Vector3.new((to - from.Position).Magnitude, 0.42, 0.42)
		neck.CFrame = CFrame.lookAt((from.Position + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
		neck.Color = Color3.fromHex(look.Colors.Head)
		neck.Material = Enum.Material.Sand
		prepare(neck)
		neck.Parent = body
	end
end

-- Braços a mais, cópias dos de verdade, abertos em leque a partir do tronco.
local function addExtraArms(look: Look, frames: { [string]: CFrame }, parts: { [string]: BasePart }, finished: Model)
	for index = 1, look.ExtraArms or 0 do
		local side = if index % 2 == 0 then "Left" else "Right"
		local direction = if side == "Left" then -1 else 1
		local shoulder = frames.UpperTorso * CFrame.new(direction * 0.5, -0.25 * index, 0.1)
		local turn = shoulder * CFrame.Angles(0.25 * index, direction * 0.4 * index, direction * (0.5 + 0.28 * index))
		local origin = frames[side .. "UpperArm"]
		local limb = getLimb(finished, side .. "ArmExtra" .. index)
		setPivot(limb, shoulder.Position)
		for _, name in { "UpperArm", "LowerArm", "Hand" } do
			local full = side .. name
			local piece = parts[full]:Clone() :: MeshPart
			piece:ClearAllChildren()
			piece.Size = parts[full].Size * getScale(look, full)
			piece.CFrame = turn * CFrame.new(0, -0.6, 0) * origin:ToObjectSpace(frames[full])
			piece.Color = getColor(look, full)
			piece.TextureID = ""
			piece.Material = Enum.Material.Sand
			prepare(piece)
			piece.Parent = limb
		end
	end
end

-- Cabeças a mais, que nascem do peito e dos ombros. Posição em relação ao tamanho do tronco.
local HEADS = {
	{ At = Vector3.new(-0.52, 0.5, -0.2), Turn = Vector3.new(6, 24, 26) },
	{ At = Vector3.new(0.55, 0.42, -0.15), Turn = Vector3.new(-4, -28, -34) },
	{ At = Vector3.new(-0.3, 0.02, -0.55), Turn = Vector3.new(-14, 12, 48) },
	{ At = Vector3.new(0.34, -0.12, -0.52), Turn = Vector3.new(10, -16, -70) },
	{ At = Vector3.new(0.04, -0.42, -0.5), Turn = Vector3.new(-20, 0, 178) },
}
local function addExtraHeads(look: Look, frames: { [string]: CFrame }, parts: { [string]: BasePart }, finished: Model)
	local torso = parts.UpperTorso.Size * getScale(look, "UpperTorso")
	local size = parts.Head.Size * getScale(look, "Head") * 0.85
	for index = 1, math.min(look.ExtraHeads or 0, #HEADS) do
		local place = HEADS[index]
		local frame = frames.UpperTorso * CFrame.new(place.At * torso) * toAngles(place.Turn)
		local limb = getLimb(finished, "ExtraHead" .. index)
		setPivot(limb, (frame * CFrame.new(0, 0, size.Z * 0.4)).Position)
		local piece = parts.Head:Clone() :: MeshPart
		piece:ClearAllChildren()
		piece.Size, piece.CFrame = size, frame
		piece.Color = getColor(look, "Head")
		piece.TextureID = ""
		piece.Material = Enum.Material.Sand
		prepare(piece)
		piece.Parent = limb
		addFace(look, frame, size, limb)
	end
end

local function rebuild(template: Model, look: Look)
	local rig = getRig(look.Body)
	local headRig = if look.Head then getRig(look.Head) else rig
	local parts: { [string]: BasePart } = {}
	for _, part in rig:GetChildren() do
		if part:IsA("MeshPart") then
			parts[part.Name] = part
		end
	end
	parts.Head = headRig:FindFirstChild("Head") :: BasePart
	local frames, joints = solve(look, parts)

	local finished = Instance.new("Model")
	for name, part in parts do
		local limb = getLimb(finished, getLimbName(look, name))
		local piece = part:Clone() :: MeshPart
		piece:ClearAllChildren()
		piece.Size = part.Size * getScale(look, name)
		piece.CFrame = frames[name]
		piece.Color = getColor(look, name)
		local keeps = if name == "Head" then look.KeepsFace else look.KeepsTexture
		if not keeps then
			piece.TextureID = ""
			piece.Material = Enum.Material.Sand
		end
		prepare(piece)
		piece.Parent = limb
	end
	for _, limb in finished:GetChildren() do
		local first = if limb.Name == "Head"
			then "Head"
			elseif limb.Name == "Body" then "LowerTorso"
			elseif limb.Name:find("Back") or limb.Name:find("Leg") then (limb.Name:match("^Left") or "Right") .. "UpperLeg"
			else (limb.Name:match("^Left") or "Right") .. "UpperArm"
		setPivot(limb :: Model, joints[first])
	end
	local headLimb, body = getLimb(finished, "Head"), getLimb(finished, "Body")
	local headSize = parts.Head.Size * getScale(look, "Head")
	addFace(look, frames.Head, headSize, headLimb)
	if look.Face.IsHidden then
		for _, feature in headLimb:GetChildren() do
			if feature.Name == "Feature" and feature:IsA("BasePart") then
				feature.Transparency = 1
			end
		end
	end
	if look.Hair then
		addHair(look, if look.Hair == look.Body then rig else getRig(look.Hair), frames.Head, headLimb)
	end
	addClothes(look, frames, parts, body)
	addStains(frames, parts, look, body)
	addExtraArms(look, frames, parts, finished)
	addExtraHeads(look, frames, parts, finished)

	for _, child in template:GetChildren() do
		if child:IsA("Model") then
			child:Destroy()
		end
	end
	for _, limb in finished:GetChildren() do
		limb.Parent = template
	end
	template:SetAttribute("FaceHeight", frames.Head.Position.Y)
end

-- Uma cópia de cada criatura em ReplicatedStorage.CreatureCopies, para o susto de tela inteira
-- começar na hora, sem esperar o corpo chegar pelo mapa (ver JumpscareController).
local copies = Instance.new("Folder")
copies.Name = "CreatureCopies"

local function publish(template: Model)
	local old = copies:FindFirstChild(template.Name)
	if old then
		old:Destroy()
	end
	local copy = template:Clone()
	CreatureDresser.dressScare(copy)
	copy:SetAttribute("PieceCount", #copy:GetDescendants())
	copy.Parent = copies
end

-- As que caçam: andam sozinhas pela loja (ver AI/Hunter, e no cliente CreatureController e
-- HuntController). O Impostor não vem no mapa: parte do modelo simples do Funcionário.
local function prepareHunters()
	local employee = ServerStorage.Creatures:FindFirstChild(HuntConfig.CreatureId) :: Model
	employee:SetAttribute("Hunts", true)
	local impostor = employee:Clone()
	impostor.Name = "Impostor"
	impostor.Parent = ServerStorage.Creatures
end

function CreatureBuilder.Init()
	CreatureDresser.Init()
	prepareHunters()
	for _, template in ServerStorage.Creatures:GetChildren() do
		if template:IsA("Model") then
			publish(template)
		end
	end
	copies.Parent = ReplicatedStorage
	-- As malhas do mapa, para cada cliente baixar antes: sem isto, a criatura surgiria branca, sem a
	-- textura, na primeira vez (ver JumpscareController).
	local monsters = ServerStorage:FindFirstChild("Monsters")
	if monsters then
		local skins = monsters:Clone()
		skins.Name = "CreatureSkins"
		skins.Parent = ReplicatedStorage
	end
end

function CreatureBuilder.Start()
	for name, look in CreatureLooks do
		local template = ServerStorage.Creatures:FindFirstChild(name)
		if template and template:IsA("Model") then
			task.spawn(function()
				local ok, problem = pcall(rebuild, template, look)
				if not ok then
					warn(`[CreatureBuilder] {name} ficou com o modelo simples: {problem}`)
				end
				CreatureDresser.dress(template)
				publish(template)
			end)
		end
	end
end

return CreatureBuilder
