--!strict
--[[
	O Rastejante, de onde menos se espera: pelo teto, pelo chão do corredor ou por cima do caixa.
	Os três contam como o mesmo susto para o limite por noite (Group, em HorrorEvents).

	O modelo fica pendurado: a raiz está no teto, com mãos e pés nela. No chão, ele vira ao contrário.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tags = require(ReplicatedStorage.Configs.Tags)
local Apparition = require(ServerScriptService.AI.Apparition)
local AudioService = require(ServerScriptService.Services.AudioService)
local LightService = require(ServerScriptService.Services.LightService)
local Observers = require(script.Parent.Observers)

local cue = ReplicatedStorage.Remotes.HorrorCue
local random = Random.new()
local Effects = {}

local CEILING_Y = 13.9
local UPRIGHT = CFrame.Angles(0, 0, math.pi)
local BLACK_SECONDS = 0.9

local function flat(vector: Vector3): Vector3
	local result = Vector3.new(vector.X, 0, vector.Z)
	return if result.Magnitude > 0.01 then result.Unit else Vector3.zAxis
end

local function getObserver(player: Player): Observers.Observer?
	for _, observer in Observers.get() do
		if observer.Player == player then
			return observer
		end
	end
	return nil
end

-- Leva o corpo até goal em tantos segundos. Cede a execução.
local function move(body: Model, goal: CFrame, seconds: number)
	local root = body.PrimaryPart :: BasePart
	local from = body:GetAttribute("MoveTo")
	if typeof(from) == "CFrame" then
		root.CFrame = from
	end
	body:SetAttribute("MoveTo", goal)
	body:SetAttribute("MoveSeconds", seconds)
	body:SetAttribute("MoveStartedAt", workspace:GetServerTimeNow())
	task.wait(seconds)
end

-- Em quatro patas, sobre uma superfície, virado para target.
local function onGround(position: Vector3, target: Vector3): CFrame
	local ahead = Vector3.new(target.X, position.Y, target.Z)
	return CFrame.lookAt(position, if (ahead - position).Magnitude > 0.1 then ahead else position + Vector3.zAxis) * UPRIGHT
end

-- Apaga a zona em que a pessoa está. Retorna a função que a acende de novo.
local function darken(position: Vector3): () -> ()
	local zone = if position.Z < -34 then "Corridor" else "Sales"
	if not LightService.HasPower() or not LightService.IsZoneOn(zone) then
		return function() end
	end
	AudioService.Play("PowerDown")
	LightService.SetZone(zone, false)
	return function()
		LightService.SetZone(zone, true)
	end
end

local function getAisle(position: Vector3): number?
	if position.Z > -2 or position.Z < -34 or position.X > 6 then
		return nil
	end
	local best: number?, bestOffset = nil, math.huge
	for _, spot in CollectionService:GetTagged(Tags.HorrorSpot) do
		if spot:IsA("BasePart") and spot:GetAttribute("Kind") == "AisleCrawl" then
			local offset = math.abs(spot.Position.X - position.X)
			if offset < bestOffset then
				best, bestOffset = spot.Position.X, offset
			end
		end
	end
	return best
end

-- Começo e fim do corredor em que a pessoa está, do mais às costas para o mais à frente dela.
local function getLane(observer: Observers.Observer): (Vector3?, Vector3?)
	local isCorridor = observer.Position.Z < -34 and observer.Position.Z > -45
	local x = if isCorridor then 0 else getAisle(observer.Position)
	if not x then
		return nil, nil
	end
	local from = if isCorridor then Vector3.new(-26, 0, -39.5) else Vector3.new(x, 0, -32)
	local to = if isCorridor then Vector3.new(30, 0, -39.5) else Vector3.new(x, 0, -2)
	if (to - observer.Position):Dot(observer.Look) < 0 then
		return to, from
	end
	return from, to
end

local function findTarget(): (Observers.Observer?, Vector3?, Vector3?)
	for _, observer in Observers.get() do
		local from, to = getLane(observer)
		if from and to then
			return observer, from, to
		end
	end
	return nil, nil, nil
end

-- De cabeça para baixo, com o rosto na altura dos olhos e virado para a pessoa.
local HANG_DISTANCE, EYE = 4.5, Vector3.new(0, 1.6, 0)
local function getHangingPose(crawler: Model, observer: Observers.Observer): CFrame
	local root = crawler.PrimaryPart :: BasePart
	local head = crawler:FindFirstChild("Head")
	local face = head and head:FindFirstChild("Head")
	local eye = observer.Position + EYE
	local at = CFrame.lookAt(eye + flat(observer.Look) * HANG_DISTANCE, eye) * CFrame.Angles(0, 0, math.pi)
	if face and face:IsA("BasePart") then
		return at * face.CFrame:ToObjectSpace(root.CFrame)
	end
	return CFrame.lookAt(at.Position, eye)
end

-- Passa pelo teto na escuridão, some, e cai pendurado diante do rosto de quem está embaixo.
local CRAWL_SECONDS, DROP_HEIGHT, DROP_SECONDS, HANG_SECONDS = 2.4, 7, 0.12, 0.1
function Effects.CeilingCrawler(): boolean
	local target, from, to = findTarget()
	if not (target and from and to) then
		return false
	end
	local up = Vector3.new(0, CEILING_Y, 0)
	local direction = CFrame.lookAt(from + up, to + up)
	local crawler = Apparition.create("Crawler", direction)
	local relight = darken(target.Position)
	AudioService.Play("Scuttle", target.Position + Vector3.new(0, 9, 0))
	move(crawler, direction.Rotation + to + up, CRAWL_SECONDS)
	task.wait(0.3)
	local observer = getObserver(target.Player)
	if observer then
		local hanging = getHangingPose(crawler, observer)
		crawler:SetAttribute("MoveTo", hanging + Vector3.new(0, DROP_HEIGHT, 0))
		AudioService.Play("Crack", hanging.Position)
		move(crawler, hanging, DROP_SECONDS)
		task.wait(HANG_SECONDS)
		Apparition.jumpscare(crawler, observer.Player, BLACK_SECONDS)
		task.wait(0.7)
	end
	crawler:Destroy()
	relight()
	return observer ~= nil
end

-- Vem pelo chão, do fim do corredor, depressa demais para dar tempo de sair da frente.
local RUN_SPEED = 34
function Effects.FloorCrawler(): boolean
	local target, _, to = findTarget()
	if not (target and to) or Observers.flatDistance(to, target.Position) < 9 then
		return false
	end
	local crawler = Apparition.create("Crawler", onGround(to, target.Position))
	local relight = darken(target.Position)
	AudioService.Play("BoneCrack", to)
	task.wait(0.45) -- parado no fundo, por um instante
	AudioService.Play("Scuttle", to)
	local observer = getObserver(target.Player)
	if observer then
		local toward = flat(to - observer.Position)
		local stop = Vector3.new(observer.Position.X, 0, observer.Position.Z) + toward * 5
		move(crawler, onGround(stop, observer.Position), Observers.flatDistance(stop, to) / RUN_SPEED)
		Apparition.jumpscare(crawler, observer.Player, BLACK_SECONDS)
		task.wait(0.7)
	end
	crawler:Destroy()
	relight()
	return observer ~= nil
end

-- Enquanto alguém passa as compras: sobe no caixa, encara, e foge por cima do ombro da pessoa.
function Effects.CheckoutCrawler(context: { Player: Player, Checkout: Instance }): boolean
	local counter = context.Checkout:FindFirstChild("Counter")
	local observer = getObserver(context.Player)
	if not (counter and counter:IsA("BasePart") and observer) or observer.Position.X < counter.Position.X then
		return false
	end
	local z = math.clamp(observer.Position.Z, counter.Position.Z - 3, counter.Position.Z + 3)
	local top = counter.Position.Y + counter.Size.Y / 2 + 0.3
	local below = Vector3.new(counter.Position.X - 2.4, 0, z)
	local edge = Vector3.new(counter.Position.X - 1.2, top, z)
	local crawler = Apparition.create("Crawler", onGround(below - Vector3.new(0, 3, 0), observer.Position))
	local relight = darken(observer.Position)
	AudioService.Play("Scuttle", below)
	-- Primeiro só as mãos na borda.
	crawler:SetAttribute("MoveTo", onGround(below - Vector3.new(0, 3, 0), observer.Position))
	move(crawler, onGround(below + Vector3.new(0, 1.2, 0), observer.Position) * CFrame.Angles(-1, 0, 0), 0.45)
	task.wait(0.35)
	move(crawler, onGround(edge, observer.Position), 0.22)
	AudioService.Play("ScreamCrawler", edge)
	local current = getObserver(context.Player)
	if current then
		Apparition.scare(edge, 1)
		task.wait(0.4)
		-- Por cima do ombro, com a tela fechando por um instante quando ele passa.
		local side = if random:NextNumber() < 0.5 then 1 else -1
		local past = current.Position + Vector3.new(3.2, 1.4, side * 1.3)
		cue:FireClient(context.Player, "Blink", 0.5)
		move(crawler, onGround(past, past + Vector3.xAxis), 0.16)
		AudioService.PlayTo(context.Player, "Breath", past)
	end
	crawler:Destroy()
	task.wait(0.8)
	relight()
	return current ~= nil
end

return { Effects = Effects }
