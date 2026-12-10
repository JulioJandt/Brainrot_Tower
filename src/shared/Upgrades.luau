--!strict
-- Custo e atributos das melhorias de torre na partida (puro).
local Config = require("./Config/Upgrades")
local GachaConfig = require("./Config/Gacha")

export type TowerDef = { damage: number, range: number, cooldown: number, cost: number }
export type Stats = { damage: number, range: number, cooldown: number, cost: number }

local Upgrades = {}

-- Preço de subir do nível atual para o próximo; nil no nível máximo.
function Upgrades.cost(def: TowerDef, level: number): number?
	if level >= Config.MaxLevel then
		return nil
	end
	local mult = Config.CostMult[math.max(1, math.floor(level))]
	if mult == nil then
		return nil
	end
	return math.floor(def.cost * mult + 0.5)
end

-- Bônus do nível da coleção (005) somado ao bônus do nível da partida.
function Upgrades.stats(def: TowerDef, brainrotLevel: number, matchLevel: number): Stats
	local bl = math.clamp(math.floor(brainrotLevel), 1, GachaConfig.MaxLevel)
	local ml = math.clamp(math.floor(matchLevel), 1, Config.MaxLevel)
	return {
		damage = def.damage * (1 + GachaConfig.LevelDamageBonus * (bl - 1) + Config.DamageBonus[ml]),
		range = def.range * (1 + Config.RangeBonus[ml]),
		cooldown = def.cooldown,
		cost = def.cost,
	}
end

-- Moedas devolvidas ao vender (arredonda para baixo).
function Upgrades.refund(spent: number): number
	return math.floor(spent * Config.SellRefund)
end

return Upgrades
