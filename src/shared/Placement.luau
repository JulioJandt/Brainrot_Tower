--!strict
-- Validação pura da colocação livre de torres (spec 011). Sem Vector3/game: roda no Lune.
local PlacementConfig = require("./Config/Placement")
local Path = require("./Path")

export type Platform = {
	center: { x: number, z: number },
	size: { x: number, z: number },
	topY: number,
}
export type MapInfo = {
	bounds: { minX: number, maxX: number, minZ: number, maxZ: number },
	groundY: number?, -- altura do chão (padrão 0)
	waypoints: { Path.Vec },
	platforms: { Platform },
}
export type Spot = { x: number, z: number }
export type TowerLike = { pos: { x: number, z: number } }

local Placement = {}

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local function distToSegment(px: number, pz: number, a: Path.Vec, b: Path.Vec): number
	local dx, dz = b.x - a.x, b.z - a.z
	local len2 = dx * dx + dz * dz
	local t = 0
	if len2 > 0 then
		t = math.clamp(((px - a.x) * dx + (pz - a.z) * dz) / len2, 0, 1)
	end
	local cx, cz = a.x + t * dx, a.z + t * dz
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

-- Menor distância (no plano XZ) do ponto ao caminho.
function Placement.distanceToPath(x: number, z: number, waypoints: { Path.Vec }): number
	if #waypoints == 1 then
		return math.sqrt((x - waypoints[1].x) ^ 2 + (z - waypoints[1].z) ^ 2)
	end
	local best = math.huge
	for i = 1, #waypoints - 1 do
		best = math.min(best, distToSegment(x, z, waypoints[i], waypoints[i + 1]))
	end
	return best
end

-- Plataforma (lugar alto) que contém o ponto, ou nil.
function Placement.platformAt(x: number, z: number, map: MapInfo): Platform?
	for _, p in map.platforms do
		if math.abs(x - p.center.x) <= p.size.x / 2 and math.abs(z - p.center.z) <= p.size.z / 2 then
			return p
		end
	end
	return nil
end

-- Altura final (calculada no servidor): topo da plataforma para aéreas, chão para terrestres.
function Placement.heightAt(x: number, z: number, kind: string, map: MapInfo): number
	if kind == "air" then
		local p = Placement.platformAt(x, z, map)
		if p then
			return p.topY
		end
	end
	return map.groundY or 0
end

-- Devolve (ok, motivo). kind = "ground" | "air"; towers = torres já colocadas (qualquer tabela de {pos}).
function Placement.validate(
	pos: Spot,
	kind: string,
	map: MapInfo,
	towers: { [any]: TowerLike },
	config: typeof(PlacementConfig)?
): (boolean, string?)
	local cfg = config or PlacementConfig
	local x, z = (pos :: any).x, (pos :: any).z
	if not finite(x) or not finite(z) then
		return false, "fora-do-mapa"
	end
	local b = map.bounds
	if x < b.minX or x > b.maxX or z < b.minZ or z > b.maxZ then
		return false, "fora-do-mapa"
	end
	if Placement.distanceToPath(x, z, map.waypoints) < cfg.PathClearance then
		return false, "no-caminho"
	end
	for _, t in towers do
		if math.sqrt((x - t.pos.x) ^ 2 + (z - t.pos.z) ^ 2) < cfg.TowerSpacing then
			return false, "muito-perto"
		end
	end
	local onHigh = Placement.platformAt(x, z, map) ~= nil
	if kind == "air" then
		if not onHigh then
			return false, "precisa-lugar-alto"
		end
	elseif onHigh then
		return false, "lugar-alto"
	end
	return true, nil
end

return Placement
