--!strict
--[[
	As cenas do susto de tela inteira (ver JumpscareController). Cada criatura tem a sua, e mais algumas
	dos tipos comuns a todas (KINDS); elas se revezam, e nenhuma volta antes de as outras passarem.

	Uma cena é uma função do tempo, em segundos: onde está o rosto e como está a cada instante.
]]
local JumpscareActs = {}

export type Shot = {
	At: Vector3, -- do rosto, em relação à câmera: X para o lado, Y para cima, Z é a distância
	Roll: number?,
	Open: number?, -- abertura da boca; 1 é a normal
	Shake: number?,
	Arms: number?, -- quanto os braços se erguem, em radianos
	IsBlank: boolean?, -- sem olhos nem boca
	IsCut: boolean?, -- tela preta neste instante
	IsOverlay: boolean?, -- por cima do jogo, sem fundo preto
	IsSilent: boolean?, -- o grito ainda não começou
}
-- Again: quando o golpe (som de impacto) se repete.
export type Scene = { Seconds: number, Again: number?, Play: (time: number) -> Shot }

local random = Random.new()
local CUT: Shot = { At = Vector3.new(0, 0, 9), IsCut = true, IsSilent = true }

-- De a até b enquanto time vai de from a to, com arranque brusco.
local function rush(time: number, from: number, to: number, a: number, b: number): number
	local progress = math.clamp((time - from) / (to - from), 0, 1)
	return a + (b - a) * progress * progress
end

local Sounds: { [string]: { string } } = {
	Stocker = { "ScreamStocker", "ScreamPain" },
	Watcher = { "ScreamWatcher" },
	Manager = { "ScreamManager", "ScareClang" },
	Crawler = { "SpiderBite", "ScreamCrawler", "SpiderRush" },
	Employee = { "Jumpscare", "ScreamPain" },
	Cargo = { "ScreamCargo", "WetHiss", "ScareClang" },
	Queue = { "ScreamQueue", "ScreamPain", "Jumpscare" },
	Impostor = { "HunterScream", "ScreamPain" },
}
JumpscareActs.Sounds = Sounds

-- Quão perto o rosto chega. A aranha precisa de espaço para as presas e as patas.
local NEAR = { Crawler = 2.2, Queue = 1.9, Cargo = 1.6 } :: { [string]: number }

-- O fim de quase todas: colado, gritando.
local function slam(time: number, at: number, near: number): Shot
	return {
		At = Vector3.new(0, 0.1, rush(time, at, at + 0.07, near + 1.1, near)),
		Roll = math.sin(time * 39) * 0.14,
		Open = 1.5,
		Shake = 1.4,
		Arms = 1.5,
	}
end

