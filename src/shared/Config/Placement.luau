--!strict
-- Regras de colocação livre (spec 011). Distâncias em studs.
local Placement = {
	PathClearance = 4, -- distância mínima do centro da torre ao caminho
	TowerSpacing = 3.5, -- distância mínima entre duas torres
	AirRangeBonus = 0.2, -- torre aérea ganha +20% de alcance
	-- Limite de cópias do mesmo brainrot por jogador no mapa (spec 016): por raridade, com exceções por id.
	Limits = { ["Comum"] = 6, ["Raro"] = 5, ["Épico"] = 4, ["Lendário"] = 3, ["Secreto"] = 2 } :: { [string]: number },
	LimitById = { Dragonelli = 2 } :: { [string]: number }, -- Vaquina Saturnina
	DefaultLimit = 6,
}

return Placement
