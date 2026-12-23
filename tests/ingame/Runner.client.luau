-- Roda as etapas presentes na variante, em ordem.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Harness = require(script.Parent:WaitForChild("Harness"))
task.wait(3)
print("[TESTE] início")
for _, name in { "Stage1", "Stage2", "Stage3", "Stage5", "Stage6", "Stage7", "Stage8", "Outside", "Impostor", "Perf", "Night" } do
	local stage = script.Parent:FindFirstChild(name)
	if stage then
		require(stage)()
	end
end
Harness.finish()
