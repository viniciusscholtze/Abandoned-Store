--!strict
--[[
	Susto de tela inteira: o rosto da criatura toma tudo, inclusive o HUD; depois a tela fica preta e
	a visão volta embaçada. Usa uma cópia dela em um ViewportFrame, então não depende de paredes, da
	luz do lugar nem de para onde a pessoa olha.

	Cada criatura tem a sua cena (ACTS, pelo nome do modelo): o que acontece varia para não virar
	hábito. Com "Reduzir luzes piscando" não há clarões nem cortes, e com movimento reduzido o rosto
	treme menos.
]]
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AudioController = require(script.Parent.AudioController)
local SettingsController = require(script.Parent.SettingsController)

local JumpscareController = {}

type Shot = {
	At: Vector3, -- do rosto, em relação à câmera: X para o lado, Y para cima, Z é a distância
	Roll: number?,
	Open: number?, -- abertura da boca; 1 é a normal
	Shake: number?,
	Arms: number?, -- quanto os braços se erguem, em radianos
	IsBlank: boolean?, -- sem olhos nem boca
	IsCut: boolean?, -- tela preta neste instante
}
type Act = {
	Quiet: number, -- silêncio e escuro antes de tudo
	Seconds: number,
	Sound: string,
	-- time: segundos desde o começo da cena.
	Play: (time: number) -> Shot,
}

local FADE_SECONDS, BLUR_SECONDS, BLUR_SIZE = 0.8, 2.6, 26
-- No máximo três clarões por segundo.
local FLASH_SECONDS, FLASH_ON = 0.34, 0.07
local FLASH_COLOR = Color3.fromRGB(255, 78, 66)

local random = Random.new()
local isPlaying = false

-- De a até b enquanto time vai de from a to, com arranque brusco.
local function rush(time: number, from: number, to: number, a: number, b: number): number
	local progress = math.clamp((time - from) / (to - from), 0, 1)
	return a + (b - a) * progress * progress
end

-- Tudo começa no primeiro quadro, já em cima de quem vê: sem silêncio antes e sem aproximação lenta.
local ACTS: { [string]: Act } = {
	-- Dois cortes secos, e o rosto inteiro.
	Stocker = {
		Quiet = 0,
		Seconds = 0.75,
		Sound = "ScreamStocker",
		Play = function(time)
			if time < 0.1 then
				return { At = Vector3.new(0.3, 0, 2.4), Roll = 0.25, Open = 0.9, Shake = 0.6, Arms = 1 }
			elseif time < 0.16 then
				return { At = Vector3.new(0, 0, 9), IsCut = true }
			end
			return { At = Vector3.new(0, 0.15, rush(time, 0.16, 0.24, 2.2, 1.5)), Open = 1.35, Shake = 1.3, Arms = 1.5 }
		end,
	},
	-- Um rosto liso, colado, e a boca se rasga quase no mesmo instante.
	Watcher = {
		Quiet = 0,
		Seconds = 0.8,
		Sound = "ScreamWatcher",
		Play = function(time)
			if time < 0.12 then
				return { At = Vector3.new(0, 0.1, 2), Roll = 0.1, Shake = 0.2, IsBlank = true }
			end
			local open = rush(time, 0.12, 0.2, 0.3, 1.5)
			return { At = Vector3.new(0, 0.25, rush(time, 0.12, 0.2, 2, 1.5)), Roll = 0.22, Open = open, Shake = 1.1, Arms = 1.2 }
		end,
	},
	-- Sobe de baixo da tela de uma vez, com o pescoço torto.
	Manager = {
		Quiet = 0,
		Seconds = 0.8,
		Sound = "ScreamManager",
		Play = function(time)
			local rise = rush(time, 0, 0.1, -1.6, 0.2)
			local roll = rush(time, 0.08, 0.16, 0.7, -0.15)
			return { At = Vector3.new(0, rise, rush(time, 0.06, 0.16, 2.3, 1.5)), Roll = roll, Open = 1.45, Shake = 1.2, Arms = 1.6 }
		end,
	},
	-- De ponta-cabeça, e gira diante dos olhos.
	Crawler = {
		Quiet = 0,
		Seconds = 0.8,
		Sound = "ScreamCrawler",
		Play = function(time)
			local roll = rush(time, 0, 0.16, math.pi, 0)
			return { At = Vector3.new(0, rush(time, 0, 0.06, 1.2, 0.1), rush(time, 0.04, 0.14, 2.2, 1.5)), Roll = roll, Open = 1.2, Shake = 1 }
		end,
	},
	-- Sorri, e morde.
	Employee = {
		Quiet = 0,
		Seconds = 0.7,
		Sound = "Jumpscare",
		Play = function(time)
			local bite = 0.75 + math.abs(math.sin(time * 18)) * 0.95
			return { At = Vector3.new(0, 0.1, 1.9 - time * 0.5), Open = bite, Shake = 1, Arms = 1.4 }
		end,
	},
	Cargo = {
		Quiet = 0,
		Seconds = 0.8,
		Sound = "ScreamCargo",
		Play = function(time)
			local near = rush(time, 0, 0.12, 3, 1.5)
			return { At = Vector3.new(math.sin(time * 30) * 0.12, 0, near), Open = 1.2, Shake = 1, Arms = 1.6 }
		end,
	},
	-- Todas as cabeças de uma vez.
	Queue = {
		Quiet = 0,
		Seconds = 0.85,
		Sound = "ScreamQueue",
		Play = function(time)
			return { At = Vector3.new(0, 0, rush(time, 0, 0.12, 3.2, 1.9)), Roll = math.sin(time * 23) * 0.22, Open = 1.4, Shake = 1.2, Arms = 1.5 }
		end,
	},
}

