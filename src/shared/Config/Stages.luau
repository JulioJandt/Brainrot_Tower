--!strict
-- Fases do modo história. A chave da fase no perfil é "<world>-<stage>" (ex.: "1-1").
local WavesConfig = require("./Waves")

export type StageDef = { waves: { { WavesConfig.Group } }, healthMult: number, speedMult: number }
export type StagePlan = {
	waveCount: number,
	health: number,
	speed: number,
	bossId: string,
	worldBoss: boolean,
	specials: boolean,
}

local function p(
	waveCount: number,
	health: number,
	speed: number,
	bossId: string,
	worldBoss: boolean?,
	specials: boolean?
): StagePlan
	return {
		waveCount = waveCount,
		health = health,
		speed = speed,
		bossId = bossId,
		worldBoss = worldBoss == true,
		specials = specials == true,
	}
end

-- specials (fases 3-5): ondas com Fantasminha, Morcegão e Tartaruga Blindada (spec 016).
-- Por fase (1..5): ondas (>= Waves.MinWaves), multiplicador de vida e de velocidade, chefão.
-- A fase 5 de cada mundo traz o chefão do mundo. Dificuldade cresce em sequência.
local plan: { [string]: { StagePlan } } = {
	praia = {
		p(14, 0.6, 0.9, "BossPraia"),
		p(14, 0.8, 0.9, "BossPraia"),
		p(15, 1.0, 1.0, "BossPraia", false, true),
		p(16, 1.2, 1.0, "BossPraia", false, true),
		p(18, 1.4, 1.05, "BossPraiaMundo", true, true),
	},
	floresta = {
		p(15, 1.5, 1.05, "BossFloresta"),
		p(16, 1.7, 1.1, "BossFloresta"),
		p(17, 1.9, 1.1, "BossFloresta", false, true),
		p(18, 2.1, 1.15, "BossFloresta", false, true),
		p(19, 2.4, 1.2, "BossFlorestaMundo", true, true),
	},
	cidade = {
		p(18, 2.6, 1.2, "BossCidade"),
		p(19, 2.9, 1.25, "BossCidade"),
		p(20, 3.2, 1.3, "BossCidade", false, true),
		p(21, 3.6, 1.3, "BossCidade", false, true),
		p(22, 4.0, 1.35, "BossCidadeMundo", true, true),
	},
}

local Stages = {
	-- Usado por MatchRequest (formato da 003).
	Maps = {
		praia = { world = 1, stages = { 1, 2, 3, 4, 5 } },
		floresta = { world = 2, stages = { 1, 2, 3, 4, 5 } },
		cidade = { world = 3, stages = { 1, 2, 3, 4, 5 } },
	} :: { [string]: { world: number, stages: { number } } },
	-- Planos por mundo; as ondas são geradas por shared/Stages.generate.
	Plan = plan,
	-- Diamantes: primeira vitória por número da fase; vitória repetida.
	FirstClear = { 10, 15, 20, 30, 50 } :: { number },
	RepeatClear = 3,
}

return Stages
