--!strict
local H = require("./harness")
local Receipts = require("../src/shared/Receipts")

-- Config de teste: ids diferentes de 0 (os ids reais ficam em 0 até o Open Cloud criar os itens)
local Config = {
	DiamondPacks = {
		{ key = "t100", id = 9001, diamonds = 100, robux = 49, bonus = 0 },
		{ key = "t550", id = 9002, diamonds = 550, robux = 249, bonus = 10 },
	},
	PurchaseHistory = 100,
}

local function newProfile(): any
	return { diamonds = 0, purchases = {} }
end

H.describe("Receipts", function()
	H.it("AC-1 concede os diamantes do produto na primeira compra", function()
		local p = newProfile()
		local decision, granted = Receipts.process(p, { PurchaseId = "a", ProductId = 9001 }, Config)
		H.expect(decision).toBe("PurchaseGranted")
		H.expect(granted).toBe(true)
		H.expect(p.diamonds).toBe(100)
	end)

	H.it("AC-1 registra o PurchaseId no perfil", function()
		local p = newProfile()
		Receipts.process(p, { PurchaseId = "a", ProductId = 9001 }, Config)
		H.expect(#p.purchases).toBe(1)
		H.expect(p.purchases[1]).toBe("a")
	end)

	H.it("AC-1 o mesmo PurchaseId 2 vezes concede só 1 vez", function()
		local p = newProfile()
		local r1, g1 = Receipts.process(p, { PurchaseId = "a", ProductId = 9002 }, Config)
		local r2, g2 = Receipts.process(p, { PurchaseId = "a", ProductId = 9002 }, Config)
		H.expect(r1).toBe("PurchaseGranted")
		H.expect(g1).toBe(true)
		H.expect(r2).toBe("PurchaseGranted")
		H.expect(g2).toBe(false)
		H.expect(p.diamonds).toBe(550)
		H.expect(#p.purchases).toBe(1)
	end)

	H.it("AC-1 PurchaseIds diferentes do mesmo produto concedem duas vezes", function()
		local p = newProfile()
		Receipts.process(p, { PurchaseId = "a", ProductId = 9001 }, Config)
		Receipts.process(p, { PurchaseId = "b", ProductId = 9001 }, Config)
		H.expect(p.diamonds).toBe(200)
	end)

	H.it("AC-1 produto desconhecido devolve NotProcessedYet e não concede", function()
		local p = newProfile()
		local decision, granted = Receipts.process(p, { PurchaseId = "a", ProductId = 123456 }, Config)
		H.expect(decision).toBe("NotProcessedYet")
		H.expect(granted).toBe(false)
		H.expect(p.diamonds).toBe(0)
		H.expect(#p.purchases).toBe(0)
	end)

	H.it("AC-1 ProductId 0 ou PurchaseId vazio devolvem NotProcessedYet", function()
		local p = newProfile()
		local r1 = Receipts.process(p, { PurchaseId = "a", ProductId = 0 }, Config)
		local r2 = Receipts.process(p, { PurchaseId = "", ProductId = 9001 }, Config)
		local r3 = Receipts.process(p, { ProductId = 9001 }, Config)
		H.expect(r1).toBe("NotProcessedYet")
		H.expect(r2).toBe("NotProcessedYet")
		H.expect(r3).toBe("NotProcessedYet")
		H.expect(p.diamonds).toBe(0)
	end)

	H.it("AC-1 histórico guarda só os últimos 100 PurchaseIds", function()
		local p = newProfile()
		for i = 1, 101 do
			local decision = Receipts.process(p, { PurchaseId = "p" .. i, ProductId = 9001 }, Config)
			H.expect(decision).toBe("PurchaseGranted")
		end
		H.expect(#p.purchases).toBe(100)
		H.expect(p.purchases[1]).toBe("p2")
		H.expect(p.purchases[100]).toBe("p101")
		H.expect(p.diamonds).toBe(101 * 100)
	end)

	H.it("AC-1 PurchaseId ainda na lista não é concedido de novo após o 101º", function()
		local p = newProfile()
		for i = 1, 101 do
			Receipts.process(p, { PurchaseId = "p" .. i, ProductId = 9001 }, Config)
		end
		local before = p.diamonds
		local decision, granted = Receipts.process(p, { PurchaseId = "p2", ProductId = 9001 }, Config)
		H.expect(decision).toBe("PurchaseGranted")
		H.expect(granted).toBe(false)
		H.expect(p.diamonds).toBe(before)
		H.expect(#p.purchases).toBe(100)
	end)

	H.it("AC-1 perfil sem histórico ganha lista e concede", function()
		local p: any = { diamonds = 0 }
		local _, granted = Receipts.process(p, { PurchaseId = "a", ProductId = 9001 }, Config)
		H.expect(granted).toBe(true)
		H.expect(p.purchases[1]).toBe("a")
	end)
end)

return nil
