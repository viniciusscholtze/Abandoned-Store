--!strict
--[[
	Efeitos visuais do terror neste cliente: luzes piscando, monitores com interferência,
	objetos que deslizam e o clima da imagem conforme a tensão.

	As luzes piscam no máximo três vezes por segundo, limite recomendado para fotossensíveis.
	Com "Reduzir luzes piscando", elas só enfraquecem devagar.
]]
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local SurfaceText = require(script.Parent.Parent.UI.SurfaceText)
local AudioController = require(script.Parent.AudioController)
local CameraFeedController = require(script.Parent.CameraFeedController)
local InteractionController = require(script.Parent.InteractionController)
local JumpscareController = require(script.Parent.JumpscareController)
local SettingsController = require(script.Parent.SettingsController)

local HorrorEffectsController = {}

local FLASH_INTERVAL = { Min = 0.34, Max = 0.6 }
local FLASH_OFF = 0.09
local VANISH_RADIUS = 30
local SCARE_RANGE = 55
local SHAKE_STEP, SHAKE_SECONDS = "AbandonedStoreShake", 0.55
local SCREEN_STATIC = { Color3.fromRGB(150, 160, 160), Color3.fromRGB(52, 60, 62), Color3.fromRGB(104, 112, 112) }

local random = Random.new()
local sessionState = ReplicatedStorage:WaitForChild("SessionState")
local busyFixtures: { [BasePart]: boolean } = {}
-- Sobe no susto e volta a zero; a vinheta o acompanha.
local scarePulse = 0
-- Perigo da caçada, de 0 a 1 (ver HuntController); também fecha a vinheta.
local danger = 0
-- O quanto a regra da noite está sendo quebrada (ver NightRuleController).
local pressure = 0

local function getLight(fixture: BasePart): Light?
	return fixture:FindFirstChildWhichIsA("Light", true)
end

-- Volta ao estado que o servidor publicou.
local function restore(fixture: BasePart)
	local isLit = fixture:GetAttribute("Lit") == true
	local light = getLight(fixture)
	if light then
		light.Enabled = isLit
	end
	fixture.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
end

local function dim(fixture: BasePart, seconds: number)
	local light = getLight(fixture)
	if light then
		local full = light.Brightness
		local info = TweenInfo.new(seconds / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true)
		local tween = TweenService:Create(light, info, { Brightness = full * 0.35 })
		tween:Play()
		tween.Completed:Wait()
		light.Brightness = full
	end
end

local function flash(fixture: BasePart, seconds: number)
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local light = getLight(fixture)
		if light then
			light.Enabled = false
		end
		fixture.Material = Enum.Material.SmoothPlastic
		task.wait(FLASH_OFF)
		restore(fixture)
		task.wait(random:NextNumber(FLASH_INTERVAL.Min, FLASH_INTERVAL.Max))
	end
end

local cues = {}

function cues.Flicker(fixtures: { BasePart }, seconds: number)
	for _, fixture in fixtures do
		-- Com streaming, a peça pode não existir neste cliente.
		if typeof(fixture) == "Instance" and not busyFixtures[fixture] then
			busyFixtures[fixture] = true
			task.spawn(function()
				if SettingsController.Get("ReduceFlashes") then
					dim(fixture, seconds)
				else
					flash(fixture, seconds)
				end
				restore(fixture)
				busyFixtures[fixture] = nil
			end)
		end
	end
end

-- Apaga as luminárias uma a uma, na ordem recebida, e depois devolve todas.
function cues.LightsChase(fixtures: { BasePart }, step: number)
	for _, fixture in fixtures do
		if typeof(fixture) == "Instance" then
			busyFixtures[fixture] = true
			local light = getLight(fixture)
			if light then
				light.Enabled = false
			end
			fixture.Material = Enum.Material.SmoothPlastic
		end
		task.wait(step)
	end
	task.wait(1.1)
	for _, fixture in fixtures do
		if typeof(fixture) == "Instance" then
			restore(fixture)
			busyFixtures[fixture] = nil
		end
	end
