--!strict
-- Caminhada e corrida com fôlego, para teclado, controle e toque.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MovementConfig = require(ReplicatedStorage.Configs.MovementConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Stamina = require(ReplicatedStorage.Modules.Stamina)

local MovementController = {
	-- (value: number, isExhausted: boolean)
	StaminaChanged = Signal.new(),
	-- (isRequested: boolean)
	SprintRequestChanged = Signal.new(),
}

local SPRINT_ACTION = "AbandonedStoreSprint"
local MOVING_THRESHOLD = 0.1

local localPlayer = Players.LocalPlayer
local stamina = Stamina.new(MovementConfig.Stamina)
local sprintRequested = false
local sprinting = false

local function getHumanoid(): Humanoid?
	local character = localPlayer.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function step(dt: number)
	local humanoid = getHumanoid()
	if not humanoid or humanoid.Health <= 0 then
		sprinting = false
		return
	end

	local previousValue, previousExhausted = stamina.Value, stamina.IsExhausted
	local isMoving = humanoid.MoveDirection.Magnitude > MOVING_THRESHOLD
	sprinting = stamina:Step(dt, sprintRequested and isMoving)
	humanoid.WalkSpeed = if sprinting then MovementConfig.SprintSpeed else MovementConfig.WalkSpeed

	if stamina.Value ~= previousValue or stamina.IsExhausted ~= previousExhausted then
		MovementController.StaminaChanged:Fire(stamina.Value, stamina.IsExhausted)
	end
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

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		task.spawn(onCharacterAdded, localPlayer.Character)
	end
	RunService.PreSimulation:Connect(step)
end

return MovementController