type Feature = { Part: BasePart, Offset: CFrame, Size: Vector3, IsMouth: boolean }
-- Cabeça esculpida (ver AI/CreatureDresser): a boca não abre, então o rosto inteiro se estica.
local STRETCH = 0.3
type Puppet = {
	Model: Model,
	ToRoot: CFrame, -- do rosto para a raiz
	Features: { Feature },
	Sculpt: Feature?,
	IsSculpted: boolean,
	MouthY: number,
	Arms: { { Limb: Model, Offset: CFrame } },
}

-- Copia a criatura, sem nada que outro controlador queira animar.
local function createPuppet(body: Model): Puppet?
	local head = body:FindFirstChild("Head")
	local face = head and head:FindFirstChild("Head")
	local root = body.PrimaryPart
	if not (face and face:IsA("BasePart") and root) then
		return nil
	end
	local copy = body:Clone()
	for _, tag in CollectionService:GetTags(copy) do
		copy:RemoveTag(tag)
	end
	local features: { Feature } = {}
	local sculpt: Feature? = nil
	local mouthSum, mouthCount = 0, 0
	for _, part in (copy:FindFirstChild("Head") :: Instance):GetChildren() do
		if part:IsA("BasePart") and part.Name == "Feature" then
			local offset = face.CFrame:ToObjectSpace(part.CFrame)
			local isMouth = part:GetAttribute("Mouth") == true
			table.insert(features, { Part = part, Offset = offset, Size = part.Size, IsMouth = isMouth })
			if isMouth then
				mouthSum += offset.Y
				mouthCount += 1
			end
		elseif part:IsA("BasePart") and part:GetAttribute("Stretches") then
			sculpt = { Part = part, Offset = face.CFrame:ToObjectSpace(part.CFrame), Size = part.Size, IsMouth = false }
		end
	end
	local arms = {}
	for _, name in { "LeftArm", "RightArm" } do
		local limb = copy:FindFirstChild(name)
		if limb and limb:IsA("Model") then
			table.insert(arms, { Limb = limb, Offset = root.CFrame:ToObjectSpace(limb:GetPivot()) })
		end
	end
	return {
		Model = copy,
		ToRoot = face.CFrame:ToObjectSpace(root.CFrame),
		Features = features,
		Sculpt = sculpt,
		IsSculpted = copy:FindFirstChild("Sculpt", true) ~= nil,
		MouthY = if mouthCount > 0 then mouthSum / mouthCount else 0,
		Arms = arms,
	}
end

local function pose(puppet: Puppet, shot: Shot, shakeScale: number)
	local reach = (shot.Shake or 0) * shakeScale
	local function jitter(scale: number): number
		return random:NextNumber(-scale, scale) * reach
	end
	local face = CFrame.new(shot.At.X + jitter(0.08), shot.At.Y + jitter(0.08), -shot.At.Z)
		* CFrame.Angles(jitter(0.06), math.pi + jitter(0.08), (shot.Roll or 0) + jitter(0.12))
	local root = face * puppet.ToRoot
	puppet.Model:PivotTo(root)
	for _, arm in puppet.Arms do
		arm.Limb:PivotTo(root * arm.Offset * CFrame.Angles(shot.Arms or 0, 0, 0))
	end
	local open = shot.Open or 1
	local sculpt = puppet.Sculpt
	if sculpt then
		local stretch, offset = 1 + (open - 1) * STRETCH, sculpt.Offset
		sculpt.Part.CFrame = face * (offset.Rotation + offset.Position * Vector3.new(1, stretch, 1))
		-- O arquivo pode vir deitado: estica o lado que ficou na vertical.
		local up = offset:VectorToObjectSpace(Vector3.yAxis)
		local axis = Vector3.new(math.abs(up.X), math.abs(up.Y), math.abs(up.Z))
		sculpt.Part.Size = sculpt.Size * (Vector3.one + axis * (stretch - 1))
	end
	for _, feature in puppet.Features do
		local part = feature.Part
		part.Transparency = if shot.IsBlank then 1 else 0
		if feature.IsMouth then
			local offset = feature.Offset
			local y = puppet.MouthY + (offset.Y - puppet.MouthY) * open
			part.CFrame = face * (offset.Rotation + Vector3.new(offset.X, y, offset.Z))
			part.Size = feature.Size * Vector3.new(1, math.max(0.2, open), 1)
		end
	end
