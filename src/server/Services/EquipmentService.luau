--!strict
--[[
	Compra e uso dos equipamentos (ver Configs/Equipment).

	EquipmentRequest (cliente -> servidor) traz só o Id do que o jogador quer usar. Publica no
	Player: Own<Id>, FlashlightOn, Battery (0 a 1) e DecoyUsed.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Equipment = require(ReplicatedStorage.Configs.Equipment)
local HuntConfig = require(ReplicatedStorage.Configs.HuntConfig)
local InteractionConfig = require(ReplicatedStorage.Configs.InteractionConfig)
local Journal = require(ReplicatedStorage.Modules.Journal)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local Unlocks = require(ReplicatedStorage.Modules.Unlocks)
local NightService = require(ServerScriptService.GameManager.NightService)
local Noise = require(ServerScriptService.Horror.Noise)
local AudioService = require(script.Parent.AudioService)
local EconomyService = require(script.Parent.EconomyService)

local EquipmentService = {}

local TICK = 0.5

local limiter = RateLimiter.new(InteractionConfig.MinInterval * 2)
local Remotes = ReplicatedStorage.Remotes

function EquipmentService.Owns(player: Player, itemId: string): boolean
	return player:GetAttribute("Own" .. itemId) == true
end

function EquipmentService.Purchase(player: Player, itemId: string): "Bought" | "NoMoney" | "MaxLevel" | "Locked"
	local item = Equipment.Items[itemId]
	local bestNight = (player:GetAttribute("BestNight") or 0) :: number
	if EquipmentService.Owns(player, itemId) then
		return "MaxLevel"
	elseif Unlocks.getMissing(item, bestNight, Journal.count(player:GetAttribute("Clues"))) then
		return "Locked"
	elseif not EconomyService.TrySpendMoney(player, item.Price) then
		return "NoMoney"
	end
	player:SetAttribute("Own" .. itemId, true)
	return "Bought"
end

local function toggleFlashlight(player: Player)
	local isOn = player:GetAttribute("FlashlightOn") == true
	local battery = (player:GetAttribute("Battery") or 1) :: number
	if not isOn and battery < Equipment.MinBattery then
		Remotes.Notify:FireClient(player, "notify.battery")
		return
	end
	player:SetAttribute("FlashlightOn", not isOn)
end

-- Deixa no chão um rádio que atrai a criatura.
local function dropDecoy(player: Player, root: BasePart)
	if player:GetAttribute("DecoyUsed") then
		Remotes.Notify:FireClient(player, "notify.decoy.used")
		return
	end
	player:SetAttribute("DecoyUsed", true)
	local radio = Instance.new("Part")
	radio.Name = "Decoy"
	radio.Size = Vector3.new(1.3, 0.8, 0.5)
	radio.Color = Color3.fromRGB(104, 38, 30)
	radio.Material = Enum.Material.SmoothPlastic
	radio.Anchored, radio.CanCollide = true, false
	radio.CFrame = root.CFrame * CFrame.new(0, -2.6, -2)
	radio.Parent = workspace
	AudioService.Play("RadioVoices", radio.Position)
	local deadline = os.clock() + Equipment.DecoySeconds
	while os.clock() < deadline do
		Noise.emit(radio.Position, HuntConfig.RadioNoise)
		task.wait(0.5)
	end
	AudioService.Play("Static", radio.Position)
	radio:Destroy()
end

local function onRequest(player: Player, itemId: unknown)
	if type(itemId) ~= "string" or not Equipment.Items[itemId] or not limiter:Allow(player.UserId) then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local canAct = player:GetAttribute("State") == "Active" and not player:GetAttribute("Hidden")
	if not (root and root:IsA("BasePart")) or not canAct or not EquipmentService.Owns(player, itemId) then
		return
	end
	if itemId == "Flashlight" then
		toggleFlashlight(player)
	elseif itemId == "Decoy" then
		dropDecoy(player, root)
	end
end

local function updateBatteries()
	for _, player in Players:GetPlayers() do
		if not EquipmentService.Owns(player, "Flashlight") then
			continue
		end
		local battery = (player:GetAttribute("Battery") or 1) :: number
		local isOn = player:GetAttribute("FlashlightOn") == true
		local change = if isOn then -TICK / Equipment.BatterySeconds else TICK / Equipment.RechargeSeconds
		local value = math.clamp(battery + change, 0, 1)
		if value ~= battery then
			player:SetAttribute("Battery", value)
		end
		if isOn and (value == 0 or player:GetAttribute("State") ~= "Active") then
			player:SetAttribute("FlashlightOn", false)
		end
	end
end

function EquipmentService.Init()
	NightService.PhaseChanged:Connect(function(phase: string)
		if phase == "Preparation" then
			for _, player in Players:GetPlayers() do
				player:SetAttribute("DecoyUsed", nil)
				player:SetAttribute("Battery", 1)
			end
		end
	end)
end

function EquipmentService.Start()
	Remotes.EquipmentRequest.OnServerEvent:Connect(onRequest)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:Clear(player.UserId)
	end)
	while true do
		task.wait(TICK)
		updateBatteries()
	end
end

return EquipmentService
