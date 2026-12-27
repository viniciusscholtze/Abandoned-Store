--!strict
--[[
	Sombras das luzes de dentro (ver ShadowController). Todas ao mesmo tempo seriam pesadas demais, então
	só as mais próximas de quem olha fazem sombra, e a opção do menu as desliga.
]]
local ShadowConfig = {
	Count = 3,
	-- Studs; mais longe que isto, a sombra não se nota.
	Range = 42,
	Interval = 0.35,
	-- Quem já faz sombra só perde o lugar para uma luz bem mais próxima: sem isto, no meio do caminho
	-- entre duas, as sombras ficariam trocando.
	Hold = 0.72,
}

return table.freeze(ShadowConfig)
