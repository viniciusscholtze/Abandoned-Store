--!strict
--[[
	Grupos de colisão. Clientes atravessam portas, carros, jogadores e uns aos outros, e jogadores
	atravessam jogadores: assim ninguém consegue prender ninguém em uma porta ou corredor.
]]
local PhysicsService = game:GetService("PhysicsService")

local CollisionGroups = {
	Players = "Players",
	Customers = "Customers",
	Doors = "Doors",
	Cars = "Cars",
}

function CollisionGroups.register()
	for _, name in { CollisionGroups.Players, CollisionGroups.Customers, CollisionGroups.Doors, CollisionGroups.Cars } do
		PhysicsService:RegisterCollisionGroup(name)
	end
	local passable = { CollisionGroups.Customers, CollisionGroups.Players, CollisionGroups.Doors, CollisionGroups.Cars }
	for _, other in passable do
		PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Customers, other, false)
	end
	PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Players, CollisionGroups.Players, false)
end

return CollisionGroups
