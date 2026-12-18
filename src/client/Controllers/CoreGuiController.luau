--!strict
-- Desliga as interfaces padrão do Roblox que o jogo substitui.
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local CoreGuiController = {}

function CoreGuiController.Start()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	UserInputService.MouseIconEnabled = false
end

return CoreGuiController
