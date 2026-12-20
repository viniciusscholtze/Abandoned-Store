--!strict
--[[
	Computador do depósito: pedidos, melhorias da loja, melhorias pessoais e equipamento.
	Só mostra e pede; preço, saldo e distância são conferidos pelo servidor (ShopService).
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Configs.Equipment)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local Format = require(ReplicatedStorage.Modules.Format)
local Journal = require(ReplicatedStorage.Modules.Journal)
local SupplyRules = require(ReplicatedStorage.Modules.SupplyRules)
local Text = require(ReplicatedStorage.Modules.Text)
local Unlocks = require(ReplicatedStorage.Modules.Unlocks)
local UpgradeRules = require(ReplicatedStorage.Modules.UpgradeRules)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ModalScreen = require(UI.ModalScreen)
local Theme = require(UI.Theme)

local ShopController = {}

type Row = {
	Frame: Frame,
	Title: TextLabel,
	Detail: TextLabel,
	Button: TextButton,
}

local TABS = { "Order", "Team", "Personal", "Equipment" }
local REFRESH_INTERVAL = 0.25

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function getNumber(holder: Instance?, attribute: string): number
	return (if holder then holder:GetAttribute(attribute) or 0 else 0) :: number
end

local function createButton(size: UDim2, properties: { [string]: any }): TextButton
	local button = Create("TextButton", {
		Size = size,
		BackgroundColor3 = Theme.Green,
		FontFace = Theme.Bold,
		TextSize = 17,
		TextColor3 = Theme.Light,
		Text = "",
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	for name, value in properties do
		(button :: any)[name] = value
	end
	return button
end

local function createRow(order: number, onActivated: () -> ()): Row
	local function line(y: number, height: number, font: Font, size: number, color: Color3): TextLabel
		return Create("TextLabel", {
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, -180, 0, height),
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = "",
		})
	end
	local title = line(4, 24, Theme.Bold, 19, Theme.Ink)
	local detail = line(28, 20, Theme.Regular, 15, Theme.PaperMuted)
	local button = createButton(UDim2.fromOffset(168, 40), {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
	})
	button.Activated:Connect(function()
		onActivated()
	end)
	local frame = Create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundTransparency = 1,
	}, { title, detail, button })
	return { Frame = frame, Title = title, Detail = detail, Button = button }
end

-- O botão continua clicável sem saldo, para o servidor responder o motivo.
local function setButton(row: Row, text: string, isAvailable: boolean)
	row.Button.Text = text
	row.Button.BackgroundColor3 = if isAvailable then Theme.Green else Theme.PaperMuted
end

-- O que falta para este jogador liberar o item, ou nil.
local function getRequirement(item: any): string?
	local clues = Journal.count(localPlayer:GetAttribute("Clues"))
	local textKey, count = Unlocks.getMissing(item, getNumber(localPlayer, "BestNight"), clues)
	return if textKey then Text.get(textKey, { count = count }) else nil
end

local function indexByProduct(tag: string): { [string]: Instance }
	local result = {}
	for _, instance in CollectionService:GetTagged(tag) do
		result[tostring(instance:GetAttribute("ProductId"))] = instance
	end
	return result
end

