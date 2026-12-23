--!strict
-- Sorteios dos clientes que não são gente (ver Configs/ImpostorConfig). integer: sorteia de a até b.
local ImpostorPlan = {}

type Range = { read Min: number, read Max: number }
type Config = {
	read PerNight: { number },
	read TellCount: { number },
	read Tells: { string },
	read EasyTells: { string },
	read NeverAlone: string,
	read First: Range,
	read Spacing: Range,
}
type Integer = (a: number, b: number) -> number

local function forNight(list: { number }, night: number): number
	return list[math.min(night, #list)]
end

-- Quais clientes da noite são eles, pela ordem de chegada.
function ImpostorPlan.drawArrivals(config: Config, night: number, integer: Integer): { [number]: boolean }
	local arrivals: { [number]: boolean } = {}
	local at = integer(config.First.Min, config.First.Max)
	for _ = 1, forNight(config.PerNight, night) do
		arrivals[at] = true
		at += integer(config.Spacing.Min, config.Spacing.Max)
	end
	return arrivals
end

-- Os sinais de um deles. canEcho: alguém já disse algo que ele possa repetir.
function ImpostorPlan.drawTells(config: Config, night: number, canEcho: boolean, integer: Integer): { string }
	local count = forNight(config.TellCount, night)
	local options: { string } = {}
	for _, tell in if night == 1 then config.EasyTells else config.Tells do
		if tell ~= config.NeverAlone or (canEcho and count > 1) then
			table.insert(options, tell)
		end
	end
	local tells: { string } = {}
	for _ = 1, math.min(count, #options) do
		table.insert(tells, table.remove(options, integer(1, #options)) :: string)
	end
	return tells
end

return ImpostorPlan
