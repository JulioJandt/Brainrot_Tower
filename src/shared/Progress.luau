--!strict
-- Progresso do modo história no perfil (puro). Chave "<world>-<fase>"; estrelas em profile.stars.
local MapsConfig = require("./Config/Maps")
local MatchRequest = require("./MatchRequest")
local StagesConfig = require("./Config/Stages")

local Progress = {}

local function keyOf(mapId: string, stage: number): string?
	local map = StagesConfig.Maps[mapId]
	if map == nil or table.find(map.stages, stage) == nil then
		return nil
	end
	return MatchRequest.stageKey(map.world, stage)
end

function Progress.isUnlocked(profile: any, mapId: string, stage: number): boolean
	local key = keyOf(mapId, stage)
	return key ~= nil and type(profile.stages) == "table" and profile.stages[key] == true
end

function Progress.stars(profile: any, mapId: string, stage: number): number
	local key = keyOf(mapId, stage)
	if key == nil or type(profile.stars) ~= "table" then
		return 0
	end
	local n = profile.stars[key]
	return if type(n) == "number" then n else 0
end

-- Registra a vitória: libera a próxima fase, guarda o máximo de estrelas. Devolve os diamantes
-- a conceder (não altera profile.diamonds). Fase inválida → 0.
function Progress.complete(profile: any, mapId: string, stage: number, stars: number): number
	local key = keyOf(mapId, stage)
	if key == nil then
		return 0
	end
	stars = math.clamp(math.floor(stars), 1, 3)
	if type(profile.stages) ~= "table" then
		profile.stages = {}
	end
	if type(profile.stars) ~= "table" then
		profile.stars = {}
	end
	local first = Progress.stars(profile, mapId, stage) == 0
	profile.stages[key] = true
	profile.stars[key] = math.max(Progress.stars(profile, mapId, stage), stars)

	local map = StagesConfig.Maps[mapId]
	if stage < #map.stages then
		profile.stages[MatchRequest.stageKey(map.world, stage + 1)] = true
	else
		local index = table.find(MapsConfig.Order, mapId)
		local nextId = if index then MapsConfig.Order[index + 1] else nil
		local nextMap = if nextId then StagesConfig.Maps[nextId] else nil
		if nextMap then
			profile.stages[MatchRequest.stageKey(nextMap.world, nextMap.stages[1])] = true
		end
	end
	return if first
		then StagesConfig.FirstClear[stage] or StagesConfig.RepeatClear
		else StagesConfig.RepeatClear
end

return Progress
