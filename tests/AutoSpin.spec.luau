--!strict
local H = require("./harness")
local AutoSpin = require("../src/shared/AutoSpin")
local GachaConfig = require("../src/shared/Config/Gacha")

-- preço de 10 giros (AutoSpinQuantity em Config/Products): 450 💎
local PRICE: number = GachaConfig.SpinPrices[10]

local function rolls(...: string): { { rarity: string } }
	local list = {}
	for _, rarity in { ... } do
		table.insert(list, { rarity = rarity })
	end
	return list
end

H.describe("AutoSpin", function()
	H.it("AC-3 preço base de 10 giros é 450", function()
		H.expect(PRICE).toBe(450)
	end)

	H.it("AC-3 continua com saldo exato do preço e sem motivo de parada", function()
		local ok, reason = AutoSpin.next({ lastResults = rolls("Comum") }, { diamonds = PRICE })
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
	end)

	H.it("AC-3 para por saldo quando sobra 1 abaixo do preço (449)", function()
		local ok, reason = AutoSpin.next({ lastResults = rolls("Comum") }, { diamonds = PRICE - 1 })
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("saldo")
	end)

	H.it("AC-3 para por saldo com 0 e com saldo negativo", function()
		local ok0, r0 = AutoSpin.next({}, { diamonds = 0 })
		local okNeg, rNeg = AutoSpin.next({}, { diamonds = -1 })
		H.expect(ok0).toBe(false)
		H.expect(r0).toBe("saldo")
		H.expect(okNeg).toBe(false)
		H.expect(rNeg).toBe("saldo")
	end)

	H.it("AC-3 para por saldo quando o perfil é nil ou sem diamantes", function()
		local okNil, rNil = AutoSpin.next({}, nil)
		local okNoField, rNoField = AutoSpin.next({}, {})
		H.expect(okNil).toBe(false)
		H.expect(rNil).toBe("saldo")
		H.expect(okNoField).toBe(false)
		H.expect(rNoField).toBe("saldo")
	end)

	H.it("AC-3 para quando o jogador pede parar (stop = true), mesmo com saldo", function()
		local ok, reason = AutoSpin.next({ stop = true, lastResults = rolls("Comum") }, { diamonds = 10000 })
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("pedido")
	end)

	H.it("AC-3 stop = false não para por si só", function()
		local ok, reason = AutoSpin.next({ stop = false }, { diamonds = 10000 })
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
	end)

	H.it("AC-3 para com Lendário no último resultado", function()
		local ok, reason = AutoSpin.next({ lastResults = rolls("Comum", "Lendário") }, { diamonds = 10000 })
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("raro")
	end)

	H.it("AC-3 para com Secreto no último resultado", function()
		local ok, reason = AutoSpin.next({ lastResults = rolls("Secreto") }, { diamonds = 10000 })
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("raro")
	end)

	H.it("AC-3 não para com Épico ou Raro (só Lendário/Secreto contam)", function()
		local ok, reason = AutoSpin.next(
			{ lastResults = rolls("Comum", "Raro", "Épico") },
			{ diamonds = 10000 }
		)
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
	end)

	H.it("AC-3 lista de resultados vazia ou ausente não para por raro", function()
		local okEmpty = AutoSpin.next({ lastResults = {} }, { diamonds = 10000 })
		local okNone = AutoSpin.next(nil, { diamonds = 10000 })
		H.expect(okEmpty).toBe(true)
		H.expect(okNone).toBe(true)
	end)
end)

return nil
