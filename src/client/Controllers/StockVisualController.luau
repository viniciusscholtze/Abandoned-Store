--!strict
--[[
	Mostra o estoque no mapa a partir dos atributos publicados pelo ProductService.

	Cada prateleira recebe um número fixo de itens locais, e a proporção visível acompanha
	Quantity / Capacity. Os itens só existem neste cliente: não replicam nem colidem.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Format = require(ReplicatedStorage.Modules.Format)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local ItemFactory = require(UI.ItemFactory)
local SurfaceText = require(UI.SurfaceText)

local StockVisualController = {}

local ITEM_GAP = 0.22
-- Distância de cada fileira até o meio da tábua, para o lado do corredor.
local ROWS = 2
local ROW_DEPTHS = { 0.42, -0.4 }
local CRATE_LABEL_SIZE = 30
local TAG_LABEL_SIZE = 30
local LOW_SIGN_COLOR = Color3.fromRGB(240, 196, 70) -- placa do produto que falta na loja
local SWATCH = 0.09 -- largura da faixa de cor na etiqueta
local CORRUPTED_COLOR = Color3.fromRGB(14, 12, 12)

local itemFolder = Instance.new("Folder")
local cleanups: { [Instance]: () -> () } = {}
local watchers: { [Instance]: RBXScriptConnection } = {}

local function getParts(model: Instance, name: string): { BasePart }
	local parts = {}
	for _, child in model:GetChildren() do
		if child.Name == name and child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	return parts
end

-- Fileiras de itens em cada tábua, ao longo do lado mais comprido dela e de frente para o
-- corredor, com pequenas imperfeições de arrumação.
local function createShelfItems(shelf: Instance, productId: string): { BasePart }
	local product = Products[productId]
	local items = {}
	local random = Random.new(#productId * 31)
	local outward = (shelf:FindFirstChild("PromptAnchor") :: BasePart).CFrame.LookVector
	local pitch = product.Visual.Width + ITEM_GAP
	for _, board in getParts(shelf, "Board") do
		local alongX = board.Size.X > board.Size.Z
		local length = if alongX then board.Size.X else board.Size.Z
		local axis = if alongX then Vector3.xAxis else Vector3.zAxis
		local count = math.floor((length - ITEM_GAP) / pitch)
		local top = board.Position + Vector3.new(0, board.Size.Y / 2, 0)
		for row = 1, ROWS do
			for index = 1, count do
				local along = (index - (count + 1) / 2) * pitch + random:NextNumber(-0.06, 0.06)
				local depth = ROW_DEPTHS[row] + random:NextNumber(-0.04, 0.04)
				local position = top + axis * along + outward * depth
				local turn = CFrame.Angles(0, math.rad(random:NextNumber(-7, 7)), 0)
				local item = ItemFactory.create(productId)
				ItemFactory.place(item, CFrame.lookAt(position, position + outward) * turn)
				table.insert(items, item)
			end
		end
	end
	-- Ordem fixa e embaralhada: a prateleira vai ficando falhada, e não vazia por blocos.
	Random.new(#items):Shuffle(items)
	return items
end

local function bindShelf(shelf: Instance, product: Products.Product): () -> ()
	local tagText = Text.get("shelf.tag", { product = product.Name, price = Format.money(product.Price) })
	local labels: { TextLabel } = {}
	local guis: { Instance } = {}
	for _, tag in getParts(shelf, "ProductTag") do
		local label = SurfaceText.create(tag, Enum.NormalId.Front, TAG_LABEL_SIZE)
		label.Text = tagText
		label.TextScaled = true
		label.Position, label.Size = UDim2.fromScale(SWATCH * 1.4, 0.08), UDim2.fromScale(1 - SWATCH * 1.8, 0.84)
		table.insert(labels, label)
		table.insert(guis, label.Parent :: Instance)
		-- A mesma cor da caixa, para achar a prateleira sem ler.
		local swatch = Instance.new("Frame")
		swatch.Size = UDim2.fromScale(SWATCH, 1)
		swatch.BackgroundColor3 = Color3.fromHex(product.BoxColor)
		swatch.BorderSizePixel = 0
		swatch.Parent = label.Parent
	end
	local items = createShelfItems(shelf, tostring(shelf:GetAttribute("ProductId")))
	local function update()
		local quantity = shelf:GetAttribute("Quantity") or 0
		local capacity = shelf:GetAttribute("Capacity") or 1
		local visible = math.ceil(#items * (quantity :: number) / (capacity :: number))
		for index, item in items do
			item.Parent = if index <= visible then itemFolder else nil
		end
	end
	-- Anomalia: enquanto dura, os produtos ficam pretos e a etiqueta perde o nome.
	local function updateLook()
		local isCorrupted = shelf:GetAttribute("Corrupted") == true
		for _, item in items do
			if item:IsA("PartOperation") then
				-- Com UsePartColor, a peça perde as cores próprias e fica toda desta cor.
				item.UsePartColor = isCorrupted
			end
			item.Color = if isCorrupted then CORRUPTED_COLOR else Color3.fromHex(product.Visual.Color)
			item.Material = if isCorrupted then Enum.Material.Slate else Enum.Material.SmoothPlastic
		end
		for _, label in labels do
			label.Text = if isCorrupted then Text.get("shelf.corrupted") else tagText
		end
	end
	local connections = {
		shelf:GetAttributeChangedSignal("Quantity"):Connect(update),
		shelf:GetAttributeChangedSignal("Capacity"):Connect(update),
		shelf:GetAttributeChangedSignal("Corrupted"):Connect(updateLook),
	}
	update()
	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, item in items do
			item:Destroy()
		end
		for _, gui in guis do
			gui:Destroy()
		end
	end
end

local function bindCrate(crate: Instance, product: Products.Product): () -> ()
	local boxes = getParts(crate, "Box")
	table.sort(boxes, function(a: BasePart, b: BasePart)
		return a.Position.Y < b.Position.Y
	end)
	for _, box in boxes do
		box.Color = Color3.fromHex(product.BoxColor)
	end
	local sign = crate:FindFirstChild("Sign") :: BasePart
	local signColor = sign.Color
	-- Nas duas faces, para ler também na volta.
	local labels = {
		SurfaceText.create(sign, Enum.NormalId.Front, CRATE_LABEL_SIZE),
		SurfaceText.create(sign, Enum.NormalId.Back, CRATE_LABEL_SIZE),
	}
	local function update()
		local quantity = (crate:GetAttribute("Quantity") or 0) :: number
		local initial = (crate:GetAttribute("Initial") or 1) :: number
		-- Sem caixa na pilha não adianta mandar repor.
		local isWanted = crate:GetAttribute("IsShelfLow") == true and quantity > 0
		local text = Text.get(if isWanted then "crate.tagLow" else "crate.tag", { product = product.Name, quantity = quantity })
		for _, label in labels do
			label.Text = text
		end
		sign.Color = if isWanted then LOW_SIGN_COLOR else signColor
		local visible = math.ceil(#boxes * math.min(quantity / initial, 1))
		for index, box in boxes do
			box.LocalTransparencyModifier = if index <= visible then 0 else 1
		end
	end
	local connections = {
		crate:GetAttributeChangedSignal("Quantity"):Connect(update),
		crate:GetAttributeChangedSignal("IsShelfLow"):Connect(update),
	}
	update()
	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

local function observe(tag: string, bind: (Instance, Products.Product) -> () -> ())
	local function rebind(instance: Instance)
		local cleanup = cleanups[instance]
		if cleanup then
			cleanups[instance] = nil
			cleanup()
		end
		local product = Products[tostring(instance:GetAttribute("ProductId"))]
		if product then
			cleanups[instance] = bind(instance, product)
		end
	end
	local function onAdded(instance: Instance)
		if watchers[instance] then
			return
		end
		-- O produto de uma prateleira pode mudar no meio da noite (ver Horror/StoreChanges).
		watchers[instance] = instance:GetAttributeChangedSignal("ProductId"):Connect(function()
			rebind(instance)
		end)
		rebind(instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		local cleanup, watcher = cleanups[instance], watchers[instance]
		if watcher then
			watchers[instance] = nil
			watcher:Disconnect()
		end
		if cleanup then
			cleanups[instance] = nil
			cleanup()
		end
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		onAdded(instance)
	end
end

function StockVisualController.Start()
	itemFolder.Name = "ShelfItems"
	itemFolder.Parent = workspace
	observe(Tags.ProductShelf, bindShelf)
	observe(Tags.StockCrate, bindCrate)
end

return StockVisualController
