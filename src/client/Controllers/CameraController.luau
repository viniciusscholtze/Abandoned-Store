--!strict
--[[
	Acabamento da câmera em primeira pessoa: balanço ao andar e campo de visão na corrida.
	A câmera em si é a padrão do Roblox, travada por StarterPlayer.CameraMode.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraConfig = require(ReplicatedStorage.Configs.CameraConfig)
local MovementController = require(script.Parent.MovementController)

local CameraController = {}

local BIND_NAME = "AbandonedStoreCamera"

local localPlayer = Players.LocalPlayer
local bobPhase = 0

-- Suavização exponencial, igual em qualquer taxa de quadros.
local function damp(response: number, dt: number): number
	return 1 - math.exp(-response * dt)
end

local function getBobOffset(humanoid: Humanoid, root: BasePart, dt: number): Vector3
	if GuiService.ReducedMotionEnabled or humanoid.FloorMaterial == Enum.Material.Air then
		return Vector3.zero
	end
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if speed < 0.5 then
		return Vector3.zero
	end
	local bob = CameraConfig.HeadBob
	bobPhase = (bobPhase + speed * bob.CyclesPerStud * dt) % 1
	local angle = bobPhase * 2 * math.pi
	return Vector3.new(math.sin(angle) * bob.Horizontal, math.sin(angle * 2) * bob.Vertical, 0)
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (camera and humanoid and root and root:IsA("BasePart")) then
		return
	end

	local offset = getBobOffset(humanoid, root, dt)
	humanoid.CameraOffset = humanoid.CameraOffset:Lerp(offset, damp(CameraConfig.HeadBob.Response, dt))

	local isSprinting = MovementController.IsSprinting() and not GuiService.ReducedMotionEnabled
	local targetFov = if isSprinting then CameraConfig.SprintFieldOfView else CameraConfig.FieldOfView
	camera.FieldOfView += (targetFov - camera.FieldOfView) * damp(CameraConfig.FieldOfViewResponse, dt)
end

function CameraController.Start()
	-- Antes da câmera padrão, que lê CameraOffset no mesmo quadro.
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value - 1, step)
end

return CameraController
