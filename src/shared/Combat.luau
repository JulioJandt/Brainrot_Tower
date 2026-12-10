--!strict
local Combat = {}

-- Devolve (novaVida, morreu). Vida nunca passa de 0.
function Combat.applyDamage(health: number, damage: number): (number, boolean)
	local newHealth = math.max(0, health - math.max(0, damage))
	return newHealth, newHealth <= 0
end

return Combat
