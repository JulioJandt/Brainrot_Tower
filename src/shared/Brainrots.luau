--!strict
-- Consultas puras sobre Config/Brainrots.
local Config = require("./Config/Brainrots")
local GachaConfig = require("./Config/Gacha")

export type Stats = { damage: number, range: number, cooldown: number, cost: number }

local Brainrots = {}

function Brainrots.get(id: any): Config.BrainrotDef?
	if type(id) ~= "string" then
		return nil
	end
	return Config[id]
end

-- Lista ordenada (por `order`).
function Brainrots.list(): { Config.BrainrotDef }
	local out: { Config.BrainrotDef } = {}
	for _, d in Config do
		table.insert(out, d)
	end
	table.sort(out, function(a, b)
		return a.order < b.order
	end)
	return out
end

function Brainrots.byRarity(rarity: string): { Config.BrainrotDef }
	local out: { Config.BrainrotDef } = {}
	for _, d in Brainrots.list() do
		if d.rarity == rarity then
			table.insert(out, d)
		end
	end
	return out
end

-- Dano sobe LevelDamageBonus por nível acima de 1. nil se o id não existe.
function Brainrots.stats(id: string, level: number): Stats?
	local d = Config[id]
	if d == nil then
		return nil
	end
	local lvl = math.clamp(math.floor(level), 1, GachaConfig.MaxLevel)
	return {
		damage = d.damage * (1 + GachaConfig.LevelDamageBonus * (lvl - 1)),
		range = d.range,
		cooldown = d.cooldown,
		cost = d.cost,
	}
end

return Brainrots
