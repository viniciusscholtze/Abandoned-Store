-- Roda dentro do Studio, por tools/studio-test.ps1: joga a variante aberta e espera o fim.
local StudioTestService = game:GetService("StudioTestService")

-- O Studio ainda está abrindo o arquivo e, se o teste começar agora, o dá por encerrado.
task.wait(12)

local players = game:GetService("ServerScriptService"):GetAttribute("TestPlayers") or 1
local ok, result = pcall(function()
	if players > 1 then
		return StudioTestService:ExecuteMultiplayerTestAsync(players, "AbandonedStore")
	end
	return StudioTestService:ExecutePlayModeAsync("AbandonedStore")
end)
print(`[RESULTADO] {ok} {result}`)
