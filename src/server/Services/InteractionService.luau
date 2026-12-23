--!strict
--[[
	Interações do mundo, com autoridade do servidor.

	Todo objeto com a tag Interactable e o atributo InteractionType recebe um
	ProximityPrompt criado aqui. O acionamento é validado (vida, distância, frequência)
	e repassado ao serviço que registrou aquele tipo.

	O atributo HoldDuration do objeto, se existir, vale no lugar do configurado para o tipo.

	O prompt fica nos filhos "PromptAnchor" quando existirem (um objeto comprido pode ter
	vários), ou no próprio objeto.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local InteractionRules = require(ReplicatedStorage.Modules.InteractionRules)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)

export type Handler = {
	GetActionText: (target: Instance) -> string,
	GetObjectText: (target: Instance) -> string,
	-- Sem esta função, o objeto está sempre disponível.
	IsAvailable: ((target: Instance) -> boolean)?,
	Interact: (player: Player, target: Instance) -> (),
}

type Binding = {
	Prompts: { ProximityPrompt },
	Handler: Handler,
}

local InteractionService = {}

local handlers: { [string]: Handler } = {}
local bindings: { [Instance]: Binding } = {}
-- Quando cada jogador começou a segurar a tecla no prompt atual.
local holds: { [Player]: { Prompt: ProximityPrompt, Since: number } } = {}
local limiter = RateLimiter.new(InteractionConfig.MinInterval)

local function findAnchors(target: Instance): { BasePart }
	local anchors = {}
	for _, child in target:GetChildren() do
		if child.Name == "PromptAnchor" and child:IsA("BasePart") then
			table.insert(anchors, child)
		end
	end
	if #anchors == 0 and target:IsA("BasePart") then
		table.insert(anchors, target)
	end
	return anchors
end

local function getRejection(player: Player, target: Instance, prompt: ProximityPrompt): string?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		return "NotAlive"
	end
	-- De dentro de um armário só se alcança a porta dele.
	if player:GetAttribute("Hidden") and target:GetAttribute("OccupantId") ~= player.UserId then
		return "Hidden"
	end
	local hold = holds[player]
	return InteractionRules.getRejection({
		IsAlive = humanoid.Health > 0 and player:GetAttribute("State") == "Active",
		IsEnabled = prompt.Enabled,
		Distance = (root.Position - (prompt.Parent :: BasePart).Position).Magnitude,
		MaxDistance = prompt.MaxActivationDistance,
		Tolerance = InteractionConfig.DistanceTolerance,
		HoldDuration = prompt.HoldDuration,
		HeldFor = if hold and hold.Prompt == prompt then os.clock() - hold.Since else 0,
		HoldTolerance = InteractionConfig.HoldTolerance,
	})
end

local function onTriggered(player: Player, target: Instance, prompt: ProximityPrompt, handler: Handler)
	local rejection = getRejection(player, target, prompt)
	if not rejection and not limiter:Allow(player.UserId) then
		rejection = "TooFrequent"
	end
	if rejection then
		if RunService:IsStudio() then
			warn(`[InteractionService] {player.Name} em {target.Name} recusado: {rejection}`)
		end
		return
	end
	handler.Interact(player, target)
	InteractionService.Refresh(target)
end

local function bind(target: Instance)
	-- GetTagged também devolve os modelos guardados em ServerStorage.
	if bindings[target] or not target:IsDescendantOf(workspace) then
		return
	end
	local interactionType = target:GetAttribute("InteractionType")
	local typeConfig = InteractionConfig.Types[interactionType :: any]
	local handler = handlers[interactionType :: any]
	local anchors = findAnchors(target)
	if not (typeConfig and handler) or #anchors == 0 then
		warn(`[InteractionService] {target:GetFullName()} ignorado: tipo "{interactionType}" ou âncora inválidos`)
		return
	end

	local prompts = {}
	for _, anchor in anchors do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "InteractionPrompt"
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.KeyboardKeyCode = (Enum.KeyCode :: any)[typeConfig.Key or "E"]
		prompt.GamepadKeyCode = (Enum.KeyCode :: any)[typeConfig.Button or "ButtonX"]
		prompt:SetAttribute("IsSecondary", typeConfig.Key ~= nil)
		prompt.MaxActivationDistance = typeConfig.MaxDistance
		prompt.HoldDuration = (target:GetAttribute("HoldDuration") or typeConfig.HoldDuration) :: number
		-- A do Roblox é bloqueada por pessoas; quem confere é o PromptSightController.
		prompt.RequiresLineOfSight = false
		if typeConfig.RequiresLineOfSight then
			prompt:SetAttribute("Reach", typeConfig.MaxDistance)
			prompt:AddTag(Tags.SightPrompt)
		end
		prompt.PromptButtonHoldBegan:Connect(function(player: Player)
			holds[player] = { Prompt = prompt, Since = os.clock() }
		end)
		prompt.Triggered:Connect(function(player: Player)
			onTriggered(player, target, prompt, handler)
		end)
		prompt.Parent = anchor
		table.insert(prompts, prompt)
	end
	bindings[target] = { Prompts = prompts, Handler = handler }
	InteractionService.Refresh(target)
end

local function unbind(target: Instance)
	local binding = bindings[target]
	if binding then
		bindings[target] = nil
		for _, prompt in binding.Prompts do
			prompt:Destroy()
		end
	end
end

-- Deve ser chamado no Init de outro serviço, antes de os objetos serem vinculados.
function InteractionService.RegisterHandler(interactionType: string, handler: Handler)
	assert(InteractionConfig.Types[interactionType], `Tipo de interação sem configuração: {interactionType}`)
	assert(not handlers[interactionType], `Tipo de interação já registrado: {interactionType}`)
	handlers[interactionType] = handler
end

-- Atualiza os prompts depois que o estado do objeto muda.
function InteractionService.Refresh(target: Instance)
	local binding = bindings[target]
	if not binding then
		return
	end
	local handler = binding.Handler
	local isAvailable = handler.IsAvailable == nil or handler.IsAvailable(target)
	local actionText, objectText = "", ""
	if isAvailable then
		actionText, objectText = handler.GetActionText(target), handler.GetObjectText(target)
	end
	for _, prompt in binding.Prompts do
		prompt.Enabled = isAvailable
		prompt.ActionText = actionText
		prompt.ObjectText = objectText
	end
end

function InteractionService.Start()
	CollectionService:GetInstanceAddedSignal(Tags.Interactable):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(Tags.Interactable):Connect(unbind)
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		bind(target)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:Clear(player.UserId)
		holds[player] = nil
	end)
end

return InteractionService
