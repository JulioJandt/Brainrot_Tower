--!strict
-- Produtos e gamepasses (constituição §4). Ids em 0 = ainda não criados: o servidor esconde o item e dá warn.
-- Preços em Robux: o humano decide (rascunho).

export type DiamondPack = { key: string, id: number, diamonds: number, robux: number, bonus: number }
export type GamePass = { key: string, id: number, robux: number }

local Products = {
	-- preencher após criar via Open Cloud
	DiamondPacks = {
		{ key = "diamonds100", id = 0, diamonds = 100, robux = 49, bonus = 0 },
		{ key = "diamonds550", id = 0, diamonds = 550, robux = 249, bonus = 10 },
		{ key = "diamonds1200", id = 0, diamonds = 1200, robux = 499, bonus = 20 },
	} :: { DiamondPack },
	-- preencher após criar via Open Cloud
	GamePasses = {
		{ key = "skipAnimation", id = 0, robux = 199 },
		{ key = "autoSpin", id = 0, robux = 299 },
	} :: { GamePass },
	PurchaseHistory = 100, -- PurchaseIds guardados no perfil
	AutoSpinQuantity = 10, -- giros por rodada do modo AUTO
}

return Products
