--!strict
--[[
	HUD permanente: noite, horário, dinheiro, tarefas, fôlego, mira e botão de correr.
	Só lê o estado publicado pelo servidor em atributos (ver GameService).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Format = require(ReplicatedStorage.Modules.Format)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)
local MovementController = require(script.Parent.MovementController)

local HudController = {}

local COLUMN_WIDTH = 236
local FADE = TweenInfo.new(0.35)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

-- Chama callback agora e sempre que o atributo mudar.
local function bindAttribute(instance: Instance, name: string, callback: (value: any) -> ())
	local function update()
		local value = instance:GetAttribute(name)
		if value ~= nil then
			callback(value)
		end
	end
	instance:GetAttributeChangedSignal(name):Connect(update)
	update()
end

local function outline(): UIStroke
	return Create("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.35 })
end

-- Fundo escuro: o HUD fica sobre a loja iluminada e precisa ser legível em qualquer direção.
local function createDarkPanel(name: string, order: number, height: number, children: { Instance }): Frame
	local panel = Create("Frame", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, children)
	Create("UICorner", { CornerRadius = Theme.Corner, Parent = panel })
	Create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = panel })
	return panel
end

local function createColumn(parent: Instance, top: number): Frame
	local column = Create("Frame", {
		Name = "Column",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 8),
		Size = UDim2.fromOffset(COLUMN_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = parent,
	}, {
		Create("UIPadding", { PaddingTop = UDim.new(0, top) }),
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	ScreenScale.attach(column)
	return column
end

local function createClock(column: Frame)
	local night = Create("TextLabel", {
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 18,
		TextColor3 = Theme.LightMuted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	})
	local clock = Create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 34,
		TextColor3 = Theme.Light,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	})
	createDarkPanel("Clock", 1, 46, { night, clock }).Parent = column

	bindAttribute(sessionState, "Night", function(value)
		night.Text = Text.get("hud.night", { night = value })
	end)
	bindAttribute(sessionState, "ClockMinutes", function(value)
		clock.Text = Format.clock(value)
	end)
end

local function createMoneyRow(order: number, labelKey: string): (Frame, TextLabel)
	local amount = Create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 22,
		TextColor3 = Theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	})
	local row = Create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
	}, {
		Create("TextLabel", {
			Size = UDim2.new(0.6, 0, 1, 0),
			BackgroundTransparency = 1,
			FontFace = Theme.Regular,
			TextSize = 16,
			TextColor3 = Theme.PaperMuted,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = Text.get(labelKey),
		}),
		amount,
	})
	return row, amount
end

local function createMoney(column: Frame)
	local ownRow, ownAmount = createMoneyRow(1, "hud.money")
	local teamRow, teamAmount = createMoneyRow(2, "hud.teamMoney")
	Create("Frame", {
		Name = "Money",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 68),
		BackgroundColor3 = Theme.Paper,
		BorderSizePixel = 0,
		Parent = column,
	}, {
		Create("UICorner", { CornerRadius = Theme.Corner }),
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
		}),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		ownRow,
		teamRow,
	})

	bindAttribute(localPlayer, "Money", function(value)
		ownAmount.Text = Format.money(value)
	end)
	bindAttribute(sessionState, "TeamMoney", function(value)
		teamAmount.Text = Format.money(value)
	end)
end

-- A lista passa a ser preenchida pelo sistema de tarefas na Etapa 3.
local function createTasks(column: Frame)
	local function line(order: number, key: string, font: Font, color: Color3): TextLabel
		return Create("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = 17,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = Text.get(key),
		})
	end
	createDarkPanel("Tasks", 1, 60, {
		Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
		line(1, "hud.tasks", Theme.Bold, Theme.Light),
		line(2, "hud.noTasks", Theme.Regular, Theme.LightMuted),
	}).Parent = column
end

local function createStamina(parent: Instance)
	local fill = Create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Light,
		BorderSizePixel = 0,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local group = Create("CanvasGroup", {
		Name = "Stamina",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(220, 26),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = parent,
	}, {
		Create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			FontFace = Theme.Bold,
			TextSize = 14,
			TextColor3 = Theme.Light,
			Text = Text.get("hud.stamina"),
		}, { outline() }),
		Create("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 5),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
		}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }), fill }),
	})
	ScreenScale.attach(group)

	local isVisible = false
	MovementController.StaminaChanged:Connect(function(value: number, isExhausted: boolean)
		fill.Size = UDim2.fromScale(value, 1)
		fill.BackgroundColor3 = if isExhausted then Theme.Warning else Theme.Light
		local shouldShow = value < 1
		if shouldShow ~= isVisible then
			isVisible = shouldShow
			TweenService:Create(group, FADE, { GroupTransparency = if shouldShow then 0 else 1 }):Play()
		end
	end)
end

-- No toque, um toque liga a corrida e outro desliga, deixando o dedo livre para a câmera.
local function createSprintButton(parent: Instance)
	local button = Create("TextButton", {
		Name = "SprintButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -190),
		Size = UDim2.fromOffset(92, 92),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.45,
		AutoButtonColor = false,
		FontFace = Theme.Bold,
		TextSize = 17,
		TextColor3 = Theme.Light,
		Text = Text.get("hud.sprint"),
		Parent = parent,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Light,
			Thickness = 2,
			Transparency = 0.5,
		}),
	})
	ScreenScale.attach(button)

	button.Activated:Connect(function()
		MovementController.SetSprintRequested(not MovementController.IsSprintRequested())
	end)
	MovementController.SprintRequestChanged:Connect(function(isRequested: boolean)
		button.BackgroundColor3 = if isRequested then Theme.Green else Theme.Ink
	end)

	local function updateVisibility()
		button.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateVisibility)
	updateVisibility()
end

local function createCrosshair(parent: Instance)
	Create("Frame", {
		Name = "Crosshair",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(4, 4),
		BackgroundColor3 = Theme.Light,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.Ink, Transparency = 0.5 }),
	})
end

function HudController.Start()
	local mainHud = playerGui:WaitForChild("MainHUD")
	local column = createColumn(mainHud, 0)
	createClock(column)
	createMoney(column)
	createStamina(mainHud)
	createSprintButton(mainHud)

	createTasks(createColumn(playerGui:WaitForChild("TaskUI"), 130))
	createCrosshair(playerGui:WaitForChild("InteractionUI"))
end

return HudController
