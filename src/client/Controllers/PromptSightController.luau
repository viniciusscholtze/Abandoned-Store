--!strict
--[[
	Linha de visão dos prompts. A do Roblox (RequiresLineOfSight) também é bloqueada por
	pessoas, e um colega ou cliente na frente da prateleira esconderia a interação. Aqui só
	paredes e móveis bloqueiam.

	Também esconde de quem caiu o próprio ponto de resgate (atributo OwnerId).

	Um prompt encoberto fica com alcance zero neste cliente. O servidor não é afetado.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Configs.Tags)

local PromptSightController = {}

local CHECK_INTERVAL = 0.1

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function getPeople(): { Instance }
	local people: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(people, player.Character)
		end
	end
	for _, name in { "Customers", "CarriedBoxes" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(people, folder)
		end
	end
	return people
end

local function isBlocked(eye: Vector3, anchor: BasePart): boolean
	local hit = workspace:Raycast(eye, anchor.Position - eye, params)
	return hit ~= nil and hit.Instance ~= anchor and not hit.Instance:IsDescendantOf(anchor)
end

local function update()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	params.FilterDescendantsInstances = getPeople()
	for _, prompt in CollectionService:GetTagged(Tags.SightPrompt) do
		local anchor = prompt.Parent
		local reach = prompt:GetAttribute("Reach")
		if prompt:IsA("ProximityPrompt") and anchor and anchor:IsA("BasePart") and type(reach) == "number" then
			-- A câmera fica um pouco acima do corpo, de onde o Roblox mede a distância.
			local isNear = (anchor.Position - eye).Magnitude < reach + 4
			local isOwn = anchor:GetAttribute("OwnerId") == Players.LocalPlayer.UserId
			prompt.MaxActivationDistance = if isOwn or (isNear and isBlocked(eye, anchor)) then 0 else reach
		end
	end
end

function PromptSightController.Start()
	while true do
		update()
		task.wait(CHECK_INTERVAL)
	end
end

return PromptSightController
