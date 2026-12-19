--!strict
--[[
	Uma figura parada que some quando é descoberta. Serve para criaturas (ServerStorage/
	Creatures) e para corpos de clientes. Cede a execução até ela sumir.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local AudioService = require(ServerScriptService.Services.AudioService)
local Observers = require(ServerScriptService.Horror.Observers)

export type Options = {
	VanishDistance: number, -- some se alguém chegar a esta distância
	SeenSeconds: number, -- ou depois de ser visto por este tempo
	MaxSeconds: number, -- ou, sem ninguém ver, depois disto
	SeenRange: number?,
	FacesPlayers: boolean?,
	Sound: string?, -- ao sumir depois de vista
	OnNoticed: (() -> ())?, -- na primeira vez em que alguém a vê
}

local Apparition = {}

local STEP = 0.15
local folder = Instance.new("Folder")
folder.Name = "Creatures"
folder.Parent = workspace

function Apparition.create(creatureId: string, cframe: CFrame): Model
	local creature = (ServerStorage.Creatures:FindFirstChild(creatureId) :: Model):Clone()
	creature:PivotTo(cframe)
	creature.Parent = folder
	return creature
end

-- Retorna true se alguém a viu. O corpo continua existindo; quem chamou decide o destino dele.
function Apparition.watch(body: Model, options: Options): boolean
	local root = body.PrimaryPart :: BasePart
	local started, seenFor, wasSeen = os.clock(), 0, false
	while true do
		task.wait(STEP)
		-- Olha para a cabeça, e não para o chão.
		local focus = root.Position + Vector3.new(0, 1.5, 0)
		local nearest, distance = Observers.nearest(root.Position)
		if Observers.isSeen(focus, options.SeenRange or 70, { body }) then
			seenFor += STEP
			if not wasSeen then
				wasSeen = true
				body:SetAttribute("Noticed", true)
				if options.OnNoticed then
					options.OnNoticed()
				end
			end
		end
		if options.FacesPlayers and nearest then
			local flat = Vector3.new(nearest.Position.X, root.Position.Y, nearest.Position.Z)
			if (flat - root.Position).Magnitude > 1 then
				root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, flat), 0.25)
			end
		end
		local isFound = wasSeen and (seenFor >= options.SeenSeconds or distance < options.VanishDistance)
		if isFound then
			ReplicatedStorage.Remotes.HorrorCue:FireAllClients("Vanish", root.Position)
			AudioService.Play(options.Sound or "Static", root.Position)
			return true
		elseif os.clock() - started > options.MaxSeconds and (not wasSeen or seenFor > 0) then
			return wasSeen
		end
	end
end

function Apparition.show(creatureId: string, cframe: CFrame, options: Options): boolean
	local creature = Apparition.create(creatureId, cframe)
	local wasSeen = Apparition.watch(creature, options)
	creature:Destroy()
	return wasSeen
end

return Apparition
