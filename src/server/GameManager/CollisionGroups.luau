--!strict
--[[
	Grupos de colisão. Clientes atravessam portas, jogadores e uns aos outros, e jogadores
	atravessam jogadores: assim ninguém consegue prender ninguém em uma porta ou corredor.
]]
local PhysicsService = game:GetService("PhysicsService")

local CollisionGroups = {
	Players = "Players",
	Customers = "Customers",
	Doors = "Doors",
}

function CollisionGroups.register()
	for _, name in { CollisionGroups.Players, CollisionGroups.Customers, CollisionGroups.Doors } do
		PhysicsService:RegisterCollisionGroup(name)
	end
	for _, other in { CollisionGroups.Customers, CollisionGroups.Players, CollisionGroups.Doors } do
		PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Customers, other, false)
	end
	PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Players, CollisionGroups.Players, false)
end

return CollisionGroups
