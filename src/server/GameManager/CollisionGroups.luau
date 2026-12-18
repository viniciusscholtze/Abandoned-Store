--!strict
--[[
	Grupos de colisão. Clientes atravessam portas, jogadores e uns aos outros: assim ninguém
	consegue prender um cliente, e um corredor cheio não trava a loja.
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
end

return CollisionGroups
