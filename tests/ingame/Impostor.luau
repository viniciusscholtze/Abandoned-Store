-- O cliente que não é gente: os sinais, a recusa, o engano e a volta de quem foi atendido.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ImpostorConfig = require(ReplicatedStorage.Configs.ImpostorConfig)
local Tags = require(ReplicatedStorage.Configs.Tags)
local Harness = require(script.Parent.Harness)

local test, waitUntil, player = Harness.test, Harness.waitUntil, Harness.player

local function getCheckout()
	for _, model in CollectionService:GetTagged(Tags.Checkout) do
		if model:GetAttribute("CheckoutNumber") == 1 then
			return model
		end
	end
	error("sem caixa 1")
end

local function getPaying()
	for _, customer in workspace:WaitForChild("Customers"):GetChildren() do
		if customer:GetAttribute("State") == "Paying" and getCheckout():GetAttribute("Items") then
			return customer
		end
	end
	return nil
end

local function money()
	return player:GetAttribute("Money") or 0
end

return function()
	local checkout = getCheckout()
	local jumpscares = {}
	ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function(name, creature)
		if name == "Jumpscare" then
			table.insert(jumpscares, creature)
		end
	end)

	-- Espera o próximo no caixa ser, ou não, um deles. Quem não serve é atendido.
	local function await(wantsImpostor)
		local deadline = os.clock() + 240
		while os.clock() < deadline do
			assert(waitUntil(function()
				return getPaying() ~= nil
			end, 120), "ninguém chegou ao caixa")
			local customer = getPaying()
			local main = Harness.approach(checkout)
			if (customer:GetAttribute("Tell") ~= nil) == wantsImpostor then
				return customer, main
			end
			while customer:GetAttribute("State") == "Paying" and checkout:GetAttribute("Items") do
				Harness.trigger(main)
				task.wait(0.15)
			end
			waitUntil(function()
				return customer:GetAttribute("State") ~= "Paying"
			end, 6)
		end
		error("não veio quem se esperava")
	end

	test("quem não é gente tem sinais, os dois avisos aparecem, e recusar paga", function()
		local customer = await(true)
		local neck = customer.Head:FindFirstChild("Neck")
		print(`[TESTE] sinais: {customer:GetAttribute("Tell")}; pescoço: {neck and neck.ClassName}`)
		local refuse = checkout.RefusePoint.InteractionPrompt
		assert(waitUntil(function()
			return Harness.isShown(refuse) and Harness.isShown(checkout.PromptAnchor.InteractionPrompt)
		end, 3), "os dois avisos deveriam aparecer juntos")
		local visible = 0
		for _, panel in Harness.playerGui.InteractionUI.Prompts:GetChildren() do
			visible += if panel:IsA("TextButton") and panel.Visible then 1 else 0
		end
		assert(visible == 2, `{visible} avisos na tela`)
		local before = money()
		assert(Harness.trigger(refuse), "não segurou")
		assert(waitUntil(function()
			return money() == before + ImpostorConfig.Reward
		end, 4), `dinheiro: {before} para {money()}`)
		assert(waitUntil(function()
			return customer:GetAttribute("State") == "Leaving"
		end, 6), "não foi embora")
	end)

	test("recusar uma pessoa comum custa dinheiro", function()
		await(false)
		local before = money()
		assert(Harness.trigger(checkout.RefusePoint.InteractionPrompt), "não segurou")
		assert(waitUntil(function()
			return money() == before - ImpostorConfig.Fine
		end, 4), `dinheiro: {before} para {money()}`)
	end)

	test("atendido, ele volta para caçar, com a roupa que usava", function()
		local customer, main = await(true)
		local shirt = customer.UpperTorso.Color
		while customer:GetAttribute("State") == "Paying" and checkout:GetAttribute("Items") do
			Harness.trigger(main)
			task.wait(0.15)
		end
		local hunter = nil
		assert(waitUntil(function()
			hunter = workspace.Creatures:FindFirstChild("Impostor")
			return hunter ~= nil and hunter:GetAttribute("State") ~= nil
		end, 40), "não voltou")
		local dyed, sculpted = false, false
		assert(waitUntil(function()
			for _, part in hunter:GetDescendants() do
				dyed = dyed or (part:IsA("BasePart") and part.Color == shirt)
				sculpted = sculpted or part.Name == "Sculpt"
			end
			return dyed and sculpted
		end, 5), `roupa: {dyed}; rosto esculpido: {sculpted}`)
		local start, farthest = hunter:GetPivot().Position, 0
		waitUntil(function()
			if hunter.Parent then
				farthest = math.max(farthest, (hunter.Root.Position - start).Magnitude)
			end
			return hunter.Parent == nil or #jumpscares > 0
		end, 60)
		print(`[TESTE] andou {math.round(farthest)} studs; susto: {jumpscares[1]}`)
		assert(farthest > 5, "não saiu do lugar")
		assert(jumpscares[1] == nil or jumpscares[1] == "Impostor", "susto de outra criatura")
	end)
end
