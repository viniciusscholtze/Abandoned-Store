--!strict
-- Atalhos de quem está fazendo o jogo. Só valem no Studio e, publicado, para o dono da experiência.
local AdminConfig = {
	-- Enche todas as prateleiras. No chat ou com a tecla (nome de Enum.KeyCode).
	Restock = { Command = "/repor", Alias = "/encher", Key = "P" },
}

return table.freeze(AdminConfig)
