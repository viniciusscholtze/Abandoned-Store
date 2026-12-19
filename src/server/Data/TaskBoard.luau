--!strict
--[[
	Quadro de tarefas de um jogador ou da equipe em uma noite. Só faz contas.
	Progress vai até Goal. Uma tarefa está pronta enquanto Progress == Goal, e as que medem
	um estado (Set) podem deixar de estar.
]]
local TaskBoard = {}
TaskBoard.__index = TaskBoard

export type Task = {
	Id: string,
	Work: string,
	Goal: number,
	BaseGoal: number,
	GoalPerPlayer: number,
	Progress: number,
	Reward: number,
}

type Definition = { Id: string, Work: string, Goal: number, GoalPerPlayer: number?, Reward: number }

export type TaskBoard = typeof(setmetatable({} :: { Tasks: { Task } }, TaskBoard))

function TaskBoard.new(definitions: { Definition }, playerCount: number): TaskBoard
	local tasks: { Task } = {}
	for _, definition in definitions do
		table.insert(tasks, {
			Id = definition.Id,
			Work = definition.Work,
			Goal = definition.Goal + (definition.GoalPerPlayer or 0) * playerCount,
			BaseGoal = definition.Goal,
			GoalPerPlayer = definition.GoalPerPlayer or 0,
			Progress = 0,
			Reward = definition.Reward,
		})
	end
	return setmetatable({ Tasks = tasks }, TaskBoard)
end

-- Ajusta as metas ao número de jogadores. Sem canGrow só diminui: quem entra no meio do
-- expediente não pode desfazer uma tarefa que a equipe já concluiu.
function TaskBoard.Resize(self: TaskBoard, playerCount: number, canGrow: boolean)
	for _, task in self.Tasks do
		local goal = task.BaseGoal + task.GoalPerPlayer * playerCount
		task.Goal = if canGrow then goal else math.min(task.Goal, goal)
		task.Progress = math.min(task.Progress, task.Goal)
	end
end

-- Soma trabalho às tarefas daquele tipo.
function TaskBoard.Add(self: TaskBoard, work: string, amount: number)
	for _, task in self.Tasks do
		if task.Work == work then
			task.Progress = math.min(task.Goal, task.Progress + amount)
		end
	end
end

-- Define o progresso das tarefas que medem um estado.
function TaskBoard.Set(self: TaskBoard, work: string, value: number)
	for _, task in self.Tasks do
		if task.Work == work then
			task.Progress = math.clamp(value, 0, task.Goal)
		end
	end
end

-- Quantas estão prontas e a soma das recompensas delas, ignorando o tipo de trabalho except.
function TaskBoard.GetCompleted(self: TaskBoard, except: string?): (number, number)
	local count, reward = 0, 0
	for _, task in self.Tasks do
		if task.Progress >= task.Goal and task.Work ~= except then
			count += 1
			reward += task.Reward
		end
	end
	return count, reward
end

return TaskBoard
