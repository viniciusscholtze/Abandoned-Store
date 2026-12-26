--!strict
-- Obras de outros autores usadas no jogo. A licença CC-BY exige o crédito: ao trocar ou tirar um
-- modelo, atualize aqui e em docs/MONSTROS.md. Mesh é o nome em assets/Monsters.rbxm.
export type Credit = { Mesh: string, Title: string, Author: string }

local Credits: { Credit } = {
	{ Mesh = "ManagerBody", Title = "Realistic Zombie Hitman", Author = "Jungle Jim" },
	{ Mesh = "WatcherFace", Title = "Blind Creature Head", Author = "fercho gunses" },
	{ Mesh = "WatcherBody", Title = "Terrifying Hooded Horror Woman", Author = "PurplePoint" },
	{ Mesh = "ImpostorHead", Title = "Burned Male Face", Author = "3DArtistAndrew" },
	-- Só a animação de andar, nas pernas do Repositor e do Gerente.
	{ Mesh = "StockerBody", Title = "ManThing", Author = "Shedmon" },
	{ Mesh = "Employee", Title = "Horror mask", Author = "Bulat.Shakirov" },
	{ Mesh = "StockerBody", Title = "Man Hybrid", Author = "Robin Mikalsen" },
	{ Mesh = "Crawler", Title = "Shadow Stalker", Author = "DevPoly3D" },
	{ Mesh = "Cargo", Title = "Head spider", Author = "silicat" },
	{ Mesh = "Queue", Title = "Three-Head Baby Mutant", Author = "LxNazarov" },
}

return table.freeze(Credits)
