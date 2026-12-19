--!strict
-- Sons pontuais ouvidos por todos (ou por um jogador), no lugar em que aconteceram.
-- Os nomes estão em Configs/Sounds; quem toca é o AudioController de cada cliente.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage.Remotes.PlaySound

local AudioService = {}

-- Sem posição, o som é igual em toda parte.
function AudioService.Play(name: string, position: Vector3?)
	remote:FireAllClients(name, position)
end

function AudioService.PlayTo(player: Player, name: string, position: Vector3?)
	remote:FireClient(player, name, position)
end

return AudioService
