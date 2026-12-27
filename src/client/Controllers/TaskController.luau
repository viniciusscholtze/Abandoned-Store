--!strict
--[[
	Tarefas da noite. Acompanha Player/Tasks e SessionState/TeamTasks (ver TaskService).

	Para não cobrir a loja, a tela mostra uma tarefa só: a que acabou de avançar ou a próxima por fazer.
	A lista inteira abre com Tab, com o analógico direito ou com um toque nela, e sozinha por alguns
	segundos no começo de cada noite.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Tasks = require(ReplicatedStorage.Configs.Tasks)
local Format = require(ReplicatedStorage.Modules.Format)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local Panel = require(UI.Panel)
local Theme = require(UI.Theme)

local TaskController = {}

-- Altura do relógio e do dinheiro, que ocupam o topo da mesma coluna.
local TOP_SPACE = 166
local LIST_ACTION = "AbandonedStoreTasks"
-- Quanto a tarefa que avançou fica à vista, e a lista inteira no começo da noite.
local RECENT_SECONDS, OPENING_SECONDS = 4, 9

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local NAME = { Font = Theme.Bold, Size = 16, Color = Theme.Light }
local DETAIL = { Font = Theme.Regular, Size = 14, Color = Theme.LightMuted }

local function findDefinition(taskId: string): (number?, Tasks.Definition?)
	for index, definition in Tasks.Definitions do
		if definition.Id == taskId then
			return index, definition
		end
	end
	return nil, nil
end

local function createRow(state: Instance): Frame?
	local order, definition = findDefinition(state.Name)
	if not (order and definition) then
		warn(`[TaskController] Tarefa inexistente: {state.Name}`)
		return nil
	end
	local top, name, progress = Panel.splitLine(1, 18, NAME, NAME)
	local bottom, description, reward = Panel.splitLine(2, 16, DETAIL, DETAIL)
	name.Text = definition.Name
	description.Text = definition.Description
	reward.Text = Format.money(definition.Reward)
	local row = Create("Frame", {
		Name = state.Name,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
	}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }), top, bottom })

	local function update()
		local goal, current = state:GetAttribute("Goal") :: number, state:GetAttribute("Progress") :: number
		local isDone = current >= goal
		progress.Text = if isDone
			then Text.get("hud.taskDone")
			else Text.get("hud.taskProgress", { progress = current, goal = goal })
		name.TextColor3 = if isDone then Theme.Done else Theme.Light
		progress.TextColor3 = name.TextColor3
	end
	-- Na tela do celular, só o essencial: nome e progresso.
	local function fit()
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		bottom.Visible = not isTouch
		row.Size = UDim2.new(1, 0, 0, if isTouch then 21 else 38)
	end
	local connection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
	row.Destroying:Once(function()
		connection:Disconnect()
	end)
	fit()
	state:GetAttributeChangedSignal("Progress"):Connect(update)
	state:GetAttributeChangedSignal("Goal"):Connect(update)
	update()
	return row
end

type List = { Panel: Frame, Folder: Instance, Rows: { [Instance]: Frame } }
local lists: { List } = {}
local isExpanded = false
local recent: Instance? = nil
local recentUntil = 0
local openedAt = 0 -- quando a lista se abriu sozinha; 0 depois que alguém mexeu nela
local compact: { Panel: TextButton, Summary: TextLabel, Hint: TextLabel, Name: TextLabel, Progress: TextLabel, Detail: TextLabel }

local function isDone(state: Instance): boolean
	return (state:GetAttribute("Progress") or 0) :: number >= (state:GetAttribute("Goal") or 1) :: number
end

-- As tarefas na ordem de Configs/Tasks: primeiro as próprias, depois as da equipe.
local function getStates(): { Instance }
	local states: { Instance } = {}
	for _, list in lists do
		for state in list.Rows do
			table.insert(states, state)
		end
	end
	table.sort(states, function(a, b)
		return (findDefinition(a.Name) or 0) < (findDefinition(b.Name) or 0)
	end)
	return states
end

local function getShown(states: { Instance }): Instance?
	if recent and recent.Parent and os.clock() < recentUntil then
		return recent
	end
	for _, state in states do
		if not isDone(state) then
			return state
		end
	end
	return nil
end