-- Os tipos. Cada um recebe a distância final e o lado (-1 ou 1), sorteado na hora.
local KINDS: { [string]: (near: number, side: number) -> Scene } = {
	-- A luz falha três vezes, e a cada uma ele está mais perto, de corpo inteiro.
	Charge = function(near, side)
		local steps = { { 0, 12, 1.4 }, { 0.17, 7.5, -0.9 }, { 0.34, 4.2, 0.4 } }
		return {
			Seconds = 1.15,
			Play = function(time)
				if time >= 0.51 then
					return slam(time, 0.51, near)
				end
				local step = steps[math.min(3, math.floor(time / 0.17) + 1)]
				if time - step[1] > 0.12 then
					return CUT
				end
				return { At = Vector3.new(step[3] * side, 0, step[2]), Shake = 0.4, Arms = 1.2, IsSilent = true }
			end,
		}
	end,
	-- Espia pelo canto da tela, com o jogo ainda à vista, e então avança.
	Peek = function(near, side)
		return {
			Seconds = 1.05,
			Play = function(time)
				if time >= 0.34 then
					return slam(time, 0.34, near)
				end
				local x = rush(time, 0, 0.09, near * 1.9, near * 0.92) * side
				return { At = Vector3.new(x, -0.05, near + 0.5), Roll = -0.3 * side, Shake = 0.05, IsOverlay = true, IsSilent = true }
			end,
		}
	end,
	-- Cai de cima, de ponta-cabeça, diante do jogo. Balança uma vez e se vira.
	Drop = function(near, side)
		return {
			Seconds = 1.05,
			Play = function(time)
				if time >= 0.3 then
					local shot = slam(time, 0.3, near)
					shot.Roll = rush(time, 0.3, 0.38, math.pi * side, 0) + math.sin(time * 39) * 0.12
					return shot
				end
				local y = rush(time, 0, 0.09, 2.6, 0.1)
				return { At = Vector3.new(math.sin(time * 14) * 0.18, y, near + 0.7), Roll = math.pi * side, Shake = 0.1, IsOverlay = true, IsSilent = time < 0.09 }
			end,
		}
	end,
	-- Um golpe, e ele recua para o escuro. Quando parece ter acabado, vem outro.
	Twice = function(near, side)
		return {
			Seconds = 1.25,
			Again = 0.62,
			Play = function(time)
				if time < 0.24 then
					return slam(time, 0, near + 0.15)
				elseif time < 0.3 or (time > 0.56 and time < 0.62) then
					return CUT
				elseif time <= 0.56 then
					return { At = Vector3.new(0.9 * side, -0.2, 6), Roll = 0.25 * side, Open = 0.8, Shake = 0.1 }
				end
				return slam(time, 0.62, near - 0.1)
			end,
		}
	end,
	-- Passa na frente do rosto, de um lado ao outro, e volta de frente.
	Sweep = function(near, side)
		return {
			Seconds = 1.05,
			Play = function(time)
				if time >= 0.3 then
					return slam(time, 0.3, near)
				elseif time > 0.22 then
					return { At = Vector3.new(0, 0, 40), IsOverlay = true, IsSilent = true }
				end
				local x = (near * 2 - time / 0.22 * near * 4) * side
				return { At = Vector3.new(x, 0, near), Roll = 0.2 * side, Open = 1.2, Shake = 0.4, IsOverlay = true, IsSilent = true }
			end,
		}
	end,
}

