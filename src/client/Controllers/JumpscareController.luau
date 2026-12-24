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

local Sounds = require(ReplicatedStorage.Configs.Sounds)
local SpiderShape = require(ReplicatedStorage.Modules.SpiderShape)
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
	Sounds: { string }, -- todos de uma vez, sobre os de IMPACT
	-- time: segundos desde o começo da cena.
	Play: (time: number) -> Shot,
}

-- Em todo susto: estrondo grave, cordas e piano.
local IMPACT = { "ScareBoom", "Stinger", "ScareHit" }
local FADE_SECONDS, BLUR_SECONDS, BLUR_SIZE = 0.8, 2.6, 26
-- No máximo três clarões por segundo.
local FLASH_SECONDS, FLASH_ON = 0.34, 0.07
local FLASH_COLOR = Color3.fromRGB(255, 78, 66)

local random = Random.new()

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
		Sounds = { "ScreamStocker", "ScreamPain" },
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
		Sounds = { "ScreamWatcher" },
		Play = function(time)
			if time < 0.12 then
				return { At = Vector3.new(0, 0.1, 2), Roll = 0.1, Shake = 0.2, IsBlank = true }
			end
			local open = rush(time, 0.12, 0.2, 0.3, 1.5)
			return { At = Vector3.new(0, 0.25, rush(time, 0.12, 0.2, 2, 1.5)), Roll = 0.22, Open = open, Shake = 1.1, Arms = 1.2 }
		end,
	},
	-- Um instante parado, com o pescoço quebrado de lado. Some, e volta colado, sacudindo a cabeça.
	Manager = {
		Quiet = 0,
		Seconds = 1,
		Sounds = { "ScreamManager", "ScareClang" },
		Play = function(time)
			if time < 0.13 then
				return { At = Vector3.new(0.35, -0.15, 2.7), Roll = 1.35, Open = 0.8, Shake = 0.15 }
			elseif time < 0.18 then
				return { At = Vector3.new(0, 0, 9), IsCut = true }
			end
			local near = rush(time, 0.18, 0.26, 2.2, 1.45)
			local rise = rush(time, 0.18, 0.26, -1.4, 0.12)
			return { At = Vector3.new(0, rise, near), Roll = math.sin(time * 41) * 0.28, Open = 1.75, Shake = 1.7, Arms = 1.6 }
		end,
	},
	-- Pendurada, de ponta-cabeça. Desvira de uma vez e as patas se fecham em volta de quem vê.
	Crawler = {
		Quiet = 0,
		Seconds = 1.05,
		Sounds = { "SpiderBite", "ScreamCrawler", "SpiderRush" },
		Play = function(time)
			if time < 0.14 then
				return { At = Vector3.new(0, 0.15, 3), Roll = math.pi, Shake = 0.3, Arms = 0 }
			end
			-- Mais longe que os outros: as presas e as patas ficam à frente do rosto.
			local near = rush(time, 0.14, 0.24, 3, 2.2)
			-- Morde duas vezes.
			local bite = if time > 0.45 then math.max(0, math.sin((time - 0.45) * 21)) * 0.35 else 0
			return {
				At = Vector3.new(0, 0.05, near - bite),
				Roll = rush(time, 0.14, 0.24, math.pi, 0) + math.sin(time * 37) * 0.12,
				Shake = 1.3,
				Arms = rush(time, 0.16, 0.4, 0, 1),
			}
		end,
	},
	-- Sorri, e morde.
	Employee = {
		Quiet = 0,
		Seconds = 0.7,
		Sounds = { "Jumpscare", "ScreamPain" },
		Play = function(time)
			local bite = 0.75 + math.abs(math.sin(time * 18)) * 0.95
			return { At = Vector3.new(0, 0.1, 1.9 - time * 0.5), Open = bite, Shake = 1, Arms = 1.4 }
		end,
	},
	-- Parado, de lado, como na fila; e então endireita o pescoço.
	Impostor = {
		Quiet = 0,
		Seconds = 0.85,
		Sounds = { "HunterScream", "ScreamPain" },
		Play = function(time)
			if time < 0.2 then
				return { At = Vector3.new(0.25, 0, 2.6), Roll = 0.75, Open = 0.8, Shake = 0.1 }
			end
			local near = rush(time, 0.2, 0.3, 2.4, 1.45)
			return { At = Vector3.new(0, 0.1, near), Roll = rush(time, 0.2, 0.28, 0.75, -0.1), Open = 1.4, Shake = 1.2, Arms = 1.5 }
		end,
	},
	Cargo = {
		Quiet = 0,
		Seconds = 0.8,
		Sounds = { "ScreamCargo", "WetHiss", "ScareClang" },
		Play = function(time)
			local near = rush(time, 0, 0.12, 3, 1.5)
			return { At = Vector3.new(math.sin(time * 30) * 0.12, 0, near), Open = 1.2, Shake = 1, Arms = 1.6 }
		end,
	},
	-- Todas as cabeças de uma vez.
	Queue = {
		Quiet = 0,
		Seconds = 0.85,
		Sounds = { "ScreamQueue", "ScreamPain", "Jumpscare" },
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
	Legs: { { Limb: Model, Offset: CFrame, Side: number } }, -- do Rastejante (ver SpiderShape)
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
	local legs = {}
	for index, shape in SpiderShape.Legs do
		local limb = copy:FindFirstChild(`SpiderLeg{index}`)
		if limb and limb:IsA("Model") then
			table.insert(legs, { Limb = limb, Offset = root.CFrame:ToObjectSpace(limb:GetPivot()), Side = shape.Side })
		end
	end
	if sculpt then
		-- O rosto se estica e os olhos acesos sairiam do lugar; aqui há luz para ver os do modelo.
		for _, part in (copy:FindFirstChild("Head") :: Instance):GetChildren() do
			if part.Name == "Eye" then
				part:Destroy()
			end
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
		Legs = legs,
	}
