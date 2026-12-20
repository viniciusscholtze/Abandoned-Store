-- Servidor da mostra de sustos (variante "sustos"). Só existe nessa cópia do jogo.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Apparition = require(ServerScriptService.AI.Apparition)
local DoorService = require(ServerScriptService.Services.DoorService)
local HorrorDirector = require(ServerScriptService.Horror.HorrorDirector)

local DISTANCE = 12

local function find(tag, name)
	for _, instance in CollectionService:GetTagged(tag) do
		if instance.Name == name and instance:IsDescendantOf(workspace) then
			return instance
		end
	end
	error(`{name} não existe no mapa`)
end

local actions = {}

-- Os corpos são montados pela internet no começo do servidor.
function actions.isReady()
	for _, creature in ServerStorage.Creatures:GetChildren() do
		if not creature:GetAttribute("FaceHeight") then
			return false
		end
	end
	return true
end

-- A criatura aparece diante da pessoa e dá o susto de tela inteira dela.
function actions.creature(player, name)
	local root = player.Character.HumanoidRootPart
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local feet = root.Position + look * DISTANCE - Vector3.new(0, 3, 0)
	local body = Apparition.create(name, CFrame.lookAt(feet, feet - look))
	task.wait(1.6)
	body:SetAttribute("Noticed", true)
	task.wait(0.5)
	Apparition.jumpscare(body, player, 1)
	task.wait(1)
	body:Destroy()
	return true
end

-- Um susto do jogo, no lugar em que acontece.
function actions.event(player, eventId, doorName)
	local context = { Player = player }
	if eventId == "DoorAmbush" then
		context.Door = find("Door", doorName)
		DoorService.SetOpen(context.Door, true)
	elseif eventId == "CheckoutCrawler" then
		context.Checkout = find("Checkout", "Checkout_1")
	end
	return HorrorDirector.Trigger(eventId, context)
end

local remote = Instance.new("RemoteFunction")
remote.Name = "ScareShow"
remote.OnServerInvoke = function(player, action, ...)
	return actions[action](player, ...)
end
remote.Parent = ReplicatedStorage
