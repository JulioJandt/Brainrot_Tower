--!strict
local H = require("./harness")
local Waves = require("../src/shared/Waves")
local Path = require("../src/shared/Path")
local Match = require("../src/shared/Match")

H.describe("Núcleo (smoke)", function()
	H.it("Waves.build e erro", function()
		H.expect(#Waves.build(1) > 0).toBe(true)
		H.expect(function()
			Waves.build(99)
		end).toThrow()
	end)
	H.it("Path.positionAt", function()
		local wp = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } }
		H.expect(Path.positionAt(wp, 5).x).toBe(5)
		H.expect(Path.positionAt(wp, 50).x).toBe(10)
	end)
	H.it("Match place", function()
		local m = Match.new(
			{ { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
			{ [1] = { x = 1, y = 0, z = 1 } }
		)
		Match.addPlayer(m, 1)
		H.expect((Match.place(m, 1, 1, "Tralelito"))).toBe(true)
		H.expect((Match.place(m, 1, 1, "Tralelito"))).toBe(false)
	end)
end)

return nil
