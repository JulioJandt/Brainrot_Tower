--!strict
-- Testes de aceitação da spec 016 (mecânicas do gênero), escritos a partir da spec.
local H = require("./harness")
local Match = require("../src/shared/Match")
local Targeting = require("../src/shared/Targeting")
local Combat = require("../src/shared/Combat")
local Attacks = require("../src/shared/Attacks")
local Stages = require("../src/shared/Stages")
local Waves = require("../src/shared/Waves")
local Brainrots = require("../src/shared/Brainrots")
local Enemies = require("../src/shared/Config/Enemies")
local WavesConfig = require("../src/shared/Config/Waves")

local PATH = { { x = 0, y = 0, z = 0 }, { x = 100, y = 0, z = 0 } }
local BOUNDS = { minX = -50, maxX = 150, minZ = -50, maxZ = 50 }
local MAP: any = { bounds = BOUNDS, waypoints = PATH, platforms = {} }
-- Lugar alto (torres aéreas): plataforma centrada em (5, 8), 8x8, topo y=4.
local HIGH: any = {
	bounds = BOUNDS,
	waypoints = PATH,
	platforms = { { center = { x = 5, z = 8 }, size = { x = 8, z = 8 }, topY = 4 } },
}

-- Inimigo para Targeting puro (sem Match).
local function enemy(health: number, distance: number, x: number, flags: { [string]: any }?): any
	local e: any = { health = health, distance = distance, pos = { x = x, y = 0, z = 0 } }
	for k, v in flags or {} do
		e[k] = v
	end
	return e
end

-- Torre para Targeting/Attacks puros.
local function shooter(range: number, mode: string?, extra: { [string]: any }?): any
	local t: any = { pos = { x = 0, y = 0, z = 0 }, range = range, damage = 10, mode = mode }
	for k, v in extra or {} do
		t[k] = v
	end
	return t
end

local function kit(kind: string, extra: { [string]: any }?): any
	local k: any = { kind = kind, vfx = "teste", anim = "lunge" }
	for key, v in extra or {} do
		k[key] = v
	end
	return k
end

-- Partida com moedas de sobra (sem Match.step ainda).
local function newMatch(map: any, stage: any?): any
	local m: any = Match.new(map.waypoints, stage)
	Match.addPlayer(m, 1)
	m.coins[1] = 100000
	return m
end

local function place(m: any, owner: number, towerId: string, x: number, z: number, map: any): number
	local id, reason = Match.placeAt(m, owner, x, z, towerId, map)
	assert(id ~= nil, `colocação de {towerId} em ({x}, {z}) recusada: {reason}`)
	return id :: number
end

-- Ajusta o alcance da torre (só para o teste não depender do alcance do balanceamento).
local function reach(m: any, id: number, range: number)
	m.towers[id].range = range
end

-- Inimigo injetado no caminho (speed 0: parado).
local function inject(m: any, id: string, x: number, health: number, flags: { [string]: any }?): any
	local e: any = {
		uid = m.nextUid,
		id = id,
		health = health,
		distance = x,
		speed = 0,
		pos = { x = x, y = 0, z = 0 },
		slowUntil = 0,
		slowFactor = 1,
		stunUntil = 0,
		dots = {},
	}
	for k, v in flags or {} do
		e[k] = v
	end
	m.nextUid += 1
	table.insert(m.enemies, e)
	return e
end

