--!strict
-- Consulta de fases do modo história (puro).
local StagesConfig = require("./Config/Stages")

export type StageDef = StagesConfig.StageDef

local Stages = {}

-- Devolve { waves, healthMult, speedMult } ou nil se mapa/fase não existirem.
function Stages.get(mapId: any, stage: any): StageDef?
	if type(mapId) ~= "string" or type(stage) ~= "number" then
		return nil
	end
	local list = StagesConfig.Defs[mapId]
	return if list then list[stage] else nil
end

return Stages
