--!strict
-- Kit de ataques dos brainrots (spec 012): 3 níveis por brainrot (nível da partida 1..3).
-- kind: single | multi | splash | chain | line | aura | all
--   targets = nº de alvos (multi/chain) · radius = raio em studs (splash/aura) · width = largura (line)
--   hits = acertos por inimigo · pulses = pulsos (multiplica o dano) · mult = multiplicador do dano base
--   slow {factor, dur} (factor = fração da velocidade) · stun {dur} · dot {dps, dur}
--   vfx = nome do efeito visual (cliente) · anim = movimento da torre: lunge | spin | hop · fly = sobrevoo
export type Slow = { factor: number, dur: number }
export type Stun = { dur: number }
export type Dot = { dps: number, dur: number }
export type Level = {
	kind: string,
	vfx: string,
	anim: string,
	mult: number?,
	targets: number?,
	radius: number?,
	width: number?,
	hits: number?,
	pulses: number?,
	fly: boolean?,
	slow: Slow?,
	stun: Stun?,
	dot: Dot?,
}

local Kits: { [string]: { Level } } = {
	Tralelito = {
		{ kind = "single", vfx = "jato_agua", anim = "lunge" },
		{ kind = "multi", vfx = "bolhas", anim = "lunge", targets = 2, mult = 0.8 },
		{ kind = "line", vfx = "tsunami", anim = "hop", width = 6, mult = 0.9 },
	},
	Pipoquini = {
		{ kind = "single", vfx = "pipoca", anim = "hop" },
		{ kind = "splash", vfx = "pipoca_explosiva", anim = "hop", radius = 4, mult = 0.8 },
		{ kind = "splash", vfx = "chuva_pipoca", anim = "spin", radius = 8, mult = 0.9 },
	},
	Sapatino = {
		{ kind = "single", vfx = "chute", anim = "lunge" },
		{ kind = "single", vfx = "chute_duplo", anim = "lunge", hits = 2, mult = 0.8 },
		{
			kind = "aura",
			vfx = "pisao",
			anim = "hop",
			radius = 14,
			mult = 1.1,
			slow = { factor = 0.5, dur = 2.5 },
		},
	},
	Bananeli = {
		{ kind = "single", vfx = "banana", anim = "lunge" },
		{ kind = "single", vfx = "bumerangue", anim = "spin", hits = 2, mult = 0.9 },
		{
			kind = "splash",
			vfx = "casca",
			anim = "hop",
			radius = 5,
			mult = 1.0,
			stun = { dur = 1 },
		},
	},
	Gelatino = {
		{ kind = "single", vfx = "gelatina", anim = "lunge" },
		{ kind = "chain", vfx = "gelatina_quica", anim = "hop", targets = 2, mult = 0.8 },
		{
			kind = "splash",
			vfx = "poca_gelatina",
			anim = "hop",
			radius = 6,
			mult = 0.9,
			slow = { factor = 0.4, dur = 3 },
		},
	},
	Jacarelli = {
		{ kind = "single", vfx = "mordida", anim = "lunge" },
		{ kind = "splash", vfx = "rabada", anim = "spin", radius = 4, mult = 0.8 },
		{
			kind = "splash",
			vfx = "bombardeiro",
			anim = "hop",
			radius = 7,
			pulses = 5,
			mult = 0.5,
			fly = true,
		},
	},
	Tamboreli = {
		{ kind = "line", vfx = "batida", anim = "hop", width = 3, mult = 0.8 },
		{ kind = "line", vfx = "onda_forte", anim = "hop", width = 5, mult = 0.8 },
		{ kind = "aura", vfx = "terremoto", anim = "hop", radius = 16, pulses = 3, mult = 0.6 },
	},
	Cafezini = {
		{ kind = "single", vfx = "grao", anim = "lunge" },
		{ kind = "line", vfx = "jato_quente", anim = "lunge", width = 4, mult = 0.7 },
		{ kind = "multi", vfx = "rajada", anim = "lunge", targets = 3, hits = 3, mult = 0.8 },
	},
	Pinguelli = {
		{ kind = "single", vfx = "bola_neve", anim = "lunge" },
		{
			kind = "splash",
			vfx = "estilhaco",
			anim = "lunge",
			radius = 3,
			mult = 0.8,
			slow = { factor = 0.6, dur = 2 },
		},
		{
			kind = "splash",
			vfx = "congelar",
			anim = "spin",
			radius = 6,
			mult = 0.9,
			stun = { dur = 1.5 },
		},
	},
	Sorvetoni = {
		{ kind = "single", vfx = "bola_sorvete", anim = "lunge" },
		{ kind = "splash", vfx = "tres_bolas", anim = "lunge", radius = 5, hits = 3, mult = 0.4 },
		{
			kind = "splash",
			vfx = "avalanche",
			anim = "hop",
			radius = 10,
			mult = 1.0,
			slow = { factor = 0.5, dur = 3 },
		},
	},
	Chantilina = {
		{ kind = "single", vfx = "giro", anim = "spin" },
		{ kind = "multi", vfx = "giro_duplo", anim = "spin", targets = 2, mult = 0.8 },
		{ kind = "aura", vfx = "tornado", anim = "spin", radius = 12, pulses = 2, mult = 0.8 },
	},
	Dragonelli = {
		{ kind = "single", vfx = "pizza_fogo", anim = "lunge" },
		{ kind = "splash", vfx = "pizza_flamejante", anim = "lunge", radius = 5, mult = 0.6 },
		{
			kind = "line",
			vfx = "bafo_fogo",
			anim = "lunge",
			width = 8,
			mult = 1.0,
			dot = { dps = 20, dur = 3 },
		},
	},
	Tigrelli = {
		{ kind = "single", vfx = "patada", anim = "lunge" },
		{ kind = "single", vfx = "patada_dupla", anim = "lunge", hits = 2, mult = 0.8 },
		{ kind = "chain", vfx = "bote_lasanha", anim = "hop", targets = 3, mult = 1.0 },
	},
	Arcobaleno = {
		{ kind = "single", vfx = "raio", anim = "lunge" },
		{ kind = "multi", vfx = "prisma", anim = "spin", targets = 3, mult = 0.8 },
		{ kind = "all", vfx = "supernova", anim = "spin", mult = 0.8 },
	},
}

