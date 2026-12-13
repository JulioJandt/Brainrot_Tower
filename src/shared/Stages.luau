--!strict
-- Consulta e geração de fases do modo história (puro).
local StagesConfig = require("./Config/Stages")
local EnemiesConfig = require("./Config/Enemies")
local WavesConfig = require("./Config/Waves")

export type StageDef = StagesConfig.StageDef

local Stages = {}

type GenConfig = { MinWaves: number, Enemies: { [string]: EnemiesConfig.EnemyDef } }

-- Gera as ondas de uma fase a partir do plano: composição cresce em quantidade e mistura;
-- a última onda = escoltas + chefão (e só ela).
function Stages.generate(plan: StagesConfig.StagePlan, cfg: GenConfig): { { WavesConfig.Group } }
	if plan.waveCount < cfg.MinWaves then
		error(`fase precisa de pelo menos {cfg.MinWaves} ondas`)
	end
	local boss = cfg.Enemies[plan.bossId]
	if boss == nil or boss.boss ~= true then
		error(`chefão inválido: {plan.bossId}`)
	end
	if (boss.worldBoss == true) ~= plan.worldBoss then
		error(`chefão {plan.bossId} não combina com worldBoss={tostring(plan.worldBoss)}`)
	end
	local waves: { { WavesConfig.Group } } = {}
	for w = 1, plan.waveCount - 1 do
		local groups: { WavesConfig.Group } = {
			{ enemy = "Grunt", count = 3 + w, interval = math.max(0.5, 1.4 - 0.05 * w), start = 0 },
		}
		if w >= 3 then
			table.insert(groups, {
				enemy = "Runner",
				count = 2 + w // 2,
				interval = math.max(0.5, 1.1 - 0.04 * w),
				start = 3,
			})
		end
		if w >= 7 then
			table.insert(groups, {
				enemy = "Tank",
				count = (w - 4) // 3,
				interval = math.max(1.5, 3.2 - 0.1 * w),
				start = 5,
			})
		end
		if plan.specials then
			-- especiais em rodízio: fantasminha (4,7,…), morcegão (5,8,…), tartaruga (6,9,…)
			if w >= 4 and w % 3 == 1 then
				table.insert(groups, { enemy = "Fantasminha", count = 2 + w // 3, interval = 1.2, start = 2 })
			elseif w >= 5 and w % 3 == 2 then
				table.insert(groups, { enemy = "Morcegao", count = 2 + w // 3, interval = 1, start = 2 })
			elseif w >= 6 and w % 3 == 0 then
				table.insert(
					groups,
					{ enemy = "TartarugaBlindada", count = 1 + w // 4, interval = 2.5, start = 3 }
				)
			end
		end
		waves[w] = groups
	end
	-- chefão: escoltas (crescem com a fase) primeiro, o chefão entra depois
	local extra = plan.waveCount - cfg.MinWaves
	waves[plan.waveCount] = {
		{ enemy = "Grunt", count = 6 + extra, interval = 1, start = 0 },
		{ enemy = "Runner", count = 4 + extra // 2, interval = 1, start = 2 },
		{ enemy = "Tank", count = 2 + extra // 3, interval = 3, start = 4 },
		{ enemy = plan.bossId, count = 1, interval = 1, start = 8 },
	}
	return waves
end

local function deepFreeze(t: any)
	for _, v in t do
		if type(v) == "table" then
			deepFreeze(v)
		end
	end
	table.freeze(t)
end

local cache: { [string]: { [number]: StageDef } } = {}

-- Devolve { waves, healthMult, speedMult } ou nil se mapa/fase não existirem.
function Stages.get(mapId: any, stage: any): StageDef?
	if type(mapId) ~= "string" or type(stage) ~= "number" then
		return nil
	end
	local list = StagesConfig.Plan[mapId]
	local p = if list then list[stage] else nil
	if p == nil then
		return nil
	end
	local byMap = cache[mapId]
	if byMap == nil then
		byMap = {}
		cache[mapId] = byMap
	end
	local def = (byMap :: any)[stage]
	if def == nil then
		def = {
			waves = Stages.generate(p, { MinWaves = WavesConfig.MinWaves, Enemies = EnemiesConfig }),
			healthMult = p.health,
			speedMult = p.speed,
		}
		deepFreeze(def)
		local store: any = byMap
		store[stage] = def
	end
	return def
end

return Stages
