--!strict
local H = require("./harness")
local Stages = require("../src/shared/Stages")
local StagesConfig = require("../src/shared/Config/Stages")
local Enemies = require("../src/shared/Config/Enemies")
local WavesConfig = require("../src/shared/Config/Waves")

local MAPS = { "praia", "floresta", "cidade" }

local function isBoss(id: string): boolean
	local d = Enemies[id]
	return d ~= nil and d.boss == true
end

-- Chefão presente na última onda da fase (nil se não houver).
local function lastBossId(def: any): string?
	local waves = def.waves
	for _, g in waves[#waves] do
		if isBoss(g.enemy) then
			return g.enemy
		end
	end
	return nil
end

-- Soma da vida de todos os inimigos da fase × healthMult.
local function difficulty(def: any): number
	local total = 0
	for _, wave in def.waves do
		for _, g in wave do
			total += Enemies[g.enemy].health * g.count
		end
	end
	return total * def.healthMult
end

H.describe("Stages", function()
	H.it("AC-1 Stages.get devolve ondas e multiplicadores da fase", function()
		local def = Stages.get("praia", 1)
		H.expect(def ~= nil).toBe(true)
		H.expect(#def.waves).toBe(14)
		H.expect(def.healthMult).toBe(0.6)
		H.expect(def.speedMult).toBe(0.9)
	end)

	H.it("AC-1 cada fase de cada mapa tem ondas preenchidas (sem buracos)", function()
		for _, mapId in MAPS do
			for stage = 1, 5 do
				local def = Stages.get(mapId, stage)
				H.expect(def ~= nil).toBe(true)
				local count = #def.waves
				H.expect(count >= 14).toBe(true)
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

	H.it("AC-1 dificuldade total (vida somada × healthMult) cresce de fase em fase em cada mundo", function()
		for _, mapId in MAPS do
			local prev = -1
			for stage = 1, 5 do
				local d = difficulty(Stages.get(mapId, stage))
				H.expect(d > prev).toBe(true)
				prev = d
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

	H.it("AC-2 a última onda de cada fase contém um chefão (boss = true)", function()
		for _, mapId in MAPS do
			for stage = 1, 5 do
				H.expect(lastBossId(Stages.get(mapId, stage)) ~= nil).toBe(true)
			end
		end
	end)

	H.it("AC-2 nenhuma onda antes da última tem chefão", function()
		for _, mapId in MAPS do
			for stage = 1, 5 do
				local waves = Stages.get(mapId, stage).waves
				for w = 1, #waves - 1 do
					for _, g in waves[w] do
						H.expect(isBoss(g.enemy)).toBe(false)
					end
				end
			end
		end
	end)

	H.it("AC-2 fases 1 a 4 têm chefão da fase; fase 5 tem chefão do mundo (worldBoss)", function()
		for _, mapId in MAPS do
			for stage = 1, 5 do
				local id = lastBossId(Stages.get(mapId, stage))
				H.expect(id ~= nil).toBe(true)
				H.expect(Enemies[id :: string].worldBoss == true).toBe(stage == 5)
			end
		end
	end)

	H.it("AC-2 a última onda tem escoltas além do chefão (borda: não é só o chefão)", function()
		for _, mapId in MAPS do
			local waves = Stages.get(mapId, 1).waves
			H.expect(#waves[#waves] >= 2).toBe(true)
		end
	end)

	H.it("AC-3 Config/Enemies tem 3 chefões de fase e 3 chefões do mundo", function()
		local phase, world = 0, 0
		for _, d in Enemies do
			if d.worldBoss == true then
				world += 1
			elseif d.boss == true then
				phase += 1
			end
		end
		H.expect(phase).toBe(3)
		H.expect(world).toBe(3)
	end)

	H.it("AC-3 cada mundo usa 1 chefão de fase (fase 1) e 1 chefão do mundo (fase 5), distintos", function()
		local seen: { [string]: boolean } = {}
		for _, mapId in MAPS do
			local plan = StagesConfig.Plan[mapId]
			local phaseBoss = Enemies[plan[1].bossId]
			local worldBoss = Enemies[plan[5].bossId]
			H.expect(phaseBoss.boss == true and phaseBoss.worldBoss ~= true).toBe(true)
			H.expect(worldBoss.worldBoss == true).toBe(true)
			H.expect(seen[plan[1].bossId]).toBeNil()
			H.expect(seen[plan[5].bossId]).toBeNil()
			seen[plan[1].bossId] = true
			seen[plan[5].bossId] = true
		end
	end)

	H.it("AC-3 cada chefão tem scale numérico > 0 e nome não vazio", function()
		for _, d in Enemies do
			if d.boss == true then
				H.expect(type(d.scale)).toBe("number")
				H.expect((d.scale :: number) > 0).toBe(true)
				H.expect(#d.name > 0).toBe(true)
			end
		end
	end)

	H.it("AC-3 chefão do mundo é maior e mais forte que o chefão de fase do mesmo mundo", function()
		for _, mapId in MAPS do
			local plan = StagesConfig.Plan[mapId]
			local phaseBoss = Enemies[plan[1].bossId]
			local worldBoss = Enemies[plan[5].bossId]
			H.expect((worldBoss.scale :: number) > (phaseBoss.scale :: number)).toBe(true)
			H.expect(worldBoss.health > phaseBoss.health).toBe(true)
		end
	end)

	H.it("AC-3 chefão do mundo tira pelo menos metade da BaseHealth (baseDamage ≥ 10)", function()
		local half = WavesConfig.BaseHealth / 2
		for _, mapId in MAPS do
			local worldBoss = Enemies[StagesConfig.Plan[mapId][5].bossId]
			H.expect(worldBoss.baseDamage >= half).toBe(true)
		end
	end)

	H.it("AC-1 Stages.generate gera 14 ondas no mínimo, com a última = escoltas + chefão", function()
		local plan: StagesConfig.StagePlan =
			{ waveCount = 14, health = 1, speed = 1, bossId = "BossPraia", worldBoss = false }
		local waves = Stages.generate(plan, { MinWaves = 14, Enemies = Enemies })
		H.expect(#waves).toBe(14)
		H.expect(lastBossId({ waves = waves })).toBe("BossPraia")
		H.expect(#waves[14]).toBe(4)
	end)

	H.it("AC-1 Stages.generate recusa fase com menos ondas que MinWaves (13 < 14, borda)", function()
		local plan: StagesConfig.StagePlan =
			{ waveCount = 13, health = 1, speed = 1, bossId = "BossPraia", worldBoss = false }
		H.expect(function()
			Stages.generate(plan, { MinWaves = 14, Enemies = Enemies })
		end).toThrow()
	end)

	H.it("AC-2 Stages.generate recusa chefão inexistente ou que não é boss", function()
		local base = { waveCount = 14, health = 1, speed = 1, worldBoss = false }
		H.expect(function()
			Stages.generate({
				waveCount = base.waveCount,
				health = 1,
				speed = 1,
				bossId = "Nao-Existe",
				worldBoss = false,
			}, { MinWaves = 14, Enemies = Enemies })
		end).toThrow()
		H.expect(function()
			Stages.generate(
				{ waveCount = base.waveCount, health = 1, speed = 1, bossId = "Grunt", worldBoss = false },
				{ MinWaves = 14, Enemies = Enemies }
			)
		end).toThrow()
	end)

	H.it("AC-2 Stages.generate recusa worldBoss que não combina com o chefão", function()
		H.expect(function()
			Stages.generate(
				{ waveCount = 14, health = 1, speed = 1, bossId = "BossPraia", worldBoss = true },
				{ MinWaves = 14, Enemies = Enemies }
			)
		end).toThrow()
		H.expect(function()
			Stages.generate(
				{ waveCount = 14, health = 1, speed = 1, bossId = "BossPraiaMundo", worldBoss = false },
				{ MinWaves = 14, Enemies = Enemies }
			)
		end).toThrow()
	end)
end)

return nil