-- ---------------------------------------------------------------- AC-1
H.describe("016 AC-1 modo de alvo", function()
	H.it("AC-1 primeiro escolhe o inimigo mais avançado (maior distance)", function()
		local a, b, c = enemy(10, 3, 3), enemy(10, 8, 8), enemy(10, 5, 5)
		H.expect(Targeting.pick(shooter(50), { a, b, c }, "primeiro")).toBe(b)
	end)

	H.it("AC-1 sem modo (nil) usa primeiro (padrão)", function()
		local a, b = enemy(10, 3, 3), enemy(10, 8, 8)
		H.expect(Targeting.pick(shooter(50), { a, b }, nil)).toBe(b)
	end)

	H.it("AC-1 modo desconhecido cai em primeiro (borda)", function()
		local a, b = enemy(10, 3, 3), enemy(10, 8, 8)
		H.expect(Targeting.pick(shooter(50), { a, b }, "xyz")).toBe(b)
	end)

	H.it("AC-1 ultimo escolhe o inimigo menos avançado (menor distance)", function()
		local a, b, c = enemy(10, 3, 3), enemy(10, 8, 8), enemy(10, 5, 5)
		H.expect(Targeting.pick(shooter(50), { a, b, c }, "ultimo")).toBe(a)
	end)

	H.it("AC-1 forte escolhe a maior vida atual", function()
		local a, b, c = enemy(30, 3, 3), enemy(90, 8, 8), enemy(50, 5, 5)
		H.expect(Targeting.pick(shooter(50), { a, b, c }, "forte")).toBe(b)
	end)

	H.it("AC-1 perto escolhe o inimigo mais perto da torre (não o mais avançado)", function()
		local far, near = enemy(10, 9, 40), enemy(10, 2, 5)
		H.expect(Targeting.pick(shooter(50), { far, near }, "perto")).toBe(near)
		H.expect(Targeting.pick(shooter(50), { far, near }, "primeiro")).toBe(far)
	end)

	H.it("AC-1 inimigo fora do alcance é ignorado em todo modo (borda)", function()
		local fora, dentro = enemy(10, 9, 60), enemy(10, 1, 5)
		for _, mode in { "primeiro", "ultimo", "forte", "perto" } do
			H.expect(Targeting.pick(shooter(50), { fora, dentro }, mode)).toBe(dentro)
		end
	end)

	H.it("AC-1 sem inimigos ou só fora do alcance → nil (borda)", function()
		H.expect(Targeting.pick(shooter(50), {}, "forte")).toBeNil()
		H.expect(Targeting.pick(shooter(5), { enemy(10, 9, 60) }, "ultimo")).toBeNil()
	end)

	H.it("AC-1 o modo vale para o multi: ultimo atinge os 2 menos avançados, nessa ordem", function()
		local a, b, c = enemy(10, 9, 9), enemy(10, 2, 2), enemy(10, 5, 5)
		local hits = Attacks.resolve(shooter(50, "ultimo"), { a, b, c }, kit("multi", { targets = 2 }))
		H.expect(#hits).toBe(2)
		H.expect(hits[1].enemy).toBe(b)
		H.expect(hits[2].enemy).toBe(c)
	end)

	H.it("AC-1 setTargeting: dono troca o modo e a torre guarda", function()
		local m = newMatch(MAP)
		local id = place(m, 1, "Tralelito", 5, 5, MAP)
		local ok, reason = Match.setTargeting(m, 1, id, "forte")
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(m.towers[id].targeting).toBe("forte")
	end)

	H.it("AC-1 setTargeting: outro jogador é recusado sem mudar nada", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		local id = place(m, 1, "Tralelito", 5, 5, MAP)
		local ok, reason = Match.setTargeting(m, 2, id, "ultimo")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-e-dono")
		H.expect(m.towers[id].targeting).toBe("primeiro")
	end)

	H.it("AC-1 setTargeting: modo inválido é recusado (borda)", function()
		local m = newMatch(MAP)
		local id = place(m, 1, "Tralelito", 5, 5, MAP)
		local ok, reason = Match.setTargeting(m, 1, id, "todos")
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("modo-invalido")
		H.expect(m.towers[id].targeting).toBe("primeiro")
	end)

	H.it("AC-1 setTargeting: slot vazio ou id que não é número é recusado (borda)", function()
		local m = newMatch(MAP)
		local ok1, r1 = Match.setTargeting(m, 1, 999, "forte")
		H.expect(ok1).toBe(false)
		H.expect(r1).toBe("slot-vazio")
		local ok2, r2 = Match.setTargeting(m, 1, "1", "forte")
		H.expect(ok2).toBe(false)
		H.expect(r2).toBe("slot-vazio")
	end)
end)

-- ---------------------------------------------------------------- AC-2
H.describe("016 AC-2 pular a espera", function()
	H.it("AC-2 não dá para pular antes da onda 1 (wave 0)", function()
		local m = newMatch(MAP)
		local ok, reason, skipped = Match.voteSkip(m, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-pode-pular")
		H.expect(skipped).toBe(false)
	end)

	H.it("AC-2 não dá para pular na última onda (borda)", function()
		local m = newMatch(MAP)
		m.wave = Waves.count(m.stage.waves)
		local ok, reason = Match.voteSkip(m, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-pode-pular")
	end)

	H.it("AC-2 não dá para pular durante a onda", function()
		local m = newMatch(MAP)
		m.wave = 1
		m.status = "onda"
		local ok, reason = Match.voteSkip(m, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-pode-pular")
	end)

	H.it("AC-2 solo: voto entre ondas começa a próxima já e paga o bônus (17 = 15 + 2×1)", function()
		local m = newMatch(MAP)
		m.wave = 1
		m.status = "intermissao"
		m.timer = WavesConfig.IntermissionTime
		local before = m.coins[1]
		local ok, _, skipped = Match.voteSkip(m, 1)
		H.expect(ok).toBe(true)
		H.expect(skipped).toBe(true)
		H.expect(Match.skipBonus(m)).toBe(17)
		Match.step(m, 0.05)
		H.expect(m.status).toBe("onda")
		H.expect(m.wave).toBe(2)
		H.expect(m.coins[1] - before).toBe(17)
	end)

	H.it("AC-2 bônus cresce com o número da onda (onda 4 → 23 = 15 + 2×4)", function()
		local m = newMatch(MAP)
		m.wave = 4
		H.expect(Match.skipBonus(m)).toBe(23)
	end)

	H.it("AC-2 um voto por jogador por intervalo (segundo voto é recusado)", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		Match.addPlayer(m, 3)
		m.wave = 1
		m.status = "intermissao"
		local ok1, _, s1 = Match.voteSkip(m, 1)
		H.expect(ok1).toBe(true)
		H.expect(s1).toBe(false)
		local ok2, reason2 = Match.voteSkip(m, 1)
		H.expect(ok2).toBe(false)
		H.expect(reason2).toBe("ja-votou")
	end)

	H.it("AC-2 com 3 jogadores, maioria (2 de 3) pula e paga a todos", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		Match.addPlayer(m, 3)
		m.wave = 1
		m.status = "intermissao"
		local before = { m.coins[1], m.coins[2], m.coins[3] }
		local _, _, s1 = Match.voteSkip(m, 1)
		H.expect(s1).toBe(false)
		local _, _, s2 = Match.voteSkip(m, 2)
		H.expect(s2).toBe(true)
		H.expect(m.coins[1] - before[1]).toBe(17)
		H.expect(m.coins[2] - before[2]).toBe(17)
		H.expect(m.coins[3] - before[3]).toBe(17)
	end)

	H.it("AC-2 com 2 jogadores, metade dos votos não basta (borda)", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		m.wave = 1
		m.status = "intermissao"
		local _, _, s1 = Match.voteSkip(m, 1)
		H.expect(s1).toBe(false)
		local _, _, s2 = Match.voteSkip(m, 2)
		H.expect(s2).toBe(true)
	end)

	H.it("AC-2 quem não está na partida não pode votar", function()
		local m = newMatch(MAP)
		m.wave = 1
		m.status = "intermissao"
		local ok, reason = Match.voteSkip(m, 9)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("fora-da-partida")
	end)

	H.it("AC-2 votos são zerados quando a próxima onda começa", function()
		local m = newMatch(MAP)
		m.wave = 1
		m.status = "intermissao"
		Match.voteSkip(m, 1)
		Match.step(m, 0.05)
		H.expect(m.status).toBe("onda")
		local k = next(m.skipVotes)
		H.expect(k).toBeNil()
	end)
end)

-- ---------------------------------------------------------------- AC-3
-- Uma onda de Grunts com 1 torre (100 studs de alcance); devolve (tempo real, moedas ganhas).
local function runWaveAt(speed: number): (number, number)
	local m = newMatch(MAP)
	local id = place(m, 1, "Tralelito", 5, 5, MAP)
	reach(m, id, 100)
	H.expect(Match.voteSpeed(m, 1, speed)).toBe(true)
	m.wave = 1
	m.queue = Waves.build(1)
	m.queueIndex = 1
	m.status = "onda"
	local before = m.coins[1]
	local dt = 0.05
	local real = 0
	while m.status == "onda" do
		Match.step(m, dt * m.speed)
		real += dt
		if real > 300 then
			error("onda não terminou em 300 s reais")
		end
	end
	H.expect(m.status).toBe("intermissao")
	return real, m.coins[1] - before
end

H.describe("016 AC-3 velocidade 2x", function()
	H.it("AC-3 solo: voto 2 muda para 2x e voto 1 volta a 1x", function()
		local m = newMatch(MAP)
		H.expect(Match.voteSpeed(m, 1, 2)).toBe(true)
		H.expect(m.speed).toBe(2)
		H.expect(Match.voteSpeed(m, 1, 1)).toBe(true)
		H.expect(m.speed).toBe(1)
	end)

	H.it("AC-3 velocidade diferente de 1 e 2 é recusada (borda: 0, 3, 1.5, texto)", function()
		local m = newMatch(MAP)
		for _, bad in { 0, 3, 1.5, "2" } do
			local ok, reason = Match.voteSpeed(m, 1, bad)
			H.expect(ok).toBe(false)
			H.expect(reason).toBe("velocidade-invalida")
		end
		H.expect(m.speed).toBe(1)
	end)

	H.it("AC-3 com 2 jogadores, 2x só vale com a maioria (1 de 2 não basta)", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		Match.voteSpeed(m, 1, 2)
		H.expect(m.speed).toBe(1)
		Match.voteSpeed(m, 2, 2)
		H.expect(m.speed).toBe(2)
	end)

	H.it("AC-3 ao acabar a partida a velocidade volta a 1x", function()
		local m = newMatch(MAP)
		m.baseHealth = 1
		Match.voteSpeed(m, 1, 2)
		H.expect(m.speed).toBe(2)
		Match.step(m, 8)
		Match.step(m, 1000)
		H.expect(m.status).toBe("derrota")
		H.expect(m.speed).toBe(1)
	end)

	H.it("AC-3 voto de velocidade depois do fim é recusado", function()
		local m = newMatch(MAP)
		m.status = "vitoria"
		local ok, reason = Match.voteSpeed(m, 1, 2)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("partida-encerrada")
	end)

	H.it("AC-3 com 2x uma onda dura metade do tempo real e dá as mesmas moedas", function()
		local r1, g1 = runWaveAt(1)
		local r2, g2 = runWaveAt(2)
		H.expect(r2).toBeCloseTo(r1 / 2, 0.06)
		H.expect(g2).toBe(g1)
	end)
end)

-- ---------------------------------------------------------------- AC-4
H.describe("016 AC-4 inimigos especiais", function()
	local TRY_DETECT = { Cafezini = 1, Arcobaleno = 1, Dragonelli = 2, Tralelito = 3, Sapatino = 3 }

	H.it("AC-4 detectLevel de cada brainrot bate com a spec", function()
		for id, lvl in TRY_DETECT do
			H.expect(Brainrots.get(id).detectLevel).toBe(lvl)
		end
	end)

	H.it("AC-4 os outros brainrots não detectam escondidos (detectLevel nil)", function()
		for _, def in Brainrots.list() do
			if TRY_DETECT[def.id] == nil then
				H.expect(def.detectLevel).toBeNil()
			end
		end
	end)

	H.it("AC-4 hitsAir só em Pinguelli e Tamboreli", function()
		H.expect(Brainrots.get("Pinguelli").hitsAir).toBe(true)
		H.expect(Brainrots.get("Tamboreli").hitsAir).toBe(true)
		H.expect(Brainrots.get("Tralelito").hitsAir).toBeNil()
	end)

	H.it(
		"AC-4 config dos especiais: Fantasminha escondido, Morcegão voador, Tartaruga blindada 8",
		function()
			H.expect(Enemies.Fantasminha.hidden).toBe(true)
			H.expect(Enemies.Morcegao.flying).toBe(true)
			H.expect(Enemies.TartarugaBlindada.armor).toBe(8)
		end
	)

	H.it(
		"AC-4 escondido: sem detecção não é alvo; com detectLevel no nível, é (limite exato)",
		function()
			local hidden = enemy(60, 5, 5, { hidden = true })
			H.expect(Targeting.canSee(shooter(10), hidden, 30)).toBe(false)
			H.expect(Targeting.canSee(shooter(10, nil, { detectLevel = 3 }), hidden, 2)).toBe(false)
			H.expect(Targeting.canSee(shooter(10, nil, { detectLevel = 3 }), hidden, 3)).toBe(true)
			H.expect(Targeting.canSee(shooter(10, nil, { detectLevel = 1 }), hidden, 1)).toBe(true)
		end
	)

	H.it("AC-4 escondido nunca é escolhido pelo pick sem detecção", function()
		local hidden = enemy(60, 9, 9, { hidden = true })
		H.expect(Targeting.pick(shooter(50), { hidden }, "primeiro")).toBeNil()
	end)

	H.it(
		"AC-4 voador só é alvo de torre aérea ou com hitsAir (borda: sem flag, torre de chão)",
		function()
			local voador = enemy(45, 5, 5, { flying = true })
			H.expect(Targeting.canSee(shooter(10), voador, 1)).toBe(false)
			H.expect(Targeting.canSee(shooter(10, nil, { hitsAir = true }), voador, 1)).toBe(true)
			H.expect(Targeting.pick(shooter(50), { voador }, "primeiro")).toBeNil()
		end
	)

	H.it("AC-4 splash não atinge escondido sem detecção (vizinho dentro do raio)", function()
		local alvo = enemy(10, 9, 9)
		local escondido = enemy(10, 8, 8, { hidden = true })
		local hits = Attacks.resolve(shooter(50), { alvo, escondido }, kit("splash", { radius = 10 }))
		H.expect(#hits).toBe(1)
		H.expect(hits[1].enemy).toBe(alvo)
	end)

	H.it("AC-4 corrente não pula para escondido sem detecção", function()
		local alvo = enemy(10, 9, 9)
		local escondido = enemy(10, 8, 8, { hidden = true })
		local hits = Attacks.resolve(shooter(50), { alvo, escondido }, kit("chain", { targets = 3 }))
		H.expect(#hits).toBe(1)
	end)

	H.it("AC-4 aura não atinge escondido sem detecção", function()
		local alvo = enemy(10, 9, 9)
		local escondido = enemy(10, 8, 8, { hidden = true })
		local hits = Attacks.resolve(shooter(50), { alvo, escondido }, kit("aura", { radius = 50 }))
		H.expect(#hits).toBe(1)
		H.expect(hits[1].enemy).toBe(alvo)
	end)

	H.it("AC-4 linha não atinge voador quando a torre não é aérea", function()
		local alvo = enemy(10, 9, 9)
		local voador = enemy(10, 8, 8, { flying = true })
		local hits = Attacks.resolve(shooter(50), { alvo, voador }, kit("line", { width = 20 }))
		H.expect(#hits).toBe(1)
		H.expect(hits[1].enemy).toBe(alvo)
	end)

	H.it("AC-4 torre com hitsAir acerta voador no splash", function()
		local alvo = enemy(10, 9, 9, { flying = true })
		local outro = enemy(10, 8, 8, { flying = true })
		local hits = Attacks.resolve(
			shooter(50, nil, { hitsAir = true }),
			{ alvo, outro },
			kit("splash", { radius = 10 })
		)
		H.expect(#hits).toBe(2)
	end)

	H.it("AC-4 blindagem: cada golpe perde 8 de dano (10 → 2)", function()
		H.expect(Combat.mitigate(10, 8, 1)).toBe(2)
	end)

	H.it("AC-4 blindagem: mínimo de 1 por golpe (5 → 1 e 8 → 1)", function()
		H.expect(Combat.mitigate(5, 8, 1)).toBe(1)
		H.expect(Combat.mitigate(8, 8, 1)).toBe(1)
	end)

	H.it(
		"AC-4 blindagem em golpes múltiplos: 20 em 2 golpes → 4; mínimo 1 por golpe (3 em 2 → 2)",
		function()
			H.expect(Combat.mitigate(20, 8, 2)).toBe(4)
			H.expect(Combat.mitigate(3, 8, 2)).toBe(2)
		end
	)

	H.it("AC-4 sem blindagem (nil ou 0) o dano passa inteiro", function()
		H.expect(Combat.mitigate(50, nil, 1)).toBe(50)
		H.expect(Combat.mitigate(50, 0, 1)).toBe(50)
	end)

	H.it(
		"AC-4 torre de detectLevel 3 no nível 2 não vê escondido; no nível 3 vê (Tralelito, Match)",
		function()
			local function scenario(level: number): (number, string)
				local stage: any = {
					waves = { { { enemy = "Fantasminha", count = 1, interval = 1, start = 0 } } },
					healthMult = 1,
					speedMult = 1,
				}
				local m = newMatch(MAP, stage)
				local id = place(m, 1, "Tralelito", 5, 5, MAP)
				reach(m, id, 100)
				for _ = 2, level do
					H.expect(Match.upgrade(m, 1, id)).toBe(true)
				end
				Match.step(m, 8)
				for _ = 1, 400 do
					Match.step(m, 0.1)
					if m.status ~= "onda" then
						break
					end
				end
				return m.baseHealth, m.status
			end
			local base2, status2 = scenario(2)
			H.expect(base2).toBe(18)
			H.expect(status2).toBe("vitoria")
			local base3 = scenario(3)
			H.expect(base3).toBe(20)
		end
	)
end)

-- ---------------------------------------------------------------- AC-5
local SPECIALS = { "Fantasminha", "Morcegao", "TartarugaBlindada" }
local MAPS = { "praia", "floresta", "cidade" }

local function hasEnemy(waves: { any }, enemyId: string): boolean
	for _, group in waves do
		for _, g in group do
			if g.enemy == enemyId then
				return true
			end
		end
	end
	return false
end

-- Scenario do Fantasminha: 1 onda só com 1 Fantasminha; devolve (base final, status final).
local function fantasmaScenario(
	map: any,
	towers: { { id: string, x: number, z: number, level: number? } }
): (number, string)
	local stage: any = {
		waves = { { { enemy = "Fantasminha", count = 1, interval = 1, start = 0 } } },
		healthMult = 1,
		speedMult = 1,
	}
	local m = newMatch(map, stage)
	for _, t in towers do
		local id = place(m, 1, t.id, t.x, t.z, map)
		reach(m, id, 100)
		for _ = 2, t.level or 1 do
			Match.upgrade(m, 1, id)
		end
	end
	Match.step(m, 8)
	for _ = 1, 400 do
		Match.step(m, 0.1)
		if m.status ~= "onda" then
			break
		end
	end
	return m.baseHealth, m.status
end

H.describe("016 AC-5 especiais nas fases 3-5", function()
	H.it("AC-5 fases 1 e 2 de cada mapa não têm especiais", function()
		for _, map in MAPS do
			for stage = 1, 2 do
				local def = Stages.get(map, stage)
				H.expect(def ~= nil).toBeTruthy()
				for _, s in SPECIALS do
					H.expect(hasEnemy(def.waves, s)).toBe(false)
				end
			end
		end
	end)

	H.it("AC-5 fases 3 a 5 de cada mapa têm os 3 especiais antes do chefão", function()
		for _, map in MAPS do
			for stage = 3, 5 do
				local def = Stages.get(map, stage)
				H.expect(def ~= nil).toBeTruthy()
				local beforeBoss = table.move(def.waves, 1, #def.waves - 1, 1, {})
				for _, s in SPECIALS do
					H.expect(hasEnemy(beforeBoss, s)).toBe(true)
				end
			end
		end
	end)

	H.it("AC-5 time só de torres sem detecção perde vida para o Fantasminha", function()
		local base, status = fantasmaScenario(MAP, {
			{ id = "Tralelito", x = 5, z = 5 },
			{ id = "Sapatino", x = 12, z = 5 },
			{ id = "Bananeli", x = 19, z = 5 },
			{ id = "Gelatino", x = 26, z = 5 },
		})
		H.expect(base).toBe(18)
		H.expect(status).toBe("vitoria")
	end)

	H.it("AC-5 com o Cafezini (detecta no nível 1) o Fantasminha não passa", function()
		local base, status = fantasmaScenario(HIGH, { { id = "Cafezini", x = 5, z = 8 } })
		H.expect(base).toBe(20)
		H.expect(status).toBe("vitoria")
	end)
end)

-- ---------------------------------------------------------------- AC-6
H.describe("016 AC-6 limite de cópias por jogador", function()
	H.it("AC-6 limite por raridade: Comum 6, Raro 5, Épico 4, Lendário 3, Secreto 2", function()
		H.expect(Match.limitOf(Brainrots.get("Tralelito"))).toBe(6)
		H.expect(Match.limitOf(Brainrots.get("Jacarelli"))).toBe(5)
		H.expect(Match.limitOf(Brainrots.get("Sorvetoni"))).toBe(4)
		H.expect(Match.limitOf(Brainrots.get("Tigrelli"))).toBe(3)
		H.expect(Match.limitOf(Brainrots.get("Arcobaleno"))).toBe(2)
	end)

	H.it("AC-6 Vaquina Saturnina (Dragonelli) tem limite 2, não o do Lendário (3)", function()
		H.expect(Match.limitOf(Brainrots.get("Dragonelli"))).toBe(2)
	end)

	H.it("AC-6 ao passar do limite placeAt devolve 'limite' (6 Gelatinos aceitos, o 7º não)", function()
		local m = newMatch(MAP)
		for i = 0, 5 do
			place(m, 1, "Gelatino", i * 5, 6, MAP)
		end
		local id, reason = Match.placeAt(m, 1, 30, 6, "Gelatino", MAP)
		H.expect(id).toBeNil()
		H.expect(reason).toBe("limite")
		H.expect(Match.countOf(m, 1, "Gelatino")).toBe(6)
	end)

	H.it("AC-6 o limite é do brainrot: outro id continua livre no mesmo jogador", function()
		local m = newMatch(MAP)
		for i = 0, 5 do
			place(m, 1, "Gelatino", i * 5, 6, MAP)
		end
		local id = Match.placeAt(m, 1, 35, 6, "Tralelito", MAP)
		H.expect(id ~= nil).toBeTruthy()
	end)

	H.it("AC-6 o limite é por jogador: o jogador 2 ainda pode colocar", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		m.coins[2] = 100000
		for i = 0, 5 do
			place(m, 1, "Gelatino", i * 5, 6, MAP)
		end
		local id = Match.placeAt(m, 2, 40, 6, "Gelatino", MAP)
		H.expect(id ~= nil).toBeTruthy()
	end)

	H.it("AC-6 Vaquina: 2 aceitas, a 3ª recusada com 'limite' (mesmo em lugar válido)", function()
		local m = newMatch(HIGH)
		place(m, 1, "Dragonelli", 3, 5, HIGH)
		place(m, 1, "Dragonelli", 7, 5, HIGH)
		local id, reason = Match.placeAt(m, 1, 5, 11, "Dragonelli", HIGH)
		H.expect(id).toBeNil()
		H.expect(reason).toBe("limite")
	end)

	H.it("AC-6 vender uma cópia libera o slot (borda)", function()
		local m = newMatch(MAP)
		local first = place(m, 1, "Gelatino", 0, 6, MAP)
		for i = 1, 5 do
			place(m, 1, "Gelatino", i * 5, 6, MAP)
		end
		H.expect(Match.placeAt(m, 1, 30, 6, "Gelatino", MAP)).toBeNil()
		local ok = Match.sell(m, 1, first)
		H.expect(ok).toBe(true)
		H.expect(Match.placeAt(m, 1, 30, 6, "Gelatino", MAP) ~= nil).toBeTruthy()
	end)
end)

-- ---------------------------------------------------------------- AC-7
H.describe("016 AC-7 estatísticas de dano", function()
	H.it("AC-7 o dano causado soma por torre e por jogador (igual à vida tirada)", function()
		local m = newMatch(MAP)
		m.status = "onda"
		local id = place(m, 1, "Tralelito", 5, 5, MAP)
		reach(m, id, 100)
		inject(m, "Grunt", 3, 30)
		inject(m, "Grunt", 6, 30)
		inject(m, "Grunt", 9, 30)
		Match.step(m, 0.01)
		local restante = 0
		for _, e in m.enemies do
			restante += e.health
		end
		local causado = 90 - restante
		H.expect(causado > 0).toBeTruthy()
		H.expect(m.damageDealt[1]).toBe(causado)
		H.expect(m.towers[id].damageDealt).toBe(causado)
	end)

	H.it("AC-7 dano é contado por jogador: cada um soma só as suas torres", function()
		local m = newMatch(MAP)
		Match.addPlayer(m, 2)
		m.coins[2] = 100000
		m.status = "onda"
		local t1 = place(m, 1, "Tralelito", 5, 5, MAP)
		local t2 = place(m, 2, "Tralelito", 12, 5, MAP)
		reach(m, t1, 100)
		reach(m, t2, 100)
		inject(m, "Grunt", 3, 30)
		inject(m, "Grunt", 6, 30)
		inject(m, "Grunt", 9, 30)
		Match.step(m, 0.01)
		local restante = 0
		for _, e in m.enemies do
			restante += e.health
		end
		H.expect(m.damageDealt[1] + m.damageDealt[2]).toBe(90 - restante)
		H.expect(m.towers[t1].damageDealt).toBe(m.damageDealt[1])
		H.expect(m.towers[t2].damageDealt).toBe(m.damageDealt[2])
	end)

	H.it(
		"AC-7 topTowers devolve as 3 torres que mais causaram dano, sem as zeradas nem de outro jogador",
		function()
			local m = newMatch(MAP)
			Match.addPlayer(m, 2)
			m.coins[2] = 100000
			local xs = { 0, 5, 10, 15 }
			local ids = {}
			for _, x in xs do
				table.insert(ids, place(m, 1, "Gelatino", x, 6, MAP))
			end
			local outro = place(m, 2, "Tralelito", 25, 6, MAP)
			m.towers[ids[1]].damageDealt = 5
			m.towers[ids[2]].damageDealt = 50
			m.towers[ids[3]].damageDealt = 20
			m.towers[ids[4]].damageDealt = 0
			m.towers[outro].damageDealt = 999
			local top = Match.topTowers(m, 1, 3)
			H.expect(#top).toBe(3)
			H.expect(top[1].damage).toBe(50)
			H.expect(top[2].damage).toBe(20)
			H.expect(top[3].damage).toBe(5)
			H.expect(#Match.topTowers(m, 1, 0)).toBe(0)
			H.expect(#Match.topTowers(m, 2, 3)).toBe(1)
		end
	)

	H.it("AC-7 topTowers com menos de 3 torres com dano devolve só as que têm (borda)", function()
		local m = newMatch(MAP)
		local id = place(m, 1, "Gelatino", 0, 6, MAP)
		H.expect(#Match.topTowers(m, 1, 3)).toBe(0)
		m.towers[id].damageDealt = 7
		local top = Match.topTowers(m, 1, 3)
		H.expect(#top).toBe(1)
		H.expect(top[1].damage).toBe(7)
	end)
end)

-- AC-10 (check.sh verde) é verificado pelo próprio script; este arquivo só cobre AC-1..AC-7.
