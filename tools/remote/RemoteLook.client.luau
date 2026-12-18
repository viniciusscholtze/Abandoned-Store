--!strict
--[[
	Câmera em primeira pessoa para testar o jogo por acesso remoto (AnyDesk e parecidos).

	A câmera normal trava o mouse no centro e lê quanto ele andou. Por acesso remoto só
	chega a posição do cursor, e ela não gira. Aqui o mouse fica solto e a câmera segue a
	posição: mover o cursor gira, e encostá-lo na borda continua girando.

	tools/build-variant.luau coloca este script em uma cópia do jogo. Ele nunca entra no
	arquivo principal.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local UserGameSettings = UserSettings():GetService("UserGameSettings")

local DEGREES_PER_PIXEL = 0.3
local EDGE_FRACTION = 0.15 -- faixa da tela, em cada borda, que mantém o giro
local EDGE_YAW_SPEED = 150 -- graus por segundo com o cursor encostado na borda
local EDGE_PITCH_SPEED = 70
local MAX_PITCH = 80
local EYE_HEIGHT = 1.5

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local yaw, pitch = 0, 0
local lastPosition: Vector2? = nil
local currentRoot: BasePart? = nil

-- 0 no meio da tela; cresce até 1 ou -1 dentro da faixa da borda.
local function getEdgePush(position: number, size: number): number
	local fromCenter = math.clamp(position / size * 2 - 1, -1, 1)
	local start = 1 - EDGE_FRACTION * 2
	return math.sign(fromCenter) * math.max(0, math.abs(fromCenter) - start) / (1 - start)
end

local function isReading(): boolean
	local reader = playerGui:FindFirstChild("InvestigationUI")
	return reader ~= nil and reader:IsA("ScreenGui") and reader.Enabled
end

local function updateAngles(viewport: Vector2, dt: number)
	local position = UserInputService:GetMouseLocation()
	local previous = lastPosition or position
	lastPosition = position
	if isReading() then
		return
	end
	local moved = position - previous
	yaw -= moved.X * DEGREES_PER_PIXEL + getEdgePush(position.X, viewport.X) * EDGE_YAW_SPEED * dt
	pitch -= moved.Y * DEGREES_PER_PIXEL + getEdgePush(position.Y, viewport.Y) * EDGE_PITCH_SPEED * dt
	pitch = math.clamp(pitch, -MAX_PITCH, MAX_PITCH)
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (camera and character and humanoid and root and root:IsA("BasePart")) then
		return
	end

	if root ~= currentRoot then
		-- Personagem novo: começa olhando para onde ele nasceu virado.
		currentRoot = root
		local _, y = root.CFrame:ToEulerAnglesYXZ()
		yaw, pitch = math.deg(y), 0
	end

	-- O Roblox devolve a câmera para Custom a cada personagem novo.
	camera.CameraType = Enum.CameraType.Scriptable
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	UserGameSettings.RotationType = Enum.RotationType.CameraRelative

	updateAngles(camera.ViewportSize, dt)
	local rotation = CFrame.fromEulerAnglesYXZ(math.rad(pitch), math.rad(yaw), 0)
	local eye = root.Position + Vector3.new(0, EYE_HEIGHT, 0) + rotation:VectorToWorldSpace(humanoid.CameraOffset)
	camera.CFrame = CFrame.new(eye) * rotation
	camera.Focus = camera.CFrame

	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = 1
		end
	end
end

RunService:BindToRenderStep("AbandonedStoreRemoteLook", Enum.RenderPriority.Camera.Value + 1, step)
