--!strict
--[[
	Visitas raras: fantasias oficiais do próprio Roblox (conta Roblox, id 1), pelo número do visual
	(outfit). A origem de cada uma está em docs/BODIES.md. Os clientes comuns usam o corpo padrão
	do Roblox, com as cores de CustomerConfig.
]]
local CustomerBodies = {
	Skins = {
		1662204913, -- Crazy Clown
		5143130080, -- Fox Mascot
		2639925009, -- Dog Mascot
		3590644845, -- Cat Mascot
		5690375745, -- Hazmat Suit
		525519983, -- Vacation Rex
		321308434, -- Skelly
		404263411, -- Fancy Mr. Fox
		895148395, -- Roblox Zombie
		742189824, -- Sammy "Slick" Witter
		1026532319, -- T-Rex Skeleton
		321286948, -- Drop Dead Tedd
		525543725, -- Astro Snowman
		131929541, -- Mr. Robot
		2219390889, -- Dennis
		1992500252, -- Kenneth
	},
	-- De cada tantos clientes, quantos são uma visita rara.
	SkinChance = 0.07,
	-- Corpos comuns guardados para reutilizar: mais corpos, mais variedade e mais memória.
	PoolSize = 10,
	-- Quantos já ficam prontos antes de a loja abrir; criar um leva de 1 a 3 segundos.
	Warm = 4,
}

return table.freeze(CustomerBodies)