end

local LEG_CLOSE = 0.34 -- radianos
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
	for index, leg in puppet.Legs do
		-- Fecham-se para dentro, cada uma tremendo no seu tempo.
		local close = (shot.Arms or 0) * LEG_CLOSE
		local twitch = math.sin(os.clock() * 31 + index * 1.7) * 0.07 * reach
		leg.Limb:PivotTo(root * leg.Offset * CFrame.Angles(twitch, leg.Side * close + twitch, 0))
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

-- Um quadro por criatura, com ela já montada. Fora do susto fica minúsculo e quase transparente, mas
-- desenhado: assim malhas e texturas não saem da memória, e o primeiro instante já mostra o rosto.
type Stage = { View: ViewportFrame, Puppet: Puppet }
local stages: { [string]: Stage } = {}
local playing: string? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "Jumpscare"
gui.IgnoreGuiInset, gui.ResetOnSpawn = true, false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.new()
black.BorderSizePixel = 0
black.ZIndex = 4
black.Visible = false
black.Parent = gui

-- Tapa o jogo enquanto o quadro ampliado ainda não foi redesenhado.
local backdrop = black:Clone()
backdrop.ZIndex = 2
backdrop.Parent = gui

local HIDDEN_ORDER, SCARE_ORDER, HIDDEN_SIZE = -10, 1000, 96
local RESTING: Shot = { At = Vector3.new(0, 0, 1.6) }

local function hide(stage: Stage)
	local view = stage.View
	view.Size, view.ZIndex = UDim2.fromOffset(HIDDEN_SIZE, HIDDEN_SIZE), 1
	view.BackgroundTransparency, view.ImageTransparency = 1, 0.99
	view.ImageColor3 = Color3.new(1, 1, 1)
	pose(stage.Puppet, RESTING, 0)
end

local function reveal(stage: Stage)
	local view = stage.View
	view.Size, view.ZIndex = UDim2.fromScale(1, 1), 3
	view.BackgroundTransparency, view.ImageTransparency = 0, 0
	backdrop.Visible = true
	gui.DisplayOrder = SCARE_ORDER
