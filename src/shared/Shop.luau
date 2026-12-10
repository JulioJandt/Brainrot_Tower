--!strict
-- Catálogo da loja e regra de política (puro). Itens aleatórios pagos (diamantes) somem se restritos.
local ProductsConfig = require("./Config/Products")

local Shop = {}

export type Item = { kind: string, key: string, id: number, robux: number, diamonds: number?, bonus: number? }

local function restricted(policy: any): boolean
	-- sem política conhecida = restrito (seguro)
	return type(policy) ~= "table" or policy.ArePaidRandomItemsRestricted ~= false
end

function Shop.isRestricted(policy: any): boolean
	return restricted(policy)
end

function Shop.visibleItems(policy: any, config: any?): { Item }
	local cfg: any = config or ProductsConfig
	local items: { Item } = {}
	if not restricted(policy) then
		for _, p in cfg.DiamondPacks do
			table.insert(items, {
				kind = "diamonds",
				key = p.key,
				id = p.id,
				robux = p.robux,
				diamonds = p.diamonds,
				bonus = p.bonus,
			})
		end
	end
	for _, g in cfg.GamePasses do
		table.insert(items, { kind = "pass", key = g.key, id = g.id, robux = g.robux })
	end
	return items
end

-- Item comprável com este id (id 0 nunca; pacotes só se a política permitir). Nil se não puder.
function Shop.find(policy: any, id: any, config: any?): Item?
	if type(id) ~= "number" or id == 0 then
		return nil
	end
	for _, item in Shop.visibleItems(policy, config) do
		if item.id == id then
			return item
		end
	end
	return nil
end

return Shop