local function createList(): Frame
	return Create("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
end

-- Produtos com menos unidades na loja primeiro.
local function createOrderTab(): (Frame, () -> ())
	local list = createList()
	local rows: { [string]: Row } = {}
	for productId in Products do
		rows[productId] = createRow(0, function()
			Remotes.ShopRequest:FireServer("Order", productId)
		end)
		rows[productId].Title.Text = Products[productId].Name
		rows[productId].Frame.Name = productId
		rows[productId].Frame.Parent = list
	end
	local function refresh()
		local shelves, crates = indexByProduct(Tags.ProductShelf), indexByProduct(Tags.StockCrate)
		local money = getNumber(sessionState, "TeamMoney")
		for productId, row in rows do
			local product = Products[productId]
			local shelf, crate = shelves[productId], crates[productId]
			local storage, pending = getNumber(crate, "Quantity"), getNumber(crate, "Pending")
			local stock = Text.get("shop.stock", {
				storage = storage,
				shelf = getNumber(shelf, "Quantity"),
				capacity = getNumber(shelf, "Capacity"),
			})
			row.Detail.Text = if pending > 0
				then Text.get("shop.pending", { stock = stock, pending = pending })
				else stock
			row.Frame.LayoutOrder = storage + pending + getNumber(shelf, "Quantity")
			if SupplyRules.fits(product, storage + pending) then
				local price = SupplyRules.getPrice(product)
				local values = { units = SupplyRules.getUnits(product), price = Format.money(price) }
				setButton(row, Text.get("shop.order", values), money >= price)
			else
				setButton(row, Text.get("shop.full"), false)
			end
		end
	end
	return list, refresh
end

local function createUpgradeTab(scope: string, holder: Instance, moneyAttribute: string): (Frame, () -> ())
	local list = createList()
	local rows: { [string]: Row } = {}
	for upgradeId, upgrade in Upgrades do
		if upgrade.Scope == scope then
			local row = createRow(upgrade.Order, function()
				Remotes.ShopRequest:FireServer("Upgrade", upgradeId)
			end)
			row.Detail.Text = upgrade.Description
			row.Frame.Name = upgradeId
			row.Frame.Parent = list
			rows[upgradeId] = row
		end
	end
	local function refresh()
		local money = getNumber(holder, moneyAttribute)
		for upgradeId, row in rows do
			local upgrade = Upgrades[upgradeId]
			local level = getNumber(holder, UpgradeRules.getAttribute(upgradeId))
			local price = UpgradeRules.getNextPrice(upgrade, level)
			row.Title.Text = Text.get("shop.level", { name = upgrade.Name, level = level, max = #upgrade.Prices })
			local requirement = getRequirement(upgrade)
			if price and requirement then
				setButton(row, requirement, false)
			elseif price then
				setButton(row, Format.money(price), money >= price)
			else
				setButton(row, Text.get("shop.maxLevel"), false)
			end
		end
	end
	return list, refresh
end

local function createEquipmentTab(): (Frame, () -> ())
	local list = createList()
	local rows: { [string]: Row } = {}
	for itemId, item in Equipment.Items do
		local row = createRow(item.Order, function()
			Remotes.ShopRequest:FireServer("Equipment", itemId)
		end)
		row.Title.Text, row.Detail.Text = item.Name, item.Description
		row.Frame.Name = itemId
		row.Frame.Parent = list
		rows[itemId] = row
	end
	local function refresh()
		for itemId, row in rows do
			local item = Equipment.Items[itemId]
			if localPlayer:GetAttribute("Own" .. itemId) then
				setButton(row, Text.get("shop.owned"), false)
			else
				local isAffordable = getNumber(localPlayer, "Money") >= item.Price
				local requirement = getRequirement(item)
				setButton(row, requirement or Format.money(item.Price), requirement == nil and isAffordable)
			end
		end
	end
	return list, refresh
end

function ShopController.Start()
	local title = ModalScreen.createText(1, Theme.Bold, 28, Theme.Ink)
	title.Text = Text.get("shop.title")
	local balance = ModalScreen.createText(2, Theme.Bold, 18, Theme.Green)
	local status = ModalScreen.createText(5, Theme.Regular, 17, Theme.Ink)
	status.AutomaticSize = Enum.AutomaticSize.None
	status.Size = UDim2.new(1, 0, 0, 22)

	local lists: { [string]: Frame } = {}
	local refreshes: { [string]: () -> () } = {}
	lists.Order, refreshes.Order = createOrderTab()
	lists.Team, refreshes.Team = createUpgradeTab("Team", sessionState, "TeamMoney")
	lists.Personal, refreshes.Personal = createUpgradeTab("Personal", localPlayer, "Money")
	lists.Equipment, refreshes.Equipment = createEquipmentTab()

	local tabBar = Create("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local scroll = ModalScreen.createScroll(4, 218, { lists.Order, lists.Team, lists.Personal, lists.Equipment })
	local tabButtons: { [string]: TextButton } = {}
	local selected = TABS[1]

	local function refresh()
		refreshes[selected]()
		local isPersonal = selected == "Personal" or selected == "Equipment"
		local money = if isPersonal then getNumber(localPlayer, "Money") else getNumber(sessionState, "TeamMoney")
		balance.Text = Text.get(
			if isPersonal then "shop.balance.Personal" else "shop.balance.Team",
			{ amount = Format.money(money) }
		)
	end
	local function select(name: string)
		selected = name
		status.Text = ""
		scroll.CanvasPosition = Vector2.zero
		for tab, button in tabButtons do
			lists[tab].Visible = tab == name
			button.BackgroundColor3 = if tab == name then Theme.Ink else Theme.PaperMuted
		end
		refresh()
	end
	for index, name in TABS do
		local button = createButton(UDim2.fromOffset(130, 40), {
			Name = name,
			LayoutOrder = index,
			Text = Text.get("shop.tab." .. name),
		})
		button.Activated:Connect(function()
			select(name)
		end)
		button.Parent = tabBar
		tabButtons[name] = button
	end

	local screen = playerGui:WaitForChild("ShopUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(680, 620), { title, balance, tabBar, scroll, status })

	Remotes.OpenShop.OnClientEvent:Connect(function()
		select(TABS[1])
		modal:Open(tabButtons[TABS[1]])
		while modal:IsOpen() do
			refresh()
			task.wait(REFRESH_INTERVAL)
		end
	end)
	-- A folha cobre os avisos do HUD, então eles aparecem também aqui.
	Remotes.Notify.OnClientEvent:Connect(function(textKey: string, values: { [string]: any }?)
		status.Text = Text.get(textKey, values)
	end)
end

return ShopController
