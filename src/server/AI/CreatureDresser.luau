--!strict
--[[
	Veste as criaturas com os modelos esculpidos de ServerStorage/Monsters (ver Data/CreatureMeshes).
	O que as outras partes do jogo esperam de uma criatura continua valendo: um modelo por membro com
	o Pivot na junta e, no membro Head, uma peça Head no lugar e do tamanho do rosto. Ela é invisível;
	o que se vê é a peça Sculpt.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Credits = require(ReplicatedStorage.Configs.Credits)
local CreatureMeshes = require(ServerScriptService.Data.CreatureMeshes)
local SpiderParts = require(script.Parent.SpiderParts)

type Fit = CreatureMeshes.Fit

local CreatureDresser = {}

-- Altura do rosto para a qual as cenas do JumpscareController foram feitas.
local SCARE_FACE = 1.75

local function findSource(name: string): MeshPart?
	local folder = ServerStorage:FindFirstChild("Monsters")
	local found = folder and folder:FindFirstChild(name, true)
	-- O importador pode pôr a malha dentro de um modelo com o mesmo nome.
	if found and not found:IsA("MeshPart") then
		found = found:FindFirstChildWhichIsA("MeshPart", true)
	end
	return found :: MeshPart?
end

local function clear(limb: Instance)
	for _, child in limb:GetChildren() do
		if child.Name ~= "Pivot" then
			child:Destroy()
		end
	end
end

local function hold(part: BasePart, parent: Instance)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Massless = true
	part.Parent = parent
end

local function getTurn(fit: Fit): CFrame
	local turn = fit.Turn or Vector3.zero
	return CFrame.fromOrientation(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
end

local function addSculpt(source: MeshPart, size: Vector3, cframe: CFrame, parent: Instance): MeshPart
	local part = source:Clone()
	part.Name = "Sculpt"
	-- Pelo modelo, e não por Size, para os ossos crescerem junto com a malha.
	local holder = Instance.new("Model")
	part.Parent = holder
	holder:ScaleTo(size.Y / source.Size.Y)
	part.CFrame = cframe
	part.Transparency = 0
	hold(part, parent)
	return part
end

local function addFaceMark(height: number, cframe: CFrame, parent: Instance)
	local part = Instance.new("Part")
	part.Name = "Head"
	part.Size, part.CFrame = Vector3.one * height, cframe
	part.Transparency = 1
	hold(part, parent)
end

-- Olhos que brilham no escuro, no lugar dos do modelo.
local EYE_COLOR, EYE_SIZE = Color3.fromRGB(255, 26, 16), 0.034
local function addEyes(fit: Fit, middle: CFrame, height: number, parent: Instance)
	for _, at in fit.Eyes or {} do
		local eye = Instance.new("Part")
		eye.Name, eye.Shape = "Eye", Enum.PartType.Ball
		eye.Size, eye.CFrame = Vector3.one * height * (fit.EyeSize or EYE_SIZE), middle * CFrame.new(at * height)
		eye.Color = if fit.EyeColor then Color3.fromHex(fit.EyeColor) else EYE_COLOR
		eye.Material, eye.CastShadow = Enum.Material.Neon, false
		hold(eye, parent)
	end
end

local function wear(model: Model, fit: Fit, source: MeshPart)
	local head, body = model:FindFirstChild("Head"), model:FindFirstChild("Body")
	assert(head and head:IsA("Model") and head.PrimaryPart and body, "criatura sem Head ou Body")
	local turn = getTurn(fit)
	-- Tamanho e rosto já na direção da criatura, não na do arquivo.
	local function sizeFor(height: number): (Vector3, Vector3)
		local turned = turn:VectorToWorldSpace(source.Size)
		local upright = Vector3.new(math.abs(turned.X), math.abs(turned.Y), math.abs(turned.Z))
		local scale = height / upright.Y
		return source.Size * scale, fit.Face * height
	end

	if fit.Covers == "Head" then
		local old = head:FindFirstChild("Head")
		assert(old and old:IsA("BasePart"), "criatura sem rosto")
		local height = old.Size.Y * fit.Height
		local at = old.CFrame * CFrame.new(0, 0, -(fit.Forward or 0) * height)
		local size, face = sizeFor(height / fit.FaceSize)
		if fit.ScareOnly then
			for _, limb in model:GetChildren() do
				if limb:IsA("Model") then
					clear(limb)
				end
			end
		end
		if fit.KeepsHead then
			-- Preta: é o que se vê pelos olhos da máscara.
			old.Name, old.Color = "Skull", Color3.new()
			for _, child in head:GetChildren() do
				if child.Name == "Feature" then
					child:Destroy()
				end
			end
		else
			clear(head)
		end
		addFaceMark(height, at, head)
		addSculpt(source, size, at * CFrame.new(-face) * turn, head):SetAttribute("Stretches", true)
		addEyes(fit, at * CFrame.new(-face), height / fit.FaceSize, head)
		return
	end

	local size, face = sizeFor(fit.Height)
	-- No teto, de cabeça para baixo.
	local base = if fit.OnCeiling
		then CFrame.new(0, -fit.Height / 2, 0) * CFrame.Angles(0, 0, math.pi)
		else CFrame.new(0, fit.Height / 2, 0)
	for _, limb in model:GetChildren() do
		if limb:IsA("Model") and limb ~= head and limb ~= body then
			limb:Destroy()
		end
	end
	clear(head)
	clear(body)
	local pivot = head.PrimaryPart :: BasePart
	addSculpt(source, size, base * turn, body)
	local at = base * CFrame.new(face)
	addFaceMark(fit.Height * fit.FaceSize, at, head)
	pivot.CFrame = CFrame.new(at.Position)
	model:SetAttribute("FaceHeight", at.Position.Y)
	addEyes(fit, base, fit.Height, head)
	if fit.IsSpider then
		SpiderParts.add(model, head, body, at, fit.Height * fit.FaceSize)
	end
end

local function dress(model: Model, isScare: boolean)
	for _, fit in CreatureMeshes[model.Name] or {} do
		local source = findSource(fit.Mesh)
		if source and (fit.ScareOnly == true) == isScare then
			local ok, problem = pcall(wear, model, fit, source)
			if not ok then
				warn(`[CreatureDresser] {model.Name} sem o modelo {fit.Mesh}: {problem}`)
			end
		end
	end
end

-- Diz aos clientes, para a tela de opções, de quem são os modelos em uso.
function CreatureDresser.Init()
	local lines = {}
	for _, credit in Credits do
		if findSource(credit.Mesh) then
			table.insert(lines, `{credit.Title}, de {credit.Author}`)
		end
	end
	ReplicatedStorage.SessionState:SetAttribute("Credits", table.concat(lines, "\n"))
end

-- O modelo que anda pela loja, com a raiz na origem.
function CreatureDresser.dress(template: Model)
	dress(template, false)
end

-- A cópia do susto de tela inteira: ganha o que só aparece nele e, se for esculpida, o tamanho que
-- faz o rosto encher a tela.
function CreatureDresser.dressScare(copy: Model)
	dress(copy, true)
	local head = copy:FindFirstChild("Head")
	local face = head and head:FindFirstChild("Head")
	if copy:FindFirstChild("Sculpt", true) and face and face:IsA("BasePart") then
		copy:ScaleTo(SCARE_FACE / face.Size.Y)
	end
end

return CreatureDresser
