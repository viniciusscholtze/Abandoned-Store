--!strict
--[[
	Salvamento do progresso de cada jogador (ver Data/PlayerProfile).

	Os atributos do Player são a verdade durante o jogo; aqui eles são lidos para gravar e
	preenchidos ao entrar. Tudo passa por UpdateAsync, com uma trava por servidor: se o jogador
	ainda está sendo salvo em outro, espera-se a vez dele.

	Sem acesso ao DataStore (jogo não publicado, ou Studio sem "Enable Studio Access to API
	Services"), os dados valem só enquanto o servidor existir. Quem entrou sem conseguir carregar
	nunca é gravado, para não apagar o que existe.

	A noite, o caixa e as melhorias da loja vêm do primeiro a entrar no servidor e são gravados no
	perfil dele. Quem só visita fica com elas se a noite estiver à frente da sua; senão, mantém as
	próprias, para ajudar um amigo não custar o progresso de ninguém.
]]
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Documents = require(ReplicatedStorage.Configs.Documents)
local Equipment = require(ReplicatedStorage.Configs.Equipment)
local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local Story = require(ReplicatedStorage.Configs.Story)
local Upgrades = require(ReplicatedStorage.Configs.Upgrades)
local Journal = require(ReplicatedStorage.Modules.Journal)
local UpgradeRules = require(ReplicatedStorage.Modules.UpgradeRules)
local PlayerProfile = require(ServerScriptService.Data.PlayerProfile)

type Profile = PlayerProfile.Profile

local PlayerDataService = {}

local STORE_NAME = "Players_v1"
local ATTEMPTS, RETRY_SECONDS = 4, 2
-- Espera por outro servidor que ainda segura o jogador.
local LOCK_ATTEMPTS, LOCK_WAIT = 5, 5
local AUTOSAVE_SECONDS = 120

local sessionState = ReplicatedStorage.SessionState
local serverId = if game.JobId ~= "" then game.JobId else "studio"
local store: DataStore? = nil
-- De quem saiu sem que desse para gravar, para quem cai e volta a este servidor.
local memory: { [number]: Profile } = {}
-- Quem carregou de verdade, e por isso pode ser gravado.
local canSave: { [Player]: boolean } = {}
-- A loja de cada um ao entrar, e de quem é a que está aberta.
local ownStores: { [Player]: PlayerProfile.Store } = {}
local host: Player? = nil
local hasStore = false
-- Uma gravação por vez para cada pessoa, na ordem em que foram pedidas.
local writing: { [number]: boolean } = {}

local catalog: PlayerProfile.Catalog = {
	Personal = {},
	Team = {},
	Equipment = Equipment.Items,
	Documents = Documents,
	Endings = Story.Endings,
}
for id, upgrade in Upgrades do
	(catalog :: any)[upgrade.Scope][id] = #upgrade.Values
end

local function getKey(userId: number): string
	return `user_{userId}`
end

-- Tenta de novo com espera crescente. Retorna false e o erro se não der.
local function retry(action: () -> any): (boolean, any)
	local problem: any = nil
	for attempt = 1, ATTEMPTS do
		local ok, result = pcall(action)
		if ok then
			return true, result
		end
		problem = result
		if attempt < ATTEMPTS then
			task.wait(RETRY_SECONDS * attempt)
		end
	end
	return false, problem
end

-- Pega o perfil e tranca o registro para este servidor. nil: não deu para carregar.
local function fetch(userId: number): Profile?
	local dataStore = store
	if not dataStore then
		return nil
	end
	for attempt = 1, LOCK_ATTEMPTS do
		local isLocked = false
		local profile: Profile? = nil
		local ok, problem = retry(function()
			return dataStore:UpdateAsync(getKey(userId), function(old: any)
				isLocked = not PlayerProfile.canLock(old, serverId, os.time())
				if isLocked then
					return nil -- cancela a gravação
				end
				local record: any = if type(old) == "table" then old else {}
				profile = PlayerProfile.sanitize(record.Profile, catalog)
				record.Profile = profile
				record.Lock = { Server = serverId, At = os.time() }
				return record
			end)
		end)
		if not ok then
			warn(`[PlayerDataService] Falha ao carregar {userId}: {problem}`)
			return nil
		elseif not isLocked then
			return profile
		elseif attempt < LOCK_ATTEMPTS then
			task.wait(LOCK_WAIT)
		end
	end
	warn(`[PlayerDataService] {userId} continua preso em outro servidor`)
	return nil
end

local function waitForWrites(userId: number)
	while writing[userId] do
		task.wait(0.1)
	end
end

local function write(userId: number, profile: Profile, shouldRelease: boolean): boolean
	local dataStore = store
	if not dataStore then
		return false
	end
	waitForWrites(userId)
	writing[userId] = true
	local ok, problem = retry(function()
		return dataStore:UpdateAsync(getKey(userId), function(old: any)
			if not PlayerProfile.canLock(old, serverId, os.time()) then
				return nil -- outro servidor assumiu: os dados dele são mais novos
			end
			return {
				Profile = profile,
				Lock = if shouldRelease then nil else { Server = serverId, At = os.time() },
			}
		end)
	end)
	writing[userId] = nil
	if not ok then
		warn(`[PlayerDataService] Falha ao salvar {userId}: {problem}`)
	end
	return ok
end

local function getLevels(holder: Instance, limits: { [string]: number }): { [string]: number }
	local levels = {}
	for id in limits do
		local level = holder:GetAttribute(UpgradeRules.getAttribute(id))
		if type(level) == "number" and level > 0 then
			levels[id] = level
		end
	end
	return levels
end

-- O perfil como está agora, a partir dos atributos.
local function capture(player: Player): Profile
	local profile = PlayerProfile.create()
	profile.Money = (player:GetAttribute("Money") or 0) :: number
	profile.BestNight = (player:GetAttribute("BestNight") or 0) :: number
	profile.Clues = (player:GetAttribute("Clues") or "") :: string
	profile.Endings = (player:GetAttribute("Endings") or "") :: string
	profile.HasOpenedSealed = player:GetAttribute("HasOpenedSealed") == true
	profile.Upgrades = getLevels(player, catalog.Personal)
	for id in Equipment.Items do
		if player:GetAttribute("Own" .. id) then
			profile.Equipment[id] = true
		end
	end
	local night = (sessionState:GetAttribute("Night") or 1) :: number
	local own = ownStores[player]
	profile.Store = if own and player ~= host and own.Night >= night
		then own
		else {
			Night = night,
			TeamMoney = (sessionState:GetAttribute("TeamMoney") or 0) :: number,
			Upgrades = getLevels(sessionState, catalog.Team),
		}
	return profile
end

local function apply(player: Player, profile: Profile)
	-- O que fez enquanto os dados carregavam se soma ao que já tinha.
	player:SetAttribute("Money", profile.Money + ((player:GetAttribute("Money") or 0) :: number))
	player:SetAttribute("BestNight", math.max(profile.BestNight, (player:GetAttribute("BestNight") or 0) :: number))
	for attribute, saved in { Clues = profile.Clues, Endings = profile.Endings } :: { [string]: string } do
		local found = Journal.decode(player:GetAttribute(attribute))
		for id in Journal.decode(saved) do
			found[id] = true
		end
		player:SetAttribute(attribute, Journal.encode(found))
	end
	player:SetAttribute("HasOpenedSealed", profile.HasOpenedSealed or player:GetAttribute("HasOpenedSealed") == true)
	for id, level in profile.Upgrades do
		local attribute = UpgradeRules.getAttribute(id)
		player:SetAttribute(attribute, math.max(level, (player:GetAttribute(attribute) or 0) :: number))
	end
	for id in profile.Equipment do
		player:SetAttribute("Own" .. id, true)
	end
	player:SetAttribute("IsLoaded", true)
end

-- A loja continua de onde o primeiro jogador parou.
local function openStore(player: Player, profile: Profile)
	if hasStore then
		return
	end
	hasStore, host = true, player
	-- Uma noite inicial diferente de 1 é escolha de quem está testando.
	if GameConfig.InitialNight == 1 then
		sessionState:SetAttribute("Night", profile.Store.Night)
	end
	sessionState:SetAttribute("TeamMoney", profile.Store.TeamMoney + ((sessionState:GetAttribute("TeamMoney") or 0) :: number))
	for id, level in profile.Store.Upgrades do
		sessionState:SetAttribute(UpgradeRules.getAttribute(id), level)
	end
end

-- Carrega o jogador e preenche os atributos. Cede a execução.
function PlayerDataService.Load(player: Player)
	local userId = player.UserId
	waitForWrites(userId)
	local fetched = fetch(userId)
	if player.Parent ~= Players then
		-- Saiu enquanto carregava: solta a trava para o próximo servidor.
		if fetched then
			write(userId, fetched, true)
		end
		return
	end
	canSave[player] = fetched ~= nil
	-- O que ficou na memória é mais novo que o gravado: só fica lá o que não deu para gravar.
	local profile = memory[userId] or fetched or PlayerProfile.create()
	memory[userId] = nil
	ownStores[player] = profile.Store
	apply(player, profile)
	openStore(player, profile)
	if store and not canSave[player] then
		ReplicatedStorage.Remotes.Notify:FireClient(player, "notify.save.failed")
	end
end

function PlayerDataService.Save(player: Player, shouldRelease: boolean): boolean
	if not player:GetAttribute("IsLoaded") then
		return false
	end
	return canSave[player] == true and write(player.UserId, capture(player), shouldRelease)
end

-- Espera a loja do primeiro jogador, para a noite começar no número certo.
function PlayerDataService.WaitForStore(timeout: number)
	local deadline = os.clock() + timeout
	while not hasStore and os.clock() < deadline do
		task.wait(0.1)
	end
	hasStore = true
end

local function onPlayerRemoving(player: Player)
	if player:GetAttribute("IsLoaded") then
		-- Com DataStore, quem não conseguiu carregar jogou com um perfil vazio: nem a memória o guarda,
		-- para ele não passar por cima do verdadeiro.
		local profile = capture(player)
		if not store or canSave[player] then
			memory[player.UserId] = profile
		end
		if PlayerDataService.Save(player, true) and memory[player.UserId] == profile then
			memory[player.UserId] = nil
		end
	end
	canSave[player], ownStores[player] = nil, nil
end

local function connect(): DataStore?
	-- GetDataStore já falha em um lugar não publicado; a leitura prova que há permissão.
	local ok, result = pcall(function()
		local dataStore = DataStoreService:GetDataStore(STORE_NAME)
		dataStore:GetAsync("probe")
		return dataStore
	end)
	if ok then
		return result
	end
	warn(`[PlayerDataService] Sem DataStore, o progresso vale só nesta sessão: {result}`)
	return nil
end

function PlayerDataService.Init()
	-- Quem grava é PlayerRemoving; no fechamento, BindToClose garante o tempo para isso.
	game:BindToClose(function()
		local pending = 0
		for _, player in Players:GetPlayers() do
			pending += 1
			task.spawn(function()
				PlayerDataService.Save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + (if RunService:IsStudio() then 4 else 25)
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

function PlayerDataService.Start()
	store = connect()
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	Players.PlayerAdded:Connect(PlayerDataService.Load)
	for _, player in Players:GetPlayers() do
		task.spawn(PlayerDataService.Load, player)
	end
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for _, player in Players:GetPlayers() do
			task.spawn(PlayerDataService.Save, player, false)
		end
	end
end

return PlayerDataService
