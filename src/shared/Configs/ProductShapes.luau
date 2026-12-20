--!strict
--[[
	Forma de cada produto: peças simples que o ProductModelService funde em uma só.
	Origem no centro da base; frente para -Z. Medidas em studs. As cores vêm em hexadecimal.
	Shape: Block (padrão), Cylinder (em pé), Ball, Wedge (a parte alta fica atrás).
]]
export type Piece = {
	Shape: string?,
	Size: { number }, -- X, Y, Z
	At: { number }, -- centro
	Color: string,
	Turn: { number }?, -- graus em X, Y, Z
}

local function block(x: number, y: number, z: number, w: number, h: number, d: number, color: string): Piece
	return { Size = { w, h, d }, At = { x, y, z }, Color = color }
end

local function cylinder(x: number, y: number, z: number, height: number, width: number, color: string): Piece
	return { Shape = "Cylinder", Size = { width, height, width }, At = { x, y, z }, Color = color }
end

local function ball(x: number, y: number, z: number, size: number, color: string): Piece
	return { Shape = "Ball", Size = { size, size, size }, At = { x, y, z }, Color = color }
end

-- Garrafa: corpo, ombro, gargalo, tampa e rótulo.
local function bottle(height: number, width: number, body: string, label: string, stripe: string, cap: string): { Piece }
	return {
		cylinder(0, height * 0.34, 0, height * 0.68, width, body),
		ball(0, height * 0.68, 0, width, body),
		cylinder(0, height * 0.86, 0, height * 0.16, width * 0.38, body),
		cylinder(0, height * 0.96, 0, height * 0.08, width * 0.46, cap),
		cylinder(0, height * 0.38, 0, height * 0.3, width + 0.04, label),
		cylinder(0, height * 0.38, 0, height * 0.1, width + 0.06, stripe),
	}
end

-- Frasco achatado com rótulo na frente.
local function flask(height: number, width: number, body: string, label: string, mark: string, cap: string): { Piece }
	local depth = width * 0.6
	return {
		block(0, height * 0.36, 0, width, height * 0.72, depth, body),
		block(0, height * 0.75, 0, width * 0.72, height * 0.08, depth * 0.8, body),
		cylinder(0, height * 0.9, 0, height * 0.22, width * 0.36, cap),
		block(0, height * 0.36, -depth / 2, width * 0.78, height * 0.42, 0.04, label),
		block(0, height * 0.42, -depth / 2 - 0.02, width * 0.5, height * 0.12, 0.04, mark),
	}
end

-- Caixa de papelão impressa: faixa, janela e selo na frente.
local function carton(w: number, h: number, d: number, base: string, band: string, seal: string, accent: string): { Piece }
	return {
		block(0, h / 2, 0, w, h, d, base),
		block(0, h * 0.78, -d / 2, w * 0.86, h * 0.24, 0.04, band),
		block(0, h * 0.34, -d / 2, w * 0.7, h * 0.38, 0.04, seal),
		{ Shape = "Cylinder", Size = { w * 0.44, 0.05, w * 0.44 }, At = { 0, h * 0.34, -d / 2 - 0.02 }, Color = accent, Turn = { 90, 0, 0 } },
		block(0, h * 0.06, -d / 2, w, h * 0.08, 0.04, band),
		block(w / 2, h * 0.5, 0, 0.04, h * 0.7, d * 0.6, band),
	}
end

-- Saco com a boca dobrada.
local function sack(w: number, h: number, d: number, base: string, band: string, mark: string): { Piece }
	return {
		block(0, h * 0.44, 0, w, h * 0.88, d, base),
		block(0, h * 0.44, 0, w * 0.9, h * 0.8, d * 1.18, base),
		block(0, h * 0.93, 0, w * 0.94, h * 0.14, d * 0.22, base),
		block(0, h * 0.5, -d * 0.6, w * 0.84, h * 0.34, 0.04, band),
		{ Shape = "Cylinder", Size = { h * 0.26, 0.05, h * 0.26 }, At = { 0, h * 0.5, -d * 0.6 - 0.02 }, Color = mark, Turn = { 90, 0, 0 } },
	}
end

