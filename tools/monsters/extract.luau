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

-- Com vários esqueletos, o Studio põe todos os ossos na mesma peça. Cada um volta para a sua malha;
-- o nome fica como está ("Queue_Head"), porque é por ele que a malha acha os ossos.
local function takeBones(mesh)
	for _, bone in place:GetService("Workspace"):GetDescendants() do
		local parent = bone.Parent
		if bone.ClassName == "Bone" and parent.ClassName ~= "Bone" and parent ~= mesh and bone.Name:find(`^{mesh.Name}_`) then
			bone.CFrame = mesh.CFrame:Inverse() * parent.CFrame * bone.CFrame
			bone.Parent = mesh
		end
	end
end

local count = 0
for _, instance in place:GetService("Workspace"):GetDescendants() do
	if instance:IsA("MeshPart") then
		clean(instance)
		takeBones(instance)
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
