--!strict
-- Fases do modo história. A chave da fase no perfil é "<world>-<stage>" (ex.: "1-1").
local WavesConfig = require("./Waves")

export type StageDef = { waves: { { WavesConfig.Group } }, healthMult: number, speedMult: number }

-- Por fase (1..5): quantas ondas, multiplicador de vida e de velocidade. Dificuldade cresce em sequência.
local plan = {
	praia = {
		{ waveCount = 3, health = 0.6, speed = 0.9 },
		{ waveCount = 4, health = 0.8, speed = 0.9 },
		{ waveCount = 5, health = 1.0, speed = 1.0 },
		{ waveCount = 7, health = 1.2, speed = 1.0 },
		{ waveCount = 10, health = 1.4, speed = 1.05 },
	},
	floresta = {
		{ waveCount = 5, health = 1.5, speed = 1.05 },
		{ waveCount = 6, health = 1.7, speed = 1.1 },
		{ waveCount = 7, health = 1.9, speed = 1.1 },
		{ waveCount = 8, health = 2.1, speed = 1.15 },
		{ waveCount = 10, health = 2.4, speed = 1.2 },
	},
	cidade = {
		{ waveCount = 6, health = 2.6, speed = 1.2 },
		{ waveCount = 7, health = 2.9, speed = 1.25 },
		{ waveCount = 8, health = 3.2, speed = 1.3 },
		{ waveCount = 9, health = 3.6, speed = 1.3 },
		{ waveCount = 10, health = 4.0, speed = 1.35 },
	},
}

local defs: { [string]: { [number]: StageDef } } = {}
for mapId, list in plan do
	local stages: { [number]: StageDef } = {}
	for i, p in list do
		local waves = {}
		for w = 1, p.waveCount do
			waves[w] = WavesConfig.List[w]
		end
		stages[i] = { waves = waves, healthMult = p.health, speedMult = p.speed }
	end
	defs[mapId] = stages
end

local Stages = {
	-- Usado por MatchRequest (formato da 003).
	Maps = {
		praia = { world = 1, stages = { 1, 2, 3, 4, 5 } },
		floresta = { world = 2, stages = { 1, 2, 3, 4, 5 } },
		cidade = { world = 3, stages = { 1, 2, 3, 4, 5 } },
	} :: { [string]: { world: number, stages: { number } } },
	Defs = defs,
	-- Diamantes: primeira vitória por número da fase; vitória repetida.
	FirstClear = { 10, 15, 20, 30, 50 } :: { number },
	RepeatClear = 3,
}

return Stages
