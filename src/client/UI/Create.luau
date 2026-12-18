--!strict
-- Cria uma instância com propriedades e filhos: Create("Frame", { Size = ... }, { filho })
local function Create(className: string, properties: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className :: any) :: any
	for name, value in properties do
		if name ~= "Parent" then
			instance[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	-- Por último, para replicar e desenhar uma única vez.
	instance.Parent = properties.Parent
	return instance
end

return Create
