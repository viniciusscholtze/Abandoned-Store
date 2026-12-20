--!strict
--[[
	O Vigia, do lado de fora da loja: vem do escuro na direção de quem sai e só anda quando ninguém
	olha para ele. Tempos em segundos, distâncias em studs.
]]
local OutsideConfig = {
	Enabled = true,

	-- Quanto tempo alguém fica lá fora até ele surgir, e de quão longe.
	AppearSeconds = 2.5,
	AppearDistance = { Min = 26, Max = 60 },
	Speed = 6.5,
	-- Encostar nele é acordar na porta da loja, depois da tela preta.
	CatchDistance = 6,
	BlackSeconds = 1.5,
	-- Sem ninguém lá fora, vai embora depois disto.
	LeaveSeconds = 4,
	-- Depois de pegar alguém, dá este sossego.
	CooldownSeconds = 30,
}

return table.freeze(OutsideConfig)