end

local function createStage(body: Model): Stage?
	local puppet = createPuppet(body)
	if not puppet then
		return nil
	end
	local view = Instance.new("ViewportFrame")
	view.Name = body.Name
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
	puppet.Model.Parent = view
	local stage = { View = view, Puppet = puppet }
	hide(stage)
	view.Parent = gui
	return stage
end

local function getStage(name: string): Stage?
	if not stages[name] then
		-- Susto antes de tudo chegar: monta agora mesmo.
		local copies = ReplicatedStorage:FindFirstChild("CreatureCopies")
		local body = copies and copies:FindFirstChild(name)
		local created = if body and body:IsA("Model") then createStage(body) else nil
		if created then
			stages[name] = created
		end
	end
	return stages[name]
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

-- O susto dura menos de um segundo: tudo precisa estar pronto antes.
function JumpscareController.Start()
	gui.DisplayOrder = HIDDEN_ORDER
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- Sem isto, na primeira vez o grito chegaria depois do susto.
	task.spawn(function()
		local samples: { Instance } = {}
		local lists = { IMPACT }
		for _, act in ACTS do
			table.insert(lists, act.Sounds)
		end
		for _, names in lists do
			for _, name in names do
				local sound = Instance.new("Sound")
				sound.SoundId = `rbxassetid://{Sounds[name].Id}`
				table.insert(samples, sound)
			end
		end
		ContentProvider:PreloadAsync(samples)
	end)

	-- A cópia é trocada quando o servidor termina de montar a criatura.
	local function prepare(creature: Instance)
		if not creature:IsA("Model") then
			return
		end
		-- O modelo chega antes das peças dele.
		while #creature:GetDescendants() < ((creature:GetAttribute("PieceCount") or 1) :: number) do
			task.wait(0.1)
			if not creature.Parent then
				return -- já foi trocado
			end
		end
		task.spawn(function()
			ContentProvider:PreloadAsync({ creature })
		end)
		while playing == creature.Name do
			task.wait()
		end
		local old = stages[creature.Name]
		local stage = createStage(creature)
		if stage then
			stages[creature.Name] = stage
			if old then
				old.View:Destroy()
			end
		end
	end
	local copies = ReplicatedStorage:WaitForChild("CreatureCopies")
	copies.ChildAdded:Connect(prepare)
	for _, creature in copies:GetChildren() do
		task.spawn(prepare, creature)
	end
end

-- creatureName: o nome da criatura (ver ReplicatedStorage.CreatureCopies). blackSeconds: quanto a
-- tela fica preta depois. Cede a execução.
function JumpscareController.play(creatureName: string, blackSeconds: number)
	local act, stage = ACTS[creatureName], getStage(creatureName)
	if not (act and stage) or playing then
		return
	end
	playing = creatureName
	local puppet, view = stage.Puppet, stage.View
	local allowsFlashes = not SettingsController.Get("ReduceFlashes")
	local shakeScale = if GuiService.ReducedMotionEnabled then 0.15 else 1
	black.BackgroundTransparency = 0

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
			for _, names in { act.Sounds, IMPACT } do
				for _, name in names do
					AudioController.play(name)
				end
			end
		end
		pose(puppet, shot, shakeScale)
		black.Visible = shot.IsCut == true and allowsFlashes
		local isFlash = allowsFlashes and not isBlank and time % FLASH_SECONDS < FLASH_ON
		view.ImageColor3 = if isFlash then FLASH_COLOR else Color3.new(1, 1, 1)
		if gui.DisplayOrder ~= SCARE_ORDER then
			reveal(stage)
		end
		RunService.RenderStepped:Wait()
	end
	black.Visible = true
	backdrop.Visible = false
	hide(stage)
	task.wait(blackSeconds)
	recover()
	local fade = TweenService:Create(black, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Wait()
	black.Visible = false
	gui.DisplayOrder = HIDDEN_ORDER
	playing = nil
end

return JumpscareController
