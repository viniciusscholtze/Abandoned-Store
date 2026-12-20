--!strict
--[[
	O diário de cada jogador: os documentos que já leu, guardados no atributo Clues do Player como
	"Id,Id,Id". E a senha da sala lacrada, de que a equipe só conhece os números já achados.
]]
local Journal = {}

Journal.CODE_LENGTH = 4

function Journal.decode(value: unknown): { [string]: boolean }
	local found = {}
	if type(value) == "string" then
		for id in value:gmatch("[^,]+") do
			found[id] = true
		end
	end
	return found
end

-- Em ordem alfabética, para o mesmo conjunto dar sempre o mesmo texto.
function Journal.encode(found: { [string]: boolean }): string
	local ids = {}
	for id in found do
		table.insert(ids, id)
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

function Journal.count(value: unknown): number
	local total = 0
	for _ in Journal.decode(value) do
		total += 1
	end
	return total
end

-- digits: os números já achados, por posição. "4 _ 7 _"
function Journal.describeCode(digits: { [number]: number }): string
	local shown = {}
	for index = 1, Journal.CODE_LENGTH do
		table.insert(shown, if digits[index] then tostring(digits[index]) else "_")
	end
	return table.concat(shown, " ")
end

-- Quatro números sem repetição, para cada papel valer por uma posição só.
function Journal.createCode(nextInteger: (low: number, high: number) -> number): { number }
	local pool = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }
	local code = {}
	for _ = 1, Journal.CODE_LENGTH do
		table.insert(code, table.remove(pool, nextInteger(1, #pool)) :: number)
	end
	return code
end

return Journal
