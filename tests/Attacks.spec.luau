--!strict
local H = require("./harness")
local Attacks = require("../src/shared/Attacks")
local Config = require("../src/shared/Config/Attacks")

-- Inimigo de teste: `distance` acompanha x (quanto maior, mais avançado).
local function foe(name: string, x: number, z: number?, health: number?): any
	return { name = name, health = health or 100, distance = x, pos = { x = x, y = 0, z = z or 0 } }
end

-- Torre na origem, alcance 10, dano 10 (por padrão).
local function tower(range: number?): any
	return { pos = { x = 0, y = 0, z = 0 }, range = range or 10, damage = 10 }
end

local function kit(kind: string, extra: { [string]: any }?): Config.Level
	local k: any = { kind = kind, vfx = "teste", anim = "lunge" }
	for key, v in extra or {} do
		k[key] = v
	end
	return k
end

-- Nomes dos acertados, em ordem alfabética (ordem de resolve não importa aqui).
local function names(hits: { any }): string
	local out = {}
	for _, h in hits do
		table.insert(out, h.enemy.name)
	end
	table.sort(out)
	return table.concat(out, ",")
end

local KIT_IDS = {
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
local KINDS =
	{ single = true, multi = true, splash = true, chain = true, line = true, aura = true, all = true }
local ANIMS = { lunge = true, spin = true, hop = true }

H.describe("Attacks kit (012 AC-1)", function()
	H.it("AC-1 Config/Attacks tem exatamente os 14 brainrots, 3 níveis cada", function()
		local count = 0
		for _ in Config.Kits do
			count += 1
		end
		H.expect(count).toBe(14)
		for _, id in KIT_IDS do
			H.expect(#Config.Kits[id]).toBe(3)
		end
	end)

	H.it("AC-1 cada nível tem kind válido, vfx texto não vazio e anim conhecida", function()
		for _, id in KIT_IDS do
			for _, level in Config.Kits[id] do
				H.expect(KINDS[level.kind] == true).toBe(true)
				H.expect(type(level.vfx) == "string" and #level.vfx > 0).toBe(true)
				H.expect(ANIMS[level.anim] == true).toBe(true)
			end
		end
	end)

	H.it("AC-1 parâmetros exigidos por kind são positivos (targets, radius, width)", function()
		for _, id in KIT_IDS do
			for _, level in Config.Kits[id] do
				if level.kind == "multi" or level.kind == "chain" then
					H.expect((level.targets or 0) >= 1).toBe(true)
				end
				if level.kind == "splash" then
					H.expect((level.radius or 0) > 0).toBe(true)
				end
				if level.kind == "line" then
					H.expect((level.width or 0) > 0).toBe(true)
				end
			end
		end
	end)

	H.it("AC-1 efeitos opcionais têm valores válidos (fator em (0,1), durações > 0)", function()
		for _, id in KIT_IDS do
			for _, level in Config.Kits[id] do
				if level.slow then
					H.expect(level.slow.factor > 0 and level.slow.factor < 1).toBe(true)
					H.expect(level.slow.dur > 0).toBe(true)
				end
				if level.stun then
					H.expect(level.stun.dur > 0).toBe(true)
				end
				if level.dot then
					H.expect(level.dot.dps > 0).toBe(true)
					H.expect(level.dot.dur > 0).toBe(true)
				end
			end
		end
	end)

	H.it("AC-1 todo vfx tem índice numérico e entrada em ByVfx", function()
		for _, id in KIT_IDS do
			for _, level in Config.Kits[id] do
				local idx = Config.VfxIndex[level.vfx]
				H.expect(idx ~= nil).toBe(true)
				H.expect(Config.VfxList[idx]).toBe(level.vfx)
				H.expect(Config.ByVfx[level.vfx] ~= nil).toBe(true)
			end
		end
	end)

	H.it("AC-1 constantes: BossCCResist = 0.5 e ChainRange positivo", function()
		H.expect(Config.BossCCResist).toBe(0.5)
		H.expect(Config.ChainRange > 0).toBe(true)
	end)

	H.it(
		"AC-1 Attacks.kit: nível 0 e -1 viram nível 1; 9 vira nível 3; 2.6 vira nível 2 (borda)",
		function()
			H.expect(Attacks.kit("Tralelito", 0).kind).toBe("single")
			H.expect(Attacks.kit("Tralelito", -1).kind).toBe("single")
			H.expect(Attacks.kit("Tralelito", 9).kind).toBe("line")
			H.expect(Attacks.kit("Tralelito", 2.6).kind).toBe("multi")
		end
	)

	H.it("AC-1 Attacks.kit de brainrot desconhecido cai no ataque simples", function()
		local k = Attacks.kit("NaoExiste", 3)
		H.expect(k.kind).toBe("single")
		H.expect(type(k.vfx)).toBe("string")
	end)
end)

H.describe("Attacks.resolve (012 AC-2)", function()
	H.it("AC-2 single acerta só o alvo do Targeting (mais avançado no alcance)", function()
		local enemies = { foe("A", 3), foe("B", 7), foe("C", 9, 0, 100) }
		local hits = Attacks.resolve(tower(), enemies, kit("single"))
		H.expect(#hits).toBe(1)
		H.expect(hits[1].enemy.name).toBe("C")
	end)

	H.it("AC-2 single sem inimigo no alcance devolve lista vazia", function()
		local hits = Attacks.resolve(tower(), { foe("A", 50) }, kit("single"))
		H.expect(#hits).toBe(0)
	end)

	H.it("AC-2 single nunca acerta inimigo morto, mesmo que seja o mais avançado (borda)", function()
		local enemies = { foe("Morto", 9, 0, 0), foe("Vivo", 5) }
		local hits = Attacks.resolve(tower(), enemies, kit("single"))
		H.expect(#hits).toBe(1)
		H.expect(hits[1].enemy.name).toBe("Vivo")
	end)

	H.it("AC-2 alcance exato (dist = range) acerta; range + 0.01 não (borda)", function()
		local exact = Attacks.resolve(tower(10), { foe("X", 10) }, kit("single"))
		H.expect(#exact).toBe(1)
		local outside = Attacks.resolve(tower(10), { foe("X", 10.01) }, kit("single"))
		H.expect(#outside).toBe(0)
	end)

	H.it("AC-2 dano = dano da torre × mult × hits × pulses", function()
		local hits =
			Attacks.resolve(tower(), { foe("A", 5) }, kit("single", { mult = 0.8, hits = 2, pulses = 3 }))
		H.expect(hits[1].damage).toBeCloseTo(10 * 0.8 * 2 * 3, 1e-9)
	end)

	H.it("AC-2 dano padrão de single é o dano da torre", function()
		local hits = Attacks.resolve(tower(), { foe("A", 5) }, kit("single"))
		H.expect(hits[1].damage).toBe(10)
	end)

	H.it("AC-2 multi n=2 pega os 2 mais avançados no alcance", function()
		local enemies = { foe("A", 2), foe("B", 4), foe("C", 6), foe("D", 8) }
		local hits = Attacks.resolve(tower(), enemies, kit("multi", { targets = 2 }))
		H.expect(names(hits)).toBe("C,D")
	end)

	H.it("AC-2 multi com n maior que os disponíveis pega todos no alcance (borda)", function()
		local enemies = { foe("A", 2), foe("B", 4), foe("Fora", 30) }
		local hits = Attacks.resolve(tower(), enemies, kit("multi", { targets = 5 }))
		H.expect(names(hits)).toBe("A,B")
	end)

	H.it("AC-2 multi ignora mortos ao escolher os n", function()
		local enemies = { foe("A", 2), foe("Morto", 4, 0, 0), foe("B", 6) }
		local hits = Attacks.resolve(tower(), enemies, kit("multi", { targets = 2 }))
		H.expect(names(hits)).toBe("A,B")
	end)

	H.it("AC-2 splash: alvo + todos a ≤ r; exatamente r entra, r + 0.01 não (borda)", function()
		local enemies = { foe("Alvo", 9), foe("Perto", 9, 4), foe("Limite", 9, 5), foe("Longe", 9, 5.01) }
		local hits = Attacks.resolve(tower(), enemies, kit("splash", { radius = 5 }))
		H.expect(names(hits)).toBe("Alvo,Limite,Perto")
	end)

	H.it("AC-2 splash ignora mortos ao redor do alvo (borda)", function()
		local enemies = { foe("Alvo", 9), foe("Morto", 9, 1, 0) }
		local hits = Attacks.resolve(tower(), enemies, kit("splash", { radius = 5 }))
		H.expect(names(hits)).toBe("Alvo")
	end)

	H.it("AC-2 splash atinge inimigo fora do alcance da torre se estiver ≤ r do alvo", function()
		-- o alvo está a 9 (alcance 10); o vizinho está a 13 da torre, mas a 4 do alvo
		local enemies = { foe("Alvo", 9), foe("VizinhoFora", 13, 0) }
		local hits = Attacks.resolve(tower(10), enemies, kit("splash", { radius = 5 }))
		H.expect(names(hits)).toBe("Alvo,VizinhoFora")
	end)

	H.it("AC-2 chain pula para o mais próximo do último acertado (não do alvo)", function()
		-- T (alvo, o mais avançado) em 84; B 8 de T; C 8 de B (16 de T, fora do salto a partir do alvo);
		-- D 18 de C (longe demais): a corrente para em C
		local enemies = { foe("T", 84), foe("B", 76), foe("C", 68), foe("D", 50) }
		local hits = Attacks.resolve(tower(100), enemies, kit("chain", { targets = 4 }))
		H.expect(names(hits)).toBe("B,C,T")
	end)

	H.it("AC-2 chain: salto exatamente em ChainRange acerta; além disso não (borda)", function()
		-- o alvo é o mais avançado (x maior); o vizinho fica em 50
		local ok = Attacks.resolve(
			tower(100),
			{ foe("Alvo", 50 + Config.ChainRange), foe("Vizinho", 50) },
			kit("chain", { targets = 2 })
		)
		H.expect(names(ok)).toBe("Alvo,Vizinho")
		local far = Attacks.resolve(
			tower(100),
			{ foe("Alvo", 50 + Config.ChainRange + 0.01), foe("Vizinho", 50) },
			kit("chain", { targets = 2 })
		)
		H.expect(names(far)).toBe("Alvo")
	end)

	H.it("AC-2 chain não repete alvo (só 2 inimigos e n=3 → 2 acertos distintos)", function()
		local hits =
			Attacks.resolve(tower(100), { foe("T", 50), foe("B", 55) }, kit("chain", { targets = 3 }))
		H.expect(#hits).toBe(2)
		H.expect(hits[1].enemy ~= hits[2].enemy).toBe(true)
	end)

	H.it("AC-2 chain ignora mortos na corrente", function()
		local enemies = { foe("T", 50), foe("Morto", 55, 0, 0), foe("B", 58) }
		local hits = Attacks.resolve(tower(100), enemies, kit("chain", { targets = 2 }))
		H.expect(names(hits)).toBe("B,T")
	end)

	H.it("AC-2 line: largura/2 exata entra, +0.01 fica de fora (borda)", function()
		-- torre (0,0,0) → alvo (8,0,0); largura 6 → meia largura 3
		local enemies = { foe("Alvo", 8), foe("Limite", 4, 3), foe("Fora", 4, 3.01) }
		local hits = Attacks.resolve(tower(100), enemies, kit("line", { width = 6 }))
		H.expect(names(hits)).toBe("Alvo,Limite")
	end)

	H.it("AC-2 line não acerta fora do alcance da torre, mesmo na reta", function()
		-- alvo em 8; inimigo na reta a 12 (fora do alcance 10)
		local enemies = { foe("Alvo", 8), foe("Longe", 12) }
		local hits = Attacks.resolve(tower(10), enemies, kit("line", { width = 6 }))
		H.expect(names(hits)).toBe("Alvo")
	end)

	H.it("AC-2 line com largura 0 acerta só o alvo (borda)", function()
		local enemies = { foe("Alvo", 8), foe("LadoA", 4, 0.5) }
		local hits = Attacks.resolve(tower(100), enemies, kit("line", { width = 0 }))
		H.expect(names(hits)).toBe("Alvo")
	end)

	H.it("AC-2 aura: todos a ≤ r da torre; exatamente r entra, r + 0.01 não (borda)", function()
		local enemies = { foe("Alvo", 5), foe("Limite", 5), foe("Fora", 5.01) }
		local hits = Attacks.resolve(tower(10), enemies, kit("aura", { radius = 5 }))
		H.expect(names(hits)).toBe("Alvo,Limite")
	end)

	H.it("AC-2 aura sem ninguém no raio devolve vazio, mesmo com alvo no alcance", function()
		local hits = Attacks.resolve(tower(10), { foe("Alvo", 9) }, kit("aura", { radius = 5 }))
		H.expect(#hits).toBe(0)
	end)

	H.it("AC-2 aura sem radius usa o alcance da torre", function()
		local enemies = { foe("A", 9), foe("B", 10) }
		local hits = Attacks.resolve(tower(10), enemies, kit("aura"))
		H.expect(names(hits)).toBe("A,B")
	end)

	H.it("AC-2 all acerta todos vivos no alcance; exclui mortos e fora do alcance (borda 10)", function()
		local enemies = { foe("A", 2), foe("Morto", 4, 0, 0), foe("Exato", 10), foe("Fora", 10.5) }
		local hits = Attacks.resolve(tower(10), enemies, kit("all"))
		H.expect(names(hits)).toBe("A,Exato")
	end)

	H.it("AC-2 kind desconhecido se comporta como single", function()
		local enemies = { foe("A", 3), foe("B", 7) }
		local hits = Attacks.resolve(tower(), enemies, kit("estranho"))
		H.expect(names(hits)).toBe("B")
	end)

	H.it("AC-2 sem alvo no alcance devolve vazio para todos os kinds", function()
		local far = { foe("Longe", 50) }
		for kind in KINDS do
			H.expect(#Attacks.resolve(tower(), far, kit(kind, { targets = 2, radius = 5, width = 4 })))
				.toBe(0)
		end
	end)

	H.it("AC-2 lista vazia de inimigos devolve vazio (borda)", function()
		H.expect(#Attacks.resolve(tower(), {}, kit("all"))).toBe(0)
	end)
end)

return nil
