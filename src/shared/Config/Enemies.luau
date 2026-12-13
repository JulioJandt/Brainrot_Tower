--!strict
-- Brainrots inimigos. speed em studs/s; reward em moedas; baseDamage tirado da base ao chegar ao fim.
-- Chefões: boss = true; worldBoss = chefão final do mundo; scale = tamanho do modelo.
export type EnemyDef = {
	name: string,
	health: number,
	speed: number,
	reward: number,
	baseDamage: number,
	boss: boolean?,
	worldBoss: boolean?,
	scale: number?,
	hidden: boolean?, -- só é alvo de torres com detecção (spec 016)
	flying: boolean?, -- só é alvo de torres aéreas ou com hitsAir
	armor: number?, -- cada golpe perde este dano (mínimo 1)
	flyHeight: number?, -- altura visual acima do chão
}

local Enemies: { [string]: EnemyDef } = {
	Grunt = { name = "Grunt", health = 30, speed = 6, reward = 10, baseDamage = 1 },
	Runner = { name = "Runner", health = 20, speed = 11, reward = 12, baseDamage = 1 },
	Tank = { name = "Tank", health = 150, speed = 3.5, reward = 40, baseDamage = 3 },
	-- Especiais (spec 016)
	Fantasminha = { name = "Fantasminha", health = 60, speed = 7, reward = 20, baseDamage = 2, hidden = true },
	Morcegao = {
		name = "Morcegão",
		health = 45,
		speed = 9,
		reward = 18,
		baseDamage = 2,
		flying = true,
		flyHeight = 5,
	},
	TartarugaBlindada = {
		name = "Tartaruga Blindada",
		health = 260,
		speed = 3,
		reward = 50,
		baseDamage = 3,
		armor = 8,
	},
	-- Chefões (paródias originais e divertidas)
	BossPraia = {
		name = "Caranguejão Folgado",
		health = 1200,
		speed = 2.5,
		reward = 150,
		baseDamage = 3,
		boss = true,
		scale = 2.2,
	},
	BossPraiaMundo = {
		name = "Rei Cocoloko Gigante",
		health = 4000,
		speed = 2,
		reward = 400,
		baseDamage = 12,
		boss = true,
		worldBoss = true,
		scale = 3.5,
	},
	BossFloresta = {
		name = "Macacão Cipó Bambo",
		health = 2500,
		speed = 2.5,
		reward = 250,
		baseDamage = 4,
		boss = true,
		scale = 2.2,
	},
	BossFlorestaMundo = {
		name = "Jibóia Rainha Soneca",
		health = 8000,
		speed = 2,
		reward = 600,
		baseDamage = 12,
		boss = true,
		worldBoss = true,
		scale = 3.5,
	},
	BossCidade = {
		name = "Pombão Semáforo",
		health = 4500,
		speed = 2.5,
		reward = 350,
		baseDamage = 5,
		boss = true,
		scale = 2.2,
	},
	BossCidadeMundo = {
		name = "Robozão Arranha-Nuvem",
		health = 14000,
		speed = 2,
		reward = 900,
		baseDamage = 14,
		boss = true,
		worldBoss = true,
		scale = 3.5,
	},
}

return Enemies