-- A cena própria de cada uma. O cliente falso não tem: usa só os tipos comuns.
local OWN: { [string]: Scene } = {
	-- Dois cortes secos, e o rosto inteiro.
	Stocker = {
		Seconds = 0.75,
		Play = function(time)
			if time < 0.1 then
				return { At = Vector3.new(0.3, 0, 2.4), Roll = 0.25, Open = 0.9, Shake = 0.6, Arms = 1 }
			elseif time < 0.16 then
				return { At = Vector3.new(0, 0, 9), IsCut = true }
			end
			return { At = Vector3.new(0, 0.15, rush(time, 0.16, 0.24, 2.2, 1.5)), Open = 1.35, Shake = 1.3, Arms = 1.5 }
		end,
	},
	-- Um rosto liso, colado, e a boca se rasga quase no mesmo instante.
	Watcher = {
		Seconds = 0.8,
		Play = function(time)
			if time < 0.12 then
				return { At = Vector3.new(0, 0.1, 2), Roll = 0.1, Shake = 0.2, IsBlank = true }
			end
			local open = rush(time, 0.12, 0.2, 0.3, 1.5)
			return { At = Vector3.new(0, 0.25, rush(time, 0.12, 0.2, 2, 1.5)), Roll = 0.22, Open = open, Shake = 1.1, Arms = 1.2 }
		end,
	},
	-- Um instante parado, com o pescoço quebrado de lado. Some, e volta colado, sacudindo a cabeça.
	Manager = {
		Seconds = 1,
		Play = function(time)
			if time < 0.13 then
				return { At = Vector3.new(0.35, -0.15, 2.7), Roll = 1.35, Open = 0.8, Shake = 0.15 }
			elseif time < 0.18 then
				return { At = Vector3.new(0, 0, 9), IsCut = true }
			end
			local near = rush(time, 0.18, 0.26, 2.2, 1.45)
			local rise = rush(time, 0.18, 0.26, -1.4, 0.12)
			return { At = Vector3.new(0, rise, near), Roll = math.sin(time * 41) * 0.28, Open = 1.75, Shake = 1.7, Arms = 1.6 }
		end,
	},
	-- Pendurada, de ponta-cabeça. Desvira de uma vez e as patas se fecham em volta de quem vê.
	Crawler = {
		Seconds = 1.05,
		Play = function(time)
			if time < 0.14 then
				return { At = Vector3.new(0, 0.15, 3), Roll = math.pi, Shake = 0.3, Arms = 0 }
			end
			-- Mais longe que os outros: as presas e as patas ficam à frente do rosto.
			local near = rush(time, 0.14, 0.24, 3, 2.2)
			-- Morde duas vezes.
			local bite = if time > 0.45 then math.max(0, math.sin((time - 0.45) * 21)) * 0.35 else 0
			return {
				At = Vector3.new(0, 0.05, near - bite),
				Roll = rush(time, 0.14, 0.24, math.pi, 0) + math.sin(time * 37) * 0.12,
				Shake = 1.3,
				Arms = rush(time, 0.16, 0.4, 0, 1),
			}
		end,
	},
	-- Sorri, e morde.
	Employee = {
		Seconds = 0.7,
		Play = function(time)
			local bite = 0.75 + math.abs(math.sin(time * 18)) * 0.95
			return { At = Vector3.new(0, 0.1, 1.9 - time * 0.5), Open = bite, Shake = 1, Arms = 1.4 }
		end,
	},
	-- Salta, rebolando.
	Cargo = {
		Seconds = 0.8,
		Play = function(time)
			local near = rush(time, 0, 0.12, 3, 1.5)
			return { At = Vector3.new(math.sin(time * 30) * 0.12, 0, near), Open = 1.2, Shake = 1, Arms = 1.6 }
		end,
	},
	-- Todas as cabeças de uma vez.
	Queue = {
		Seconds = 0.85,
		Play = function(time)
			return { At = Vector3.new(0, 0, rush(time, 0, 0.12, 3.2, 1.9)), Roll = math.sin(time * 23) * 0.22, Open = 1.4, Shake = 1.2, Arms = 1.5 }
		end,
	},
}

-- Os tipos que combinam com cada uma. "Own" é a cena própria.
local SETS: { [string]: { string } } = {
	Stocker = { "Own", "Twice", "Peek" }, -- atrás de portas
	Watcher = { "Own", "Peek", "Sweep" }, -- quem espreita
	Manager = { "Own", "Charge", "Twice" },
	Crawler = { "Own", "Drop", "Charge" }, -- vem de cima ou correndo
	Employee = { "Own", "Charge", "Sweep" },
	Impostor = { "Charge", "Peek", "Twice" },
	Cargo = { "Own", "Drop", "Sweep" },
	Queue = { "Own", "Charge", "Twice" },
}

local bags: { [string]: { string } } = {}
local last: { [string]: string } = {}

-- A próxima cena da criatura: todas passam uma vez, em ordem sorteada, antes de repetir.
function JumpscareActs.next(creature: string): Scene
	local bag = bags[creature]
	if not bag or #bag == 0 then
		bag = table.clone(SETS[creature])
		random:Shuffle(bag)
		-- A primeira da nova rodada não pode ser a última da anterior.
		if #bag > 1 and bag[#bag] == last[creature] then
			bag[1], bag[#bag] = bag[#bag], bag[1]
		end
		bags[creature] = bag
	end
	local kind = table.remove(bag) :: string
	last[creature] = kind
	if kind == "Own" then
		return OWN[creature]
	end
	return KINDS[kind](NEAR[creature] or 1.45, if random:NextNumber() < 0.5 then -1 else 1)
end

return JumpscareActs