end

-- Susto: som seco, câmera que treme e fecha, e bordas que escurecem por um instante.
function cues.Scare(position: Vector3, strength: number)
	local camera = workspace.CurrentCamera
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance > SCARE_RANGE then
		return
	end
	local force = strength * math.clamp(1.2 - distance / SCARE_RANGE, 0.35, 1)
	AudioController.play(if strength > 0.75 then "Stinger" else "MetalBoom")
	if strength > 0.75 then
		AudioController.play("Shriek", position)
		InteractionController.HideFor(1.3)
	end
	camera.FieldOfView -= 16 * force -- o CameraController devolve aos poucos
	scarePulse = math.max(scarePulse, force)
	local startedAt = os.clock()
	RunService:BindToRenderStep(SHAKE_STEP, Enum.RenderPriority.Camera.Value + 2, function()
		local progress = (os.clock() - startedAt) / SHAKE_SECONDS
		if progress >= 1 then
			RunService:UnbindFromRenderStep(SHAKE_STEP)
			return
		end
		local reach = math.rad(2.6) * force * (1 - progress) ^ 2 * (if GuiService.ReducedMotionEnabled then 0.2 else 1)
		camera.CFrame *= CFrame.Angles(random:NextNumber(-reach, reach), random:NextNumber(-reach, reach), random:NextNumber(-reach, reach))
	end)
end

