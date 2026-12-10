--!strict
-- Brainrots inimigos. speed em studs/s; reward em moedas; baseDamage tirado da base ao chegar ao fim.
export type EnemyDef = { name: string, health: number, speed: number, reward: number, baseDamage: number }

local Enemies: { [string]: EnemyDef } = {
	Grunt = { name = "Grunt", health = 30, speed = 6, reward = 10, baseDamage = 1 },
	Runner = { name = "Runner", health = 20, speed = 11, reward = 12, baseDamage = 1 },
	Tank = { name = "Tank", health = 150, speed = 3.5, reward = 40, baseDamage = 3 },
}

return Enemies
