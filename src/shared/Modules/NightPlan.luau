--!strict
-- O que há de especial em cada noite, a partir de Configs/Story. Igual no servidor e nos clientes.
local NightPlan = {}

type Night = { Chapter: number, Title: string, Rule: string?, Corridor: string? }
type Story = { read Nights: { Night }, read Later: { Night } }

function NightPlan.get(story: Story, night: number): Night
	local index = math.max(1, math.floor(night))
	if index <= #story.Nights then
		return story.Nights[index]
	end
	return story.Later[(index - #story.Nights - 1) % #story.Later + 1]
end

-- A regra ou o aviso a mostrar na tela, se a noite tiver algum.
function NightPlan.getReminder(plan: Night): string?
	return plan.Rule or (if plan.Corridor then "Corridor" else nil)
end

return NightPlan
