-- Mostra a fila do Lineup.server de frente e de lado e, depois, o rosto de cada criatura como no susto.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = { "Manager", "Employee", "Stocker", "Watcher", "Crawler", "Cargo", "Queue" }
local SECONDS = 6

while not workspace:GetAttribute("LineupReady") do
	task.wait(0.5)
end
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, gui in playerGui:GetChildren() do
	if gui:IsA("ScreenGui") then
		gui.Enabled = false
	end
end

local screen = Instance.new("ScreenGui")
screen.IgnoreGuiInset, screen.DisplayOrder, screen.Enabled = true, 2000, false
local grid = Instance.new("UIGridLayout")
grid.CellSize, grid.CellPadding = UDim2.fromScale(0.24, 0.48), UDim2.fromOffset(4, 4)
grid.Parent = screen
for _, name in NAMES do
	local view = Instance.new("ViewportFrame")
	view.BackgroundColor3 = Color3.new()
	view.Ambient, view.LightColor = Color3.fromRGB(92, 84, 80), Color3.fromRGB(240, 230, 212)
	view.LightDirection = Vector3.new(0.35, 0.85, -0.6)
	local camera = Instance.new("Camera")
	camera.FieldOfView, camera.CFrame = 62, CFrame.identity
	camera.Parent = view
	view.CurrentCamera = camera
	local copy = ReplicatedStorage.CreatureCopies[name]:Clone()
	local face = copy.Head.Head
	copy:PivotTo(CFrame.new(0, 0, -1.6) * CFrame.Angles(0, math.pi, 0) * face.CFrame:ToObjectSpace(copy.PrimaryPart.CFrame))
	copy.Parent = view
	view.Parent = screen
end
screen.Parent = playerGui

local startedAt = os.clock()
RunService:BindToRenderStep("Lineup", Enum.RenderPriority.Last.Value + 1, function()
	local step = math.floor((os.clock() - startedAt) / SECONDS) % 3
	Lighting.Ambient, Lighting.ExposureCompensation = Color3.fromRGB(150, 150, 150), 0.6
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	screen.Enabled = step == 2
	camera.CFrame = if step == 0
		then CFrame.lookAt(Vector3.new(0, 507, -38), Vector3.new(0, 504, 0))
		else CFrame.lookAt(Vector3.new(38, 511, -30), Vector3.new(4, 502, 0))
end)
