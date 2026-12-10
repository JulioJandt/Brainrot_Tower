--!strict
-- Mapas do modo história. world = número do mundo na chave de progresso "<world>-<fase>".
export type MapDef = { name: string, color: Color3Like, icon: string, world: number }
export type Color3Like = { r: number, g: number, b: number }

local Maps = {
	Order = { "praia", "floresta", "cidade" } :: { string },
	MenuCloseDistance = 40, -- studs do portal; mais longe que isso fecha o menu
	List = {
		praia = { name = "Praia Pirulito", color = { r = 80, g = 200, b = 240 }, icon = "🏖️", world = 1 },
		floresta = {
			name = "Floresta Chiclete",
			color = { r = 240, g = 110, b = 180 },
			icon = "🌴",
			world = 2,
		},
		cidade = {
			name = "Cidade Biscoito",
			color = { r = 240, g = 180, b = 80 },
			icon = "🏙️",
			world = 3,
		},
	} :: { [string]: MapDef },
}

return Maps
