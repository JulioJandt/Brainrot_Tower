--!strict
local H = require("./harness")
local Stages = require("../src/shared/Stages")
local StagesConfig = require("../src/shared/Config/Stages")

local MAPS = { "praia", "floresta", "cidade" }

H.describe("Stages", function()
	H.it("AC-1 Stages.get devolve ondas e multiplicadores da fase", function()
		local def = Stages.get("praia", 1)
		H.expect(def ~= nil).toBe(true)
		H.expect(#def.waves).toBe(3)
		H.expect(def.healthMult).toBe(0.6)
		H.expect(def.speedMult).toBe(0.9)
	end)

	H.it("AC-1 cada fase de cada mapa tem ondas preenchidas (sem buracos)", function()
		for _, mapId in MAPS do
			for stage = 1, 5 do
				local def = Stages.get(mapId, stage)
				H.expect(def ~= nil).toBe(true)
				local count = #def.waves
				H.expect(count >= 3).toBe(true)
				for w = 1, count do
					H.expect(def.waves[w] ~= nil).toBe(true)
				end
			end
		end
	end)

	H.it("AC-1 cada mapa tem 5 fases (fase 6 e 0 não existem)", function()
		for _, mapId in MAPS do
			H.expect(Stages.get(mapId, 5) ~= nil).toBe(true)
			H.expect(Stages.get(mapId, 6)).toBeNil()
			H.expect(Stages.get(mapId, 0)).toBeNil()
		end
	end)

	H.it("AC-1 fase inexistente (mapa desconhecido, negativo, fracionária) → nil", function()
		H.expect(Stages.get("nao-existe", 1)).toBeNil()
		H.expect(Stages.get("praia", -1)).toBeNil()
		H.expect(Stages.get("praia", 1.5)).toBeNil()
		H.expect(Stages.get("", 1)).toBeNil()
	end)

	H.it("AC-1 tipos inválidos não quebram (nil, número como mapa) → nil", function()
		H.expect(Stages.get(nil, 1)).toBeNil()
		H.expect(Stages.get(1, 1)).toBeNil()
		H.expect(Stages.get("praia", nil)).toBeNil()
		H.expect(Stages.get("praia", "1")).toBeNil()
	end)

	H.it("AC-1 fases ficam mais difíceis em sequência (vida, velocidade e nº de ondas)", function()
		for _, mapId in MAPS do
			for stage = 1, 4 do
				local a = Stages.get(mapId, stage)
				local b = Stages.get(mapId, stage + 1)
				H.expect(a ~= nil and b ~= nil).toBe(true)
				H.expect(b.healthMult > a.healthMult).toBe(true)
				H.expect(b.speedMult >= a.speedMult).toBe(true)
				H.expect(#b.waves >= #a.waves).toBe(true)
			end
		end
	end)

	H.it("AC-1 fases 1-1 e 1-2 são bem fáceis (vida abaixo de 1×)", function()
		H.expect(Stages.get("praia", 1).healthMult < 1).toBe(true)
		H.expect(Stages.get("praia", 2).healthMult < 1).toBe(true)
	end)

	H.it("AC-1 Config/Stages tem diamantes para as 5 fases e repetição", function()
		H.expect(#StagesConfig.FirstClear).toBe(5)
		for i = 2, 5 do
			H.expect(StagesConfig.FirstClear[i] > StagesConfig.FirstClear[i - 1]).toBe(true)
		end
		H.expect(StagesConfig.RepeatClear > 0).toBe(true)
		H.expect(StagesConfig.RepeatClear < StagesConfig.FirstClear[1]).toBe(true)
	end)
end)

return nil
