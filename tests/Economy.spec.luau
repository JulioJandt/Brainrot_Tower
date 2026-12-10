--!strict
local H = require("./harness")
local Economy = require("../src/shared/Economy")
local Enemies = require("../src/shared/Config/Enemies")

H.describe("Economy", function()
	H.it("AC-4 canAfford nunca permite moedas negativas ou custo negativo", function()
		H.expect(Economy.canAfford(100, 50)).toBe(true)
		H.expect(Economy.canAfford(50, 50)).toBe(true)
		H.expect(Economy.canAfford(49, 50)).toBe(false)
		H.expect(Economy.canAfford(0, 0)).toBe(true)
		H.expect(Economy.canAfford(10, -1)).toBe(false)
	end)

	H.it("AC-4 spend debita quando pode pagar", function()
		local coins, ok = Economy.spend(100, 50)
		H.expect(ok).toBe(true)
		H.expect(coins).toBe(50)
		coins, ok = Economy.spend(50, 50)
		H.expect(ok).toBe(true)
		H.expect(coins).toBe(0)
	end)

	H.it("AC-4 spend recusado deixa moedas intactas (nunca negativo)", function()
		local coins, ok = Economy.spend(30, 50)
		H.expect(ok).toBe(false)
		H.expect(coins).toBe(30)
		coins, ok = Economy.spend(0, 1)
		H.expect(ok).toBe(false)
		H.expect(coins).toBe(0)
	end)

	H.it("AC-4 recompensa por abate vem do Config do inimigo", function()
		for id, def in Enemies do
			H.expect(Economy.reward(id)).toBe(def.reward)
		end
		H.expect(Economy.reward("Grunt")).toBe(10)
	end)

	H.it("AC-4 recompensa de inimigo desconhecido gera erro", function()
		H.expect(function()
			Economy.reward("NaoExiste")
		end).toThrow()
	end)
end)

return nil
