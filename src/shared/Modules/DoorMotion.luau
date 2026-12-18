--!strict
--[[
	Geometria das portas, compartilhada entre servidor e cliente.
	Cada folha é um Model chamado "Leaf" cujo PrimaryPart ("Hinge") marca o eixo.
	Atributos da folha: OpenAngle (graus) e ClosedPivot (gravado pelo servidor).
]]
local DoorMotion = {}

function DoorMotion.getLeaves(door: Instance): { Model }
	local leaves = {}
	for _, child in door:GetChildren() do
		if child:IsA("Model") and child.Name == "Leaf" then
			table.insert(leaves, child)
		end
	end
	return leaves
end

-- openness: 0 = fechada, 1 = aberta.
function DoorMotion.pose(leaf: Model, openness: number)
	local closed = leaf:GetAttribute("ClosedPivot")
	local angle = leaf:GetAttribute("OpenAngle")
	if typeof(closed) ~= "CFrame" or type(angle) ~= "number" then
		return
	end
	leaf:PivotTo(closed * CFrame.Angles(0, math.rad(angle) * openness, 0))
end

return DoorMotion
