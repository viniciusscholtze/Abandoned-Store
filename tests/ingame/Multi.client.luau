-- Jogador automático do teste com vários jogadores. Obedece ao Multi.server.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Harness = require(script.Parent:WaitForChild("Harness"))
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)

local player, playerGui = Harness.player, Harness.playerGui
local session = ReplicatedStorage.SessionState
local command = ReplicatedStorage:WaitForChild("TestCommand") :: RemoteEvent
local reply = ReplicatedStorage:WaitForChild("TestReply") :: RemoteEvent
local random = Random.new(player.UserId)

local function waitForServerTime(at: number)
	while workspace:GetServerTimeNow() < at do
		task.wait()
	end
end

local function byProduct(tag)
	local result = {}
	for _, instance in CollectionService:GetTagged(tag) do
		result[instance:GetAttribute("ProductId")] = instance
	end
	return result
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
	for productId, shelf in byProduct(Tags.ProductShelf) do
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
	Harness.waitUntil(function()
		return Harness.isShown(anchor.InteractionPrompt)
	end, 5)
	Harness.trigger(anchor.InteractionPrompt)
	return true
end

function actions.request(argument)
	waitForServerTime(argument.At)
	ReplicatedStorage.Remotes.ShopRequest:FireServer(argument.Kind, argument.Id)
	return true
end

local function restock()
	local ids = {}
	for productId in Products do
		table.insert(ids, productId)
	end
	local productId = ids[random:NextInteger(1, #ids)]
	local prompt = Harness.approach(byProduct(Tags.StockCrate)[productId])
	for _ = 1, random:NextInteger(1, 3) do
		Harness.trigger(prompt)
		task.wait(0.2)
	end
	Harness.trigger(Harness.approach(byProduct(Tags.ProductShelf)[productId]))
	task.wait(0.3)
	if player:GetAttribute("CarriedBoxes") then
		for _, target in CollectionService:GetTagged(Tags.Interactable) do
			if target:GetAttribute("InteractionType") == "ReturnPoint" then
				Harness.trigger(Harness.approach(target))
			end
		end
	end
end

local function serve()
	for _, checkout in CollectionService:GetTagged(Tags.Checkout) do
		if checkout:GetAttribute("Items") then
			local prompt = Harness.approach(checkout)
			for _ = 1, 12 do
				if not checkout:GetAttribute("Items") then
					return
				end
				Harness.trigger(prompt)
				task.wait(0.15)
			end
		end
	end
end

local function clean()
	local messes = workspace.Messes:GetChildren()
	if #messes > 0 then
		Harness.trigger(Harness.approach(messes[random:NextInteger(1, #messes)]))
	end
end

-- Trabalha à vontade até o horário dado.
function actions.work(deadline)
	local jobs, done, missed = { restock, serve, clean }, 0, 0
	while workspace:GetServerTimeNow() < deadline do
		-- Outro jogador pode terminar o serviço no meio do caminho.
		if pcall(jobs[random:NextInteger(1, #jobs)]) then
			done += 1
		else
			missed += 1
		end
		task.wait(0.1)
	end
	return { Done = done, Missed = missed }
end

command.OnClientEvent:Connect(function(id, name, argument)
	local ok, result = pcall(actions[name], argument)
	reply:FireServer(id, ok, if ok then result else tostring(result))
end)
reply:FireServer(0, true, "pronto")
