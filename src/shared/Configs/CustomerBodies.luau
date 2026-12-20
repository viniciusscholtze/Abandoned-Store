--!strict
--[[
	Corpos dos clientes: personagens oficiais do próprio Roblox (conta Roblox, id 1), pelo número do
	visual (outfit). A lista com a origem de cada um está em docs/BODIES.md.

	People são pessoas comuns, com proporção realista. Skins são as visitas raras.
]]
local CustomerBodies = {
	People = {
		320870661, -- City Life Man
		320899613, -- City Life Woman
		320998366, -- Police Officer Nash
		682901673, -- William "Big Bill" Conner
		1405375928, -- Noah
		1405384123, -- Vanessa
		1566353162, -- Rowdy Mechanic
		2397262482, -- Paramedic Jumpsuit
		4793835913, -- Denny
		4886052516, -- Linlin
	},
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
	HeightVariation = 0.05,
}

return table.freeze(CustomerBodies)
