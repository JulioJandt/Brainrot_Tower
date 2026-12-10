--!strict
local H = require("./harness")
local Match = require("../src/shared/Match")

local function newMatch()
	local m = Match.new(
		{ { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
		{ [1] = { x = 1, y = 0, z = 1 } }
	)
	Match.addPlayer(m, 1)
	return m
end

H.describe("Placement", function()
	H.it("AC-7 coloca torre em slot livre com moedas suficientes", function()
		local m = newMatch()
		local ok, reason = Match.place(m, 1, 1, "Tralala")
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(m.coins[1]).toBe(50)
		H.expect(m.towers[1].towerId).toBe("Tralala")
	end)

	H.it("AC-7 recusa slot ocupado e não gasta moedas", function()
		local m = newMatch()
		Match.place(m, 1, 1, "Tralala")
		local ok, reason = Match.place(m, 1, 1, "Tralala")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-ocupado")
		H.expect(m.coins[1]).toBe(50)
	end)

	H.it("AC-7 recusa slot inexistente (0, 99, string, nil, não inteiro)", function()
		local m = newMatch()
		local bad: any = "1"
		local ok, reason = Match.place(m, 1, 99, "Tralala")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-inexistente")
		ok, reason = Match.place(m, 1, 0, "Tralala")
		H.expect(reason).toBe("slot-inexistente")
		ok, reason = Match.place(m, 1, bad, "Tralala")
		H.expect(reason).toBe("slot-inexistente")
		ok, reason = Match.place(m, 1, nil, "Tralala")
		H.expect(reason).toBe("slot-inexistente")
		ok, reason = Match.place(m, 1, 1.5, "Tralala")
		H.expect(reason).toBe("slot-inexistente")
		H.expect(m.towers[1]).toBeNil()
	end)

	H.it("AC-7 recusa torre desconhecida (nome inválido, nil, número)", function()
		local m = newMatch()
		local bad: any = 1
		local ok, reason = Match.place(m, 1, 1, "Nope")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("torre-desconhecida")
		ok, reason = Match.place(m, 1, 1, nil)
		H.expect(reason).toBe("torre-desconhecida")
		ok, reason = Match.place(m, 1, 1, bad)
		H.expect(reason).toBe("torre-desconhecida")
		H.expect(m.coins[1]).toBe(100)
		H.expect(m.towers[1]).toBeNil()
	end)

	H.it("AC-7 recusa por moedas insuficientes e não muda estado", function()
		local m = newMatch()
		local ok, reason = Match.place(m, 1, 1, "Cappuccin")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("sem-moedas")
		H.expect(m.coins[1]).toBe(100)
		H.expect(m.towers[1]).toBeNil()
	end)

	H.it("AC-7 moedas exatamente iguais ao custo são suficientes (limite)", function()
		local m = newMatch()
		m.coins[1] = 50
		local ok = Match.place(m, 1, 1, "Tralala")
		H.expect(ok).toBe(true)
		H.expect(m.coins[1]).toBe(0)
	end)

	H.it("AC-7 jogador sem moedas registradas (não adicionado) é recusado", function()
		local m = newMatch()
		local ok, reason = Match.place(m, 2, 1, "Tralala")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("sem-moedas")
	end)

	H.it("AC-7 moedas nunca ficam negativas após várias tentativas", function()
		local m = newMatch()
		Match.place(m, 1, 1, "Bombardilo")
		Match.place(m, 1, 1, "Bombardilo")
		Match.place(m, 1, 1, "Cappuccin")
		H.expect(m.coins[1] >= 0).toBe(true)
	end)
end)

return nil
