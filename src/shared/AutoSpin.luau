--!strict
-- Decide se o giro automático continua (puro). estado = { stop: boolean?, lastResults: { {rarity: string} }? }
local GachaConfig = require("./Config/Gacha")
local ProductsConfig = require("./Config/Products")

local AutoSpin = {}

-- Devolve (continua, motivoDaParada). Motivos: "pedido", "saldo", "raro".
function AutoSpin.next(state: any, profile: any): (boolean, string?)
	if type(state) == "table" and state.stop == true then
		return false, "pedido"
	end
	local price = GachaConfig.SpinPrices[ProductsConfig.AutoSpinQuantity]
	if type(profile) ~= "table" or type(profile.diamonds) ~= "number" or profile.diamonds < price then
		return false, "saldo"
	end
	if type(state) == "table" and type(state.lastResults) == "table" then
		for _, r in state.lastResults do
			if r.rarity == "Lendário" or r.rarity == "Secreto" then
				return false, "raro"
			end
		end
	end
	return true, nil
end

return AutoSpin