-- Índice numérico de cada vfx (vai na rede no lugar do nome) e acesso nome → nível do kit.
local VfxList: { string } = {}
local VfxIndex: { [string]: number } = {}
local ByVfx: { [string]: Level } = {}
local order: { string } = {}
for id in Kits do
	table.insert(order, id)
end
table.sort(order)
for _, id in order do
	for _, level in Kits[id] do
		if VfxIndex[level.vfx] == nil then
			table.insert(VfxList, level.vfx)
			VfxIndex[level.vfx] = #VfxList
			ByVfx[level.vfx] = level
		end
	end
end

return {
	Kits = Kits,
	VfxList = VfxList,
	VfxIndex = VfxIndex,
	ByVfx = ByVfx,
	ChainRange = 8, -- salto máximo entre alvos da corrente
	BossCCResist = 0.5, -- chefões recebem só essa fração da duração de lentidão/atordoamento
	MaxNetHits = 8, -- posições de acerto enviadas por ataque na rede
	MaxLiveParts = 60, -- Parts de efeito vivas ao mesmo tempo no cliente
	LowPriorityCut = 0.7, -- acima dessa fração de MaxLiveParts, só ataques de nível 3 criam partes
	MaxThreadsPerAttack = 24, -- threads agendadas (later) por ataque
	-- sobrevoo do bombardeiro (s): ida até o 1º alvo, passagem sobre os alvos, volta; altura em studs
	Flight = { out = 0.9, pass = 1.3, back = 0.8, height = 10, bombFall = 0.4 },
}
