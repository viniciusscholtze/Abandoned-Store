--!strict
-- A tecla dos atalhos de teste (ver Configs/AdminConfig). O servidor confere quem pediu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AdminConfig = require(ReplicatedStorage.Configs.AdminConfig)

local AdminController = {}

function AdminController.Start()
	local restockKey = (Enum.KeyCode :: any)[AdminConfig.Restock.Key]
	UserInputService.InputBegan:Connect(function(input: InputObject, isHandled: boolean)
		if not isHandled and input.KeyCode == restockKey then
			ReplicatedStorage.Remotes.AdminRequest:FireServer("Restock")
		end
	end)
end

return AdminController
