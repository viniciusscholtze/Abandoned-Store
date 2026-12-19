--!strict
-- Leitor de documentos. O conteúdo vem de Configs/Documents.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Documents = require(ReplicatedStorage.Configs.Documents)
local UI = script.Parent.Parent.UI
local ModalScreen = require(UI.ModalScreen)
local Theme = require(UI.Theme)

local DocumentController = {}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

function DocumentController.Start()
	local source = ModalScreen.createText(1, Theme.Bold, 17, Theme.Green)
	local title = ModalScreen.createText(2, Theme.Bold, 30, Theme.Ink)
	local body = ModalScreen.createText(1, Theme.Document, 18, Theme.Ink)
	body.LineHeight = 1.2
	local scroll = ModalScreen.createScroll(3, 140, { body })
	local screen = playerGui:WaitForChild("InvestigationUI") :: ScreenGui
	local modal = ModalScreen.new(screen, Vector2.new(560, 500), { source, title, scroll })

	ReplicatedStorage.Remotes.ShowDocument.OnClientEvent:Connect(function(documentId: string)
		local document = Documents[documentId]
		if not document then
			warn(`[DocumentController] Documento inexistente: {documentId}`)
			return
		end
		source.Text = document.Source
		title.Text = document.Title
		body.Text = document.Body
		scroll.CanvasPosition = Vector2.zero
		modal:Open()
	end)
end

return DocumentController
