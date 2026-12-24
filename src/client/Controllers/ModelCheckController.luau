--!strict
--[[
	Confere se os modelos que vêm da internet chegaram. No Studio, quando a conta perde o login no meio
	da partida, o Roblox recusa a cabeça dos clientes e os rostos dos monstros, e o jogo segue como se
	nada fosse: aqui se avisa. A cabeça dos clientes ganha uma substituta, que vem com o próprio Roblox.
]]
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Text = require(ReplicatedStorage.Modules.Text)

local ModelCheckController = {}

local FACE = "rbxasset://textures/face.png"
local hasWarned = false

local function warnOnce()
	if hasWarned or not RunService:IsStudio() then
		return
	end
	hasWarned = true
	warn(`[ModelCheckController] {Text.get("studio.loggedOut")}`)
	pcall(StarterGui.SetCore, StarterGui, "SendNotification", {
		Title = Text.get("studio.loggedOut.title"),
		Text = Text.get("studio.loggedOut"),
		Duration = 20,
	})
end

-- true se o modelo não pôde ser baixado. Cede a execução.
local function isMissing(part: MeshPart): boolean
	if part.MeshId == "" then
		return false
	end
	local status = Enum.AssetFetchStatus.None
	ContentProvider:PreloadAsync({ part }, function(contentId: string, result: Enum.AssetFetchStatus)
		if contentId == part.MeshId then
			status = result
		end
	end)
	return status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut
end

-- A cabeça clássica, no lugar da que não veio.
local function addSpareHead(head: MeshPart)
	if head:FindFirstChild("SpareHead") then
		return
	end
	local spare = Instance.new("Part")
	spare.Name = "SpareHead"
	spare.Size, spare.Color = Vector3.new(2, 1, 1) * (head.Size.Y / 1.2), head.Color
	spare.Material = Enum.Material.SmoothPlastic
	spare.CanCollide, spare.CanTouch, spare.CanQuery, spare.Massless = false, false, false, true
	spare.CastShadow = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType, mesh.Scale = Enum.MeshType.Head, Vector3.one * 1.25
	mesh.Parent = spare
	local face = Instance.new("Decal")
	face.Texture, face.Face = FACE, Enum.NormalId.Front
	face.Parent = spare
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = head, spare
	weld.Parent = spare
	spare.Parent = head
end

function ModelCheckController.Start()
	local function check(customer: Instance)
		local head = customer:WaitForChild("Head", 10)
		if head and head:IsA("MeshPart") and isMissing(head) then
			warnOnce()
			addSpareHead(head)
		end
	end
	local folder = workspace:WaitForChild("Customers", 30)
	if folder then
		folder.ChildAdded:Connect(check)
		for _, customer in folder:GetChildren() do
			task.spawn(check, customer)
		end
	end
	-- Os rostos dos monstros, quando o servidor termina de montá-los.
	local copies = ReplicatedStorage:WaitForChild("CreatureCopies")
	local function checkCreature(creature: Instance)
		task.wait(3)
		for _, part in creature:GetDescendants() do
			if part:IsA("MeshPart") and part.Name == "Sculpt" and isMissing(part) then
				warnOnce()
				return
			end
		end
	end
	copies.ChildAdded:Connect(checkCreature)
	for _, creature in copies:GetChildren() do
		task.spawn(checkCreature, creature)
	end
end

return ModelCheckController
