-- Quanto custa cada parte da imagem com a loja cheia. Não aprova nem reprova: só mede.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Harness = require(script.Parent.Harness)

local SECONDS = 5

local function measure(name)
	task.wait(1)
	local frames, started, cpu, gpu = 0, os.clock(), 0, 0
	while os.clock() - started < SECONDS do
		RunService.RenderStepped:Wait()
		Harness.camera.CFrame = CFrame.lookAt(Harness.camera.CFrame.Position, Vector3.new(-4, 4, -34))
		frames += 1
		cpu += Stats.RenderCPUFrameTime
		gpu += Stats.RenderGPUFrameTime
	end
	local triangles, calls = Stats.SceneTriangleCount, Stats.SceneDrawcallCount
	print(string.format("[TESTE] %-28s %3.0f FPS  cpu %.1f ms  gpu %.1f ms  %dk tri  %d chamadas  sombra %dk tri", name, frames / SECONDS, cpu / frames, gpu / frames, triangles / 1000, calls, Stats.ShadowsTriangleCount / 1000))
end

local function eachPart(root, callback)
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") then
			callback(part)
		end
	end
end

return function()
	local customers = workspace:WaitForChild("Customers")
	Harness.waitUntil(function()
		return #customers:GetChildren() >= 4
	end, 90)
	Harness.character:PivotTo(CFrame.new(-13, 3.2, -4))
	task.wait(8)
	print(`[TESTE] {#customers:GetChildren()} clientes`)
	for _, model in customers:GetChildren() do
		local parts, layered = 0, 0
		eachPart(model, function(part)
			parts += 1
			layered += if part:FindFirstChildWhichIsA("WrapLayer") then 1 else 0
		end)
		print(`[TESTE] {model.Name}: {parts} peças, {layered} roupas em camada`)
	end
	measure("tudo")
	eachPart(customers, function(part) part.CastShadow = false end)
	measure("clientes sem sombra")
	for _, model in customers:GetChildren() do
		for _, item in model:GetDescendants() do
			if item:IsA("Accessory") then
				item:Destroy()
			end
		end
	end
	measure("e sem acessórios")
	local hidden = Instance.new("Folder")
	for _, model in customers:GetChildren() do
		eachPart(model, function(part) part.LocalTransparencyModifier = 1 end)
	end
	measure("e invisíveis")
	for _, fixture in CollectionService:GetTagged("LightFixture") do
		local light = fixture:FindFirstChildWhichIsA("Light", true)
		if light then
			light.Shadows = false
		end
	end
	measure("e luzes sem sombra")
	Lighting.GlobalShadows = false
	measure("e sem sombra global")
	local wear = workspace.Map:FindFirstChild("Wear", true)
	wear.Parent = hidden
	measure("e sem desgaste")
	for _, guiObject in Harness.playerGui:GetChildren() do
		if guiObject:IsA("ScreenGui") then
			guiObject.Enabled = false
		end
	end
	measure("e sem telas")
end
