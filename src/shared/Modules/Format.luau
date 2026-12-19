--!strict
local Format = {}

-- 1320 -> "22:00". Aceita valores além da meia-noite.
function Format.clock(totalMinutes: number): string
	local minutes = math.floor(totalMinutes) % (24 * 60)
	return string.format("%02d:%02d", minutes // 60, minutes % 60)
end

-- 95 -> "1:35"
function Format.countdown(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- 1234567 -> "$1.234.567"
function Format.money(amount: number): string
	local digits = tostring(math.floor(math.abs(amount)))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return (if amount < 0 then "-$" else "$") .. grouped
end

-- "NOITE {night}", { night = 2 } -> "NOITE 2"
function Format.template(template: string, values: { [string]: any }?): string
	if not values then
		return template
	end
	return (template:gsub("{(%w+)}", function(name: string): string
		local value = values[name]
		return if value == nil then `\{{name}}` else tostring(value)
	end))
end

return Format
