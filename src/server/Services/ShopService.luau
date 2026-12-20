--!strict
--[[
	Computador do depósito: pedidos de mercadoria, melhorias e equipamentos.

	Nada do que chega por ShopRequest (cliente -> servidor) é confiável: tipo, existência, distância, frequência e saldo são conferidos aqui.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Configs.Equipment)
local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local Text = require(ReplicatedStorage.Modules.Text)
local EquipmentService = require(script.Parent.EquipmentService)
local InteractionService = require(script.Parent.InteractionService)
local SupplyService = require(script.Parent.SupplyService)
local TaskService = require(script.Parent.TaskService)
local UpgradeService = require(script.Parent.UpgradeService)

local ShopService = {}

local Remotes = ReplicatedStorage.Remotes
local limiter = RateLimiter.new(InteractionConfig.MinInterval)

local function isNearTerminal(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) or player:GetAttribute("State") ~= "Active" then
		return false
	end
	local reach = InteractionConfig.Types.Terminal.MaxDistance + InteractionConfig.DistanceTolerance
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == "Terminal" then
			local anchor = target:FindFirstChild("PromptAnchor") :: BasePart
			if (anchor.Position - root.Position).Magnitude <= reach then
				return true
			end
		end
	end
	return false
end

-- Retorna o aviso a mostrar e os valores dele, ou nil se o pedido não existir.
local function handle(player: Player, kind: string, id: string): (string?, { [string]: any }?)
	if kind == "Order" and Products[id] then
		return "notify.shop." .. SupplyService.Order(id), { name = Products[id].Name }
	elseif kind == "Upgrade" and Upgrades[id] then
		return "notify.shop." .. UpgradeService.Purchase(player, id), { name = Upgrades[id].Name }
	elseif kind == "Equipment" and Equipment.Items[id] then
		return "notify.shop." .. EquipmentService.Purchase(player, id), { name = Equipment.Items[id].Name }
	end
	return nil, nil
end

local function onRequest(player: Player, kind: unknown, id: unknown)
	if type(kind) ~= "string" or type(id) ~= "string" or not limiter:Allow(player.UserId) then
		return
	end
	if not isNearTerminal(player) then
		Remotes.Notify:FireClient(player, "notify.shop.TooFar")
		return
	end
	local textKey, values = handle(player, kind, id)
	if not textKey then
		return
	end
	-- O caixa da equipe é de todos, então todos sabem quem gastou e em quê.
	local isTeamPurchase = textKey == "notify.shop.Ordered"
		or (kind == "Upgrade" and textKey == "notify.shop.Bought" and Upgrades[id].Scope == "Team")
	Remotes.Notify:FireClient(player, textKey, values)
	if isTeamPurchase then
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local name = (values :: any).name
				Remotes.Notify:FireClient(other, "notify.team.purchase", { player = player.DisplayName, name = name })
			end
		end
	end
end

function ShopService.Init()
	InteractionService.RegisterHandler("Terminal", {
		GetActionText = function()
			return Text.get("action.useTerminal")
		end,
		GetObjectText = function()
			return Text.get("object.terminal")
		end,
		Interact = function(player)
			TaskService.Report(player, "CheckStock", 1)
			Remotes.OpenShop:FireClient(player)
		end,
	})
end

function ShopService.Start()
	Remotes.ShopRequest.OnServerEvent:Connect(onRequest)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:Clear(player.UserId)
	end)
end

return ShopService
