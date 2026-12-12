--!strict
local H = require("./harness")
local Feedback = require("../src/shared/Feedback")

H.describe("Feedback", function()
	H.it("AC-6 dano normal: branco e pequeno", function()
		local s = Feedback.damageStyle(12.4, "normal")
		H.expect(s.text).toBe("12")
		H.expect(s.big).toBe(false)
		H.expect(s.color.g).toBe(255)
		H.expect(s.color.b).toBe(255)
	end)

	H.it("AC-6 crítico e área: amarelo e maior que o normal", function()
		local n = Feedback.damageStyle(10, "normal")
		for _, kind in { "crit", "area" } do
			local s = Feedback.damageStyle(10, kind)
			H.expect(s.big).toBe(true)
			H.expect(s.size > n.size).toBe(true)
			H.expect(s.color.b < 100).toBe(true)
		end
	end)

	H.it("AC-6 dano negativo vira 0; tipo nil/desconhecido é normal", function()
		H.expect(Feedback.damageStyle(-5, nil).text).toBe("0")
		H.expect(Feedback.damageStyle(5, "xyz").big).toBe(false)
	end)

	H.it("AC-6 hpColor: cheia verde, vazia vermelha, limitada a 0–1", function()
		local full = Feedback.hpColor(1)
		H.expect(full.r).toBe(0)
		H.expect(full.g > full.r).toBe(true)
		local empty = Feedback.hpColor(0)
		H.expect(empty.r).toBe(255)
		H.expect(empty.g).toBe(0)
		H.expect(Feedback.hpColor(2)).toEqual(full)
		H.expect(Feedback.hpColor(-1)).toEqual(empty)
	end)

	H.it("AC-6 hpColor: vermelho cresce e verde cai conforme a vida baixa", function()
		local prevR, prevG = -1, 1000
		for _, f in { 1, 0.75, 0.5, 0.25, 0 } do
			local c = Feedback.hpColor(f)
			H.expect(c.r >= prevR).toBe(true)
			prevR = c.r
			if f <= 0.5 then
				H.expect(c.g <= prevG).toBe(true)
				prevG = c.g
			end
		end
	end)
end)

return nil
