--!strict
local H = require("./harness")
local Remotes = require("../src/shared/Remotes")

H.describe("Remotes", function()
	H.it("não tem nomes repetidos", function()
		local seen = {}
		for _, list in { Remotes.Events, Remotes.Functions } do
			for _, name in list do
				H.expect(seen[name]).toBeNil()
				seen[name] = true
			end
		end
	end)
end)

return nil
