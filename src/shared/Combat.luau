--!strict
local Combat = {}

-- Devolve (novaVida, morreu). Vida nunca passa de 0.
function Combat.applyDamage(health: number, damage: number): (number, boolean)
	local newHealth = math.max(0, health - math.max(0, damage))
	return newHealth, newHealth <= 0
end

-- Blindagem: cada golpe perde `armor` de dano, com no mínimo 1 por golpe. `hits` = golpes do ataque.
function Combat.mitigate(damage: number, armor: number?, hits: number?): number
	local a = armor or 0
	if a <= 0 then
		return damage
	end
	local n = math.max(1, hits or 1)
	return math.max(n, damage - a * n)
end

return Combat
