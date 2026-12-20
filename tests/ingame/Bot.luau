-- Jogador automático: repõe, atende, limpa, abastece e religa a energia, como alguém jogando.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Harness = require(script.Parent:WaitForChild("Harness"))
local Products = require(ReplicatedStorage.Configs.Products)
local Tags = require(ReplicatedStorage.Configs.Tags)

local player = Players.LocalPlayer
local random = Random.new(player.UserId)

local Bot = {}

function Bot.byProduct(tag)
	local result = {}
	for _, instance in CollectionService:GetTagged(tag) do
		result[instance:GetAttribute("ProductId")] = instance
	end
	return result
end

function Bot.findType(interactionType, predicate)
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("InteractionType") == interactionType and (not predicate or predicate(target)) then
			return target
		end
	end
	return nil
end

local jobs = {}

function jobs.restock()
	local ids = {}
	for productId in Products do
		table.insert(ids, productId)
	end
	local productId = ids[random:NextInteger(1, #ids)]
	local prompt = Harness.approach(Bot.byProduct(Tags.StockCrate)[productId])
	for _ = 1, random:NextInteger(1, 3) do
		Harness.trigger(prompt)
		task.wait(0.2)
	end
	Harness.trigger(Harness.approach(Bot.byProduct(Tags.ProductShelf)[productId]))
	task.wait(0.3)
	if player:GetAttribute("CarriedBoxes") then
		Harness.trigger(Harness.approach(Bot.findType("ReturnPoint")))
	end
end

function jobs.serve()
	for _, checkout in CollectionService:GetTagged(Tags.Checkout) do
		if checkout:GetAttribute("Items") then
			local prompt = Harness.approach(checkout)
			for _ = 1, 12 do
				if not checkout:GetAttribute("Items") then
					return
				end
				Harness.trigger(prompt)
				task.wait(0.15)
			end
		end
	end
end

function jobs.clean()
	local messes = workspace.Messes:GetChildren()
	if #messes > 0 then
		Harness.trigger(Harness.approach(messes[random:NextInteger(1, #messes)]))
	end
end

function jobs.fuel()
	local pump = Bot.findType("Pump", function(target)
		local state = target:GetAttribute("State")
		return state == "Waiting" or state == "Paused" or state == "Ready"
	end)
	if not pump then
		return
	end
	if pump:GetAttribute("State") ~= "Ready" then
		Harness.trigger(Harness.approach(pump))
		Harness.waitUntil(function()
			return pump:GetAttribute("State") == "Ready"
		end, 25)
	end
	Harness.trigger(Harness.approach(pump))
end

function jobs.openDoor()
	local doors = {}
	for _, door in CollectionService:GetTagged(Tags.Door) do
		if not door:GetAttribute("Locked") and not door:HasTag(Tags.CustomerEntrance) then
			table.insert(doors, door)
		end
	end
	Harness.trigger(Harness.approach(doors[random:NextInteger(1, #doors)]))
	task.wait(1)
end

function jobs.restorePower()
	if ReplicatedStorage.SessionState:GetAttribute("Power") == false then
		Harness.trigger(Harness.approach(Bot.findType("Breaker")))
	end
end

-- Passa a caçada dentro de um armário, saindo só para respirar.
local function hide()
	local spots = CollectionService:GetTagged(Tags.HideSpot)
	local spot = spots[random:NextInteger(1, #spots)]
	Harness.trigger(Harness.approach(spot))
	Harness.waitUntil(function()
		return not player:GetAttribute("Hidden") or not ReplicatedStorage.SessionState:GetAttribute("Hunt")
	end, 30)
	if player:GetAttribute("Hidden") then
		Harness.trigger(spot.PromptAnchor.InteractionPrompt)
		task.wait(0.5)
	end
end

-- names: quais serviços fazer; sem a lista, os da Etapa 4.
function Bot.work(deadline, names)
	names = names or { "restock", "serve", "clean" }
	local done, missed = 0, 0
	while workspace:GetServerTimeNow() < deadline do
		if player:GetAttribute("State") ~= "Active" then
			task.wait(0.5)
			continue
		elseif ReplicatedStorage.SessionState:GetAttribute("Hunt") then
			pcall(hide)
			task.wait(0.1)
			continue
		end
		-- Outro jogador pode terminar o serviço no meio do caminho.
		if pcall(jobs[names[random:NextInteger(1, #names)]]) then
			done += 1
		else
			missed += 1
		end
		task.wait(0.1)
	end
	return { Done = done, Missed = missed }
end

return Bot
