--!strict
-- Busca textos da interface por chave, com substituição de {variáveis}.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Texts = require(ReplicatedStorage.Configs.Texts)
local Format = require(ReplicatedStorage.Modules.Format)

local Text = {}

function Text.get(key: string, values: { [string]: any }?): string
	local template = Texts[key]
	if not template then
		warn(`[Text] Chave inexistente: {key}`)
		return key
	end
	return Format.template(template, values)
end

return Text
