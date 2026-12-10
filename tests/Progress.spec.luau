--!strict
local H = require("./harness")
local Progress = require("../src/shared/Progress")
local StagesConfig = require("../src/shared/Config/Stages")

-- Perfil novo: só a 1-1 liberada (mesmo default de Profile: stages = { StarterStage = true }).
local function newProfile(): any
	return { diamonds = 0, stages = { ["1-1"] = true }, stars = {} }
end

H.describe("Progress", function()
	H.it("AC-3 perfil novo: só 1-1 liberada", function()
		local p = newProfile()
		H.expect(Progress.isUnlocked(p, "praia", 1)).toBe(true)
		H.expect(Progress.isUnlocked(p, "praia", 2)).toBe(false)
		H.expect(Progress.isUnlocked(p, "floresta", 1)).toBe(false)
		H.expect(Progress.isUnlocked(p, "cidade", 1)).toBe(false)
	end)

	H.it("AC-3 perfil novo: estrelas de todas as fases são 0", function()
		local p = newProfile()
		H.expect(Progress.stars(p, "praia", 1)).toBe(0)
		H.expect(Progress.stars(p, "praia", 2)).toBe(0)
	end)

	H.it("AC-3 fase inexistente nunca está liberada nem tem estrelas", function()
		local p = newProfile()
		H.expect(Progress.isUnlocked(p, "praia", 6)).toBe(false)
		H.expect(Progress.isUnlocked(p, "nao-existe", 1)).toBe(false)
		H.expect(Progress.stars(p, "praia", 6)).toBe(0)
		H.expect(Progress.stars(p, "nao-existe", 1)).toBe(0)
	end)

	H.it("AC-3 perfil sem tabelas (stages/stars ausentes) não quebra", function()
		local p: any = {}
		H.expect(Progress.isUnlocked(p, "praia", 1)).toBe(false)
		H.expect(Progress.stars(p, "praia", 1)).toBe(0)
	end)

	H.it("AC-3 perfil avançado: estrelas e liberações lidas corretamente", function()
		local p: any = {
			stages = { ["1-1"] = true, ["1-2"] = true, ["1-3"] = true, ["2-1"] = true },
			stars = { ["1-1"] = 3, ["1-2"] = 1 },
		}
		H.expect(Progress.isUnlocked(p, "praia", 3)).toBe(true)
		H.expect(Progress.isUnlocked(p, "praia", 4)).toBe(false)
		H.expect(Progress.isUnlocked(p, "floresta", 1)).toBe(true)
		H.expect(Progress.isUnlocked(p, "floresta", 2)).toBe(false)
		H.expect(Progress.stars(p, "praia", 1)).toBe(3)
		H.expect(Progress.stars(p, "praia", 2)).toBe(1)
		H.expect(Progress.stars(p, "praia", 3)).toBe(0)
	end)

	H.it("AC-2 vitória libera a fase seguinte", function()
		local p = newProfile()
		Progress.complete(p, "praia", 1, 2)
		H.expect(Progress.isUnlocked(p, "praia", 2)).toBe(true)
		H.expect(Progress.isUnlocked(p, "praia", 3)).toBe(false)
	end)

	H.it("AC-2 fase 5 libera a fase 1 do mapa seguinte", function()
		local p: any = {
			stages = { ["1-1"] = true, ["1-2"] = true, ["1-3"] = true, ["1-4"] = true, ["1-5"] = true },
			stars = {},
		}
		Progress.complete(p, "praia", 5, 3)
		H.expect(p.stages["2-1"]).toBe(true)
		H.expect(Progress.isUnlocked(p, "floresta", 1)).toBe(true)
		H.expect(Progress.isUnlocked(p, "floresta", 2)).toBe(false)
	end)

	H.it("AC-2 última fase do último mapa não quebra nem libera nada extra", function()
		local p: any = { stages = {}, stars = {} }
		local d = Progress.complete(p, "cidade", 5, 3)
		H.expect(d).toBe(StagesConfig.FirstClear[5])
		H.expect(p.stages["4-1"]).toBeNil()
	end)

	H.it("AC-2 guarda o maior número de estrelas (não diminui)", function()
		local p = newProfile()
		Progress.complete(p, "praia", 1, 3)
		Progress.complete(p, "praia", 1, 1)
		H.expect(Progress.stars(p, "praia", 1)).toBe(3)
	end)

	H.it("AC-2 guarda estrelas maiores em revanche", function()
		local p = newProfile()
		Progress.complete(p, "praia", 1, 1)
		Progress.complete(p, "praia", 1, 2)
		H.expect(Progress.stars(p, "praia", 1)).toBe(2)
	end)

	H.it("AC-2 estrelas são limitadas a 1..3", function()
		local p = newProfile()
		Progress.complete(p, "praia", 1, 9)
		H.expect(Progress.stars(p, "praia", 1)).toBe(3)
		local q = newProfile()
		Progress.complete(q, "praia", 2, 0)
		H.expect(Progress.stars(q, "praia", 2)).toBe(1)
	end)

	H.it("AC-2 primeira vitória devolve FirstClear[fase]", function()
		local p = newProfile()
		H.expect(Progress.complete(p, "praia", 1, 3)).toBe(StagesConfig.FirstClear[1])
		H.expect(Progress.complete(p, "praia", 1, 3)).toBe(StagesConfig.RepeatClear)
	end)

	H.it("AC-2 diamantes de cada fase na primeira vitória batem com FirstClear", function()
		for stage = 1, 5 do
			local p: any = { stages = { ["1-" .. stage] = true }, stars = {} }
			H.expect(Progress.complete(p, "praia", stage, 1)).toBe(StagesConfig.FirstClear[stage])
		end
	end)

	H.it("AC-2 vitória repetida devolve RepeatClear", function()
		local p: any = { stages = { ["1-2"] = true }, stars = { ["1-2"] = 2 } }
		H.expect(Progress.complete(p, "praia", 2, 2)).toBe(StagesConfig.RepeatClear)
	end)

	H.it("AC-2 complete não altera profile.diamonds (só devolve o valor)", function()
		local p = newProfile()
		Progress.complete(p, "praia", 1, 3)
		H.expect(p.diamonds).toBe(0)
	end)

	H.it("AC-2 fase/mapa inválido → devolve 0 e não muda o perfil", function()
		local p = newProfile()
		H.expect(Progress.complete(p, "praia", 6, 3)).toBe(0)
		H.expect(Progress.complete(p, "nao-existe", 1, 3)).toBe(0)
		H.expect(Progress.isUnlocked(p, "praia", 2)).toBe(false)
		H.expect(p.stages["1-6"]).toBeNil()
	end)
end)

return nil
