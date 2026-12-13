--!strict
-- Resolve quem um ataque acerta (puro, spec 012). Não altera nenhum estado.
local Config = require("./Config/Attacks")
local Path = require("./Path")
local Targeting = require("./Targeting")

export type Enemy = Targeting.Target
export type Tower = {
	pos: Path.Vec,
	range: number,
	damage: number,
	mode: string?,
	level: number?,
	detectLevel: number?,
	hitsAir: boolean?,
}
export type Hit<E> = { enemy: E, damage: number }

local Attacks = {}

local FALLBACK: Config.Level = { kind = "single", vfx = "jato_agua", anim = "lunge" }

-- Kit do brainrot no nível da partida (1..3). Desconhecido → ataque simples.
function Attacks.kit(towerId: string, level: number): Config.Level
	local kits = Config.Kits[towerId]
	if kits == nil then
		return FALLBACK
	end
	return kits[math.clamp(math.floor(level), 1, #kits)] or FALLBACK
end

local function dot3(a: Path.Vec, b: Path.Vec): number
	return a.x * b.x + a.y * b.y + a.z * b.z
end

local function sub(a: Path.Vec, b: Path.Vec): Path.Vec
	return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }
end

-- Distância de um ponto à semirreta que sai de `origin` na direção `dir`.
local function distToRay(p: Path.Vec, origin: Path.Vec, dir: Path.Vec): number
	local v = sub(p, origin)
	local len2 = dot3(dir, dir)
	if len2 <= 0 then
		return Path.dist(p, origin)
	end
	local t = math.max(0, dot3(v, dir) / len2)
	local closest = { x = origin.x + dir.x * t, y = origin.y + dir.y * t, z = origin.z + dir.z * t }
	return Path.dist(p, closest)
end

-- Inimigos vivos, visíveis e no alcance, na ordem do modo de alvo da torre.
local function inRange<E>(tower: Tower, enemies: { E & Enemy }): { E & Enemy }
	return Targeting.sorted(tower, enemies, tower.mode)
end

-- Devolve os acertos {enemy, damage}. Sem alvo no alcance → lista vazia.
function Attacks.resolve<E>(tower: Tower, all: { E & Enemy }, kit: Config.Level): { Hit<E & Enemy> }
	local target = Targeting.pick(tower, all, tower.mode)
	if target == nil then
		return {}
	end
	-- escondidos e voadores que a torre não alcança não entram em nenhum tipo de ataque
	local enemies: { E & Enemy } = {}
	for _, e in all do
		if Targeting.canSee(tower, e, tower.level) then
			table.insert(enemies, e)
		end
	end
	local damage = tower.damage * (kit.mult or 1) * (kit.hits or 1) * (kit.pulses or 1)
	local picked: { E & Enemy } = {}
	local kind = kit.kind

	if kind == "multi" then
		local list = inRange(tower, enemies)
		for i = 1, math.min(kit.targets or 1, #list) do
			table.insert(picked, list[i])
		end
	elseif kind == "splash" then
		local radius = kit.radius or 0
		for _, e in enemies do
			if e == target or (e.health > 0 and Path.dist(target.pos, e.pos) <= radius) then
				table.insert(picked, e)
			end
		end
	elseif kind == "chain" then
		local used: { [any]: boolean } = { [target] = true }
		local last = target
		picked = { target }
		while #picked < (kit.targets or 1) do
			local best: (E & Enemy)? = nil
			local bestDist = Config.ChainRange
			for _, e in enemies do
				if e.health > 0 and not used[e] then
					local d = Path.dist(last.pos, e.pos)
					if d <= bestDist then
						best, bestDist = e, d
					end
				end
			end
			if best == nil then
				break
			end
			used[best] = true
			table.insert(picked, best)
			last = best
		end
	elseif kind == "line" then
		local dir = sub(target.pos, tower.pos)
		local half = (kit.width or 0) / 2
		for _, e in inRange(tower, enemies) do
			if e == target or distToRay(e.pos, tower.pos, dir) <= half then
				table.insert(picked, e)
			end
		end
	elseif kind == "aura" then
		local radius = kit.radius or tower.range
		for _, e in inRange(tower, enemies) do
			if Path.dist(tower.pos, e.pos) <= radius then
				table.insert(picked, e)
			end
		end
	elseif kind == "all" then
		picked = inRange(tower, enemies)
	end
	if #picked == 0 and kind ~= "aura" then
		picked = { target } -- "single" e tipos desconhecidos
	end

	local hits: { Hit<E & Enemy> } = {}
	for _, e in picked do
		table.insert(hits, { enemy = e, damage = damage })
	end
	return hits
end

return Attacks
