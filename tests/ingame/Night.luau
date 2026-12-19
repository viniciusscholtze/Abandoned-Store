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
	local scares, cues, longest, lastAt = {}, {}, 0, os.clock()
	local startedAt = os.clock()
	ReplicatedStorage.Remotes.HorrorCue.OnClientEvent:Connect(function(name, position)
		cues[name] = (cues[name] or 0) + 1
		if name == "Scare" and (position - Harness.camera.CFrame.Position).Magnitude <= FELT_RANGE then
			longest = math.max(longest, os.clock() - lastAt)
			lastAt = os.clock()
			table.insert(scares, math.round(os.clock() - startedAt))
		end
	end)
	local duration = 0
	for _, phase in NightConfig.Phases do
		duration += phase.Seconds
	end
	local result = Bot.work(
		workspace:GetServerTimeNow() + duration - 12,
		{ "restock", "serve", "clean", "fuel", "fuel", "openDoor", "restorePower" }
	)
	Harness.test(`a noite {session:GetAttribute("Night")} rende pelo menos 6 sustos sentidos`, function()
		assert(#scares >= 6, `só {#scares}`)
	end)
	Harness.test("nunca passa de 90 s sem susto", function()
		assert(longest <= 90, `{math.round(longest)} s`)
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
	print(`[TESTE] caixa da equipe {session:GetAttribute("TeamMoney")}`)
end
