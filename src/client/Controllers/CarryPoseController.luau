--!strict
-- Braços estendidos nos colegas que carregam caixas. O próprio corpo não aparece em primeira pessoa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CarryPoseController = {}

local ARMS: { [string]: string } = { LeftUpperArm = "LeftShoulder", RightUpperArm = "RightShoulder" }
local POSE = CFrame.Angles(math.rad(70), 0, 0)

local function pose(character: Model)
	for armName, jointName in ARMS do
		local arm = character:FindFirstChild(armName)
		local joint = arm and arm:FindFirstChild(jointName)
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			(joint :: any).Transform = POSE
		end
	end
end

function CarryPoseController.Start()
	-- PreSimulation vem depois das animações do quadro, então a pose prevalece sobre elas.
	RunService.PreSimulation:Connect(function()
		for _, player in Players:GetPlayers() do
			if player ~= Players.LocalPlayer and player.Character and player:GetAttribute("CarriedBoxes") then
				pose(player.Character)
			end
		end
	end)
end

return CarryPoseController
