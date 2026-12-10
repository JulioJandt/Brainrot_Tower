--!strict
-- Estrelas ganhas numa vitória, pela vida final da base (puro).
local Stars = {}

function Stars.from(finalHealth: number, maxHealth: number): number
	if finalHealth >= maxHealth then
		return 3
	end
	if finalHealth * 2 >= maxHealth then
		return 2
	end
	return 1
end

return Stars
