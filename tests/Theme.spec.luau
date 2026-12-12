--!strict
local H = require("./harness")
local Theme = require("../src/shared/Config/Theme")

H.describe("Theme", function()
	H.it("AC-1 define paleta, tamanhos e arredondamento", function()
		for _, name in { "primary", "success", "danger", "gold", "diamond", "background" } do
			H.expect(Theme.Colors[name] ~= nil).toBe(true)
		end
		H.expect(Theme.CornerRadius > 0).toBe(true)
		H.expect(Theme.MinButtonHeight >= 56).toBe(true)
		H.expect(Theme.MaxDamageNumbers).toBe(30)
	end)

	H.it("AC-1 texto branco sobre cada cor de botão (e o topo do gradiente) tem contraste ≥ 3", function()
		for _, name in Theme.ButtonColors do
			local base = Theme.Colors[name]
			H.expect(Theme.contrast(Theme.Colors.text, base) >= Theme.MinContrast).toBe(true)
			local top = Theme.lighten(base, Theme.GradientLighten)
			H.expect(Theme.contrast(Theme.Colors.text, top) >= Theme.MinContrast).toBe(true)
		end
	end)

	H.it("contraste: branco/preto = 21 e simétrico", function()
		local w, k = { r = 255, g = 255, b = 255 }, { r = 0, g = 0, b = 0 }
		H.expect(Theme.contrast(w, k)).toBeCloseTo(21, 0.01)
		H.expect(Theme.contrast(k, w)).toBeCloseTo(21, 0.01)
		H.expect(Theme.contrast(w, w)).toBeCloseTo(1, 0.001)
	end)
end)

return nil
