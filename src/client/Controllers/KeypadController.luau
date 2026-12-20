--!strict
-- Teclado da sala lacrada. Só envia o que foi digitado; quem confere é o InvestigationService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Journal = require(ReplicatedStorage.Modules.Journal)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ModalScreen = require(UI.ModalScreen)
local Theme = require(UI.Theme)
local AudioController = require(script.Parent.AudioController)

local KeypadController = {}

local KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK" }
local NUMBER_KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Zero] = "0",
	[Enum.KeyCode.One] = "1",
	[Enum.KeyCode.Two] = "2",
	[Enum.KeyCode.Three] = "3",
	[Enum.KeyCode.Four] = "4",
	[Enum.KeyCode.Five] = "5",
	[Enum.KeyCode.Six] = "6",
	[Enum.KeyCode.Seven] = "7",
	[Enum.KeyCode.Eight] = "8",
	[Enum.KeyCode.Nine] = "9",
	[Enum.KeyCode.Backspace] = "C",
	[Enum.KeyCode.Return] = "OK",
}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

function KeypadController.Start()
	local title = ModalScreen.createText(1, Theme.Bold, 24, Theme.Ink)
	title.Text = Text.get("keypad.title")
	local display = ModalScreen.createText(2, Theme.Document, 40, Theme.Green)
	display.TextXAlignment = Enum.TextXAlignment.Center
	local grid = Create("Frame", {
		LayoutOrder = 3,
		Size = UDim2.fromOffset(252, 296),
		BackgroundTransparency = 1,
	}, {
		Create("UIGridLayout", {
			CellSize = UDim2.fromOffset(78, 66),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local screen = playerGui:WaitForChild("KeypadUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(320, 530), { title, display, grid })

	local typed = ""
	local function refresh()
		display.Text = typed .. string.rep("_", Journal.CODE_LENGTH - #typed)
	end
	local function press(key: string)
		AudioController.play("Keypad")
		if key == "C" then
			typed = ""
		elseif key == "OK" then
			if #typed == Journal.CODE_LENGTH then
				ReplicatedStorage.Remotes.InvestigationRequest:FireServer("Code", typed)
				typed = ""
			end
		elseif #typed < Journal.CODE_LENGTH then
			typed ..= key
		end
		refresh()
	end
	for index, key in KEYS do
		local button = Create("TextButton", {
			LayoutOrder = index,
			BackgroundColor3 = if key == "OK" then Theme.Green else Theme.Ink,
			FontFace = Theme.Bold,
			TextSize = 26,
			TextColor3 = Theme.Light,
			Text = key,
			Parent = grid,
		}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
		button.Activated:Connect(function()
			press(key)
		end)
	end
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local key = NUMBER_KEYS[input.KeyCode]
		if key and modal:IsOpen() then
			press(key)
		end
	end)
	ReplicatedStorage.Remotes.OpenKeypad.OnClientEvent:Connect(function()
		typed = ""
		refresh()
		modal:Open()
	end)
	sessionState:GetAttributeChangedSignal("SealedOpen"):Connect(function()
		if sessionState:GetAttribute("SealedOpen") then
			modal:Close()
		end
	end)
end

return KeypadController
