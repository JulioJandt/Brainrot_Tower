--!strict
local H = require("./harness")
local Stars = require("../src/shared/Stars")

H.describe("Stars", function()
	H.it("AC-4 sem dano (vida final = máxima) → 3 estrelas", function()
		H.expect(Stars.from(20, 20)).toBe(3)
	end)

	H.it("AC-4 vida final 1 abaixo do máximo → 2 estrelas (não 3)", function()
		H.expect(Stars.from(19, 20)).toBe(2)
	end)

	H.it("AC-4 vida exatamente 50% → 2 estrelas (limite inclusivo)", function()
		H.expect(Stars.from(10, 20)).toBe(2)
	end)

	H.it("AC-4 vida logo abaixo de 50% → 1 estrela", function()
		H.expect(Stars.from(9, 20)).toBe(1)
	end)

	H.it("AC-4 base zerada (derrota ou vitória por pouco) → 1 estrela", function()
		H.expect(Stars.from(0, 20)).toBe(1)
	end)

	H.it("AC-4 limites com outra vida máxima (ex.: 7 de 15 → 1, 8 de 15 → 2)", function()
		H.expect(Stars.from(7, 15)).toBe(1)
		H.expect(Stars.from(8, 15)).toBe(2)
		H.expect(Stars.from(15, 15)).toBe(3)
	end)
end)

return nil
