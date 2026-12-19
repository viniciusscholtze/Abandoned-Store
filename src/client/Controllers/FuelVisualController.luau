--!strict
-- Visor, mangueira, som e aviso flutuante de cada bomba, a partir dos atributos do FuelService.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FuelConfig = require(ReplicatedStorage.Configs.FuelConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local SurfaceText = require(UI.SurfaceText)
local Theme = require(UI.Theme)
local AudioController = require(script.Parent.AudioController)

local FuelVisualController = {}

-- Do bico até o bocal do carro, que para ao lado da bomba.
local HOSE_REACH = Vector3.new(4.4, -0.2, 3.6)
local ATTRIBUTES = { "State", "Progress", "Amount" }
local bound: { [Instance]: boolean } = {}

-- Aviso visível através das paredes: quem está no depósito precisa saber.
local function createMarker(anchor: BasePart): (BillboardGui, TextLabel)
	local label = Create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.2,
		FontFace = Theme.Bold,
		TextSize = 16,
		TextColor3 = Theme.Light,
		Text = "",
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	local gui = Create("BillboardGui", {
		Name = "PumpMarker",
		AlwaysOnTop = true,
		-- Atravessa paredes; mais longe que isto, o aviso e a buzina bastam.
		MaxDistance = 38,
		Enabled = false,
		Size = UDim2.fromOffset(150, 30),
		StudsOffsetWorldSpace = Vector3.new(0, 9, 0),
		Parent = anchor,
	}, { label })
	return gui, label
end

local function bind(pump: Instance)
	if bound[pump] or not pump:IsDescendantOf(workspace) then
		return
	end
	bound[pump] = true
	local nozzle = pump:WaitForChild("Nozzle") :: BasePart
	local screen = SurfaceText.create(pump:WaitForChild("PumpScreen") :: BasePart, Enum.NormalId.Right, 26)
	screen.TextColor3 = Color3.fromRGB(150, 255, 170)
	local marker, markerLabel = createMarker(pump:WaitForChild("PromptAnchor") :: BasePart)
	local hum = AudioController.create("PumpRun", nozzle)
	hum.Looped = true

	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent, to.Parent = nozzle, nozzle
	to.Position = HOSE_REACH
	local hose = Instance.new("Beam")
	hose.Attachment0, hose.Attachment1 = from, to
	from.CFrame = CFrame.Angles(0, 0, math.rad(-90))
	to.CFrame = CFrame.new(HOSE_REACH) * CFrame.Angles(0, 0, math.rad(90))
	hose.CurveSize0, hose.CurveSize1 = 3, -3
	hose.Width0, hose.Width1 = 0.2, 0.2
	hose.FaceCamera, hose.Segments = true, 16
	hose.Color = ColorSequence.new(Color3.fromRGB(16, 16, 18))
	hose.LightInfluence, hose.Transparency = 1, NumberSequence.new(0)
	hose.Enabled = false
	hose.Parent = nozzle

	local function update()
		local state = pump:GetAttribute("State")
		local amount = (pump:GetAttribute("Amount") or 0) :: number
		local paid = amount * ((pump:GetAttribute("Progress") or 0) :: number)
		local isConnected = state == "Filling" or state == "Paused" or state == "SelfService"
		hose.Enabled = isConnected
		screen.Text = if state
			then Text.get("pump.screen", {
				money = string.format("%.2f", paid),
				liters = string.format("%.1f", paid / FuelConfig.PricePerLiter),
			})
			else Text.get("pump.idle")
		local isFlowing = state == "Filling" or state == "SelfService"
		if isFlowing ~= hum.IsPlaying then
			if isFlowing then
				hum:Play()
			else
				hum:Stop()
			end
		end
		local needsStaff = state == "Waiting" or state == "Paused" or state == "Ready"
		marker.Enabled = needsStaff
		if needsStaff then
			markerLabel.Text = Text.get("pump.marker." .. tostring(state), { number = pump:GetAttribute("PumpNumber") })
			markerLabel.TextColor3 = if state == "Ready" then Theme.Done else Theme.Warning
		end
	end
	for _, name in ATTRIBUTES do
		pump:GetAttributeChangedSignal(name):Connect(update)
	end
	update()
end

function FuelVisualController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.FuelPump):Connect(bind)
	for _, pump in CollectionService:GetTagged(Tags.FuelPump) do
		task.spawn(bind, pump)
	end
end

return FuelVisualController
