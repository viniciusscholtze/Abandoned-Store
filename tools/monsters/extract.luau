-- Leva para assets/Monsters.rbxm as malhas importadas no Studio. As que já estavam lá com o mesmo
-- nome são trocadas; as outras ficam. Uso: lune run tools/monsters/extract build/Importar….rbxl
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local OUTPUT = "assets/Monsters.rbxm"
local KEPT = { "Bone", "SurfaceAppearance" }

local source = assert(process.args[1], "informe o lugar em que os modelos foram importados")
local place = roblox.deserializePlace(fs.readFile(source))
local folder = if fs.isFile(OUTPUT) then roblox.deserializeModel(fs.readFile(OUTPUT))[1] else roblox.Instance.new("Folder")
folder.Name = "Monsters"

local function clean(instance)
	for _, child in instance:GetChildren() do
		if table.find(KEPT, child.ClassName) then
			clean(child)
		else
			child:Destroy()
		end
	end
end

local count = 0
for _, instance in place:GetService("Workspace"):GetDescendants() do
	if instance:IsA("MeshPart") then
		clean(instance)
		local bones = 0
		for _, descendant in instance:GetDescendants() do
			bones += if descendant:IsA("Bone") then 1 else 0
		end
		instance.Name = instance.Name:gsub("_Node$", "")
		print(instance.Name, instance.MeshId, instance.TextureID, instance.Size, `{bones} ossos`)
		local old = folder:FindFirstChild(instance.Name)
		if old then
			old:Destroy()
		end
		instance.CFrame = roblox.CFrame.new()
		instance.Parent = folder
		count += 1
	end
end
assert(count > 0, "nenhuma malha no lugar")
fs.writeFile(OUTPUT, roblox.serializeModel({ folder }))
print(`{OUTPUT}: {count} trocadas, {#folder:GetChildren()} no total`)
