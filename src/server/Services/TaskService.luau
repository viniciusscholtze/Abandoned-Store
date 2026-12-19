--!strict
--[[
	Tarefas individuais e da equipe em cada noite.

	Os outros serviços informam o trabalho feito com Report. O progresso é publicado em
	Player/Tasks e SessionState/TeamTasks: um Configuration por tarefa, com o Id no nome e
	os atributos Goal e Progress. Nome, descrição e recompensa estão em Configs/Tasks.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local Tasks = require(ReplicatedStorage.Configs.Tasks)
local TaskBoard = require(ServerScriptService.Data.TaskBoard)
local NightService = require(ServerScriptService.GameManager.NightService)

local DERIVED_WORK = "AllTeamTasks"
-- Por quanto tempo a lista da equipe mostra a última atividade de cada um.
local ACTIVITY_SECONDS = 12

type Record = {
	Board: TaskBoard.TaskBoard,
	Folder: Folder,
	Work: { [string]: number },
	Actions: number,
}

export type Summary = {
	Work: { [string]: number },
	Actions: number,
	Completed: number,
	Total: number,
	Reward: number,
}

local TaskService = {}

local random = Random.new()
local records: { [Player]: Record } = {}
-- Quadros de quem saiu nesta noite, para não sortear tarefas novas se voltar.
local leftRecords: { [number]: Record } = {}
local activityCounts: { [Player]: number } = {}
local team: Record
local isNightOpen = false
local messCount = 0

local function newRecord(folderName: string, parent: Instance): Record
	local folder = Instance.new("Folder")
	folder.Name = folderName
	folder.Parent = parent
	return { Board = TaskBoard.new({}, 0), Folder = folder, Work = {}, Actions = 0 }
end

local function publish(record: Record)
	for _, item in record.Board.Tasks do
		local state = record.Folder:FindFirstChild(item.Id)
		if state then
			state:SetAttribute("Goal", item.Goal)
			state:SetAttribute("Progress", item.Progress)
		else
			local created = Instance.new("Configuration")
			created.Name = item.Id
			created:SetAttribute("Goal", item.Goal)
			created:SetAttribute("Progress", item.Progress)
			created.Parent = record.Folder
		end
	end
end

local function start(record: Record, definitions: { Tasks.Definition }, playerCount: number)
	record.Board = TaskBoard.new(definitions :: any, playerCount)
	record.Work = {}
	record.Actions = 0
	record.Folder:ClearAllChildren()
	publish(record)
end

local function getDefinitions(taskType: string): { Tasks.Definition }
	local definitions = {}
	for _, definition in Tasks.Definitions do
		if definition.Type == taskType then
			table.insert(definitions, definition)
		end
	end
	return definitions
end

local function drawIndividualTasks(): { Tasks.Definition }
	local definitions = getDefinitions("Individual")
	random:Shuffle(definitions)
	return table.move(definitions, 1, Tasks.IndividualPerNight, 1, {})
end

local function updateTeam()
	team.Board:Set("Tidy", if messCount <= Tasks.MaxMessesWhenTidy then 1 else 0)
	team.Board:Set(DERIVED_WORK, (team.Board:GetCompleted(DERIVED_WORK)))
	publish(team)
end

-- A equipe se forma durante a preparação, então só nela a meta cresce com quem chega.
local function resizeTeam()
	local playerCount = 0
	for _ in records do
		playerCount += 1
	end
	team.Board:Resize(math.max(1, playerCount), NightService.GetPhase() == "Preparation")
	updateTeam()
end

local function onPlayerAdded(player: Player)
	local record = newRecord("Tasks", player)
	local left = leftRecords[player.UserId]
	records[player] = record
	if left then
		leftRecords[player.UserId] = nil
		record.Board, record.Work, record.Actions = left.Board, left.Work, left.Actions
		publish(record)
	elseif isNightOpen then
		start(record, drawIndividualTasks(), 1)
	end
	if isNightOpen then
		resizeTeam()
	end
end

local function onPlayerRemoving(player: Player)
	if isNightOpen then
		leftRecords[player.UserId] = records[player]
	end
	records[player] = nil
	activityCounts[player] = nil
	if isNightOpen then
		resizeTeam()
	end
end

-- Publica o que o jogador acabou de fazer e apaga depois, se nada novo acontecer.
local function showActivity(player: Player, work: string)
	local count = (activityCounts[player] or 0) + 1
	activityCounts[player] = count
	player:SetAttribute("Activity", work)
	task.delay(ACTIVITY_SECONDS, function()
		if activityCounts[player] == count then
			player:SetAttribute("Activity", nil)
		end
	end)
end

local function startNight()
	isNightOpen = true
	table.clear(leftRecords)
	start(team, getDefinitions("Team"), #Players:GetPlayers())
	updateTeam()
	for _, record in records do
		start(record, drawIndividualTasks(), 1)
	end
end

local function addWork(record: Record, work: string, amount: number)
	record.Work[work] = (record.Work[work] or 0) + amount
	-- Só conta como atividade o trabalho que rende desempenho; abrir o computador, não.
	if EconomyConfig.PerformancePerWork[work] then
		record.Actions += 1
	end
	record.Board:Add(work, amount)
end

local function summarize(record: Record): Summary
	local completed, reward = record.Board:GetCompleted()
	return {
		Work = record.Work,
		Actions = record.Actions,
		Completed = completed,
		Total = #record.Board.Tasks,
		Reward = reward,
	}
end

-- Trabalho feito por um jogador. Os tipos estão em Configs/Tasks.
function TaskService.Report(player: Player, work: string, amount: number)
	local record = records[player]
	if not (isNightOpen and record) or amount <= 0 then
		return
	end
	showActivity(player, work)
	addWork(record, work, amount)
	publish(record)
	addWork(team, work, amount)
	updateTeam()
end

function TaskService.SetMessCount(count: number)
	messCount = count
	if isNightOpen then
		updateTeam()
	end
end

function TaskService.GetSummary(player: Player): Summary?
	local record = records[player]
	return if record then summarize(record) else nil
end

function TaskService.GetTeamSummary(): Summary
	return summarize(team)
end

function TaskService.Init()
	team = newRecord("TeamTasks", ReplicatedStorage.SessionState)
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			startNight()
		elseif phase == "Results" then
			-- O trabalho feito enquanto os resultados aparecem não conta para noite nenhuma.
			isNightOpen = false
		end
	end)
end

function TaskService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return TaskService
