--!strict
local H = require("./harness")
local Path = require("../src/shared/Path")

local L = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 }, { x = 10, y = 10, z = 0 } }

H.describe("Path", function()
	H.it("AC-2 positionAt interpola sobre o caminho", function()
		local p = Path.positionAt(L, 5)
		H.expect(p.x).toBeCloseTo(5)
		H.expect(p.y).toBeCloseTo(0)
		p = Path.positionAt(L, 15)
		H.expect(p.x).toBeCloseTo(10)
		H.expect(p.y).toBeCloseTo(5)
		p = Path.positionAt(L, 10)
		H.expect(p.x).toBeCloseTo(10)
		H.expect(p.y).toBeCloseTo(0)
	end)

	H.it("AC-2 interpola em segmento diagonal", function()
		local p = Path.positionAt({ { x = 0, y = 0, z = 0 }, { x = 3, y = 4, z = 0 } }, 2.5)
		H.expect(p.x).toBeCloseTo(1.5)
		H.expect(p.y).toBeCloseTo(2)
	end)

	H.it("AC-2 distância ≥ comprimento devolve o fim", function()
		H.expect(Path.length(L)).toBeCloseTo(20)
		local p = Path.positionAt(L, 20)
		H.expect(p.x).toBeCloseTo(10)
		H.expect(p.y).toBeCloseTo(10)
		p = Path.positionAt(L, 21)
		H.expect(p.x).toBeCloseTo(10)
		H.expect(p.y).toBeCloseTo(10)
		p = Path.positionAt(L, 1000)
		H.expect(p.y).toBeCloseTo(10)
	end)

	H.it("AC-2 distância ≤ 0 devolve o início", function()
		local p = Path.positionAt(L, 0)
		H.expect(p.x).toBeCloseTo(0)
		H.expect(p.y).toBeCloseTo(0)
		p = Path.positionAt(L, -5)
		H.expect(p.x).toBeCloseTo(0)
		H.expect(p.y).toBeCloseTo(0)
	end)

	H.it("AC-2 caminho vazio gera erro", function()
		H.expect(function()
			Path.positionAt({}, 1)
		end).toThrow()
	end)
end)

return nil
