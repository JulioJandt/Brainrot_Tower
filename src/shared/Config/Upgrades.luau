--!strict
-- Melhorias de torre dentro da partida (spec 009).
-- CostMult[n] = fração do custo base para chegar ao nível n+1 (n = nível atual).
local Upgrades = {
	MaxLevel = 3,
	CostMult = { [1] = 0.7, [2] = 1.2 } :: { [number]: number },
	DamageBonus = { [1] = 0, [2] = 0.4, [3] = 0.9 } :: { [number]: number },
	RangeBonus = { [1] = 0, [2] = 0, [3] = 0.15 } :: { [number]: number },
	SellRefund = 0.6,
	MaxRequestsPerSecond = 4,
}

return Upgrades
