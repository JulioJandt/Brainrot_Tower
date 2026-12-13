--!strict
-- Ondas: cada grupo spawna `count` inimigos `enemy`, um a cada `interval` s, começando em `start` s.
export type Group = { enemy: string, count: number, interval: number, start: number }

local Waves = {
	BaseHealth = 20,
	StartCoins = 100,
	MinWaves = 14,
	IntermissionTime = 8,
	SkipBonusBase = 15, -- moedas por jogador ao pular a espera (spec 016)
	SkipBonusPerWave = 2,
	List = {
		{ { enemy = "Grunt", count = 5, interval = 1.5, start = 0 } },
		{ { enemy = "Grunt", count = 8, interval = 1.2, start = 0 } },
		{
			{ enemy = "Grunt", count = 6, interval = 1.2, start = 0 },
			{ enemy = "Runner", count = 4, interval = 1, start = 4 },
		},
		{ { enemy = "Runner", count = 10, interval = 0.8, start = 0 } },
		{
			{ enemy = "Grunt", count = 10, interval = 1, start = 0 },
			{ enemy = "Tank", count = 1, interval = 1, start = 6 },
		},
		{
			{ enemy = "Runner", count = 12, interval = 0.7, start = 0 },
			{ enemy = "Tank", count = 2, interval = 3, start = 5 },
		},
		{
			{ enemy = "Grunt", count = 15, interval = 0.8, start = 0 },
			{ enemy = "Tank", count = 3, interval = 3, start = 4 },
		},
		{
			{ enemy = "Runner", count = 15, interval = 0.6, start = 0 },
			{ enemy = "Tank", count = 4, interval = 2.5, start = 3 },
		},
		{
			{ enemy = "Tank", count = 8, interval = 2, start = 0 },
			{ enemy = "Runner", count = 15, interval = 0.6, start = 2 },
		},
		{
			{ enemy = "Tank", count = 12, interval = 1.5, start = 0 },
			{ enemy = "Grunt", count = 20, interval = 0.5, start = 3 },
			{ enemy = "Runner", count = 20, interval = 0.5, start = 6 },
		},
	} :: { { Group } },
}

return Waves
