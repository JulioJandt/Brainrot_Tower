--!strict
local H = require("./harness")
local Targeting = require("../src/shared/Targeting")

local tower = { pos = { x = 0, y = 0, z = 0 }, range = 10 }

local function enemy(health: number, distance: number, x: number)
	return { health = health, distance = distance, pos = { x = x, y = 0, z = 0 } }
end

H.describe("Targeting", function()
	H.it("AC-3 escolhe o inimigo vivo mais avançado dentro do alcance", function()
		local list = { enemy(10, 5, 5), enemy(10, 8, 8), enemy(10, 3, 3) }
		H.expect(Targeting.pick(tower, list)).toBe(list[2])
	end)

	H.it("AC-3 ignora inimigos mortos (vida 0)", function()
		local list = { enemy(0, 9, 9), enemy(10, 4, 4) }
		H.expect(Targeting.pick(tower, list)).toBe(list[2])
	end)

	H.it("AC-3 ignora inimigos fora do alcance", function()
		local list = { enemy(10, 50, 50), enemy(10, 2, 2) }
		H.expect(Targeting.pick(tower, list)).toBe(list[2])
	end)

	H.it("AC-3 nenhum inimigo válido devolve nil", function()
		H.expect(Targeting.pick(tower, { enemy(10, 50, 50) })).toBeNil()
		H.expect(Targeting.pick(tower, { enemy(0, 1, 1) })).toBeNil()
		H.expect(Targeting.pick(tower, {})).toBeNil()
	end)

	H.it("AC-3 limite do alcance (distância exata) conta como dentro", function()
		local list = { enemy(10, 7, 10) }
		H.expect(Targeting.pick(tower, list)).toBe(list[1])
	end)

	H.it("AC-3 'mais avançado' usa a distância percorrida, não a posição", function()
		local near = enemy(10, 2, 9)
		local far = enemy(10, 7, 1)
		H.expect(Targeting.pick(tower, { near, far })).toBe(far)
	end)
end)

return nil
