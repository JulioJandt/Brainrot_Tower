--!strict
-- Concessão idempotente de Developer Products (puro). Quem salva e responde ao Roblox é o ShopService.
local Receipts = {}

export type Receipt = { PurchaseId: any, ProductId: any }

local GRANTED = "PurchaseGranted"
local NOT_YET = "NotProcessedYet"

-- Devolve (decisão, concedeuAgora). Duplicata devolve PurchaseGranted sem conceder de novo
-- (o chamador ainda deve salvar antes de responder).
function Receipts.process(profile: any, receipt: any, config: any): (string, boolean)
	if type(profile) ~= "table" or type(receipt) ~= "table" then
		return NOT_YET, false
	end
	local purchaseId = receipt.PurchaseId
	local productId = receipt.ProductId
	if type(purchaseId) ~= "string" or purchaseId == "" or type(productId) ~= "number" or productId == 0 then
		return NOT_YET, false
	end
	local pack: any = nil
	for _, p in config.DiamondPacks do
		if p.id == productId then
			pack = p
			break
		end
	end
	if pack == nil then
		return NOT_YET, false
	end
	if type(profile.purchases) ~= "table" then
		profile.purchases = {}
	end
	local history: { string } = profile.purchases
	if table.find(history, purchaseId) then
		return GRANTED, false
	end
	local amount: number = pack.diamonds
	if type(amount) ~= "number" or amount <= 0 or amount % 1 ~= 0 then
		return NOT_YET, false
	end
	profile.diamonds += amount
	table.insert(history, purchaseId)
	while #history > config.PurchaseHistory do
		table.remove(history, 1)
	end
	return GRANTED, true
end

return Receipts
