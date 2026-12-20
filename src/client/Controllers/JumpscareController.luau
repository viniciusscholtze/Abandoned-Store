--!strict
--[[
	Susto de tela inteira: o rosto da criatura toma tudo, inclusive o HUD, e depois a tela fica
	preta por um instante. Usa uma cópia dela em um ViewportFrame, então não depende de paredes,
	da luz do lugar nem de para onde a pessoa olha.

	Com "Reduzir luzes piscando" não há clarões, e com movimento reduzido o rosto treme menos.
]]
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AudioController = require(script.Parent.AudioController)
local SettingsController = require(script.Parent.SettingsController)

local JumpscareController = {}

local FACE_SECONDS = 0.75
-- Distância do rosto: chega rápido e continua se aproximando devagar.
local FAR, NEAR, NEAREST, RUSH_SECONDS = 9, 2.5, 1.75, 0.11
local FADE_SECONDS = 0.7
-- No máximo três clarões por segundo.
local FLASH_SECONDS = 0.34
local FLASH_COLOR = Color3.fromRGB(255, 92, 80)

local random = Random.new()
local isPlaying = false

local function getFace(body: Model): BasePart?
	local head = body:FindFirstChild("Head")
	local face = head and head:FindFirstChild("Head")
	return if face and face:IsA("BasePart") then face else nil
end

local function createScreen(): (ScreenGui, ViewportFrame, Frame, Camera)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Jumpscare"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, 1000
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundColor3 = Color3.new()
	view.BorderSizePixel = 0
	-- Luz de baixo para cima, como uma lanterna no queixo.
	view.Ambient = Color3.fromRGB(98, 90, 86)
	view.LightColor = Color3.fromRGB(236, 226, 208)
	view.LightDirection = Vector3.new(0.35, 0.85, -0.6)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 62
	camera.CFrame = CFrame.identity
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = gui
	local black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundColor3 = Color3.new()
	black.BorderSizePixel = 0
	black.ZIndex = 2
	black.Visible = false
	black.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, view, black, camera
end

-- body: a criatura no mundo. blackSeconds: quanto a tela fica preta depois. Cede a execução.
function JumpscareController.play(body: Model, blackSeconds: number)
	local face = getFace(body)
	local root = body.PrimaryPart
	if isPlaying or not (face and root) then
		return
	end
	isPlaying = true
	local copy = body:Clone()
	for _, tag in CollectionService:GetTags(copy) do
		copy:RemoveTag(tag) -- o CreatureController não deve animar a cópia
	end
	-- O rosto que a criatura escondia.
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Feature" then
			part.Transparency = 0
		end
	end
	-- Do rosto para a raiz, no instante em que foi copiada.
	local toRoot = face.CFrame:ToObjectSpace(root.CFrame)
	local gui, view, black = createScreen()
	copy.Parent = view

	AudioController.play("Jumpscare")
	AudioController.play("Shriek")
	AudioController.play("Stinger")
	local allowsFlashes = not SettingsController.Get("ReduceFlashes")
	local shake = if GuiService.ReducedMotionEnabled then 0.15 else 1
	local startedAt = os.clock()
	while true do
		local elapsed = os.clock() - startedAt
		if elapsed > FACE_SECONDS then
			break
		end
		local rush = math.clamp(elapsed / RUSH_SECONDS, 0, 1)
		local distance = if rush < 1
			then FAR + (NEAR - FAR) * rush * rush
			else NEAR + (NEAREST - NEAR) * (elapsed - RUSH_SECONDS) / (FACE_SECONDS - RUSH_SECONDS)
		local function jitter(reach: number): number
			return random:NextNumber(-reach, reach) * shake
		end
		local at = CFrame.new(jitter(0.09), jitter(0.09) + 0.12, -distance)
			* CFrame.Angles(jitter(0.07), math.pi + jitter(0.1), jitter(0.16))
		copy:PivotTo(at * toRoot)
		if allowsFlashes then
			view.ImageColor3 = if elapsed % FLASH_SECONDS < 0.07 then FLASH_COLOR else Color3.new(1, 1, 1)
		end
		RunService.RenderStepped:Wait()
	end
	black.Visible = true
	copy:Destroy()
	view:Destroy()
	task.wait(blackSeconds)
	AudioController.play("Gasp")
	local fade = TweenService:Create(black, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Wait()
	gui:Destroy()
	isPlaying = false
end

return JumpscareController
