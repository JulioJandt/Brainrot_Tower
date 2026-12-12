--!strict
local H = require("./harness")
local Match = require("../src/shared/Match")
local Stages = require("../src/shared/Stages")
local Brainrots = require("../src/shared/Brainrots")
local AttacksConfig = require("../src/shared/Config/Attacks")

-- Mapa de teste: caminho reto ao longo de x (z = 0); chão de 200x200; sem lugares altos.
local MAP = {
	bounds = { minX = -100, maxX = 100, minZ = -100, maxZ = 100 },
	waypoints = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
	platforms = {},
}

-- Coloca uma torre em (x, z) e devolve o id (ou nil, motivo).
local function put(m, towerId, x, z)
	return Match.placeAt(m, 1, x or 1, z or 10, towerId, MAP)
end

-- Caminho de 10 studs; 1 slot. Intermissão de 8 s; onda 1 = 5 Grunts (1 de dano cada).
local function newMatch()
	return Match.new(MAP.waypoints)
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
		local m = Match.new(MAP.waypoints, stage)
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
		local m = Match.new(path)
		Match.addPlayer(m, 1)
		Match.addPlayer(m, 2)
		put(m, "Tralelito")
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
		local m = Match.new(path)
		Match.addPlayer(m, 1)
		local before = snap(m)
		local ok, reason, ev = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-vazio")
		H.expect(ev).toBeNil()
		H.expect(snap(m)).toEqual(before)
	end)

	H.it("AC-3 id que não é número é recusado como slot-vazio (borda)", function()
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
		local m = Match.new(path)
		Match.addPlayer(m, 1)
		m.coins[1] = 1000
		put(m, "Sapatino")
		Match.upgrade(m, 1, 1)
		local _, _, ev = Match.sell(m, 1, 1)
		H.expect(ev.amount).toBe(71)
	end)

	H.it("AC-4 vender libera a área", function()
		local m = matchWithTower()
		Match.sell(m, 1, 1)
		H.expect(m.towers[1]).toBeNil()
	end)

	H.it("AC-4 vender slot vazio é recusado sem mudar nada", function()
		local m = Match.new(path)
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

	H.it("AC-5 depois de vender, a área fica livre para uma torre nova", function()
		local m = matchWithTower()
		Match.sell(m, 1, 1)
		local id, reason = put(m, "Tralelito")
		H.expect(id).toBe(2)
		H.expect(reason).toBeNil()
		H.expect(m.towers[1]).toBeNil()
		H.expect(m.towers[2].owner).toBe(1)
		H.expect(m.towers[2].level).toBe(1)
		H.expect(m.towers[2].spent).toBe(50)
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

				local m = Match.new(path)
				Match.addPlayer(m, 1)
				m.coins[1] = startCoins
				local ids: { [number]: number } = {} -- área (1..3) → id da torre que está nela
				local upgrades, sells, places = 0, 0, 0
				for _ = 1, 500 do
					local slot = rnd(3) + 1
					local action = rnd(3)
					if action == 0 then
						local id = put(m, "Tralelito", slot * 10, 10)
						if id then
							ids[slot] = id
							places += 1
						end
					elseif action == 1 then
						if Match.upgrade(m, 1, ids[slot] or 0) then
							upgrades += 1
						end
					else
						if Match.sell(m, 1, ids[slot] or 0) then
							ids[slot] = nil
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
-- (10 pontos: 2 iniciais + lista de 8) e melhora as torres. Uma colocação por onda, se houver moedas.
H.describe("Match fase 1-1 e 1-2 (010 AC-4)", function()
	local WAYPOINTS = {
		{ x = -90, y = 0, z = -30 },
		{ x = -30, y = 0, z = -30 },
		{ x = -30, y = 0, z = 30 },
		{ x = 30, y = 0, z = 30 },
		{ x = 30, y = 0, z = -20 },
		{ x = 85, y = 0, z = -20 },
	}
	-- pontos 1 e 2 = torres iniciais; 3..10 = lista fixa de colocações (um de cada lado de cada segmento)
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
	local PRAIA = {
		bounds = { minX = -150, maxX = 150, minZ = -150, maxZ = 150 },
		waypoints = WAYPOINTS,
		platforms = {},
	}
	local MAX_STEPS = 200000

	-- Joga a fase inteira; devolve o estado final e a onda em que terminou.
	local function play(mapId: string, stage: number)
		local m = Match.new(WAYPOINTS, Stages.get(mapId, stage))
		Match.addPlayer(m, 1)
		local ids: { number } = {}
		local function placeSpot(i: number): boolean
			local spot = SLOTS[i]
			local id = Match.placeAt(m, 1, spot.x, spot.z, "Tralelito", PRAIA)
			if id then
				table.insert(ids, id)
			end
			return id ~= nil
		end
		H.expect(placeSpot(1)).toBe(true)
		H.expect(placeSpot(2)).toBe(true)
		local nextSlot = 3
		local handled = -1
		local steps = 0
		while m.status ~= "vitoria" and m.status ~= "derrota" and steps < MAX_STEPS do
			if m.status == "intermissao" and handled ~= m.wave then
				handled = m.wave
				if nextSlot <= 10 and placeSpot(nextSlot) then
					nextSlot += 1
				end
				for _, id in ids do
					Match.upgrade(m, 1, id)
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

-- Ataques temáticos (012). Caminho reto em x; torres ground em z = -6, aéreas em z = 6 (lugar alto).
local ATK_PATH = { { x = 0, y = 0, z = 0 }, { x = 100, y = 0, z = 0 } }
local ATK_MAP = {
	bounds = { minX = -50, maxX = 150, minZ = -50, maxZ = 50 },
	waypoints = ATK_PATH,
	platforms = { { center = { x = 12, z = 6 }, size = { x = 8, z = 8 }, topY = 4 } },
}

-- Partida com moedas de sobra; a onda está ativa mas sem fila (inimigos são injetados pelo teste).
local function arena(): any
	local m = Match.new(ATK_PATH)
	Match.addPlayer(m, 1)
	m.coins[1] = 100000
	m.status = "onda"
	return m
end

-- Coloca uma torre do jogador 1 em (x, z) e sobe até `level`. Devolve o id da torre.
local function place(m: any, towerId: string, x: number, z: number, level: number?): number
	local id, reason = Match.placeAt(m, 1, x, z, towerId, ATK_MAP)
	assert(id ~= nil, `colocação de {towerId} recusada: {reason}`)
	for _ = 2, level or 1 do
		Match.upgrade(m, 1, id)
	end
	return id
end

-- Inimigo injetado no caminho (pos = (x, 0, 0)); speed 0 por padrão (parado).
local function foe(m: any, id: string, x: number, speed: number?): any
	local e = {
		uid = m.nextUid,
		id = id,
		health = 1e6,
		distance = x,
		speed = speed or 0,
		pos = { x = x, y = 0, z = 0 },
		slowUntil = 0,
		slowFactor = 1,
		stunUntil = 0,
		dots = {},
	}
	m.nextUid += 1
	table.insert(m.enemies, e)
	return e
end

-- Um passo que deixa a torre atirar uma vez e depois a trava (cooldown enorme).
local function fireOnce(m: any, dt: number)
	Match.step(m, dt)
	for _, t in m.towers do
		t.cooldown = 1e9
	end
end

local function attackEvents(events: { any }): { any }
	local out = {}
	for _, ev in events do
		if ev.kind == "attack" then
			table.insert(out, ev)
		end
	end
	return out
end

H.describe("Match ataques (012 AC-3)", function()
	H.it("AC-3 lentidão multiplica a velocidade pelo fator (Sapatino nv3 = 0.5)", function()
		local m = arena()
		local id = place(m, "Sapatino", 12, -6, 3)
		local e = foe(m, "Tank", 12, 6)
		fireOnce(m, 0.1)
		H.expect(m.towers[id] ~= nil).toBe(true)
		H.expect(e.slowFactor).toBe(0.5)
		H.expect(Match.effectiveSpeed(m, e)).toBeCloseTo(3, 1e-9)
		local before = e.distance
		Match.step(m, 0.1)
		H.expect(e.distance - before).toBeCloseTo(0.3, 1e-9)
	end)

	H.it("AC-3 lentidão expira quando a duração acaba", function()
		local m = arena()
		place(m, "Sapatino", 12, -6, 3)
		local e = foe(m, "Tank", 12, 6)
		fireOnce(m, 0.1)
		Match.step(m, 3.0) -- passa dos 2.5 s do efeito
		H.expect(Match.effectiveSpeed(m, e)).toBe(6)
	end)

	H.it("AC-3 lentidão não acumula: o efeito mais forte vale (0.4 vence 0.5 depois)", function()
		local m = arena()
		place(m, "Gelatino", 12, -6, 3) -- poça: fator 0.4 por 3 s
		local e = foe(m, "Tank", 12, 6)
		fireOnce(m, 0.1)
		H.expect(e.slowFactor).toBe(0.4)
		local untilBefore = e.slowUntil
		place(m, "Sapatino", 20, -6, 3) -- pisão: fator 0.5 (mais fraco)
		Match.step(m, 0.1)
		H.expect(e.slowFactor).toBe(0.4)
		H.expect(Match.effectiveSpeed(m, e)).toBeCloseTo(6 * 0.4, 1e-9)
		H.expect(e.slowUntil >= untilBefore).toBe(true)
	end)

	H.it("AC-3 chefão recebe metade da duração de lentidão (2.5 s → 1.25 s)", function()
		local m = arena()
		place(m, "Sapatino", 12, -6, 3)
		local tank = foe(m, "Tank", 10)
		local boss = foe(m, "BossPraia", 14)
		fireOnce(m, 0.1)
		H.expect(tank.slowUntil - m.clock).toBeCloseTo(2.5, 1e-9)
		H.expect(boss.slowUntil - m.clock).toBeCloseTo(1.25, 1e-9)
	end)

	H.it("AC-3 atordoamento para o inimigo durante a duração (Bananeli nv3 = 1 s)", function()
		local m = arena()
		place(m, "Bananeli", 12, -6, 3)
		local e = foe(m, "Tank", 12, 6)
		fireOnce(m, 0.1)
		H.expect(e.stunUntil - m.clock).toBeCloseTo(1, 1e-9)
		local d1 = e.distance
		Match.step(m, 0.4)
		H.expect(e.distance).toBe(d1)
		Match.step(m, 0.4)
		H.expect(e.distance).toBe(d1)
		Match.step(m, 0.4) -- clock passou de stunUntil: volta a andar
		H.expect(e.distance > d1).toBe(true)
	end)

	H.it("AC-3 atordoamento de chefão dura metade (1 s → 0.5 s)", function()
		local m = arena()
		place(m, "Bananeli", 12, -6, 3)
		local boss = foe(m, "BossPraia", 12, 2.5)
		fireOnce(m, 0.1)
		H.expect(boss.stunUntil - m.clock).toBeCloseTo(0.5, 1e-9)
	end)

	H.it("AC-3 dano por segundo soma ao longo do tempo (Dragonelli nv3: 60/s por 3 s = 180)", function()
		local m = arena()
		place(m, "Dragonelli", 12, 6, 3)
		local e = foe(m, "Tank", 12)
		fireOnce(m, 0.1)
		local h0 = e.health
		Match.step(m, 0.5)
		H.expect(e.health).toBeCloseTo(h0 - 30, 1e-6) -- 0.5 s × 60
		for _ = 1, 5 do
			Match.step(m, 0.5)
		end
		H.expect(e.health).toBeCloseTo(h0 - 180, 1e-6) -- 3 s no total, sem passar disso
		Match.step(m, 0.5)
		H.expect(e.health).toBeCloseTo(h0 - 180, 1e-6) -- efeito acabou
	end)

	H.it("AC-3 dot que mata dá a recompensa do inimigo ao dono, uma vez só", function()
		local m = arena()
		place(m, "Dragonelli", 12, 6, 3)
		local e = foe(m, "Tank", 12)
		fireOnce(m, 0.1)
		e.health = 70 -- dot de 60/s: morre no 3º passo de 0.5 s
		local coins0 = m.coins[1]
		Match.step(m, 0.5)
		Match.step(m, 0.5)
		H.expect(m.coins[1]).toBe(coins0)
		local events = Match.step(m, 0.5)
		local killed = false
		for _, ev in events do
			if ev.kind == "kill" and ev.enemy == e and ev.owner == 1 then
				killed = true
			end
		end
		H.expect(killed).toBe(true)
		H.expect(m.coins[1]).toBe(coins0 + 40) -- recompensa do Tank
		H.expect(e.health <= 0).toBe(true)
		Match.step(m, 0.5)
		H.expect(m.coins[1]).toBe(coins0 + 40)
	end)
end)

H.describe("Match ataques (012 AC-4)", function()
	H.it("AC-4 cada ataque emite evento attack com towerUid, vfx, level, origin e hits[{pos}]", function()
		local m = arena()
		local id = place(m, "Tralelito", 12, -6, 2)
		local a = foe(m, "Tank", 10)
		local b = foe(m, "Tank", 13)
		local events = attackEvents(Match.step(m, 0.1))
		H.expect(#events).toBe(1)
		local ev = events[1]
		H.expect(ev.towerUid).toBe(id)
		H.expect(ev.vfx).toBe(AttacksConfig.Kits.Tralelito[2].vfx)
		H.expect(ev.level).toBe(2)
		H.expect(ev.origin.x).toBe(12)
		H.expect(ev.origin.z).toBe(-6)
		H.expect(#ev.hits).toBe(2)
		local xs = { ev.hits[1].pos.x, ev.hits[2].pos.x }
		table.sort(xs)
		H.expect(xs[1]).toBe(a.pos.x)
		H.expect(xs[2]).toBe(b.pos.x)
	end)

	H.it("AC-4 sem alvo no alcance não emite attack (borda)", function()
		local m = arena()
		place(m, "Tralelito", 12, -6, 1)
		foe(m, "Tank", 90)
		H.expect(#attackEvents(Match.step(m, 0.1))).toBe(0)
	end)

	H.it("AC-4 respeita o cooldown entre ataques (Tralelito: 1 s)", function()
		local m = arena()
		place(m, "Tralelito", 12, -6, 1)
		foe(m, "Tank", 12)
		H.expect(#attackEvents(Match.step(m, 0.1))).toBe(1)
		H.expect(#attackEvents(Match.step(m, 0.5))).toBe(0)
		H.expect(#attackEvents(Match.step(m, 0.5))).toBe(1)
	end)

	-- Dano total de um ataque com 6 inimigos agrupados (x = 8..13), contando dot e sem mais tiros.
	local function totalDamage(towerId: string, level: number): number
		local m = arena()
		local air = (Brainrots.get(towerId) :: any).placement == "air"
		local id = place(m, towerId, 12, if air then 6 else -6, level)
		local foes = {}
		for x = 8, 13 do
			table.insert(foes, foe(m, "Tank", x))
		end
		Match.step(m, 0.1)
		m.towers[id].cooldown = 1e9
		for _ = 1, 8 do
			Match.step(m, 0.5)
		end
		local lost = 0
		for _, e in foes do
			lost += 1e6 - e.health
		end
		return lost
	end

	local IDS = {
		"Tralelito",
		"Pipoquini",
		"Sapatino",
		"Bananeli",
		"Gelatino",
		"Jacarelli",
		"Tamboreli",
		"Cafezini",
		"Pinguelli",
		"Sorvetoni",
		"Chantilina",
		"Dragonelli",
		"Tigrelli",
		"Arcobaleno",
	}
	for _, towerId in IDS do
		H.it(
			`AC-4 {towerId}: nível 3 rende mais dano total que o nível 2 (6 inimigos agrupados)`,
			function()
				local lvl2 = totalDamage(towerId, 2)
				local lvl3 = totalDamage(towerId, 3)
				H.expect(lvl3 > lvl2).toBe(true)
			end
		)
	end
end)

return nil
