--!strict
--[[
	O que é salvo de cada jogador, só com regras: valores padrão, conferência do que veio do
	DataStore e a trava que impede dois servidores de gravarem por cima um do outro.

	Para acrescentar um campo, ponha-o em create e em sanitize. Para mudar o formato de um que já
	existe, aumente VERSION e converta o antigo em sanitize.
]]
local PlayerProfile = {}

PlayerProfile.VERSION = 1
-- Um servidor que caiu sem soltar a trava deixa de valer depois disto.
PlayerProfile.LOCK_SECONDS = 600

export type Store = { Night: number, TeamMoney: number, Upgrades: { [string]: number } }
export type Profile = {
	Version: number,
	Money: number,
	BestNight: number,
	Clues: string,
	Endings: string, -- finais já vistos, no mesmo formato de Clues
	HasOpenedSealed: boolean,
	Upgrades: { [string]: number },
	Equipment: { [string]: boolean },
	Store: Store, -- a loja como estava quando este jogador saiu
}
export type Record = { Profile: Profile?, Lock: { Server: string, At: number }? }

function PlayerProfile.create(): Profile
	return {
		Version = PlayerProfile.VERSION,
		Money = 0,
		BestNight = 0,
		Clues = "",
		Endings = "",
		HasOpenedSealed = false,
		Upgrades = {},
		Equipment = {},
		Store = { Night = 1, TeamMoney = 0, Upgrades = {} },
	}
end

-- Inteiro de 0 a limit; qualquer outra coisa vira fallback. NaN também.
local function toCount(value: any, fallback: number, limit: number): number
	if type(value) ~= "number" or value ~= value or value < 0 then
		return fallback
	end
	return math.min(math.floor(value), limit)
end

local function toLevels(value: any, limits: { [string]: number }): { [string]: number }
	local levels = {}
	if type(value) == "table" then
		for id, limit in limits do
			local level = toCount(value[id], 0, limit)
			if level > 0 then
				levels[id] = level
			end
		end
	end
	return levels
end

-- "Id,Id" só com o que existe em known, sem repetição e em ordem.
local function toList(value: any, known: { [string]: any }): string
	local ids = {}
	if type(value) == "string" then
		for id in string.gmatch(value, "[^,]+") do
			if known[id] and not table.find(ids, id) then
				table.insert(ids, id)
			end
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

export type Catalog = {
	Personal: { [string]: number }, -- melhorias pessoais e o nível máximo de cada uma
	Team: { [string]: number },
	Equipment: { [string]: any },
	Documents: { [string]: any },
	Endings: { [string]: any },
}

local MAX_MONEY, MAX_NIGHT = 10_000_000, 9999

-- Devolve sempre um perfil válido, com o que der para aproveitar. O que saiu do jogo é descartado.
function PlayerProfile.sanitize(value: any, catalog: Catalog): Profile
	local profile = PlayerProfile.create()
	if type(value) ~= "table" then
		return profile
	end
	profile.Money = toCount(value.Money, 0, MAX_MONEY)
	profile.BestNight = toCount(value.BestNight, 0, MAX_NIGHT)
	profile.HasOpenedSealed = value.HasOpenedSealed == true
	profile.Upgrades = toLevels(value.Upgrades, catalog.Personal)
	profile.Clues = toList(value.Clues, catalog.Documents)
	profile.Endings = toList(value.Endings, catalog.Endings)
	if type(value.Equipment) == "table" then
		for id in catalog.Equipment do
			if value.Equipment[id] == true then
				profile.Equipment[id] = true
			end
		end
	end
	if type(value.Store) == "table" then
		profile.Store.Night = math.max(1, toCount(value.Store.Night, 1, MAX_NIGHT))
		profile.Store.TeamMoney = toCount(value.Store.TeamMoney, 0, MAX_MONEY)
		profile.Store.Upgrades = toLevels(value.Store.Upgrades, catalog.Team)
	end
	return profile
end

-- Pode este servidor usar o registro agora?
function PlayerProfile.canLock(record: Record?, serverId: string, now: number): boolean
	local lock = record and record.Lock
	return lock == nil or lock.Server == serverId or now - lock.At > PlayerProfile.LOCK_SECONDS
end

return PlayerProfile
