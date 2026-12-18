--!strict
-- Leitura de documentos. O registro de pistas e o diário entram na Etapa 7.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Documents = require(ReplicatedStorage.Configs.Documents)
local Text = require(ReplicatedStorage.Modules.Text)
local InteractionService = require(script.Parent.InteractionService)

local InvestigationService = {}

function InvestigationService.Init()
	InteractionService.RegisterHandler("Document", {
		GetActionText = function()
			return Text.get("action.read")
		end,
		GetObjectText = function(target)
			return Text.get(tostring(target:GetAttribute("LabelKey")))
		end,
		Interact = function(player, target)
			local documentId = tostring(target:GetAttribute("DocumentId"))
			if not Documents[documentId] then
				warn(`[InvestigationService] Documento inexistente: {documentId}`)
				return
			end
			ReplicatedStorage.Remotes.ShowDocument:FireClient(player, documentId)
		end,
	})
end

return InvestigationService
