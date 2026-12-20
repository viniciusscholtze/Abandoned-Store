--[[
	Uma noite inteira, com o jogo exatamente como é, e um jogador automático trabalhando.
	Conta os sustos que chegam a ele: perto o bastante para sentir.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NightConfig = require(ReplicatedStorage.Configs.NightConfig)
local Harness = require(script.Parent.Harness)
local Bot = require(script.Parent.Bot)

local session = ReplicatedStorage.SessionState
local FELT_RANGE = 55

return function()
	local scares, cues, longest, shortest, lastAt = {}, {}, 0, math.huge, os.clock()
	local creatures = {}
	workspace.Creatures.ChildAdded:Connect(function(creature)
		creatures[creature.Name] = (creatures[creature.Name] or 0) + 1
	end)
	local startedAt = os.clock()
	-- O jogador automático salta de uma tarefa a outra: vale também onde ele estava há pouco.
	local trail = {}
	task.spawn(function()
		while true do
			table.insert(trail, 1, Harness.camera.CFrame.Position)
			trail[16] = nil
			task.wait(0.15)
		end
	end)
	local function isNear(position)
		for _, spot in trail do
			if (position - spot).Magnitude <= FELT_RANGE then
				return true
			end
		end
		return false
	end
	ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function(name, position)
		cues[name] = (cues[name] or 0) + 1
		if name == "Jumpscare" or (name == "Scare" and isNear(position)) then
			longest = math.max(longest, os.clock() - lastAt)
			shortest = if #scares > 0 then math.min(shortest, os.clock() - lastAt) else shortest
			lastAt = os.clock()
			table.insert(scares, math.round(os.clock() - startedAt))
		end
	end)
	local falls, wasHunted = 0, false
	Harness.player:GetAttributeChangedSignal("State"):Connect(function()
		falls += if Harness.player:GetAttribute("State") == "Downed" then 1 else 0
	end)
	session:GetAttributeChangedSignal("Hunt"):Connect(function()
		wasHunted = wasHunted or session:GetAttribute("Hunt") == true
		print(`[TESTE] caçada {if session:GetAttribute("Hunt") then "começou" else "acabou"} aos {math.round(os.clock() - startedAt)} s`)
	end)
	local duration = 0
	for _, phase in NightConfig.Phases do
		duration += phase.Seconds
	end
	local result = Bot.work(
		workspace:GetServerTimeNow() + duration - 12,
		{ "restock", "serve", "clean", "fuel", "fuel", "openDoor", "restorePower" }
	)
	Harness.test(`a noite {session:GetAttribute("Night")} rende de 4 a 9 sustos sentidos`, function()
		assert(#scares >= 4 and #scares <= 9, `{#scares}`)
	end)
	Harness.test("a caçada acontece da noite 2 em diante, e dá para sobreviver a ela", function()
		assert(wasHunted == (session:GetAttribute("Night") >= 2), `caçada: {wasHunted}`)
		assert(session:GetAttribute("Failed") ~= true and falls <= 1, `{falls} quedas`)
	end)
	Harness.test("há respiro entre os sustos, sem passar tempo demais", function()
		-- Na caçada, golpes seguidos são possíveis.
		assert(wasHunted or shortest >= 30, `dois em {math.round(shortest)} s`)
		assert(longest <= 140, `{math.round(longest)} s sem susto`)
	end)
	Harness.test("o repositor aparece no máximo uma vez", function()
		assert((creatures.Stocker or 0) <= 1, `{creatures.Stocker}`)
	end)
	Harness.test("a equipe vendeu e abasteceu", function()
		assert(session:GetAttribute("TeamMoney") > 0, "caixa zerado")
	end)
	local list = {}
	for name, count in cues do
		table.insert(list, `{name} {count}`)
	end
	print(`[TESTE] {#scares} sustos, aos {table.concat(scares, ", ")} s; maior intervalo {math.round(longest)} s`)
	print(`[TESTE] sinais: {table.concat(list, ", ")}; serviços {result.Done}, perdidos {result.Missed}`)
	local seen = {}
	for name, count in creatures do
		table.insert(seen, `{name} {count}`)
	end
	print(`[TESTE] criaturas: {table.concat(seen, ", ")}; menor intervalo {math.round(shortest)} s`)
	for _, task in session.TeamTasks:GetChildren() do
		print(`[TESTE] {task.Name}: {task:GetAttribute("Progress")}/{task:GetAttribute("Goal")}`)
	end
	print(`[TESTE] caixa da equipe {session:GetAttribute("TeamMoney")}`)
end
