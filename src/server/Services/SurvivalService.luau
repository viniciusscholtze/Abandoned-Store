--!strict
--[[
	Quem caiu, quem morreu e quem foi resgatado.

	Player.State: Active, Downed (espera socorro até DownedUntil, hora do servidor) ou Dead (fora
	até a noite seguinte). O corpo de quem cai fica ancorado pelo servidor, deitado onde caiu, com
	um ponto de resgate na pasta workspace.Downed.

	Com ninguém de pé, a noite fracassa. Sozinho, há uma segunda chance (ver SurvivalConfig), e o
	kit de socorros (atributo OwnMedKit) dá mais uma, também em equipe.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local SurvivalConfig = require(ReplicatedStorage.Configs.SurvivalConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Text = require(ReplicatedStorage.Modules.Text)
local NightService = require(ServerScriptService.GameManager.NightService)
local AudioService = require(script.Parent.AudioService)
local InteractionService = require(script.Parent.InteractionService)
local InventoryService = require(script.Parent.InventoryService)

local SurvivalService = {
	-- (player: Player)
	Fell = Signal.new(),
}

local LYING_HEIGHT = 1.1
local folder: Folder

-- Por noite, e por UserId para valer também para quem sai e volta.
local falls: { [number]: number } = {}
local secondChances: { [number]: number } = {}
local deadIds: { [number]: boolean } = {}

local points: { [Player]: BasePart } = {}
-- Muda a cada queda, para um relógio antigo não agir sobre uma queda nova.
local tokens: { [Player]: number } = {}
local protectedUntil: { [Player]: number } = {}

local function getRoot(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function isNightOver(): boolean
	local phase = NightService.GetPhase()
	return phase == nil or phase == "Results"
end

function SurvivalService.IsActive(player: Player): boolean
	return player:GetAttribute("State") == "Active"
end

-- Acabou de se levantar: a criatura o ignora.
function SurvivalService.IsProtected(player: Player): boolean
	return os.clock() < (protectedUntil[player] or 0)
end

local function getFloor(position: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Map }
	local hit = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), params)
	return if hit then hit.Position.Y else position.Y - 3
end

local function lieDown(player: Player)
	local root = getRoot(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local position = Vector3.new(root.Position.X, getFloor(root.Position) + LYING_HEIGHT, root.Position.Z)
	root.Anchored = true
	humanoid.PlatformStand = true
	root.CFrame = CFrame.new(position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(90), 0, 0)
end

local function standUp(player: Player)
	local root = getRoot(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	local position = Vector3.new(root.Position.X, getFloor(root.Position) + 3.2, root.Position.Z)
	local look = -root.CFrame.UpVector -- deitado de costas, a cabeça aponta para trás
	humanoid.PlatformStand = false
	root.CFrame = CFrame.lookAt(position, position + Vector3.new(look.X, 0, look.Z))
	root.Anchored = false
	root:SetNetworkOwner(player)
end

local function removePoint(player: Player)
	if points[player] then
		points[player]:Destroy()
		points[player] = nil
	end
end

local function createPoint(player: Player)
	local root = getRoot(player)
	if not root then
		return
	end
	local point = Instance.new("Part")
	point.Name = "RescuePoint"
	point.Size = Vector3.one
	point.Transparency = 1
	point.Anchored, point.CanCollide, point.CanQuery, point.CanTouch = true, false, false, false
	point.Position = root.Position + Vector3.new(0, 0.8, 0)
	point:SetAttribute("InteractionType", "Rescue")
	-- O próprio caído não vê o aviso de resgate (ver PromptSightController).
	point:SetAttribute("OwnerId", player.UserId)
	point:SetAttribute("HoldDuration", SurvivalConfig.RescueHold)
	point:AddTag(Tags.Interactable)
	point.Parent = folder
	points[player] = point
end

-- Quem ainda vai se levantar por conta própria conta como de pé.
local function countStanding(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		local isRecovering = player:GetAttribute("State") == "Downed" and player:GetAttribute("CanRecover") == true
		count += if SurvivalService.IsActive(player) or isRecovering then 1 else 0
	end
	return count
end

local function announce(player: Player, textKey: string)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			ReplicatedStorage.Remotes.Notify:FireClient(other, textKey, { name = player.DisplayName })
		end
	end
end

local function die(player: Player)
	tokens[player] = (tokens[player] or 0) + 1
	removePoint(player)
	deadIds[player.UserId] = true
	player:SetAttribute("DownedUntil", nil)
	player:SetAttribute("State", "Dead")
	announce(player, "notify.died")
end

-- Ninguém de pé: quem está caído não tem mais quem o ajude.
local function checkTeam()
	if isNightOver() or countStanding() > 0 or #Players:GetPlayers() == 0 then
		return
	end
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("State") == "Downed" then
			die(player)
		end
	end
	NightService.Fail()
end

local function getUp(player: Player)
	tokens[player] = (tokens[player] or 0) + 1
	removePoint(player)
	player:SetAttribute("DownedUntil", nil)
	player:SetAttribute("State", "Active")
	protectedUntil[player] = os.clock() + SurvivalConfig.ProtectedSeconds
	standUp(player)
	local root = getRoot(player)
	if root then
		AudioService.Play("Gasp", root.Position)
	end
end

local function hasSecondChance(player: Player): boolean
	local chances = if #Players:GetPlayers() == 1 then SurvivalConfig.SoloSecondChances else 0
	if player:GetAttribute("OwnMedKit") then
		chances += 1
	end
	return (secondChances[player.UserId] or 0) < chances
end

-- Derruba quem está de pé. Retorna false se não estava.
function SurvivalService.Down(player: Player): boolean
	if not SurvivalService.IsActive(player) or SurvivalService.IsProtected(player) or isNightOver() then
		return false
	end
	local userId = player.UserId
	falls[userId] = (falls[userId] or 0) + 1
	local token = (tokens[player] or 0) + 1
	tokens[player] = token
	InventoryService.ReturnAll(player)

	local canRecover = hasSecondChance(player)
	local isLast = countStanding() == 1 and not canRecover
	local waits = SurvivalConfig.BleedoutSeconds
	local seconds = if canRecover
		then SurvivalConfig.SoloRecoverSeconds
		elseif isLast then SurvivalConfig.TeamDownSeconds
		else waits[math.min(falls[userId], #waits)]
	player:SetAttribute("CanRecover", canRecover)
	player:SetAttribute("DownedUntil", workspace:GetServerTimeNow() + seconds)
	player:SetAttribute("State", "Downed")
	SurvivalService.Fell:Fire(player)
	lieDown(player)
	local root = getRoot(player)
	if root then
		AudioService.Play("BodyFall", root.Position)
	end
	if not isLast and not canRecover then
		createPoint(player)
		announce(player, "notify.downed")
	end

	task.delay(seconds, function()
		if tokens[player] ~= token or isNightOver() then
			return
		end
		if canRecover then
			secondChances[userId] = (secondChances[userId] or 0) + 1
			getUp(player)
			ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.secondChance")
		else
			die(player)
			checkTeam()
		end
	end)
	return true
end

-- Todos de volta, inteiros, para uma noite nova.
local function startNight()
	table.clear(falls)
	table.clear(secondChances)
	table.clear(deadIds)
	for _, player in Players:GetPlayers() do
		local state = player:GetAttribute("State")
		-- Quem acabou de entrar ainda não tem estado, e já está nascendo.
		if state == "Downed" or state == "Dead" then
			tokens[player] = (tokens[player] or 0) + 1
			removePoint(player)
			player:SetAttribute("DownedUntil", nil)
			player:SetAttribute("State", "Active")
			task.spawn(player.LoadCharacterAsync, player)
		end
	end
end

-- Um corpo novo não apaga o que aconteceu: renascer caído é morrer, e morto continua morto.
local function onCharacterAdded(player: Player, character: Model)
	if SurvivalService.IsActive(player) then
		return
	end
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.2)
	if player.Character ~= character then
		return
	end
	if player:GetAttribute("State") == "Downed" then
		die(player)
		checkTeam()
	end
	if player:GetAttribute("State") == "Dead" then
		lieDown(player)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if deadIds[player.UserId] then
		player:SetAttribute("State", "Dead")
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end
end

local function onPlayerRemoving(player: Player)
	if player:GetAttribute("State") == "Downed" then
		deadIds[player.UserId] = true
	end
	removePoint(player)
	tokens[player], protectedUntil[player] = nil, nil
	-- Quem sai ainda conta em GetPlayers durante este evento.
	task.defer(checkTeam)
end

function SurvivalService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Downed"
	folder.Parent = workspace
	InteractionService.RegisterHandler("Rescue", {
		GetActionText = function()
			return Text.get("action.rescue")
		end,
		GetObjectText = function(point)
			local player = Players:GetPlayerByUserId(point:GetAttribute("OwnerId") :: number)
			return if player then player.DisplayName else ""
		end,
		Interact = function(rescuer, point)
			local player = Players:GetPlayerByUserId(point:GetAttribute("OwnerId") :: number)
			if player and player ~= rescuer and player:GetAttribute("State") == "Downed" then
				getUp(player)
				announce(player, "notify.rescued")
			end
		end,
	})
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			startNight()
		end
	end)
end

function SurvivalService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return SurvivalService
