--!strict
--[[
	Caixas que um jogador carrega, da mais antiga para a mais nova. Só faz contas.
	encode e decode levam a lista pelo atributo CarriedBoxes do Player: "Milk:12,Bread:5".
]]
export type Box = { ProductId: string, Quantity: number }

local CarriedBoxes = {}

function CarriedBoxes.encode(boxes: { Box }): string
	local parts = {}
	for _, box in boxes do
		table.insert(parts, `{box.ProductId}:{box.Quantity}`)
	end
	return table.concat(parts, ",")
end

function CarriedBoxes.decode(encoded: any): { Box }
	local boxes: { Box } = {}
	if type(encoded) == "string" then
		for productId, quantity in string.gmatch(encoded, "(%w+):(%d+)") do
			table.insert(boxes, { ProductId = productId, Quantity = tonumber(quantity) :: number })
		end
	end
	return boxes
end

function CarriedBoxes.count(boxes: { Box }, productId: string): number
	local total = 0
	for _, box in boxes do
		if box.ProductId == productId then
			total += box.Quantity
		end
	end
	return total
end

-- Tira unidades de um produto, esvaziando primeiro as caixas mais novas. Remove as vazias.
function CarriedBoxes.remove(boxes: { Box }, productId: string, amount: number)
	assert(amount <= CarriedBoxes.count(boxes, productId), "mais do que há nas caixas")
	for index = #boxes, 1, -1 do
		local box = boxes[index]
		if box.ProductId == productId then
			local taken = math.min(box.Quantity, amount)
			box.Quantity -= taken
			amount -= taken
			if box.Quantity == 0 then
				table.remove(boxes, index)
			end
		end
	end
end

return CarriedBoxes
