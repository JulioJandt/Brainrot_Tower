--!strict
local H = require("./harness")
local Waves = require("../src/shared/Waves")

local function countOf(spawns, enemy: string): number
	local n = 0
	for _, s in spawns do
		if s.enemy == enemy then
			n += 1
		end
	end
	return n
end

H.describe("Waves", function()
	H.it("AC-1 build(n) devolve os inimigos da onda conforme Config", function()
		H.expect(Waves.count()).toBe(10)

		local w1 = Waves.build(1)
		H.expect(#w1).toBe(5)
		H.expect(countOf(w1, "Grunt")).toBe(5)
		H.expect(w1[1].time).toBeCloseTo(0)
		H.expect(w1[5].time).toBeCloseTo(6)

		local w3 = Waves.build(3)
		H.expect(#w3).toBe(10)
		H.expect(countOf(w3, "Grunt")).toBe(6)
		H.expect(countOf(w3, "Runner")).toBe(4)

		H.expect(#Waves.build(10)).toBe(52)
	end)

	H.it("AC-1 spawns de toda onda vêm ordenados por tempo", function()
		for n = 1, Waves.count() do
			local spawns = Waves.build(n)
			for i = 2, #spawns do
				H.expect(spawns[i].time >= spawns[i - 1].time).toBe(true)
			end
		end
	end)

	H.it("AC-1 onda inválida gera erro (0, 11, negativo, não inteiro, string)", function()
		local bad: any = "1"
		H.expect(function()
			Waves.build(0)
		end).toThrow()
		H.expect(function()
			Waves.build(11)
		end).toThrow()
		H.expect(function()
			Waves.build(-1)
		end).toThrow()
		H.expect(function()
			Waves.build(1.5)
		end).toThrow()
		H.expect(function()
			Waves.build(bad)
		end).toThrow()
	end)
end)

return nil
