--!strict
-- Evento local entre módulos do mesmo lado (servidor ou cliente).
local Signal = {}
Signal.__index = Signal

type Listener = (...any) -> ()

export type Signal = typeof(setmetatable({} :: { _listeners: { [{}]: Listener } }, Signal))

function Signal.new(): Signal
	return setmetatable({ _listeners = {} :: { [{}]: Listener } }, Signal)
end

-- Retorna a função que desfaz a conexão.
function Signal.Connect(self: Signal, listener: Listener): () -> ()
	local key = {}
	self._listeners[key] = listener
	return function()
		self._listeners[key] = nil
	end
end

function Signal.Fire(self: Signal, ...: any)
	-- Cópia: um ouvinte pode se desconectar durante o disparo.
	for _, listener in table.clone(self._listeners) do
		task.spawn(listener, ...)
	end
end

return Signal
