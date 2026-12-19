--!strict
-- Lista de tarefas. Acompanha Player/Tasks e SessionState/TeamTasks (ver TaskService).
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

local function createList(column: Frame, order: number, titleKey: string, folder: Instance)
	local title = Create("TextLabel", {
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		FontFace = Theme.Bold,
		TextSize = 14,
		TextColor3 = Theme.LightMuted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Text.get(titleKey),
	})
	local panel = Panel.dark(folder.Name, order, { title })
	local rows: { [Instance]: Frame } = {}
	local function refresh()
		panel.Visible = next(rows) ~= nil
	end
	local function onAdded(state: Instance)
		local row = createRow(state)
		if row then
			rows[state] = row
			row.Parent = panel
			refresh()
		end
	end
	folder.ChildAdded:Connect(onAdded)
	folder.ChildRemoved:Connect(function(state: Instance)
		if rows[state] then
			rows[state]:Destroy()
			rows[state] = nil
			refresh()
		end
	end)
	for _, state in folder:GetChildren() do
		onAdded(state)
	end
	refresh()
	panel.Parent = column
end

function TaskController.Start()
	local column = Panel.column(playerGui:WaitForChild("TaskUI"), TOP_SPACE)
	createList(column, 1, "hud.tasks", localPlayer:WaitForChild("Tasks"))
	createList(column, 2, "hud.teamTasks", ReplicatedStorage:WaitForChild("SessionState"):WaitForChild("TeamTasks"))
end

return TaskController
