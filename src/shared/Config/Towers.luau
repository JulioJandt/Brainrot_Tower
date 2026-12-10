--!strict
-- Brainrots-torre. cooldown em segundos entre ataques; range em studs.
export type TowerDef = { name: string, cost: number, damage: number, range: number, cooldown: number }

local Towers: { [string]: TowerDef } = {
	Tralala = { name = "Tralala", cost = 50, damage = 10, range = 18, cooldown = 1 },
	Bombardilo = { name = "Bombardilo", cost = 120, damage = 35, range = 22, cooldown = 1.5 },
	Cappuccin = { name = "Cappuccin", cost = 200, damage = 8, range = 14, cooldown = 0.25 },
}

return Towers
