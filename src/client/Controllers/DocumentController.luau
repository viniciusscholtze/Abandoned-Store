--!strict
--[[
	Leitor de documentos e diário. O diário (tecla J) lista o que este jogador já achou, o que falta
	e os números conhecidos da senha da sala lacrada.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Documents = require(ReplicatedStorage.Configs.Documents)
local Story = require(ReplicatedStorage.Configs.Story)
local Journal = require(ReplicatedStorage.Modules.Journal)
local NightPlan = require(ReplicatedStorage.Modules.NightPlan)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ModalScreen = require(UI.ModalScreen)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local DocumentController = {}

local JOURNAL_ACTION = "AbandonedStoreJournal"

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local sessionState = ReplicatedStorage:WaitForChild("SessionState")

local function getOrdered(): { string }
	local ids = {}
	for id in Documents do
		table.insert(ids, id)
	end
	table.sort(ids, function(a: string, b: string)
		return Documents[a].Order < Documents[b].Order
	end)
	return ids
end

local function createReader(): (string, boolean) -> ()
	local source = ModalScreen.createText(1, Theme.Bold, 17, Theme.Green)
	local title = ModalScreen.createText(2, Theme.Bold, 30, Theme.Ink)
	local body = ModalScreen.createText(1, Theme.Document, 18, Theme.Ink)
	body.LineHeight = 1.2
	local scroll = ModalScreen.createScroll(3, 140, { body })
	local screen = playerGui:WaitForChild("InvestigationUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(560, 500), { source, title, scroll })
	return function(documentId: string, isNew: boolean)
		local document = Documents[documentId]
		if not document then
			warn(`[DocumentController] Documento inexistente: {documentId}`)
			return
		end
		source.Text = if isNew then `{document.Source}  ·  {Text.get("journal.new")}` else document.Source
		title.Text = document.Title
		body.Text = document.Body
		scroll.CanvasPosition = Vector2.zero
		modal:Open()
	end
end

local function createJournal(showDocument: (string, boolean) -> ()): () -> ()
	local title = ModalScreen.createText(1, Theme.Bold, 28, Theme.Ink)
	local code = ModalScreen.createText(2, Theme.Document, 20, Theme.Green)
	local list = Create("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, { Create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local rows: { [string]: TextButton } = {}
	local ids = getOrdered()
	for index, id in ids do
		local row = Create("TextButton", {
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = Theme.Ink,
			AutoButtonColor = true,
			FontFace = Theme.Regular,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = list,
		}, {
			Create("UICorner", { CornerRadius = Theme.Corner }),
			Create("UIPadding", { PaddingLeft = UDim.new(0, 12) }),
		})
		row.Activated:Connect(function()
			if Journal.decode(localPlayer:GetAttribute("Clues"))[id] then
				showDocument(id, false)
			end
		end)
		rows[id] = row
	end
	local progress = ModalScreen.createText(3, Theme.Regular, 16, Theme.PaperMuted)
	local endingCount = 0
	for _ in Story.Endings do
		endingCount += 1
	end
	local scroll = ModalScreen.createScroll(4, 182, { list })
	local screen = playerGui:WaitForChild("JournalUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(560, 560), { title, code, progress, scroll })

	return function()
		if modal:IsOpen() then
			modal:Close()
			return
		end
		local found = Journal.decode(localPlayer:GetAttribute("Clues"))
		local total = 0
		for index, id in ids do
			local isFound = found[id] == true
			total += if isFound then 1 else 0
			rows[id].Text = if isFound then `{index}. {Documents[id].Title}` else Text.get("journal.missing", { index = index })
			rows[id].TextColor3 = if isFound then Theme.Light else Theme.PaperMuted
			rows[id].BackgroundTransparency = if isFound then 0 else 0.9
		end
		title.Text = Text.get("journal.title", { count = total, total = #ids })
		local chapter = NightPlan.get(Story, (sessionState:GetAttribute("Night") or 1) :: number).Chapter
		progress.Text = Text.get("journal.story", {
			number = chapter,
			name = Story.Chapters[chapter],
			count = Journal.count(localPlayer:GetAttribute("Endings")),
			total = endingCount,
		})
		local digits: { [number]: any } = {}
		for index = 1, Journal.CODE_LENGTH do
			digits[index] = sessionState:GetAttribute("Code" .. index)
		end
		code.Text = if sessionState:GetAttribute("SealedOpen")
			then Text.get("journal.open")
			else Text.get("journal.code", { code = Journal.describeCode(digits) })
		modal:Open()
	end
end

function DocumentController.Start()
	local showDocument = createReader()
	ReplicatedStorage.Remotes.ShowDocument.OnClientEvent:Connect(showDocument)
	local toggle = createJournal(showDocument)
	ContextActionService:BindAction(JOURNAL_ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			toggle()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.J, Enum.KeyCode.DPadDown)

	local button = Create("TextButton", {
		Name = "JournalButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -128, 1, -16),
		Size = UDim2.fromOffset(104, 28),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.45,
		FontFace = Theme.Bold,
		TextSize = 14,
		TextColor3 = Theme.LightMuted,
		Text = Text.get("journal.hint"),
		Parent = playerGui:WaitForChild("MainHUD"),
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	ScreenScale.attach(button)
	button.Activated:Connect(toggle)
end

return DocumentController