end

local function createScreen(): (ScreenGui, ViewportFrame, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Jumpscare"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, 1000
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundColor3 = Color3.new()
	view.BorderSizePixel = 0
	-- Luz de baixo para cima, como uma lanterna no queixo.
	view.Ambient = Color3.fromRGB(92, 84, 80)
	view.LightColor = Color3.fromRGB(240, 230, 212)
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
	black.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, view, black
end

-- A visão demora a voltar ao normal.
local function recover()
	local blur = Instance.new("BlurEffect")
	blur.Size = BLUR_SIZE
	blur.Parent = Lighting
	AudioController.play("Gasp")
	AudioController.play("Heartbeat")
	local tween = TweenService:Create(blur, TweenInfo.new(BLUR_SECONDS, Enum.EasingStyle.Quad), { Size = 0 })
	tween:Play()
	tween.Completed:Once(function()
		blur:Destroy()
	end)
end

-- O susto dura menos de um segundo: malhas e texturas precisam estar prontas antes. Baixa tudo e
-- mantém uma cópia de cada criatura desenhada em um quadro de 2 pixels, para não sair da memória.
function JumpscareController.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "JumpscareWarmup"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, -10
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromOffset(2, 2)
	view.BackgroundTransparency, view.ImageTransparency = 1, 0.99
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.identity
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- A cópia é trocada quando o servidor termina de montar a criatura.
	local function warm(creature: Instance)
		task.spawn(function()
			ContentProvider:PreloadAsync({ creature })
		end)
		local old = view:FindFirstChild(creature.Name)
		if old then
			old:Destroy()
		end
		local copy = creature:Clone()
		if copy:IsA("Model") then
			copy:PivotTo(CFrame.new(0, -4, -12) * CFrame.Angles(0, math.pi, 0))
		end
		copy.Parent = view
	end
	local copies = ReplicatedStorage:WaitForChild("CreatureCopies")
	copies.ChildAdded:Connect(warm)
	for _, creature in copies:GetChildren() do
		warm(creature)
	end
end

-- creatureName: o nome da criatura (ver ReplicatedStorage.CreatureCopies). blackSeconds: quanto a
-- tela fica preta depois. Cede a execução.
function JumpscareController.play(creatureName: string, blackSeconds: number)
	local act = ACTS[creatureName]
	local copies = ReplicatedStorage:FindFirstChild("CreatureCopies")
	local body = copies and copies:FindFirstChild(creatureName)
	local puppet = if act and body and body:IsA("Model") and not isPlaying then createPuppet(body) else nil
	if not puppet then
		return
	end
	isPlaying = true
	local gui, view, black = createScreen()
	puppet.Model.Parent = view
	local allowsFlashes = not SettingsController.Get("ReduceFlashes")
	local shakeScale = if GuiService.ReducedMotionEnabled then 0.15 else 1

	AudioController.duck(act.Quiet + act.Seconds + blackSeconds)
	task.wait(act.Quiet)
	local hasScreamed = false
	local startedAt = os.clock()
	while true do
		local time = os.clock() - startedAt
		if time > act.Seconds then
			break
		end
		local shot = act.Play(time)
		local isBlank = shot.IsBlank and not puppet.IsSculpted
		if not hasScreamed and not isBlank then
			hasScreamed = true
			AudioController.play(act.Sound)
			AudioController.play("Stinger")
			AudioController.play("ScareHit")
		end
		pose(puppet, shot, shakeScale)
		black.Visible = shot.IsCut == true and allowsFlashes
		local isFlash = allowsFlashes and not isBlank and time % FLASH_SECONDS < FLASH_ON
		view.ImageColor3 = if isFlash then FLASH_COLOR else Color3.new(1, 1, 1)
		RunService.RenderStepped:Wait()
	end
	black.Visible = true
	puppet.Model:Destroy()
	view:Destroy()
	task.wait(blackSeconds)
	recover()
	local fade = TweenService:Create(black, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Wait()
	gui:Destroy()
	isPlaying = false
end

return JumpscareController