local ProductShapes: { [string]: { Piece } } = {
	Cereal = carton(1.05, 1.4, 0.42, "D9822B", "F6E7C1", "7A2E12", "F3C34A"),
	Rice = sack(1, 1.15, 0.5, "EDE8DA", "B3282D", "F3D98A"),
	CannedCorn = {
		cylinder(0, 0.5, 0, 0.96, 0.82, "B9BDBE"),
		cylinder(0, 0.5, 0, 0.78, 0.86, "2F7D46"),
		cylinder(0, 0.5, 0, 0.34, 0.88, "F2C94C"),
		cylinder(0, 0.985, 0, 0.03, 0.7, "8E9394"),
		block(0, 0.5, -0.43, 0.34, 0.24, 0.06, "F7F2DC"),
	},
	Sardines = {
		block(0, 0.3, 0, 1.15, 0.5, 0.72, "A9B0B4"),
		block(0, 0.3, 0, 1.18, 0.34, 0.75, "2E5F94"),
		block(0, 0.57, 0, 1, 0.05, 0.58, "C9CED0"),
		block(0, 0.32, -0.38, 0.7, 0.18, 0.04, "F1E9CF"),
		{ Shape = "Cylinder", Size = { 0.2, 0.04, 0.2 }, At = { 0.28, 0.61, 0 }, Color = "7F8587" },
	},
	Bread = {
		block(0, 0.34, 0, 1.4, 0.56, 0.62, "C98F4E"),
		{ Shape = "Cylinder", Size = { 0.62, 1.4, 0.62 }, At = { 0, 0.56, 0 }, Color = "B57A3C", Turn = { 0, 0, 90 } },
		block(0, 0.4, 0, 0.5, 0.64, 0.66, "E9DFC6"),
		block(0, 0.4, -0.32, 0.44, 0.3, 0.05, "B3282D"),
		block(0.78, 0.5, 0, 0.2, 0.18, 0.18, "E4DCCB"),
		block(0.84, 0.5, 0, 0.06, 0.24, 0.24, "3561B5"),
	},
	Cookies = {
		block(0, 0.34, 0, 1.15, 0.62, 0.5, "7C3A2C"),
		block(-0.6, 0.34, 0, 0.1, 0.5, 0.36, "D8B36A"),
		block(0.6, 0.34, 0, 0.1, 0.5, 0.36, "D8B36A"),
		block(0, 0.46, -0.25, 0.9, 0.2, 0.04, "F3E2B8"),
		{ Shape = "Cylinder", Size = { 0.32, 0.06, 0.32 }, At = { 0.28, 0.24, -0.26 }, Color = "C08A4E", Turn = { 90, 0, 0 } },
		{ Shape = "Cylinder", Size = { 0.32, 0.06, 0.32 }, At = { -0.2, 0.22, -0.26 }, Color = "A9743C", Turn = { 90, 0, 0 } },
	},
	Soda = bottle(1.42, 0.66, "3A1012", "C0262C", "F4EFE4", "E8E4DA"),
	Water = bottle(1.42, 0.62, "B5DAE8", "2F6FB3", "F4F8FA", "2F6FB3"),
	Detergent = flask(1.22, 0.7, "5FB24A", "F3F6E8", "2F7D46", "E9B72E"),
	LaundrySoap = carton(1.1, 1.25, 0.6, "2B4FB0", "F4F6FA", "E9EEF8", "E2502E"),
	ToiletPaper = {
		{ Shape = "Cylinder", Size = { 0.72, 0.62, 0.72 }, At = { -0.37, 0.32, 0 }, Color = "F6F5F0" },
		{ Shape = "Cylinder", Size = { 0.72, 0.62, 0.72 }, At = { 0.37, 0.32, 0 }, Color = "F6F5F0" },
		{ Shape = "Cylinder", Size = { 0.72, 0.62, 0.72 }, At = { -0.37, 0.96, 0 }, Color = "F6F5F0" },
		{ Shape = "Cylinder", Size = { 0.72, 0.62, 0.72 }, At = { 0.37, 0.96, 0 }, Color = "F6F5F0" },
		block(0, 0.64, 0, 1.3, 0.5, 0.76, "EE8FB5"),
		block(0, 0.64, -0.38, 0.8, 0.28, 0.05, "FBF3F6"),
		cylinder(-0.37, 1.28, 0, 0.02, 0.26, "B9A88C"),
		cylinder(0.37, 1.28, 0, 0.02, 0.26, "B9A88C"),
	},
	Shampoo = flask(1.32, 0.64, "8E4FA6", "F2EAF6", "D9A441", "E9E4EE"),
	Milk = {
		block(0, 0.5, 0, 0.8, 1, 0.78, "F4F6F7"),
		{ Shape = "Wedge", Size = { 0.8, 0.28, 0.39 }, At = { 0, 1.14, -0.195 }, Color = "F4F6F7" },
		{ Shape = "Wedge", Size = { 0.8, 0.28, 0.39 }, At = { 0, 1.14, 0.195 }, Color = "E2E6E8", Turn = { 0, 180, 0 } },
		block(0, 1.32, 0, 0.8, 0.12, 0.08, "F4F6F7"),
		block(0, 0.3, 0, 0.82, 0.34, 0.8, "2F6FB3"),
		block(0, 0.68, -0.4, 0.5, 0.22, 0.04, "2F6FB3"),
	},
	Cheese = {
		{ Shape = "Wedge", Size = { 0.62, 0.62, 1.05 }, At = { 0, 0.33, 0 }, Color = "F0C24B", Turn = { 0, 90, 0 } },
		block(0.3, 0.33, -0.32, 0.34, 0.36, 0.04, "B3282D"),
		block(0, 0.03, 0, 1.14, 0.06, 0.7, "E9E4D4"),
		ball(-0.02, 0.34, -0.28, 0.16, "D9A52E"),
	},
	PetFood = sack(1.3, 1.32, 0.56, "A3552F", "F0D9A8", "3C2418"),
	Coffee = sack(0.9, 1.2, 0.46, "3A2114", "C9A36A", "8E1F1B"),
	-- Cartela com quatro pilhas.
	Batteries = {
		block(0, 0.5, 0, 0.8, 1, 0.05, "1E2A3C"),
		block(0, 0.86, -0.03, 0.72, 0.2, 0.04, "E2B32E"),
		cylinder(-0.24, 0.4, -0.1, 0.56, 0.14, "B9852C"),
		cylinder(-0.08, 0.4, -0.1, 0.56, 0.14, "B9852C"),
		cylinder(0.08, 0.4, -0.1, 0.56, 0.14, "B9852C"),
		cylinder(0.24, 0.4, -0.1, 0.56, 0.14, "B9852C"),
	},
	Candles = {
		cylinder(-0.2, 0.46, 0, 0.92, 0.32, "EFE6CF"),
		cylinder(0.2, 0.4, 0, 0.8, 0.32, "E6DABB"),
		cylinder(-0.2, 0.97, 0, 0.1, 0.05, "2A2420"),
		cylinder(0.2, 0.85, 0, 0.1, 0.05, "2A2420"),
		block(0, 0.34, 0, 0.8, 0.3, 0.38, "7A2E2A"),
	},
}

return table.freeze(ProductShapes)
