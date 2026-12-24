--!strict
--[[
	O que faz um cliente parecer vivo: passos, falas, piscar de olhos e a cabeça que acompanha quem
	chega perto. O servidor publica a fala no atributo Line do corpo e, em quem não é gente, os sinais
	no atributo Tell (ver Configs/ImpostorConfig).
]]
local RunService = game:GetService("RunService")

local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local Theme = require(UI.Theme)

local CustomerPresenceController = {}

-- Som padrão de passos, que vem com o Roblox.
local FOOTSTEPS = "rbxasset://sounds/action_footsteps_plastic.mp3"
local STEP_RANGE = 65
-- O arquivo original é bem baixo.
local STEP_VOLUME = 3
-- Velocidade em que o som, no tom normal, acompanha as pernas.
local STEP_SPEED = 9
local MIN_SPEED = 1.5
local SPEECH_RANGE = 45

-- Alcance do olhar e quanto a cabeça vira, em graus.
local GAZE_RANGE, GAZE_LIMIT, GAZE_RESPONSE = 14, 62, 4
local BLINK_SECONDS = 0.13
-- De quem não é gente, e só enquanto está parado: a cabeça vira além do que um pescoço deixa, de
-- qualquer canto da loja, e pende para o lado. Andando, olha para a frente como todo mundo.
local ODD_GAZE_RANGE, ODD_GAZE_LIMIT, ODD_NECK = 70, 118, 20

type Presence = {
	Root: BasePart,
	Steps: Sound,
	LastPosition: Vector3,
	Neck: any, -- Motor6D, ou AnimationConstraint nos corpos novos do Roblox: os dois têm Transform
	Yaw: number,
	Roll: number,
	IsWalking: boolean,
	Face: FaceControls?,
	NextBlink: number,
}
local random = Random.new()
local presences: { [Instance]: Presence } = {}

local function hasTell(model: Instance, tell: string): boolean
	local tells = model:GetAttribute("Tell")
	return type(tells) == "string" and string.find(tells, tell, 1, true) ~= nil
end

local function createSpeech(model: Instance, root: BasePart)
	local label = Create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Theme.Paper,
		FontFace = Theme.Regular,
		TextSize = 19,
		TextColor3 = Theme.Ink,
		TextWrapped = true,
		Text = "",
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UISizeConstraint", { MaxSize = Vector2.new(250, 200) }),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
		}),
	})
	local gui = Create("BillboardGui", {
		Name = "Speech",
		Size = UDim2.fromOffset(270, 110),
		StudsOffsetWorldSpace = Vector3.new(0, 4.1, 0),
		SizeOffset = Vector2.new(0, 0.5),
		MaxDistance = SPEECH_RANGE,
		Enabled = false,
		Parent = root,
	}, { label })
	local function update()
		local line = model:GetAttribute("Line")
		gui.Enabled = line ~= nil
		label.Text = if line then tostring(line) else ""
	end
	model:GetAttributeChangedSignal("Line"):Connect(update)
	update()
end

local function bind(model: Instance)
	if presences[model] then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not (root and root:IsA("BasePart")) then
		return
	end
	local steps = Instance.new("Sound")
	steps.Name = "Footsteps"
	steps.SoundId = FOOTSTEPS
	steps.Looped = true
	steps.Volume = STEP_VOLUME
	steps.RollOffMode = Enum.RollOffMode.InverseTapered
	steps.RollOffMinDistance = 10
	steps.RollOffMaxDistance = STEP_RANGE
	steps.SoundGroup = game:GetService("SoundService"):FindFirstChild("Effects") :: SoundGroup
	steps.Parent = root
	local head = model:WaitForChild("Head", 5)
	local neck = head and head:FindFirstChild("Neck")
	presences[model] = {
		Root = root,
		Steps = steps,
		LastPosition = root.Position,
		Neck = if neck and (neck:IsA("Motor6D") or neck:IsA("AnimationConstraint")) then neck else nil,
		Yaw = 0,
		Roll = 0,
		IsWalking = false,
		Face = if head then head:FindFirstChildOfClass("FaceControls") else nil,
		NextBlink = os.clock() + random:NextNumber(1, 5),
	}
	if not root:FindFirstChild("Speech") then
		createSpeech(model, root)
	end
end

local function unbind(model: Instance)
	local presence = presences[model]
	if presence then
		presence.Steps:Destroy()
		presences[model] = nil
	end
end

-- Depois das animações do quadro, para o giro se somar a elas.
local function updateFace(model: Instance, presence: Presence, dt: number)
	local now = os.clock()
	local neck = presence.Neck
	if neck then
		local offset = presence.Root.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
		local yaw = math.atan2(-offset.X, -offset.Z)
		local isOdd = hasTell(model, "Gaze")
		local range = if isOdd then ODD_GAZE_RANGE else GAZE_RANGE
		local limit = math.rad(if isOdd then ODD_GAZE_LIMIT else GAZE_LIMIT)
		local isNear = offset.Magnitude < range and not (isOdd and presence.IsWalking) and (isOdd or math.abs(yaw) < limit + math.rad(40))
		local goal = if isNear then math.clamp(yaw, -limit, limit) else 0
		presence.Yaw += (goal - presence.Yaw) * math.min(1, dt * GAZE_RESPONSE)
		local tilt = if hasTell(model, "Neck") and not presence.IsWalking then math.rad(ODD_NECK) else 0
		presence.Roll += (tilt - presence.Roll) * math.min(1, dt * GAZE_RESPONSE)
		neck.Transform *= CFrame.Angles(0, presence.Yaw, 0) * CFrame.Angles(0, 0, presence.Roll)
	end
	local face = presence.Face
	if face then
		local isClosed = now > presence.NextBlink and not hasTell(model, "Gaze")
		if now > presence.NextBlink + BLINK_SECONDS then
			presence.NextBlink = now + random:NextNumber(2, 6)
		end
		face.LeftEyeClosed, face.RightEyeClosed = if isClosed then 1 else 0, if isClosed then 1 else 0
		face.JawDrop = if model:GetAttribute("Line") then math.max(0, math.sin(now * 13)) * 0.45 else 0
	end
end

function CustomerPresenceController.Start()
	local folder = workspace:WaitForChild("Customers", 30)
	if not folder then
		return
	end
	folder.ChildAdded:Connect(bind)
	folder.ChildRemoved:Connect(unbind)
	for _, model in folder:GetChildren() do
		task.spawn(bind, model)
	end
	RunService.PreSimulation:Connect(function(dt: number)
		for model, presence in presences do
			updateFace(model, presence, dt)
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.15 then
			return
		end
		for model, presence in presences do
			local isSilent = hasTell(model, "Silent")
			local moved = (presence.Root.Position - presence.LastPosition).Magnitude / elapsed
			presence.LastPosition = presence.Root.Position
			presence.IsWalking = moved > MIN_SPEED
			if moved > MIN_SPEED then
				presence.Steps.PlaybackSpeed = math.clamp(moved / STEP_SPEED, 0.6, 1.4)
			end
			if isSilent then
				presence.Steps:Stop()
			elseif moved > MIN_SPEED and not presence.Steps.IsPlaying then
				presence.Steps:Play()
			elseif moved <= MIN_SPEED and presence.Steps.IsPlaying then
				presence.Steps:Stop()
			end
		end
		elapsed = 0
	end)
end

return CustomerPresenceController
