--!strict
-- Caminho como lista de pontos {x,y,z}. Sem Vector3 para rodar no Lune.
export type Vec = { x: number, y: number, z: number }

local Path = {}

local function dist(a: Vec, b: Vec): number
	local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

Path.dist = dist

function Path.length(waypoints: { Vec }): number
	local total = 0
	for i = 2, #waypoints do
		total += dist(waypoints[i - 1], waypoints[i])
	end
	return total
end

-- Posição após andar `distance` pelo caminho; além do fim → último ponto.
function Path.positionAt(waypoints: { Vec }, distance: number): Vec
	local first = waypoints[1]
	if first == nil then
		error("caminho vazio")
	end
	if distance <= 0 then
		return { x = first.x, y = first.y, z = first.z }
	end
	local remaining = distance
	for i = 2, #waypoints do
		local a, b = waypoints[i - 1], waypoints[i]
		local seg = dist(a, b)
		if remaining <= seg and seg > 0 then
			local t = remaining / seg
			return { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t, z = a.z + (b.z - a.z) * t }
		end
		remaining -= seg
	end
	local last = waypoints[#waypoints]
	return { x = last.x, y = last.y, z = last.z }
end

return Path
