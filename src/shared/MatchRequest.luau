--!strict
-- Valida um pedido de partida (mapa + fase) contra o perfil do líder (puro).
export type Config = { Maps: { [string]: { world: number, stages: { number } } } }

local MatchRequest = {}

function MatchRequest.stageKey(world: number, stage: number): string
	return `{world}-{stage}`
end

-- Devolve (ok, motivo?).
function MatchRequest.validate(data: any, profile: any, config: Config): (boolean, string?)
	if type(data) ~= "table" then
		return false, "dados-invalidos"
	end
	local mapId, stage = data.mapId, data.stage
	if type(mapId) ~= "string" or type(stage) ~= "number" then
		return false, "dados-invalidos"
	end
	local map = config.Maps[mapId]
	if map == nil then
		return false, "mapa-inexistente"
	end
	if table.find(map.stages, stage) == nil then
		return false, "fase-inexistente"
	end
	if type(profile) ~= "table" or type(profile.stages) ~= "table" then
		return false, "perfil-invalido"
	end
	if profile.stages[MatchRequest.stageKey(map.world, stage)] ~= true then
		return false, "fase-bloqueada"
	end
	return true, nil
end

return MatchRequest
