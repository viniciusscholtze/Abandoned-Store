--!strict
--[[
	A loja muda enquanto ninguém olha, e fica mudada até amanhecer: uma placa com outro número, dois
	produtos trocados de lugar, um cartaz com o nome de alguém da equipe, uma porta que não existia.
	Ninguém é avisado. Cada tipo acontece uma vez por noite, no máximo.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(ServerScriptService.Services.AudioService)
local ProductService = require(ServerScriptService.Services.ProductService)
local Observers = require(script.Parent.Observers)

local random = Random.new()
local Effects = {}

-- Mais perto que MIN_DISTANCE, a pessoa notaria a troca mesmo de costas.
local SIGHT, MIN_DISTANCE = 80, 12
-- Só se trocam prateleiras do mesmo pedaço da loja.
local SWAP_DISTANCE = 13

-- Como desfazer o que mudou nesta noite.
local undo: { () -> () } = {}
local done: { [string]: boolean } = {}
local dawn = 0 -- muda a cada noite, para o que está em espera saber que acabou

local function isUnseen(position: Vector3): boolean
	local _, distance = Observers.nearest(position)
	return distance > MIN_DISTANCE and not Observers.isSeen(position, SIGHT)
end

local function pick<T>(options: { T }): T?
	return if #options > 0 then options[random:NextInteger(1, #options)] else nil
end

local function getLabels(part: Instance): { TextLabel }
	local labels = {}
	for _, descendant in part:GetDescendants() do
		if descendant:IsA("TextLabel") then
			table.insert(labels, descendant)
		end
	end
	return labels
end

local function findUnseen(tag: string): BasePart?
	local options: { BasePart } = {}
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") and isUnseen(part.Position) then
			table.insert(options, part)
		end
	end
	return pick(options)
end

-- Troca o texto de uma placa ou cartaz. fits: encolhe a letra para caber.
local function rewrite(part: BasePart, change: (string) -> string, fits: boolean)
	for _, label in getLabels(part) do
		local text, wasScaled = label.Text, label.TextScaled
		label.Text = change(text)
		label.TextScaled = fits or wasScaled
		table.insert(undo, function()
			label.Text, label.TextScaled = text, wasScaled
		end)
	end
end

local Changes: { [string]: () -> boolean } = {}

-- O corredor continua o mesmo; o número, não.
function Changes.Sign(): boolean
	local sign = findUnseen(Tags.AisleSign)
	if not sign then
		return false
	end
	rewrite(sign, function(text)
		return (text:gsub("^%d+", "7"))
	end, false)
	return true
end

-- Quem ia de memória até o produto encontra outro no lugar.
function Changes.Shelves(): boolean
	local unseen: { { Id: string, At: Vector3 } } = {}
	for _, shelf in CollectionService:GetTagged(Tags.ProductShelf) do
		local anchor = shelf:FindFirstChild("PromptAnchor")
		if anchor and anchor:IsA("BasePart") and isUnseen(anchor.Position) and not shelf:GetAttribute("Corrupted") then
			table.insert(unseen, { Id = tostring(shelf:GetAttribute("ProductId")), At = anchor.Position })
		end
	end
	local pairsFound: { { string } } = {}
	for index, first in unseen do
		for other = index + 1, #unseen do
			local second = unseen[other]
			if first.Id ~= second.Id and Observers.flatDistance(first.At, second.At) < SWAP_DISTANCE then
				table.insert(pairsFound, { first.Id, second.Id })
			end
		end
	end
	local chosen = pick(pairsFound)
	if not chosen then
		return false
	end
	ProductService.SwapShelves(chosen[1], chosen[2])
	table.insert(undo, function()
		ProductService.SwapShelves(chosen[1], chosen[2])
	end)
	return true
end

-- O cartaz de desaparecido ganha o nome de alguém que está jogando.
function Changes.Poster(): boolean
	local poster = findUnseen(Tags.Poster)
	local observer = pick(Observers.get())
	if not (poster and observer) then
		return false
	end
	local text = Text.get("poster.missing", { name = string.upper(observer.Player.DisplayName) })
	rewrite(poster, function()
		return text
	end, true)
	return true
end

-- Uma porta no corredor dos fundos, onde do outro lado só há a loja. Está trancada, com luz por baixo.
-- Quem chega perto ouve bater, uma vez, e a luz se apaga.
local DOOR = CFrame.new(12, 0, -34.5) -- na parede; a frente é -Z
local KNOCK_DISTANCE, KNOCK_DELAY = 8, 1.6
local function buildDoor(): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "DoorThatWasNot"
	local function add(name: string, size: Vector3, at: Vector3, material: Enum.Material, color: Color3): Part
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame = name, size, DOOR * CFrame.new(at)
		part.Material, part.Color, part.Anchored = material, color, true
		part.Parent = model
		return part
	end
	local steel, leaf = Color3.fromRGB(96, 98, 94), Color3.fromRGB(58, 62, 62)
	add("Frame", Vector3.new(0.35, 9, 0.4), Vector3.new(-2.5, 4.5, -0.1), Enum.Material.Metal, steel)
	add("Frame", Vector3.new(0.35, 9, 0.4), Vector3.new(2.5, 4.5, -0.1), Enum.Material.Metal, steel)
	add("Frame", Vector3.new(5.35, 0.35, 0.4), Vector3.new(0, 9.1, -0.1), Enum.Material.Metal, steel)
	add("Leaf", Vector3.new(4.65, 8.8, 0.2), Vector3.new(0, 4.55, -0.05), Enum.Material.Metal, leaf)
	add("Handle", Vector3.new(0.7, 0.14, 0.2), Vector3.new(1.75, 4, -0.28), Enum.Material.Metal, steel)
	local plate = add("Plate", Vector3.new(1.3, 1.3, 0.06), Vector3.new(0, 6.6, -0.18), Enum.Material.SmoothPlastic, Color3.fromRGB(196, 192, 172))
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.FontFace, label.TextSize = Font.fromEnum(Enum.Font.BuilderSansBold), 44
	label.TextColor3, label.Text = Color3.fromRGB(28, 30, 30), "7"
	label.Parent = gui
	gui.Parent = plate
	local gap = add("Gap", Vector3.new(4.4, 0.12, 0.1), Vector3.new(0, 0.07, -0.2), Enum.Material.Neon, Color3.fromRGB(255, 196, 120))
	gap.CanCollide, gap.CastShadow = false, false
	model.Parent = workspace
	return model, gap
end

local function waitForVisitor(door: Model, gap: BasePart, night: number)
	while dawn == night and door.Parent do
		local _, distance = Observers.nearest(DOOR.Position)
		if distance < KNOCK_DISTANCE then
			task.wait(KNOCK_DELAY)
			if dawn == night then
				AudioService.Play("Knock", DOOR.Position + Vector3.new(0, 5, 0))
				gap.Material, gap.Color = Enum.Material.SmoothPlastic, Color3.new()
			end
			return
		end
		task.wait(0.4)
	end
end

function Changes.Door(): boolean
	if not isUnseen(DOOR.Position + Vector3.new(0, 5, -1)) then
		return false
	end
	local door, gap = buildDoor()
	table.insert(undo, function()
		door:Destroy()
	end)
	task.spawn(waitForVisitor, door, gap, dawn)
	return true
end

-- Uma mudança que ainda não aconteceu nesta noite, das que dá para fazer sem ninguém ver.
function Effects.StoreChanges(): boolean
	local kinds = {}
	for kind in Changes do
		if not done[kind] then
			table.insert(kinds, kind)
		end
	end
	random:Shuffle(kinds)
	for _, kind in kinds do
		if Changes[kind]() then
			done[kind] = true
			return true
		end
	end
	return false
end

NightService.PhaseChanged:Connect(function(phase: string)
	if phase == "Preparation" then
		dawn += 1
		-- De trás para a frente, para o que mudou duas vezes voltar ao começo.
		for index = #undo, 1, -1 do
			undo[index]()
		end
		table.clear(undo)
		table.clear(done)
	end
end)

return { Effects = Effects }
