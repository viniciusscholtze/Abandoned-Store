--!strict
--[[
	Doca do depósito. A porta sobe quando o caminhão entrega um pedido e desce sozinha.
	O terror também a usa, para abrir sem que ninguém tenha pedido nada.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local AudioService = require(script.Parent.AudioService)

local DockService = {
	-- Se existir e retornar true, cuida da abertura no lugar da entrega comum.
	DeliveryHook = nil :: (() -> boolean)?,
}

local OPEN_HEIGHT = 9.4
local DELIVERY_SECONDS = 9

local door: BasePart? = nil
local closedCFrame: CFrame
local isBusy = false

local function move(height: number, seconds: number)
	local current = door :: BasePart
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local tween = TweenService:Create(current, info, { CFrame = closedCFrame + Vector3.new(0, height, 0) })
	tween:Play()
	tween.Completed:Wait()
end

function DockService.GetPosition(): Vector3
	return closedCFrame.Position
end

-- Abre, roda body e fecha. Cede a execução. Retorna false se a doca já estiver em uso.
function DockService.Use(openSeconds: number, closeSeconds: number, body: () -> ()): boolean
	if isBusy or not door then
		return false
	end
	isBusy = true
	AudioService.Play("DockDoor", closedCFrame.Position)
	move(OPEN_HEIGHT, openSeconds)
	local ok, err = pcall(body)
	if not ok then
		warn(`[DockService] {err}`)
	end
	AudioService.Play(if closeSeconds < 1 then "MetalBoom" else "DockDoor", closedCFrame.Position)
	move(0, closeSeconds)
	isBusy = false
	return true
end

function DockService.Deliver()
	if DockService.DeliveryHook and DockService.DeliveryHook() then
		return
	end
	task.spawn(DockService.Use, 2, 2, function()
		task.wait(DELIVERY_SECONDS)
	end)
end

function DockService.Init()
	door = CollectionService:GetTagged(Tags.DockDoor)[1] :: BasePart?
	if door then
		closedCFrame = door.CFrame
	end
end

return DockService
