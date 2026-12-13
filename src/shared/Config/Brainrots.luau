--!strict
-- Brainrots-paródia (constituição §5): estilo brainrot, mas nomes e visuais próprios.
-- cooldown em segundos entre ataques; range em studs; cost = moedas na partida; order = ordem na coleção.
export type Color = { r: number, g: number, b: number }
export type BrainrotDef = {
	id: string,
	name: string,
	rarity: string,
	cost: number,
	damage: number,
	range: number,
	cooldown: number,
	color: Color,
	order: number,
	placement: string, -- "ground" ou "air" (aéreos só em lugares altos, spec 011)
	detectLevel: number?, -- nível da partida em que passa a detectar escondidos (nil = nunca) (spec 016)
	hitsAir: boolean?, -- acerta voadores mesmo sendo terrestre
}

local function def(
	order: number,
	id: string,
	name: string,
	rarity: string,
	cost: number,
	damage: number,
	range: number,
	cooldown: number,
	r: number,
	g: number,
	b: number,
	placement: string?
): BrainrotDef
	return {
		id = id,
		name = name,
		rarity = rarity,
		cost = cost,
		damage = damage,
		range = range,
		cooldown = cooldown,
		color = { r = r, g = g, b = b },
		order = order,
		placement = placement or "ground",
	}
end

local list: { BrainrotDef } = {
	-- Comuns
	def(1, "Tralelito", "Tralelito Tralali", "Comum", 50, 10, 18, 1, 80, 140, 255),
	def(2, "Pipoquini", "Gansini Bombini", "Comum", 60, 12, 16, 1, 255, 230, 120, "air"),
	def(3, "Sapatino", "Patapino Brr Brr", "Comum", 70, 9, 20, 0.8, 200, 130, 90),
	def(4, "Bananeli", "Bananeli Bonitão", "Comum", 80, 14, 17, 1.1, 250, 220, 60),
	def(5, "Gelatino", "Ambalino Boneco", "Comum", 90, 7, 15, 0.45, 255, 120, 180),
	-- Raros
	def(6, "Jacarelli", "Jacarelli Bumbum", "Raro", 130, 30, 21, 1.4, 60, 170, 90),
	def(7, "Tamboreli", "Tamboreli Tum Tum", "Raro", 150, 22, 19, 0.9, 190, 80, 60),
	def(8, "Cafezini", "Cafezini Pinguelo", "Raro", 170, 12, 15, 0.25, 130, 90, 60, "air"),
	def(9, "Pinguelli", "Frigolino Camelo", "Raro", 190, 40, 24, 1.8, 120, 200, 240),
	-- Épicos
	def(10, "Sorvetoni", "Burbalino Lulilo", "Épico", 300, 60, 23, 1.2, 255, 170, 210),
	def(11, "Chantilina", "Chantilina Rodopia", "Épico", 340, 28, 18, 0.35, 235, 235, 255, "air"),
	-- Lendários
	def(12, "Dragonelli", "Vaquina Saturnina", "Lendário", 900, 380, 30, 1.2, 255, 120, 40, "air"),
	def(13, "Tigrelli", "Tigrolino Frutone", "Lendário", 650, 70, 22, 0.5, 255, 190, 40),
	-- Secreto
	def(14, "Arcobaleno", "Girafina Celestina", "Secreto", 1000, 300, 30, 1, 255, 100, 255, "air"),
}

-- Detecção de inimigos escondidos (nível da partida) e terrestres que acertam voadores (spec 016).
local DETECT: { [string]: number } =
	{ Cafezini = 1, Arcobaleno = 1, Dragonelli = 2, Tralelito = 3, Sapatino = 3 }
local HITS_AIR: { [string]: boolean } = { Pinguelli = true, Tamboreli = true }

local Brainrots: { [string]: BrainrotDef } = {}
for _, d in list do
	d.detectLevel = DETECT[d.id]
	d.hitsAir = HITS_AIR[d.id]
	Brainrots[d.id] = d
end

return Brainrots