local function refresh()
	local states = getStates()
	for _, list in lists do
		list.Panel.Visible = isExpanded and next(list.Rows) ~= nil
	end
	compact.Panel.Visible = not isExpanded and #states > 0
	local finished = 0
	for _, state in states do
		finished += if isDone(state) then 1 else 0
	end
	compact.Summary.Text = Text.get("hud.taskSummary", { done = finished, total = #states })
	local input = UserInputService.PreferredInput
	local device = if input == Enum.PreferredInput.Touch
		then "Touch"
		elseif input == Enum.PreferredInput.Gamepad then "Gamepad"
		else "Keyboard"
	compact.Hint.Text = Text.get("hud.taskHint." .. device)
	local shown = getShown(states)
	local _, definition = findDefinition(if shown then shown.Name else "")
	if shown and definition then
		local hasEnded = isDone(shown)
		compact.Name.Text, compact.Detail.Text = definition.Name, definition.Description
		compact.Progress.Text = if hasEnded
			then Text.get("hud.taskDone")
			else Text.get("hud.taskProgress", { progress = shown:GetAttribute("Progress"), goal = shown:GetAttribute("Goal") })
		compact.Name.TextColor3 = if hasEnded then Theme.Done else Theme.Light
	else
		compact.Name.Text, compact.Detail.Text, compact.Progress.Text = Text.get("hud.taskAllDone"), "", ""
		compact.Name.TextColor3 = Theme.Done
	end
	compact.Progress.TextColor3 = compact.Name.TextColor3
end

local function setExpanded(value: boolean)
	isExpanded = value
	refresh()
end

-- A própria tem preferência: a mesma ação costuma avançar também a da equipe.
local function onProgress(state: Instance, isOwn: boolean)
	if isOwn or os.clock() > recentUntil then
		recent, recentUntil = state, os.clock() + RECENT_SECONDS
		task.delay(RECENT_SECONDS + 0.05, refresh)
	end
	refresh()
end

local function createCompact(column: Frame)
	local head, summary, hint = Panel.splitLine(1, 18, DETAIL, DETAIL)
	local top, name, progress = Panel.splitLine(2, 20, NAME, NAME)
	local bottom, detail = Panel.splitLine(3, 16, DETAIL, DETAIL)
	local panel = Panel.dark("Current", 0, { head, top, bottom })
	-- Um botão invisível por cima, para o toque.
	local button = Create("TextButton", {
		Name = "Current",
		LayoutOrder = 0,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = column,
	}, { panel })
	button.Activated:Connect(function()
		openedAt = 0
		setExpanded(true)
	end)
	compact = { Panel = button, Summary = summary, Hint = hint, Name = name, Progress = progress, Detail = detail }
end

local function createList(column: Frame, order: number, titleKey: string, folder: Instance, isOwn: boolean)
	local title = Create("TextButton", {
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		FontFace = Theme.Bold,
		TextSize = 14,
		TextColor3 = Theme.LightMuted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Text.get(titleKey),
	})
	title.Activated:Connect(function()
		openedAt = 0
		setExpanded(false)
	end)
	local list: List = { Panel = Panel.dark(folder.Name, order, { title }), Folder = folder, Rows = {} }
	table.insert(lists, list)
	local function onAdded(state: Instance)
		local row = createRow(state)
		if row then
			list.Rows[state] = row
			row.Parent = list.Panel
			state:GetAttributeChangedSignal("Progress"):Connect(function()
				onProgress(state, isOwn)
			end)
			state:GetAttributeChangedSignal("Goal"):Connect(refresh)
			refresh()
		end
	end
	folder.ChildAdded:Connect(onAdded)
	folder.ChildRemoved:Connect(function(state: Instance)
		local row = list.Rows[state]
		if row then
			row:Destroy()
			list.Rows[state] = nil
			refresh()
		end
	end)
	for _, state in folder:GetChildren() do
		onAdded(state)
	end
	list.Panel.Parent = column
end

-- No começo da noite a lista é nova: fica aberta por um instante e se recolhe, se ninguém mexer nela.
local function showOpening()
	local startedAt = os.clock()
	openedAt = startedAt
	setExpanded(true)
	task.delay(OPENING_SECONDS, function()
		if openedAt == startedAt then
			setExpanded(false)
		end
	end)
end

function TaskController.Start()
	local sessionState = ReplicatedStorage:WaitForChild("SessionState")
	local column = Panel.column(playerGui:WaitForChild("TaskUI"), TOP_SPACE)
	createCompact(column)
	createList(column, 1, "hud.tasks", localPlayer:WaitForChild("Tasks"), true)
	createList(column, 2, "hud.teamTasks", sessionState:WaitForChild("TeamTasks"), false)
	refresh()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	ContextActionService:BindAction(LIST_ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			openedAt = 0
			setExpanded(not isExpanded)
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Tab, Enum.KeyCode.ButtonR3)
	sessionState:GetAttributeChangedSignal("Phase"):Connect(function()
		if sessionState:GetAttribute("Phase") == "Preparation" then
			showOpening()
		end
	end)
	showOpening()
end

return TaskController
