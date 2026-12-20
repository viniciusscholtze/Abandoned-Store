--!strict
--[[
	Caminhada e corrida com fôlego, para teclado, controle e toque.

	Andar é o controle padrão do Roblox, com um acréscimo: nele as setas esquerda e direita
	giram a câmera; aqui elas andam para os lados, como A e D, porque quem gira é o mouse.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MovementConfig = require(ReplicatedStorage.Configs.MovementConfig)
local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Stamina = require(ReplicatedStorage.Modules.Stamina)
local UpgradeRules = require(ReplicatedStorage.Modules.UpgradeRules)

local MovementController = {
	-- (value: number, isExhausted: boolean)
	StaminaChanged = Signal.new(),
	-- (isRequested: boolean)
	SprintRequestChanged = Signal.new(),
}

local SPRINT_ACTION = "AbandonedStoreSprint"
local STRAFE_ACTION = "AbandonedStoreStrafe"
-- Acima da câmera padrão, que usa a prioridade Medium para as mesmas setas.
local STRAFE_PRIORITY = Enum.ContextActionPriority.High.Value
local MOVING_THRESHOLD = 0.1

local localPlayer = Players.LocalPlayer
local stamina = Stamina.new(MovementConfig.Stamina)
local sprintRequested = false
local sprinting = false
local strafeKeys = { [Enum.KeyCode.Left] = false, [Enum.KeyCode.Right] = false }

local function getHumanoid(): Humanoid?
	local character = localPlayer.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function getUpgrade(upgradeId: string): number
	local level = localPlayer:GetAttribute(UpgradeRules.getAttribute(upgradeId)) or 0
	return UpgradeRules.getValue(Upgrades[upgradeId], level :: number)
end

local function step(dt: number)
	local humanoid = getHumanoid()
	-- Caído, morto ou dentro de um armário, o servidor segura o corpo.
	local isHeld = localPlayer:GetAttribute("State") ~= "Active" or localPlayer:GetAttribute("Hidden")
	if not humanoid or humanoid.Health <= 0 or isHeld then
		sprinting = false
		return
	end

	local previousValue, previousExhausted = stamina.Value, stamina.IsExhausted
	local isMoving = humanoid.MoveDirection.Magnitude > MOVING_THRESHOLD
	sprinting = stamina:Step(dt, sprintRequested and isMoving, getUpgrade("Stamina"))
	local speed = if sprinting then MovementConfig.SprintSpeed else MovementConfig.WalkSpeed
	humanoid.WalkSpeed = speed * getUpgrade("Speed")

	if stamina.Value ~= previousValue or stamina.IsExhausted ~= previousExhausted then
		MovementController.StaminaChanged:Fire(stamina.Value, stamina.IsExhausted)
	end
end

local function getStrafe(): number
	return (if strafeKeys[Enum.KeyCode.Right] then 1 else 0) - (if strafeKeys[Enum.KeyCode.Left] then 1 else 0)
end

-- Roda logo depois do controle padrão e refaz o movimento do quadro somando as setas.
local function applyStrafe(controls: any)
	local camera = workspace.CurrentCamera
	local strafe = getStrafe()
	if strafe == 0 or not camera then
		return
	end
	local move = controls:GetMoveVector() :: Vector3 -- X: direita, Z: para trás
	local right = camera.CFrame.RightVector
	local forward = Vector3.yAxis:Cross(right)
	local direction = right * math.clamp(move.X + strafe, -1, 1) - forward * move.Z
	localPlayer:Move(if direction.Magnitude > 1 then direction.Unit else direction, false)
end

local function onCharacterAdded(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = MovementConfig.JumpHeight
	humanoid.WalkSpeed = MovementConfig.WalkSpeed
end

function MovementController.SetSprintRequested(isRequested: boolean)
	if sprintRequested ~= isRequested then
		sprintRequested = isRequested
		MovementController.SprintRequestChanged:Fire(isRequested)
	end
end

function MovementController.IsSprintRequested(): boolean
	return sprintRequested
end

function MovementController.IsSprinting(): boolean
	return sprinting
end

function MovementController.Start()
	ContextActionService:BindAction(SPRINT_ACTION, function(_, inputState: Enum.UserInputState)
		MovementController.SetSprintRequested(inputState == Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)

	ContextActionService:BindActionAtPriority(
		STRAFE_ACTION,
		function(_, inputState: Enum.UserInputState, input: InputObject)
			strafeKeys[input.KeyCode] = inputState == Enum.UserInputState.Begin
			return Enum.ContextActionResult.Sink
		end,
		false,
		STRAFE_PRIORITY,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right
	)
	local playerModule = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any
	local controls = (require(playerModule) :: any):GetControls()
	RunService:BindToRenderStep(STRAFE_ACTION, Enum.RenderPriority.Input.Value + 1, function()
		applyStrafe(controls)
	end)

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		task.spawn(onCharacterAdded, localPlayer.Character)
	end
	RunService.PreSimulation:Connect(step)
end

return MovementController
