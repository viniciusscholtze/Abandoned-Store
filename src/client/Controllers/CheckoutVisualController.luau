--!strict
-- Compras na esteira e visor da registradora, a partir dos atributos do CheckoutService.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Format = require(ReplicatedStorage.Modules.Format)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local ItemFactory = require(UI.ItemFactory)
local SurfaceText = require(UI.SurfaceText)
local Theme = require(UI.Theme)

local CheckoutVisualController = {}

local ITEM_DEPTH = 0.9
local ITEM_SPACING = 0.75
local ATTRIBUTES = { "IsOpen", "Items", "Scanned", "Subtotal" }

local cleanups: { [Instance]: () -> () } = {}

local function bind(checkout: Instance): () -> ()
	local belt = checkout:FindFirstChild("Belt") :: BasePart
	local screen = checkout:FindFirstChild("RegisterScreen") :: BasePart
	local label = SurfaceText.create(screen, Enum.NormalId.Right, 24)
	local folder = Instance.new("Folder")
	folder.Name = "BeltItems"
	folder.Parent = checkout

	local function getUnits(): { string }
		local items = checkout:GetAttribute("Items")
		return if type(items) == "string" then items:split(",") else {}
	end

	local function updateBelt(units: { string }, scanned: number)
		folder:ClearAllChildren()
		-- O próximo item fica junto do leitor, na ponta +Z da esteira.
		local front = belt.CFrame * CFrame.new(0, belt.Size.Y / 2, belt.Size.Z / 2 - 0.6)
		for index = scanned + 1, #units do
			local product = Products[units[index]]
			if product then
				local item = ItemFactory.create(product, ITEM_DEPTH)
				local slot = index - scanned - 1
				local side = if slot % 2 == 0 then -0.5 else 0.5
				ItemFactory.place(item, front * CFrame.new(side, 0, -slot * ITEM_SPACING))
				item.Parent = folder
			end
		end
	end

	local function update()
		local units = getUnits()
		local scanned = (checkout:GetAttribute("Scanned") or 0) :: number
		updateBelt(units, scanned)
		if #units > 0 then
			local progress = Text.get("checkout.progress", { scanned = scanned, total = #units })
			label.Text = `{Format.money((checkout:GetAttribute("Subtotal") or 0) :: number)}\n{progress}`
			label.TextColor3 = Theme.Light
		else
			local isOpen = checkout:GetAttribute("IsOpen") == true
			label.Text = Text.get(if isOpen then "checkout.idle" else "checkout.closed")
			label.TextColor3 = if isOpen then Theme.Light else Theme.Warning
		end
	end

	-- Uma mudança no servidor altera vários atributos: desenha uma vez só.
	local isPending = false
	local connections = {}
	for _, name in ATTRIBUTES do
		table.insert(
			connections,
			checkout:GetAttributeChangedSignal(name):Connect(function()
				if not isPending then
					isPending = true
					task.defer(function()
						isPending = false
						update()
					end)
				end
			end)
		)
	end
	update()
	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		folder:Destroy()
	end
end

function CheckoutVisualController.Start()
	local function onAdded(checkout: Instance)
		if not cleanups[checkout] then
			cleanups[checkout] = bind(checkout)
		end
	end
	CollectionService:GetInstanceAddedSignal(Tags.Checkout):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.Checkout):Connect(function(checkout)
		local cleanup = cleanups[checkout]
		if cleanup then
			cleanups[checkout] = nil
			cleanup()
		end
	end)
	for _, checkout in CollectionService:GetTagged(Tags.Checkout) do
		onAdded(checkout)
	end
end

return CheckoutVisualController
