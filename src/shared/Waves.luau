--!strict
-- Monta a lista de spawns de uma onda a partir do Config.
local WavesConfig = require("./Config/Waves")

export type Spawn = { enemy: string, time: number }

local Waves = {}

function Waves.count(list: { { WavesConfig.Group } }?): number
	return #(list or WavesConfig.List)
end

-- Devolve spawns ordenados por tempo (segundos desde o início da onda). n inválido → erro.
function Waves.build(n: number, list: { { WavesConfig.Group } }?): { Spawn }
	local groups = (list or WavesConfig.List)[n]
	if type(n) ~= "number" or n % 1 ~= 0 or groups == nil then
		error(`onda inválida: {tostring(n)}`)
	end
	local spawns: { Spawn } = {}
	for _, g in groups do
		for i = 0, g.count - 1 do
			table.insert(spawns, { enemy = g.enemy, time = g.start + i * g.interval })
		end
	end
	table.sort(spawns, function(a, b)
		return a.time < b.time
	end)
	return spawns
end

return Waves
