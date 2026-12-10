--!strict
local H = require("./harness")
local Upgrades = require("../src/shared/Upgrades")
local Config = require("../src/shared/Config/Upgrades")

-- Torre de teste com números redondos (não depende do balanceamento real).
local function tower()
	return { damage = 10, range = 100, cooldown = 1, cost = 50 }
end

H.describe("Upgrades", function()
	H.it("AC-1 custo do nível 1 para 2 = custo base × 0,7", function()
		H.expect(Upgrades.cost(tower(), 1)).toBe(35)
	end)

	H.it("AC-1 custo do nível 2 para 3 = custo base × 1,2", function()
		H.expect(Upgrades.cost(tower(), 2)).toBe(60)
	end)

	H.it("AC-1 no nível máximo (3) devolve nil", function()
		H.expect(Upgrades.cost(tower(), 3)).toBeNil()
	end)

	H.it("AC-1 acima do nível máximo também devolve nil (borda)", function()
		H.expect(Upgrades.cost(tower(), 4)).toBeNil()
	end)

	H.it("AC-1 MaxLevel da config é 3", function()
		H.expect(Config.MaxLevel).toBe(3)
	end)

	H.it("AC-2 nível 1 não tem bônus (dano e alcance base)", function()
		local s = Upgrades.stats(tower(), 1, 1)
		H.expect(s.damage).toBeCloseTo(10)
		H.expect(s.range).toBeCloseTo(100)
	end)

	H.it("AC-2 nível 2 da partida = +40% de dano", function()
		local s = Upgrades.stats(tower(), 1, 2)
		H.expect(s.damage).toBeCloseTo(14)
		H.expect(s.range).toBeCloseTo(100)
	end)

	H.it("AC-2 nível 3 da partida = +90% de dano e +15% de alcance", function()
		local s = Upgrades.stats(tower(), 1, 3)
		H.expect(s.damage).toBeCloseTo(19)
		H.expect(s.range).toBeCloseTo(115)
	end)

	H.it("AC-2 nível da coleção soma com o da partida", function()
		-- coleção 2 = +10% (LevelDamageBonus); partida 2 = +40%
		local s = Upgrades.stats(tower(), 2, 2)
		H.expect(s.damage).toBeCloseTo(15)
	end)

	H.it("AC-2 nível da partida abaixo de 1 é tratado como 1 (borda)", function()
		local s = Upgrades.stats(tower(), 1, 0)
		H.expect(s.damage).toBeCloseTo(10)
		H.expect(s.range).toBeCloseTo(100)
	end)

	H.it("AC-2 melhoria não altera cooldown nem custo", function()
		local s = Upgrades.stats(tower(), 1, 3)
		H.expect(s.cooldown).toBe(1)
		H.expect(s.cost).toBe(50)
	end)

	H.it("AC-2 stats não muda a definição base", function()
		local def = tower()
		Upgrades.stats(def, 1, 3)
		H.expect(def.damage).toBe(10)
		H.expect(def.range).toBe(100)
	end)

	H.it("AC-4 refund devolve SellRefund (60%) do gasto", function()
		H.expect(Config.SellRefund).toBe(0.6)
		H.expect(Upgrades.refund(50)).toBe(30)
	end)

	H.it("AC-4 refund arredonda para baixo (119 × 0,6 = 71,4 → 71)", function()
		H.expect(Upgrades.refund(119)).toBe(71)
	end)

	H.it("AC-4 refund de valor pequeno arredonda para baixo (7 → 4)", function()
		H.expect(Upgrades.refund(7)).toBe(4)
	end)

	H.it("AC-4 refund de 0 é 0 (borda)", function()
		H.expect(Upgrades.refund(0)).toBe(0)
	end)
end)

return nil
