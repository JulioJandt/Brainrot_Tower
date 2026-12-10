--!strict
-- Fases do modo história. A chave da fase no perfil é "<world>-<stage>" (ex.: "1-1").
local WavesConfig = require("./Waves")

export type StageDef = { waves: { { WavesConfig.Group } }, healthMult: number, speedMult: number }
export type StagePlan =
	{ waveCount: number, health: number, speed: number, bossId: string, worldBoss: boolean }

local function p(
	waveCount: number,
	health: number,
	speed: number,
	bossId: string,
	worldBoss: boolean?
): StagePlan
	return {
		waveCount = waveCount,
		health = health,
		speed = speed,
		bossId = bossId,
		worldBoss = worldBoss == true,
	}
end

-- Por fase (1..5): ondas (>= Waves.MinWaves), multiplicador de vida e de velocidade, chefão.
-- A fase 5 de cada mundo traz o chefão do mundo. Dificuldade cresce em sequência.
local plan: { [string]: { StagePlan } } = {
	praia = {
		p(14, 0.6, 0.9, "BossPraia"),
		p(14, 0.8, 0.9, "BossPraia"),
		p(15, 1.0, 1.0, "BossPraia"),
		p(16, 1.2, 1.0, "BossPraia"),
		p(18, 1.4, 1.05, "BossPraiaMundo", true),
	},
	floresta = {
		p(15, 1.5, 1.05, "BossFloresta"),
		p(16, 1.7, 1.1, "BossFloresta"),
		p(17, 1.9, 1.1, "BossFloresta"),
		p(18, 2.1, 1.15, "BossFloresta"),
		p(19, 2.4, 1.2, "BossFlorestaMundo", true),
	},
	cidade = {
		p(18, 2.6, 1.2, "BossCidade"),
		p(19, 2.9, 1.25, "BossCidade"),
		p(20, 3.2, 1.3, "BossCidade"),
		p(21, 3.6, 1.3, "BossCidade"),
		p(22, 4.0, 1.35, "BossCidadeMundo", true),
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
