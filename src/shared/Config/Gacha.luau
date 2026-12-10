--!strict
-- Máquina de brainrots. Probabilidades em % (somam 100). Preços em diamantes.
local Gacha = {
	Rarities = { "Comum", "Raro", "Épico", "Lendário", "Secreto" } :: { string },
	Probabilities = {
		["Comum"] = 60,
		["Raro"] = 30,
		["Épico"] = 9,
		["Lendário"] = 0.99,
		["Secreto"] = 0.01,
	} :: { [string]: number },
	Colors = {
		["Comum"] = { r = 170, g = 170, b = 170 },
		["Raro"] = { r = 70, g = 130, b = 255 },
		["Épico"] = { r = 170, g = 80, b = 230 },
		["Lendário"] = { r = 255, g = 200, b = 40 },
		["Secreto"] = { r = 255, g = 100, b = 255 }, -- base; o cliente anima em arco-íris
	} :: { [string]: { r: number, g: number, b: number } },
	SpinPrices = { [1] = 50, [10] = 450 } :: { [number]: number },
	PityThreshold = 50, -- Lendário garantido no 50º giro (pity 49 = próximo giro garantido)
	MaxLevel = 25,
	LevelDamageBonus = 0.10,
	MaxTeam = 4,
	SpinCooldown = 2, -- s entre pedidos de giro por jogador
}

return Gacha
