--!strict
-- Avisos curtos enviados pelo servidor, um por vez, abaixo do prompt de interação.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local NotificationController = {}

local VISIBLE_SECONDS = 3.5
local FADE = TweenInfo.new(0.25)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

function NotificationController.Start()
	local label: TextLabel = Create("TextLabel", {
		Name = "Notification",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 120),
		Size = UDim2.fromOffset(440, 52),
		BackgroundTransparency = 1,
		FontFace = Theme.Regular,
		TextSize = 21,
		TextColor3 = Theme.Light,
		TextTransparency = 1,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		Parent = playerGui:WaitForChild("InteractionUI"),
	})
	local stroke: UIStroke =
		Create("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 1, Parent = label })
	ScreenScale.attach(label)

	local function fade(isVisible: boolean)
		TweenService:Create(label, FADE, { TextTransparency = if isVisible then 0 else 1 }):Play()
		TweenService:Create(stroke, FADE, { Transparency = if isVisible then 0.35 else 1 }):Play()
	end

	local hideThread: thread? = nil
	ReplicatedStorage.Remotes.Notify.OnClientEvent:Connect(function(textKey: string, values: { [string]: any }?)
		if hideThread then
			task.cancel(hideThread)
		end
		label.Text = Text.get(textKey, values)
		fade(true)
		hideThread = task.delay(VISIBLE_SECONDS, function()
			hideThread = nil
			fade(false)
		end)
	end)
end

return NotificationController
