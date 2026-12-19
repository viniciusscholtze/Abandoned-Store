--!strict
--[[
	Bagunças que surgem na loja e quem as limpa.

	Aparecem em pontos do mapa com a tag MessSpot (atributo Kind) a partir dos modelos de
	ServerStorage/Messes. O que sobra de uma noite continua na seguinte.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Messes = require(ReplicatedStorage.Configs.Messes)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)
local ProductService = require(script.Parent.ProductService)
local TaskService = require(script.Parent.TaskService)

local CleaningService = {}

local random = Random.new()
local spotsByKind: { [string]: { BasePart } } = {}
local messBySpot: { [BasePart]: Instance } = {}
local messCount = 0
local bag: { string } = {}
local folder: Folder

local function setMessCount(count: number)
	messCount = count
	TaskService.SetMessCount(count)
end

local function getKind(mess: Instance): Messes.Mess
	return Messes.Kinds[mess:GetAttribute("Kind") :: string]
end

local function isNearPlayer(position: Vector3): boolean
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - position).Magnitude < Messes.MinPlayerDistance then
			return true
		end
	end
	return false
end

local function pickSpot(kind: string): BasePart?
	local free: { BasePart } = {}
	for _, spot in spotsByKind[kind] or {} do
		if not messBySpot[spot] and not isNearPlayer(spot.Position) then
			table.insert(free, spot)
		end
	end
	return if #free > 0 then free[random:NextInteger(1, #free)] else nil
end

-- Sorteio sem repetição: cada rodada traz todos os tipos, na proporção de Weight.
local function drawKind(): string
	if #bag == 0 then
		for kind, config in Messes.Kinds do
			for _ = 1, config.Weight do
				table.insert(bag, kind)
			end
		end
		random:Shuffle(bag)
	end
	return table.remove(bag) :: string
end

local function getLimit(base: number, perPlayer: number): number
	return base + perPlayer * #Players:GetPlayers()
end

local function spawnMess()
	if messCount >= getLimit(Messes.MaxBase, Messes.MaxPerPlayer) then
		return
	end
	local kind = drawKind()
	local spot = pickSpot(kind)
	if not spot then
		return
	end
	local mess = (ServerStorage.Messes:FindFirstChild(kind) :: Model):Clone()
	mess:SetAttribute("Kind", kind)
	mess:SetAttribute("ProductId", spot:GetAttribute("ProductId"))
	mess:SetAttribute("HoldDuration", Messes.Kinds[kind].HoldDuration)
	mess:PivotTo(spot.CFrame)
	mess.Parent = folder
	messBySpot[spot] = mess
	setMessCount(messCount + 1)
end

local function clean(player: Player, mess: Instance)
	for spot, current in messBySpot do
		if current == mess then
			messBySpot[spot] = nil
			local productId = mess:GetAttribute("ProductId")
			if productId then
				ProductService.Discard(tostring(productId), Messes.ExpiredUnits)
			end
			AudioService.Play("Clean", spot.Position)
			TaskService.Report(player, getKind(mess).Work, 1)
			setMessCount(messCount - 1)
			mess:Destroy()
			return
		end
	end
end

local function onPhaseChanged(phase: string)
	if phase == "Preparation" then
		for _ = messCount + 1, getLimit(Messes.InitialBase, Messes.InitialPerPlayer) do
			spawnMess()
		end
	elseif phase == "Shift" then
		while NightService.GetPhase() == "Shift" do
			local speed = 1 + Messes.SpeedPerExtraPlayer * math.max(0, #Players:GetPlayers() - 1)
			task.wait(random:NextNumber(Messes.SpawnInterval.Min, Messes.SpawnInterval.Max) / speed)
			spawnMess()
		end
	end
end

function CleaningService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Messes"
	folder.Parent = workspace
	for _, spot in CollectionService:GetTagged(Tags.MessSpot) do
		local kind = spot:GetAttribute("Kind") :: string
		spotsByKind[kind] = spotsByKind[kind] or {}
		table.insert(spotsByKind[kind], spot :: BasePart)
	end
	InteractionService.RegisterHandler("Mess", {
		GetActionText = function(mess)
			return Text.get(getKind(mess).ActionKey)
		end,
		GetObjectText = function(mess)
			return Text.get(getKind(mess).ObjectKey)
		end,
		Interact = clean,
	})
	NightService.PhaseChanged:Connect(onPhaseChanged)
end

return CleaningService
