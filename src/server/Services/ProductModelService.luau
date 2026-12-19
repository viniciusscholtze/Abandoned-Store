--!strict
--[[
	Funde as peças de cada produto em uma só (ver ProductShapes) e publica o resultado em
	ReplicatedStorage/Assets/Products. Com centenas de itens à vista, uma peça detalhada por
	item custa muito menos do que várias peças simples.
]]
local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProductShapes = require(ReplicatedStorage.Configs.ProductShapes)

local ProductModelService = {}

local SHAPES = { Cylinder = Enum.PartType.Cylinder, Ball = Enum.PartType.Ball, Wedge = Enum.PartType.Wedge }

local function createPiece(piece: ProductShapes.Piece): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Shape = SHAPES[piece.Shape or ""] or Enum.PartType.Block
	local size, at, turn = piece.Size, piece.At, piece.Turn or { 0, 0, 0 }
	local rotation = CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
	if piece.Shape == "Cylinder" then
		-- O cilindro do Roblox é deitado: o eixo dele é o X.
		part.Size = Vector3.new(size[2], size[1], size[3])
		rotation *= CFrame.Angles(0, 0, math.pi / 2)
	else
		part.Size = Vector3.new(size[1], size[2], size[3])
	end
	part.CFrame = CFrame.new(at[1], at[2], at[3]) * rotation
	part.Color = Color3.fromHex(piece.Color)
	return part
end

local function build(productId: string, pieces: { ProductShapes.Piece }, folder: Folder)
	local parts = {}
	for _, piece in pieces do
		table.insert(parts, createPiece(piece))
	end
	local first = table.remove(parts, 1) :: Part
	local ok, result = pcall(GeometryService.UnionAsync, GeometryService, first, parts, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Performance,
		SplitApart = false,
	})
	if not ok then
		warn(`[ProductModelService] {productId} ficou com a forma simples: {result}`)
		return
	end
	local model = (result :: { PartOperation })[1]
	model.Name = productId
	model.UsePartColor = false
	model.Material = Enum.Material.SmoothPlastic
	model.Anchored = true
	model.CanCollide, model.CanTouch, model.CanQuery, model.CastShadow = false, false, false, false
	-- Posição da peça em relação ao centro da base, para apoiá-la na prateleira.
	model:SetAttribute("Rest", model.CFrame)
	model.Parent = folder
end

function ProductModelService.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Products"
	for productId, pieces in ProductShapes do
		build(productId, pieces, folder)
	end
	-- Só depois de todos prontos: o cliente espera por esta pasta.
	folder.Parent = ReplicatedStorage.Assets
end

return ProductModelService
