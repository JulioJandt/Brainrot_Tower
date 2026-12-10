--!strict
local Path = require("./Path")

export type Target = { health: number, distance: number, pos: Path.Vec }
export type Shooter = { pos: Path.Vec, range: number }

local Targeting = {}

-- Inimigo vivo mais avançado (maior `distance` percorrida) dentro do alcance; nenhum → nil.
function Targeting.pick<T>(tower: Shooter, enemies: { T & Target }): (T & Target)?
	local best: (T & Target)? = nil
	for _, e in enemies do
		if e.health > 0 and Path.dist(tower.pos, e.pos) <= tower.range then
			if best == nil or e.distance > best.distance then
				best = e
			end
		end
	end
	return best
end

return Targeting
