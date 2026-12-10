--!strict
-- Trilha do Iniciante, pool de missões diárias e recompensas (💎). area = onde fica a seta guia.
local Missions = {
	DailyCount = 3,
	SecondsPerDay = 86400,
	ClaimsPerSecond = 2,
	Trail = {
		{ id = "t1", type = "talk", goal = 1, reward = 50, area = "captain" },
		{ id = "t2", type = "spin", goal = 1, reward = 30, area = "gacha" },
		{ id = "t3", type = "setTeam", goal = 1, reward = 30, area = "gacha" },
		{ id = "t4", type = "winStage", goal = 1, stage = "1-1", reward = 40, area = "portal" },
		{ id = "t5", type = "winStage", goal = 1, stage = "1-2", reward = 50, area = "portal" },
		{ id = "t6", type = "spin", goal = 10, reward = 60, area = "gacha" },
		{ id = "t7", type = "stars3", goal = 1, reward = 80, area = "portal" },
		{ id = "t8", type = "winStage", goal = 1, stage = "1-5", reward = 150, area = "portal" },
	},
	DailyPool = {
		{ id = "d1", type = "spin", goal = 3, reward = 30 },
		{ id = "d2", type = "win", goal = 2, reward = 30 },
		{ id = "d3", type = "defeat_enemies", goal = 50, reward = 20 },
		{ id = "d4", type = "place_towers", goal = 8, reward = 20 },
		{ id = "d5", type = "stars3", goal = 1, reward = 40 },
		{ id = "d6", type = "spin", goal = 1, reward = 20 },
		{ id = "d7", type = "defeat_enemies", goal = 150, reward = 35 },
		{ id = "d8", type = "win", goal = 1, reward = 25 },
	},
}

return Missions
