--!strict
--[[
	Interações do mundo, com autoridade do servidor.

	Todo objeto com a tag Interactable e o atributo InteractionType recebe um
	ProximityPrompt criado aqui. O acionamento é validado (vida, distância, frequência)
	e repassado ao serviço que registrou aquele tipo.

	O prompt fica no filho "PromptAnchor" quando existir, ou no próprio objeto.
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
	Interact: (player: Player, target: Instance) -> (),
}

type Binding = {
	Prompt: ProximityPrompt,
	Anchor: BasePart,
	Handler: Handler,
}

local InteractionService = {}

local handlers: { [string]: Handler } = {}
local bindings: { [Instance]: Binding } = {}
local limiter = RateLimiter.new(InteractionConfig.MinInterval)

local function findAnchor(target: Instance): BasePart?
	local anchor = target:FindFirstChild("PromptAnchor")
	if anchor and anchor:IsA("BasePart") then
		return anchor
	end
	return if target:IsA("BasePart") then target else nil
end

local function getRejection(player: Player, binding: Binding): string?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		return "NotAlive"
	end
	return InteractionRules.getRejection({
		IsAlive = humanoid.Health > 0,
		IsEnabled = binding.Prompt.Enabled,
		Distance = (root.Position - binding.Anchor.Position).Magnitude,
		MaxDistance = binding.Prompt.MaxActivationDistance,
		Tolerance = InteractionConfig.DistanceTolerance,
	})
end

local function bind(target: Instance)
	if bindings[target] then
		return
	end
	local interactionType = target:GetAttribute("InteractionType")
	local typeConfig = InteractionConfig.Types[interactionType :: any]
	local handler = handlers[interactionType :: any]
	local anchor = findAnchor(target)
	if not (typeConfig and handler and anchor) then
		warn(`[InteractionService] {target:GetFullName()} ignorado: tipo "{interactionType}" ou âncora inválidos`)
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractionPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = typeConfig.MaxDistance
	prompt.HoldDuration = typeConfig.HoldDuration
	prompt.RequiresLineOfSight = typeConfig.RequiresLineOfSight

	local binding: Binding = { Prompt = prompt, Anchor = anchor, Handler = handler }
	bindings[target] = binding
	InteractionService.Refresh(target)

	prompt.Triggered:Connect(function(player: Player)
		local rejection = getRejection(player, binding)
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
	end)
	prompt.Parent = anchor
end

local function unbind(target: Instance)
	local binding = bindings[target]
	if binding then
		bindings[target] = nil
		binding.Prompt:Destroy()
	end
end

-- Deve ser chamado no Init de outro serviço, antes de os objetos serem vinculados.
function InteractionService.RegisterHandler(interactionType: string, handler: Handler)
	assert(InteractionConfig.Types[interactionType], `Tipo de interação sem configuração: {interactionType}`)
	assert(not handlers[interactionType], `Tipo de interação já registrado: {interactionType}`)
	handlers[interactionType] = handler
end

-- Atualiza os textos do prompt depois que o estado do objeto muda.
function InteractionService.Refresh(target: Instance)
	local binding = bindings[target]
	if binding then
		binding.Prompt.ActionText = binding.Handler.GetActionText(target)
		binding.Prompt.ObjectText = binding.Handler.GetObjectText(target)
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
	end)
end

return InteractionService
