--!strict
-- Demonstrativo do fim da noite. Fecha sozinho quando a noite seguinte começa.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Modules.Format)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ModalScreen = require(UI.ModalScreen)
local Panel = require(UI.Panel)
local Theme = require(UI.Theme)

local ResultsController = {}

local LINES = { "Participation", "Individual", "Team", "Survival", "Performance", "Loss", "Bonus" }

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

function ResultsController.Start()
	local source = ModalScreen.createText(1, Theme.Bold, 17, Theme.Green)
	source.Text = Text.get("results.source")
	local title = ModalScreen.createText(2, Theme.Bold, 30, Theme.Ink)
	local work = ModalScreen.createText(3, Theme.Regular, 17, Theme.PaperMuted)

	local label = { Font = Theme.Regular, Size = 18, Color = Theme.Ink }
	local value = { Font = Theme.Bold, Size = 18, Color = Theme.Ink }
	local list = Create("Frame", {
		LayoutOrder = 4,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local rows = {}
	for index, name in LINES do
		local row, left, right = Panel.splitLine(index, 28, label, value)
		row.Parent = list
		rows[name] = { Row = row, Left = left, Right = right }
	end
	Create("Frame", {
		LayoutOrder = 50,
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		Parent = list,
	})
	local totalStyle = { Font = Theme.Bold, Size = 26, Color = Theme.Green }
	local totalRow, totalLabel, totalValue = Panel.splitLine(51, 44, totalStyle, totalStyle)
	totalLabel.Text = Text.get("results.Total")
	totalRow.Parent = list

	local screen = playerGui:WaitForChild("ResultsUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(520, 443), { source, title, work, list })

	ReplicatedStorage.Remotes.NightResults.OnClientEvent:Connect(function(results: any)
		local reward = results.Reward
		title.Text = Text.get(if results.HasFailed then "results.failed" else "results.title", { night = results.Night })
		title.TextColor3 = if results.HasFailed then Theme.Warning else Theme.Ink
		work.Text = if reward.IsActive
			then Text.get("results.work", { serve = results.TeamWork.Serve, restock = results.TeamWork.Restock })
			else Text.get("results.inactive")
		local counts = { Individual = results.Tasks, Team = results.TeamTasks }
		for name, row in rows do
			local count = counts[name]
			row.Left.Text = Text.get(
				"results." .. name,
				if count then { completed = count.Completed, total = count.Total } else nil
			)
			row.Right.Text = Format.money(reward[name])
		end
		rows.Loss.Row.Visible = reward.Loss < 0
		rows.Bonus.Row.Visible = reward.Bonus > 0
		totalValue.Text = Format.money(reward.Total)
		modal:Open()
	end)
	sessionState:GetAttributeChangedSignal("Phase"):Connect(function()
		if sessionState:GetAttribute("Phase") ~= "Results" then
			modal:Close()
		end
	end)
end

return ResultsController
