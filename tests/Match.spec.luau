--!strict
local H = require("./harness")
local Match = require("../src/shared/Match")
local Stages = require("../src/shared/Stages")

-- Caminho de 10 studs; 1 slot. Intermissão de 8 s; onda 1 = 5 Grunts (1 de dano cada).
local function newMatch()
	return Match.new({ { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } }, { [1] = { x = 1, y = 0, z = 1 } })
end

-- Começa a onda seguinte e deixa todos os inimigos chegarem ao fim.
local function playWave(m)
	Match.step(m, 8)
	Match.step(m, 1000)
end

H.describe("Match", function()
	H.it("AC-6 inimigo que chega ao fim tira dano da base", function()
		local m = newMatch()
		Match.step(m, 8)
		H.expect(m.status).toBe("onda")
		Match.step(m, 1000)
		H.expect(m.baseHealth).toBe(20 - 5)
		H.expect(m.status).toBe("intermissao")
	end)

	H.it("AC-6 base chegando a 0 → derrota", function()
		local m = newMatch()
		m.baseHealth = 5
		playWave(m)
		H.expect(m.baseHealth).toBe(0)
		H.expect(m.status).toBe("derrota")
	end)

	H.it("AC-6 derrota é terminal (step não reabre a partida)", function()
		local m = newMatch()
		m.baseHealth = 1
		playWave(m)
		H.expect(m.status).toBe("derrota")
		Match.step(m, 100)
		H.expect(m.status).toBe("derrota")
	end)

	H.it("AC-6 onda 10 limpa → vitoria (ondas anteriores não dão vitória)", function()
		local m = newMatch()
		m.baseHealth = 100000
		for w = 1, 10 do
			playWave(m)
			H.expect(m.wave).toBe(w)
			if w < 10 then
				H.expect(m.status).toBe("intermissao")
			else
				H.expect(m.status).toBe("vitoria")
			end
		end
	end)

	H.it("AC-6 onda não termina enquanto há inimigos vivos", function()
		local m = newMatch()
		Match.step(m, 8)
		Match.step(m, 1)
		H.expect(m.status).toBe("onda")
		H.expect(#m.enemies > 0).toBe(true)
	end)

	H.it("T-3 Match usa a fase recebida (multiplicadores da fase)", function()
		local stage = { waves = {}, healthMult = 2, speedMult = 1.5 }
		local m = Match.new(
			{ { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
			{ [1] = { x = 1, y = 0, z = 1 } },
			stage
		)
		H.expect(m.stage.healthMult).toBe(2)
		H.expect(m.stage.speedMult).toBe(1.5)
	end)

	H.it("T-3 sem fase recebida usa multiplicadores 1 (Config fixo)", function()
		local m = newMatch()
		H.expect(m.stage.healthMult).toBe(1)
		H.expect(m.stage.speedMult).toBe(1)
	end)
end)

H.describe("Match melhorar e vender (009)", function()
	local path = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } }

	-- Jogador 1 com uma Tralelito (custo 50) no slot 1; jogador 2 existe e não tem torres.
	local function matchWithTower()
		local m = Match.new(path, { [1] = { x = 1, y = 0, z = 1 }, [2] = { x = 2, y = 0, z = 2 } })
		Match.addPlayer(m, 1)
		Match.addPlayer(m, 2)
		Match.place(m, 1, 1, "Tralelito")
		return m
	end

	-- Estado observável do slot 1 e das moedas do jogador 1 (para comparar antes/depois).
	local function snap(m)
		local t = m.towers[1]
		return {
			coins = m.coins[1],
			level = if t then t.level else nil,
			spent = if t then t.spent else nil,
			range = if t then t.range else nil,
			owner = if t then t.owner else nil,
		}
	end

	H.it("AC-3 melhorar slot vazio é recusado sem mudar nada", function()
		local m = Match.new(path, { [1] = { x = 1, y = 0, z = 1 } })
		Match.addPlayer(m, 1)
		local before = snap(m)
		local ok, reason, ev = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-vazio")
		H.expect(ev).toBeNil()
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-3 slotId que não é número é recusado como slot-vazio (borda)", function()
		local m = matchWithTower()
		local before = snap(m)
		local ok, reason = Match.upgrade(m, 1, "1")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-vazio")
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-3 melhorar torre de outro jogador é recusado sem mudar nada", function()
		local m = matchWithTower()
		local before = snap(m)
		local ok, reason, ev = Match.upgrade(m, 2, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-e-dono")
		H.expect(ev).toBeNil()
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-3 torre no nível máximo é recusada sem mudar nada", function()
		local m = matchWithTower()
		m.coins[1] = 1000
		Match.upgrade(m, 1, 1)
		Match.upgrade(m, 1, 1)
		H.expect(m.towers[1].level).toBe(3)
		local before = snap(m)
		local ok, reason = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nivel-maximo")
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-3 sem moedas suficientes (34 < 35) é recusado sem mudar nada", function()
		local m = matchWithTower()
		m.coins[1] = 34
		local before = snap(m)
		local ok, reason = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("sem-moedas")
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-3 com moedas exatas (35 = custo) aceita a melhoria (borda)", function()
		local m = matchWithTower()
		m.coins[1] = 35
		local ok, reason = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(m.coins[1]).toBe(0)
	end)

	H.it("AC-3 melhoria aceita cobra, sobe o nível e devolve evento upgraded", function()
		local m = matchWithTower()
		H.expect(m.coins[1]).toBe(50)
		local ok, reason, ev = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(ev).toBeTruthy()
		H.expect(ev.kind).toBe("upgraded")
		H.expect(ev.owner).toBe(1)
		H.expect(m.coins[1]).toBe(15)
		H.expect(m.towers[1].level).toBe(2)
		H.expect(m.towers[1].spent).toBe(85)
	end)

	H.it("AC-4 vender devolve 60% do gasto (colocação de 50 → 30)", function()
		local m = matchWithTower()
		local ok, reason, ev = Match.sell(m, 1, 1)
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(ev).toBeTruthy()
		H.expect(ev.kind).toBe("sold")
		H.expect(ev.amount).toBe(30)
		H.expect(m.coins[1]).toBe(80)
	end)

	H.it("AC-4 vender após 2 melhorias devolve 60% de colocação + melhorias (145 → 87)", function()
		local m = matchWithTower()
		m.coins[1] = 1000
		Match.upgrade(m, 1, 1)
		Match.upgrade(m, 1, 1)
		H.expect(m.towers[1].spent).toBe(145)
		local ok, _, ev = Match.sell(m, 1, 1)
		H.expect(ok).toBe(true)
		H.expect(ev.amount).toBe(87)
		-- 1000 - 35 - 60 + 87
		H.expect(m.coins[1]).toBe(992)
	end)

	H.it("AC-4 vender com arredondado para baixo (Sapatino 70 + 49 = 119 → 71)", function()
		local m = Match.new(path, { [1] = { x = 1, y = 0, z = 1 } })
		Match.addPlayer(m, 1)
		m.coins[1] = 1000
		Match.place(m, 1, 1, "Sapatino")
		Match.upgrade(m, 1, 1)
		local _, _, ev = Match.sell(m, 1, 1)
		H.expect(ev.amount).toBe(71)
	end)

	H.it("AC-4 vender libera o slot", function()
		local m = matchWithTower()
		Match.sell(m, 1, 1)
		H.expect(m.towers[1]).toBeNil()
	end)

	H.it("AC-4 vender slot vazio é recusado sem mudar nada", function()
		local m = Match.new(path, { [1] = { x = 1, y = 0, z = 1 } })
		Match.addPlayer(m, 1)
		local before = snap(m)
		local ok, reason, ev = Match.sell(m, 1, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-vazio")
		H.expect(ev).toBeNil()
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-4 vender torre de outro jogador é recusado sem mudar nada", function()
		local m = matchWithTower()
		local before = snap(m)
		local ok, reason, ev = Match.sell(m, 2, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-e-dono")
		H.expect(ev).toBeNil()
		H.expect(snap(m)).toEqual(before)
		H.expect(m.towers[1]).toBeTruthy()
	end)

	H.it("AC-5 depois de vender, o slot aceita uma torre nova", function()
		local m = matchWithTower()
		Match.sell(m, 1, 1)
		local ok, reason = Match.place(m, 1, 1, "Tralelito")
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(m.towers[1].owner).toBe(1)
		H.expect(m.towers[1].level).toBe(1)
		H.expect(m.towers[1].spent).toBe(50)
	end)

	H.it(
		"AC-5 sequência pseudoaleatória (semente fixa) de colocar/melhorar/vender nunca deixa moedas negativas",
		function()
			-- Park-Miller: gerador determinístico, sem math.random.
			local function run(startCoins: number): (number, number, number)
				local seed = 12345
				local function rnd(n: number): number
					seed = (seed * 16807) % 2147483647
					return seed % n
				end

				local m = Match.new(path, {
					[1] = { x = 1, y = 0, z = 1 },
					[2] = { x = 2, y = 0, z = 2 },
					[3] = { x = 3, y = 0, z = 3 },
				})
				Match.addPlayer(m, 1)
				m.coins[1] = startCoins
				local upgrades, sells, places = 0, 0, 0
				for _ = 1, 500 do
					local slot = rnd(3) + 1
					local action = rnd(3)
					if action == 0 then
						if Match.place(m, 1, slot, "Tralelito") then
							places += 1
						end
					elseif action == 1 then
						if Match.upgrade(m, 1, slot) then
							upgrades += 1
						end
					else
						if Match.sell(m, 1, slot) then
							sells += 1
						end
					end
					H.expect(m.coins[1] >= 0).toBe(true)
				end
				return places, upgrades, sells
			end

			-- com pouco dinheiro (100) a sequência bate em "sem-moedas" e não pode ficar negativa
			run(100)
			-- com dinheiro de sobra, as três ações têm que acontecer, senão o teste não prova nada
			local places, upgrades, sells = run(1000)
			H.expect(places > 0 and upgrades > 0 and sells > 0).toBe(true)
		end
	)
end)

-- AC-4 (010): caminho real da Praia e "jogador simples" que coloca torres em posições fixas
-- (10 slots: 2 iniciais + lista de 8) e melhora as torres. Uma colocação por onda, se houver moedas.
H.describe("Match fase 1-1 e 1-2 (010 AC-4)", function()
	local WAYPOINTS = {
		{ x = -90, y = 0, z = -30 },
		{ x = -30, y = 0, z = -30 },
		{ x = -30, y = 0, z = 30 },
		{ x = 30, y = 0, z = 30 },
		{ x = 30, y = 0, z = -20 },
		{ x = 85, y = 0, z = -20 },
	}
	-- slots 1 e 2 = torres iniciais; 3..10 = lista fixa de colocações (um de cada lado de cada segmento)
	local SLOTS = {
		[1] = { x = -60, y = 0, z = -21 },
		[2] = { x = 0, y = 0, z = 21 },
		[3] = { x = -60, y = 0, z = -39 },
		[4] = { x = -39, y = 0, z = 0 },
		[5] = { x = -21, y = 0, z = 0 },
		[6] = { x = 21, y = 0, z = 5 },
		[7] = { x = 39, y = 0, z = 5 },
		[8] = { x = 0, y = 0, z = 39 },
		[9] = { x = 57.5, y = 0, z = -11 },
		[10] = { x = 57.5, y = 0, z = -29 },
	}
	local MAX_STEPS = 200000

	-- Joga a fase inteira; devolve o estado final e a onda em que terminou.
	local function play(mapId: string, stage: number)
		local m = Match.new(WAYPOINTS, SLOTS, Stages.get(mapId, stage))
		Match.addPlayer(m, 1)
		H.expect(Match.place(m, 1, 1, "Tralelito")).toBe(true)
		H.expect(Match.place(m, 1, 2, "Tralelito")).toBe(true)
		local nextSlot = 3
		local handled = -1
		local steps = 0
		while m.status ~= "vitoria" and m.status ~= "derrota" and steps < MAX_STEPS do
			if m.status == "intermissao" and handled ~= m.wave then
				handled = m.wave
				if nextSlot <= 10 and Match.place(m, 1, nextSlot, "Tralelito") then
					nextSlot += 1
				end
				for slot = 1, 10 do
					Match.upgrade(m, 1, slot)
				end
			end
			Match.step(m, 0.1)
			steps += 1
		end
		return m
	end

	H.it("AC-4 1-1 com o jogador simples vence perdendo no máximo 20% da base", function()
		local m = play("praia", 1)
		H.expect(m.status).toBe("vitoria")
		H.expect(m.baseHealth >= m.baseMax * 0.8).toBe(true)
	end)

	H.it("AC-4 1-2 com o jogador simples é vencida", function()
		local m = play("praia", 2)
		H.expect(m.status).toBe("vitoria")
	end)
end)

return nil
