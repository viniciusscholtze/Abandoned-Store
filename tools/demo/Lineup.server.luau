-- Põe todas as criaturas em fila, longe do mapa, para conferir tamanho, direção e pose.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local NAMES = { "Manager", "Employee", "Stocker", "Watcher", "Crawler", "Cargo", "Queue" }

local floor = Instance.new("Part")
floor.Name = "Lineup"
floor.Anchored, floor.Size, floor.CFrame = true, Vector3.new(120, 1, 60), CFrame.new(0, 499.5, 0)
floor.Color = Color3.fromRGB(70, 72, 74)
local light = Instance.new("PointLight")
light.Range, light.Brightness = 60, 2
light.Parent = floor
floor.Parent = workspace

local function onPlayer(player: Player)
	player.ReplicationFocus = floor
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end

task.wait(12) -- o CreatureBuilder ainda está carregando os corpos
for index, name in NAMES do
	local creature = ServerStorage.Creatures[name]:Clone()
	local height = if name == "Crawler" then 509 else 500
	creature:PivotTo(CFrame.new((index - 4) * 9, height, 0))
	creature.Parent = workspace
	print(`[TESTE] {name}: FaceHeight {creature:GetAttribute("FaceHeight")}, esculpido {creature:FindFirstChild("Sculpt", true) ~= nil}`)
end
workspace:SetAttribute("LineupReady", true)
