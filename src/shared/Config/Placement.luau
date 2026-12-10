--!strict
-- Regras de colocação livre (spec 011). Distâncias em studs.
local Placement = {
	PathClearance = 4, -- distância mínima do centro da torre ao caminho
	TowerSpacing = 3.5, -- distância mínima entre duas torres
	AirRangeBonus = 0.2, -- torre aérea ganha +20% de alcance
}

return Placement
