--!strict
--[[
	Opções do jogador: volume por categoria, sombras e redução de luzes piscando. Tecla M, seta para
	cima no controle ou o botão da tela. Valem nesta sessão; o salvamento é da Etapa 7.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ModalScreen = require(UI.ModalScreen)
local Panel = require(UI.Panel)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local SettingsController = {
	-- (name: string)
	Changed = Signal.new(),
}

local MENU_ACTION = "AbandonedStoreMenu"
local VOLUMES = { "Master", "Ambience", "Effects", "Horror", "Music" }
local STEP = 0.1

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local values: { [string]: any } = {
	Master = 0.8,
	Ambience = 1,
	Effects = 1,
	Horror = 1,
	Music = 0.7,
	ReduceFlashes = false,
	-- No celular, começam desligadas: pesam na placa de vídeo.
	Shadows = UserInputService.PreferredInput ~= Enum.PreferredInput.Touch,
}

function SettingsController.Get(name: string): any
	return values[name]
end

local function set(name: string, value: any)
	if values[name] ~= value then
		values[name] = value
		SettingsController.Changed:Fire(name)
	end
end

local function createButton(text: string, width: number, position: UDim2, onActivated: () -> ()): TextButton
	local button = Create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = position,
		Size = UDim2.fromOffset(width, 34),
		BackgroundColor3 = Theme.Green,
		FontFace = Theme.Bold,
		TextSize = 20,
		TextColor3 = Theme.Light,
		Text = text,
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	button.Activated:Connect(function()
		onActivated()
	end)
	return button
end

local function createRow(order: number, name: string): Frame
	local style = { Font = Theme.Regular, Size = 19, Color = Theme.Ink }
	local row, label = Panel.splitLine(order, 44, style, style)
	label.Text = Text.get("menu." .. name)
	return row
end

local function createVolumeRow(order: number, name: string): Frame
	local row = createRow(order, name)
	local amount = Create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -44, 0.5, 0),
		Size = UDim2.fromOffset(70, 34),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 19,
		TextColor3 = Theme.Ink,
		Text = "",
		Parent = row,
	})
	local function update()
		amount.Text = `{math.round(values[name] * 100)}%`
	end
	local function change(delta: number)
		set(name, math.clamp(math.round((values[name] + delta) * 10) / 10, 0, 1))
		update()
	end
	createButton("−", 40, UDim2.new(1, -118, 0.5, 0), function()
		change(-STEP)
	end).Parent = row
	createButton("+", 40, UDim2.fromScale(1, 0.5), function()
		change(STEP)
	end).Parent = row
	update()
	return row
end

local function createToggleRow(order: number, name: string): Frame
	local row = createRow(order, name)
	local button: TextButton
	local function update()
		button.Text = Text.get(if values[name] then "menu.on" else "menu.off")
		button.BackgroundColor3 = if values[name] then Theme.Green else Theme.PaperMuted
	end
	button = createButton("", 158, UDim2.fromScale(1, 0.5), function()
		set(name, not values[name])
		update()
	end)
	button.Parent = row
	update()
	return row
end

-- A licença dos modelos dos monstros exige o crédito (ver Configs/Credits). Fica ao lado da folha,
-- que no celular já ocupa a altura toda.
local function showCredits(screen: ScreenGui)
	local list = ReplicatedStorage.SessionState:GetAttribute("Credits")
	if not list or list == "" then
		return
	end
	local label = Create("TextLabel", {
		Name = "Credits",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(200, 420),
		BackgroundTransparency = 1,
		FontFace = Theme.Regular,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.LightMuted,
		Text = Text.get("menu.credits", { list = list }),
		Parent = screen,
	})
	ScreenScale.attach(label)
end

function SettingsController.Start()
	local title = ModalScreen.createText(1, Theme.Bold, 28, Theme.Ink)
	title.Text = Text.get("menu.title")
	local rows: { Instance } = { title }
	for index, name in VOLUMES do
		table.insert(rows, createVolumeRow(index + 1, name))
	end
	table.insert(rows, createToggleRow(#VOLUMES + 2, "Shadows"))
	table.insert(rows, createToggleRow(#VOLUMES + 3, "ReduceFlashes"))
	local screen = playerGui:WaitForChild("MenuUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(480, 574), rows)
	showCredits(screen)
	local function toggle()
		if modal:IsOpen() then
			modal:Close()
		else
			modal:Open()
		end
	end
	ContextActionService:BindAction(MENU_ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			toggle()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M, Enum.KeyCode.DPadUp)

	-- No PC serve de lembrete da tecla; no toque, é o botão.
	local hint = Create("TextButton", {
		Name = "MenuButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(104, 28),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.45,
		FontFace = Theme.Bold,
		TextSize = 14,
		TextColor3 = Theme.LightMuted,
		Text = Text.get("menu.hint"),
		Parent = playerGui:WaitForChild("MainHUD"),
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	ScreenScale.attach(hint)
	hint.Activated:Connect(toggle)
end

return SettingsController