-- A tela fecha e abre, como quem se encolhe quando algo passa perto demais.
function cues.Blink(seconds: number)
	local gui = Instance.new("ScreenGui")
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, 900
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.new()
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local info = TweenInfo.new(seconds / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	local tween = TweenService:Create(frame, info, { BackgroundTransparency = 0 })
	tween:Play()
	tween.Completed:Once(function()
		gui:Destroy()
	end)
end

-- Chuvisco nas câmeras de segurança.
function cues.FeedStatic(seconds: number)
	CameraFeedController.Static(seconds)
end

function cues.Jumpscare(creatureName: string, blackSeconds: number)
	if type(creatureName) == "string" then
		JumpscareController.play(creatureName, blackSeconds)
	end
end

-- Quem trocou de câmera enquanto o aviso vinha do servidor também escapou.
function cues.CameraJumpscare(creatureName: string, blackSeconds: number, index: number)
	if CameraFeedController.GetCurrent() == index then
		cues.Jumpscare(creatureName, blackSeconds)
	end
end

-- Algo sumiu ali: as luzes em volta falham uma vez.
function cues.Vanish(position: Vector3)
	local near = {}
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		if fixture:IsA("BasePart") and (fixture.Position - position).Magnitude < VANISH_RADIUS then
			table.insert(near, fixture)
		end
	end
	cues.Flicker(near, 0.7)
end

function cues.MonitorStatic(seconds: number)
	local screens = CollectionService:GetTagged(Tags.SecurityScreen)
	local labels: { TextLabel }, originals: { [Instance]: Color3 } = {}, {}
	for _, screen in screens do
		originals[screen] = (screen :: BasePart).Color
		local label = SurfaceText.create(screen :: BasePart, Enum.NormalId.Back, 22)
		label.TextColor3 = Color3.new(1, 1, 1)
		table.insert(labels, label)
	end
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local isEnding = deadline - os.clock() < seconds * 0.45
		for index, screen in screens do
			(screen :: BasePart).Color = SCREEN_STATIC[random:NextInteger(1, #SCREEN_STATIC)]
			labels[index].Text = if isEnding then Text.get("monitor.lost") else ""
		end
		task.wait(FLASH_INTERVAL.Min)
	end
	for index, screen in screens do
		(screen :: BasePart).Color = originals[screen]
		local gui = labels[index].Parent
		if gui then
			gui:Destroy()
		end
	end
end

-- O servidor aplica a posição final depois do movimento.
function cues.Slide(model: Model, target: CFrame, seconds: number)
	if typeof(model) ~= "Instance" then
		return
	end
	local from, startedAt = model:GetPivot(), os.clock()
	while true do
		local progress = math.min((os.clock() - startedAt) / seconds, 1)
		model:PivotTo(from:Lerp(target, 1 - (1 - progress) ^ 2))
		if progress == 1 then
			return
		end
		RunService.PreRender:Wait()
	end
end

-- Menos cor e mais contraste conforme a tensão sobe.
local function updateMood()
	local level = ((sessionState:GetAttribute("Tension") or 0) :: number) / 100
	local hasPower = sessionState:GetAttribute("Power") ~= false
	local info = TweenInfo.new(if hasPower then 4 else 0.3)
	local grading = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if grading then
		TweenService:Create(grading, info, {
			Saturation = -0.1 - level * 0.3,
			Contrast = 0.12 + level * 0.1,
			TintColor = Color3.new(0.96, 1, 0.94):Lerp(Color3.fromRGB(208, 226, 214), level),
		}):Play()
	end
	local shade = if hasPower then 1 - level * 0.45 else 0.36
	TweenService:Create(Lighting, info, { Ambient = Color3.new(0.115 * shade, 0.125 * shade, 0.115 * shade) }):Play()
end

-- Bordas escuras, um pouco mais fechadas conforme a tensão. Fica atrás do HUD.
local function createVignette(): (number) -> ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Vignette"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, -1
	local edges = {}
	for _, edge in { { Rotation = 0 }, { Rotation = 180 }, { Rotation = 90 }, { Rotation = 270 } } do
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.new(0, 0, 0)
		frame.BorderSizePixel = 0
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = edge.Rotation
		gradient.Parent = frame
		frame.Parent = gui
		table.insert(edges, gradient)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return function(strength: number)
		for _, gradient in edges do
			gradient.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1 - strength),
				NumberSequenceKeypoint.new(0.22, 1 - strength * 0.25),
				NumberSequenceKeypoint.new(0.4, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end
end

local refreshVignette: () -> ()

function HorrorEffectsController.SetPressure(value: number)
	pressure = value
	refreshVignette()
end

function HorrorEffectsController.SetDanger(value: number)
	danger = value
	refreshVignette()
end

-- Lâmpadas velhas (atributo Faulty) falham de vez em quando.
local FAULT_INTERVAL = { Min = 2.5, Max = 7 }
local function flickerFaulty()
	while true do
		task.wait(random:NextNumber(FAULT_INTERVAL.Min, FAULT_INTERVAL.Max))
		local faulty: { BasePart } = {}
		for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
			if fixture:IsA("BasePart") and fixture:GetAttribute("Faulty") and fixture:GetAttribute("Lit") then
				table.insert(faulty, fixture)
			end
		end
		if #faulty > 0 then
			cues.Flicker({ faulty[random:NextInteger(1, #faulty)] }, random:NextNumber(0.3, 1.4))
		end
	end
end

function HorrorEffectsController.Start()
	task.spawn(flickerFaulty)
	local setVignette = createVignette()
	local function updateVignette()
		local tension = ((sessionState:GetAttribute("Tension") or 0) :: number) / 100
		setVignette(math.min(1, 0.45 + tension * 0.35 + math.max(scarePulse * 0.5, danger * 0.35, pressure * 0.5)))
	end
	refreshVignette = updateVignette
	sessionState:GetAttributeChangedSignal("Tension"):Connect(updateVignette)
	updateVignette()
	RunService.Heartbeat:Connect(function(dt: number)
		if scarePulse > 0 then
			scarePulse = math.max(0, scarePulse - dt * 1.1)
			updateVignette()
		end
	end)
	ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function(name: string, ...: any)
		cues[name](...)
	end)
	sessionState:GetAttributeChangedSignal("Tension"):Connect(updateMood)
	sessionState:GetAttributeChangedSignal("Power"):Connect(updateMood)
	updateMood()
end

return HorrorEffectsController
