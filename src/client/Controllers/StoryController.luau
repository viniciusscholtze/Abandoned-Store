--!strict
--[[
	A abertura de cada noite, a regra dela (sempre à vista, com a barra de quem a está quebrando) e os
	finais. O que cada noite tem de especial vem de Configs/Story.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local RulesConfig = require(ReplicatedStorage.Configs.RulesConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)
local AudioController = require(script.Parent.AudioController)

local StoryController = {}

local FADE, TITLE_SECONDS = TweenInfo.new(0.8), 6.5
-- O final se fecha sozinho, e antes disso pelo botão.
local ENDING_SECONDS, SKIP_AFTER = 40, 4

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

local meter: Frame
local meterFill: Frame

local function createText(order: number, font: Font, size: number, color: Color3): TextLabel
	return Create("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		FontFace = font,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		Text = "",
	})
end

-- Quanto falta para a regra ser quebrada, de 0 a 1.
function StoryController.SetMeter(value: number)
	meter.Visible = value > 0.02
	meterFill.Size = UDim2.fromScale(value, 1)
	meterFill.BackgroundColor3 = Theme.Light:Lerp(Theme.Warning, value)
end

local function createReminder(screen: ScreenGui): (string?) -> ()
	local label = createText(1, Theme.Bold, 18, Theme.Warning)
	meterFill = Create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Light, BorderSizePixel = 0 })
	meter = Create("Frame", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(240, 6),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Visible = false,
	}, { meterFill })
	local frame = Create("Frame", {
		Name = "Reminder",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 46),
		Size = UDim2.fromOffset(420, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	}, {
		Create("UIListLayout", {
			Padding = UDim.new(0, 5),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		label,
		meter,
	})
	Create("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.35, Parent = label })
	ScreenScale.attach(frame)
	return function(text: string?)
		frame.Visible = text ~= nil
		label.Text = text or ""
	end
end

local function createTitle(screen: ScreenGui): (string, string, string) -> ()
	local chapter = createText(1, Theme.Bold, 18, Theme.LightMuted)
	local title = createText(2, Theme.Bold, 46, Theme.Light)
	local detail = createText(3, Theme.Regular, 21, Theme.Light)
	local group = Create("CanvasGroup", {
		Name = "NightTitle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.32),
		Size = UDim2.fromOffset(620, 230),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = screen,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		chapter,
		title,
		detail,
	})
	ScreenScale.attach(group)
	local shown = 0
	return function(chapterText: string, titleText: string, detailText: string)
		shown += 1
		local current = shown
		chapter.Text, title.Text, detail.Text = chapterText, titleText, detailText
		TweenService:Create(group, FADE, { GroupTransparency = 0 }):Play()
		task.delay(TITLE_SECONDS, function()
			if shown == current then
				TweenService:Create(group, FADE, { GroupTransparency = 1 }):Play()
			end
		end)
	end
end

local function createEnding(screen: ScreenGui): (string) -> ()
	local kicker = createText(1, Theme.Bold, 18, Theme.PaperMuted)
	local title = createText(2, Theme.Bold, 40, Theme.Light)
	local body = createText(3, Theme.Document, 18, Theme.LightMuted)
	body.TextXAlignment, body.LineHeight = Enum.TextXAlignment.Left, 1.25
	local button = Create("TextButton", {
		LayoutOrder = 4,
		Size = UDim2.fromOffset(170, 46),
		BackgroundColor3 = Theme.Green,
		FontFace = Theme.Bold,
		TextSize = 19,
		TextColor3 = Theme.Light,
		Text = Text.get("ending.continue"),
		Visible = false,
		Modal = true, -- libera o mouse, travado pela primeira pessoa
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	local content = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(640, 560),
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			Padding = UDim.new(0, 18),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		kicker,
		title,
		body,
		button,
	})
	local cover = Create("Frame", {
		Name = "Ending",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(),
		BorderSizePixel = 0,
		ZIndex = 5,
		Visible = false,
		Parent = screen,
	}, { content })
	ScreenScale.attach(content)
	local shown = 0
	button.Activated:Connect(function()
		cover.Visible = false
	end)
	return function(endingId: string)
		local ending = Story.Endings[endingId]
		if not ending then
			return
		end
		shown += 1
		local current = shown
		kicker.Text, title.Text, body.Text = Text.get("ending.kicker"), ending.Title, ending.Body
		button.Visible, cover.Visible = false, true
		AudioController.play("Dread")
		task.wait(SKIP_AFTER)
		button.Visible = true
		task.wait(ENDING_SECONDS - SKIP_AFTER)
		if shown == current then
			cover.Visible = false
		end
	end
end

function StoryController.Start()
	local screen = playerGui:WaitForChild("StoryUI") :: ScreenGui
	local setReminder = createReminder(screen)
	local showTitle = createTitle(screen)
	local showEnding = createEnding(screen)

	local function getPlan(): any
		return NightPlan.get(Story, (sessionState:GetAttribute("Night") or 1) :: number)
	end
	local lastNight: unknown, lastPhase: unknown = nil, nil
	local function update()
		local phase, plan = sessionState:GetAttribute("Phase"), getPlan()
		local reminder = NightPlan.getReminder(plan)
		local isOver = phase == nil or phase == "Results"
		local isDone = plan.Rule ~= nil and phase == "Closing"
		local isShown = reminder ~= nil and not isOver and not isDone and (RulesConfig.Enabled or plan.Rule == nil)
		setReminder(if isShown then Story.Rules[reminder :: string].Name else nil)
		local night = sessionState:GetAttribute("Night")
		local isNew = night ~= lastNight or phase ~= lastPhase
		lastNight, lastPhase = night, phase
		if phase == "Preparation" and isNew then
			local chapter = Text.get("story.chapter", { number = plan.Chapter, name = Story.Chapters[plan.Chapter] })
			showTitle(chapter, Text.get("story.night", { night = night, title = plan.Title }), if reminder then Story.Rules[reminder].Detail else "")
		end
	end
	sessionState:GetAttributeChangedSignal("Phase"):Connect(update)
	sessionState:GetAttributeChangedSignal("Night"):Connect(update)
	update()
	ReplicatedStorage.Remotes.ShowEnding.OnClientEvent:Connect(showEnding)
end

return StoryController
