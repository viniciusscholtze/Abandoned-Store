--!strict
--[[
	Inicializa serviços (servidor) e controladores (cliente) em duas fases:
	  Init  - em ordem, sem yield: preparar estado e registrar dependências.
	  Start - depois de todos os Init: começar a reagir ao jogo.
	Um erro no Init interrompe a inicialização; um erro no Start afeta só aquele módulo.
]]
local Lifecycle = {}

export type Entry = {
	Name: string,
	Module: any,
}

function Lifecycle.run(entries: { Entry })
	for _, entry in entries do
		if entry.Module.Init then
			local ok, err = pcall(entry.Module.Init)
			if not ok then
				error(`[Lifecycle] Init de {entry.Name} falhou: {err}`, 0)
			end
		end
	end
	for _, entry in entries do
		if entry.Module.Start then
			task.spawn(entry.Module.Start)
		end
	end
end

return Lifecycle
