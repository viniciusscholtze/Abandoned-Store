-- Jogador automático do teste com vários jogadores. Obedece ao Multi.server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Harness = require(script.Parent:WaitForChild("Harness"))
local Tags = require(ReplicatedStorage.Configs.Tags)
local Bot = require(script.Parent:WaitForChild("Bot"))

local player, playerGui = Harness.player, Harness.playerGui
local session = ReplicatedStorage.SessionState
local command = ReplicatedStorage:WaitForChild("TestCommand") :: RemoteEvent
local reply = ReplicatedStorage:WaitForChild("TestReply") :: RemoteEvent

local function waitForServerTime(at: number)
	while workspace:GetServerTimeNow() < at do
		task.wait()
	end
end

local function isArmRaised(other: Player): boolean
	local arm = other.Character and other.Character:FindFirstChild("RightUpperArm")
	local joint = arm and arm:FindFirstChild("RightShoulder")
	if not joint then
		return false
	end
	local x = (joint :: any).Transform:ToEulerAnglesXYZ()
	return math.abs(math.deg(x) - 70) < 5
end

local actions = {}

-- O que este cliente enxerga, para comparar com o servidor.
function actions.snapshot()
	local stock, tasks = {}, {}
	for productId, shelf in Bot.byProduct(Tags.ProductShelf) do
		stock[productId] = shelf:GetAttribute("Quantity")
	end
	for _, state in session.TeamTasks:GetChildren() do
		tasks[state.Name] = `{state:GetAttribute("Progress")}/{state:GetAttribute("Goal")}`
	end
	local rows = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and playerGui.MainHUD.TeamHolder.Team:FindFirstChild(other.Name) then
			rows += 1
		end
	end
	return {
		TeamMoney = session:GetAttribute("TeamMoney"),
		Night = session:GetAttribute("Night"),
		Phase = session:GetAttribute("Phase"),
		Stock = stock,
		Tasks = tasks,
		Teammates = rows,
		TeamVisible = playerGui.MainHUD.TeamHolder.Visible,
		Piles = #workspace.CarriedBoxes:GetChildren(),
		Results = playerGui.ResultsUI.Enabled,
	}
end

-- Espera os colegas aparecerem com os braços erguidos e descreve quem não apareceu assim.
function actions.arms()
	local missing = ""
	Harness.waitUntil(function()
		missing = ""
		for _, other in Players:GetPlayers() do
			if other ~= player and not isArmRaised(other) then
				local arm = other.Character and other.Character:FindFirstChild("RightUpperArm")
				local joint = arm and arm:FindFirstChild("RightShoulder")
				missing ..= `{other.Name}: {if joint then `{joint.ClassName} {(joint :: any).Transform}` else "sem ombro"}; `
			end
		end
		return missing == ""
	end, 8)
	return missing
end

-- O que este cliente mostra sobre quem caiu.
function actions.survival(hasPoint)
	local waited = os.clock()
	if hasPoint then
		Harness.waitUntil(function()
			return #workspace.Downed:GetChildren() > 0
		end, 15)
		waited = os.clock() - waited
	end
	local subject = workspace.CurrentCamera.CameraSubject
	local watched = subject and Players:GetPlayerFromCharacter(subject.Parent)
	local status = {}
	for _, other in Players:GetPlayers() do
		local row = playerGui.MainHUD.TeamHolder.Team:FindFirstChild(other.Name)
		for _, label in if row then row:GetChildren() else {} do
			if label:IsA("TextLabel") and label.Text ~= other.DisplayName then
				status[other.Name] = label.Text
			end
		end
	end
	local point = workspace.Downed:GetChildren()[1]
	local prompt = point and point:WaitForChild("InteractionPrompt", 5)
	task.wait(0.5) -- o PromptSightController ajusta o alcance aos poucos
	return {
		Panel = playerGui.MainHUD.Survival.Visible,
		Watching = watched and watched.Name,
		Status = status,
		Marker = point ~= nil and point:FindFirstChild("RescueMarker") ~= nil,
		Waited = waited,
		Reach = if prompt then prompt.MaxActivationDistance else -1,
	}
end

function actions.approach(target)
	Harness.approach(target)
	return true
end

-- Aciona o prompt do alvo em um horário combinado com os outros.
function actions.trigger(argument)
	local anchor = argument.Target:FindFirstChild("PromptAnchor") or argument.Target
	waitForServerTime(argument.At)
	-- Como uma pessoa: só aperta quando o aviso está na tela. Em um PC sobrecarregado ele some
	-- por alguns quadros.
	local startedAt = os.clock()
	local isShown = Harness.waitUntil(function()
		return Harness.isShown(anchor.InteractionPrompt)
	end, 5)
	local hasTriggered = Harness.trigger(anchor.InteractionPrompt)
	return { IsShown = isShown, HasTriggered = hasTriggered, Seconds = os.clock() - startedAt }
end

function actions.request(argument)
	waitForServerTime(argument.At)
	ReplicatedStorage.Remotes.ShopRequest:FireServer(argument.Kind, argument.Id)
	return true
end

-- Trabalha à vontade até o horário dado.
function actions.work(deadline)
	return Bot.work(deadline)
end

command.OnClientEvent:Connect(function(id, name, argument)
	local ok, result = pcall(actions[name], argument)
	reply:FireServer(id, ok, if ok then result else tostring(result))
end)
reply:FireServer(0, true, "pronto")
