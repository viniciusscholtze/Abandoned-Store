-- Tira do arquivo em que os monstros foram importados (build/ImportarMonstros.rbxl) só as malhas, e
-- grava assets/Monsters.rbxm. Uso: lune run tools/monsters/extract
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local place = roblox.deserializePlace(fs.readFile("build/ImportarMonstros.rbxl"))
local folder = roblox.Instance.new("Folder")
folder.Name = "Monsters"
for _, instance in place:GetService("Workspace"):GetDescendants() do
	if instance:IsA("MeshPart") then
		for _, child in instance:GetChildren() do
			if not child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		local size = instance.Size
		print(instance:GetFullName(), instance.MeshId, instance.TextureID, size, instance.CFrame, #instance:GetChildren())
		instance.Name = instance.Name:gsub("_Node$", "")
		instance.Parent = folder
	end
end
assert(#folder:GetChildren() == 8, `esperava 8 malhas, achei {#folder:GetChildren()}`)
fs.writeFile("assets/Monsters.rbxm", roblox.serializeModel({ folder }))
print("assets/Monsters.rbxm pronto")
