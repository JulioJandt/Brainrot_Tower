--!strict
local H = require("./harness")
local Combat = require("../src/shared/Combat")

H.describe("Combat", function()
	H.it("AC-5 applyDamage reduz a vida e informa que não morreu", function()
		local health, died = Combat.applyDamage(30, 10)
		H.expect(health).toBe(20)
		H.expect(died).toBe(false)
	end)

	H.it("AC-5 vida não passa de 0 e informa morte", function()
		local health, died = Combat.applyDamage(30, 50)
		H.expect(health).toBe(0)
		H.expect(died).toBe(true)
	end)

	H.it("AC-5 dano exato igual à vida conta como morte", function()
		local health, died = Combat.applyDamage(30, 30)
		H.expect(health).toBe(0)
		H.expect(died).toBe(true)
	end)

	H.it("AC-5 dano zero não altera a vida", function()
		local health, died = Combat.applyDamage(30, 0)
		H.expect(health).toBe(30)
		H.expect(died).toBe(false)
	end)

	H.it("AC-5 dano negativo não cura", function()
		local health, died = Combat.applyDamage(30, -10)
		H.expect(health).toBe(30)
		H.expect(died).toBe(false)
	end)
end)

return nil
