--!strict
local Path = require("./Path")

export type Target = {
	health: number,
	distance: number,
	pos: Path.Vec,
	hidden: boolean?,
	flying: boolean?,
}
export type Shooter = {
	pos: Path.Vec,
	range: number,
	level: number?, -- nível da partida (para a detecção)
	detectLevel: number?, -- nível a partir do qual detecta escondidos (nil = nunca)
	hitsAir: boolean?, -- acerta voadores
}

local Targeting = {}

Targeting.Modes = { "primeiro", "ultimo", "forte", "perto" }

function Targeting.isMode(mode: any): boolean
	return mode == "primeiro" or mode == "ultimo" or mode == "forte" or mode == "perto"
end

-- A torre consegue mirar neste inimigo? Escondido pede detecção no nível; voador pede torre aérea/hitsAir.
function Targeting.canSee(tower: Shooter, enemy: Target, level: number?): boolean
	if enemy.hidden == true then
		local need = tower.detectLevel
		if need == nil or (level or tower.level or 1) < need then
			return false
		end
	end
	if enemy.flying == true and tower.hitsAir ~= true then
		return false
	end
	return true
end

-- Inimigos vivos, visíveis e no alcance, do mais prioritário ao menos pelo modo.
function Targeting.sorted<T>(tower: Shooter, enemies: { T & Target }, mode: string?): { T & Target }
	local list: { T & Target } = {}
	for _, e in enemies do
		if
			e.health > 0
			and Targeting.canSee(tower, e, tower.level)
			and Path.dist(tower.pos, e.pos) <= tower.range
		then
			table.insert(list, e)
		end
	end
	local m = if Targeting.isMode(mode) then mode else "primeiro"
	table.sort(list, function(a, b)
		if m == "ultimo" then
			return a.distance < b.distance
		elseif m == "forte" then
			if a.health ~= b.health then
				return a.health > b.health
			end
			return a.distance > b.distance
		elseif m == "perto" then
			local da, db = Path.dist(tower.pos, a.pos), Path.dist(tower.pos, b.pos)
			if da ~= db then
				return da < db
			end
			return a.distance > b.distance
		end
		return a.distance > b.distance
	end)
	return list
end

-- Alvo pelo modo (padrão "primeiro": o mais avançado) dentro do alcance; nenhum → nil.
function Targeting.pick<T>(tower: Shooter, enemies: { T & Target }, mode: string?): (T & Target)?
	return Targeting.sorted(tower, enemies, mode)[1]
end

return Targeting
