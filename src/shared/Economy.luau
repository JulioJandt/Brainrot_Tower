--!strict
local Enemies = require("./Config/Enemies")

local Economy = {}

function Economy.canAfford(coins: number, cost: number): boolean
	return cost >= 0 and coins >= cost
end

-- Devolve (novasMoedas, ok). Se não pode pagar, moedas ficam intactas.
function Economy.spend(coins: number, cost: number): (number, boolean)
	if not Economy.canAfford(coins, cost) then
		return coins, false
	end
	return coins - cost, true
end

function Economy.reward(enemyId: string): number
	local def = Enemies[enemyId]
	if def == nil then
		error(`inimigo desconhecido: {enemyId}`)
	end
	return def.reward
end

return Economy
