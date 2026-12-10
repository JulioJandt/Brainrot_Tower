--!strict
local H = require("./harness")
local Match = require("../src/shared/Match")
local Brainrots = require("../src/shared/Brainrots")
local Placement = require("../src/shared/Placement")
local PlacementConfig = require("../src/shared/Config/Placement")
local Upgrades = require("../src/shared/Upgrades")

-- Chão de 200x200, caminho ao longo de x (z = 0), sem lugares altos.
local MAP = {
	bounds = { minX = -100, maxX = 100, minZ = -100, maxZ = 100 },
	waypoints = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
	platforms = {},
}

-- Mesmo chão, com chão em y = 2 e uma plataforma (lugar alto) x 25..35, z 25..35, topo y = 8.
local PLAT = {
	bounds = { minX = -100, maxX = 100, minZ = -100, maxZ = 100 },
	groundY = 2,
	waypoints = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
	platforms = { { center = { x = 30, z = 30 }, size = { x = 10, z = 10 }, topY = 8 } },
}

local function newMatch()
	local m = Match.new(MAP.waypoints)
	Match.addPlayer(m, 1)
	return m
end

local function newPlatMatch()
	local m = Match.new(PLAT.waypoints)
	Match.addPlayer(m, 1)
	Match.addPlayer(m, 2)
	return m
end

-- Torre já colocada perto de (-20, 20), para os testes de espaçamento.
local ONE_TOWER = { { pos = { x = -20, z = 20 } } }

local function validate(x: any, z: any, kind: string, map: any?, towers: any?, cfg: any?): (boolean, string?)
	return Placement.validate({ x = x, z = z } :: any, kind, (map or PLAT) :: any, (towers or {}) :: any, cfg)
end

local function reasonOf(x: any, z: any, kind: string, map: any?, towers: any?, cfg: any?): string?
	local _, reason = validate(x, z, kind, map, towers, cfg)
	return reason
end

H.describe("Placement (colocação em x, z) — AC-4 Match.placeAt", function()
	H.it("AC-4 coloca torre em lugar livre com moedas suficientes", function()
		local m = newMatch()
		local id, reason = Match.placeAt(m, 1, 1, 10, "Tralelito", MAP)
		H.expect(id).toBe(1)
		H.expect(reason).toBeNil()
		H.expect(m.coins[1]).toBe(50)
		H.expect(m.towers[1].towerId).toBe("Tralelito")
	end)

	H.it("AC-4 recusa lugar ocupado e não gasta moedas", function()
		local m = newMatch()
		Match.placeAt(m, 1, 1, 10, "Tralelito", MAP)
		local id, reason = Match.placeAt(m, 1, 1, 10, "Tralelito", MAP)
		H.expect(id).toBeNil()
		H.expect(reason).toBe("muito-perto")
		H.expect(m.coins[1]).toBe(50)
	end)

	H.it("AC-4 recusa coordenadas inválidas (string, nil, NaN, infinito)", function()
		local m = newMatch()
		local bad: any = "1"
		local _, reason = Match.placeAt(m, 1, bad, 10, "Tralelito", MAP)
		H.expect(reason).toBe("fora-do-mapa")
		_, reason = Match.placeAt(m, 1, 1, nil, "Tralelito", MAP)
		H.expect(reason).toBe("fora-do-mapa")
		_, reason = Match.placeAt(m, 1, 0 / 0, 10, "Tralelito", MAP)
		H.expect(reason).toBe("fora-do-mapa")
		_, reason = Match.placeAt(m, 1, math.huge, 10, "Tralelito", MAP)
		H.expect(reason).toBe("fora-do-mapa")
		H.expect(next(m.towers)).toBeNil()
		H.expect(m.coins[1]).toBe(100)
	end)

	H.it("AC-4 recusa torre desconhecida (nome inválido, nil, número)", function()
		local m = newMatch()
		local bad: any = 1
		local id, reason = Match.placeAt(m, 1, 1, 10, "Nope", MAP)
		H.expect(id).toBeNil()
		H.expect(reason).toBe("torre-desconhecida")
		_, reason = Match.placeAt(m, 1, 1, 10, nil, MAP)
		H.expect(reason).toBe("torre-desconhecida")
		_, reason = Match.placeAt(m, 1, 1, 10, bad, MAP)
		H.expect(reason).toBe("torre-desconhecida")
		H.expect(m.coins[1]).toBe(100)
		H.expect(next(m.towers)).toBeNil()
	end)

	H.it("AC-4 recusa por moedas insuficientes e não muda estado", function()
		local m = newMatch()
		local id, reason = Match.placeAt(m, 1, 1, 10, "Jacarelli", MAP)
		H.expect(id).toBeNil()
		H.expect(reason).toBe("sem-moedas")
		H.expect(m.coins[1]).toBe(100)
		H.expect(next(m.towers)).toBeNil()
	end)

	H.it("AC-4 moedas exatamente iguais ao custo são suficientes (limite)", function()
		local m = newMatch()
		m.coins[1] = 50
		local id = Match.placeAt(m, 1, 1, 10, "Tralelito", MAP)
		H.expect(id).toBe(1)
		H.expect(m.coins[1]).toBe(0)
	end)

	H.it("AC-4 jogador sem moedas registradas (não adicionado) é recusado", function()
		local m = newMatch()
		local id, reason = Match.placeAt(m, 2, 1, 10, "Tralelito", MAP)
		H.expect(id).toBeNil()
		H.expect(reason).toBe("sem-moedas")
	end)

	H.it("AC-4 moedas nunca ficam negativas após várias tentativas", function()
		local m = newMatch()
		Match.placeAt(m, 1, 1, 10, "Jacarelli", MAP)
		Match.placeAt(m, 1, 1, 10, "Jacarelli", MAP)
		Match.placeAt(m, 1, 1, 10, "Jacarelli", MAP)
		H.expect(m.coins[1] >= 0).toBe(true)
	end)

	H.it("AC-4 devolve ids numéricos sequenciais (1, 2)", function()
		local m = newPlatMatch()
		local id1 = Match.placeAt(m, 1, -20, 20, "Tralelito", PLAT)
		local id2 = Match.placeAt(m, 1, 20, -20, "Tralelito", PLAT)
		H.expect(id1).toBe(1)
		H.expect(id2).toBe(2)
	end)

	H.it("AC-4 torre aérea em lugar alto é cobrada e recebe o id", function()
		local m = newPlatMatch()
		local id = Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		H.expect(id).toBe(1)
		H.expect(m.coins[1]).toBe(40)
		H.expect(m.towers[1].air).toBe(true)
	end)

	H.it(
		"AC-4 recusa que não cobra (fora-do-mapa, no-caminho, lugar-alto, precisa-lugar-alto, sem-moedas, torre-desconhecida)",
		function()
			local cases = {
				{ x = 200, z = 0, id = "Tralelito", reason = "fora-do-mapa" },
				{ x = 0, z = 0, id = "Tralelito", reason = "no-caminho" },
				{ x = 30, z = 30, id = "Tralelito", reason = "lugar-alto" },
				{ x = -20, z = 20, id = "Pipoquini", reason = "precisa-lugar-alto" },
				{ x = -20, z = 20, id = "Jacarelli", reason = "sem-moedas" },
				{ x = -20, z = 20, id = "Nope", reason = "torre-desconhecida" },
			}
			for _, c in cases do
				local m = newPlatMatch()
				local id, reason = Match.placeAt(m, 1, c.x, c.z, c.id, PLAT)
				H.expect(id).toBeNil()
				H.expect(reason).toBe(c.reason)
				H.expect(m.coins[1]).toBe(100)
				H.expect(next(m.towers)).toBeNil()
			end
		end
	)

	H.it("AC-4 vender com id libera a área (torre nova no mesmo lugar, id novo)", function()
		local m = newPlatMatch()
		local id = Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		H.expect(id).toBe(1)
		local ok = Match.sell(m, 1, 1)
		H.expect(ok).toBe(true)
		H.expect(m.towers[1]).toBeNil()
		local id2, reason = Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		H.expect(reason).toBeNil()
		H.expect(id2).toBe(2)
		H.expect(m.towers[2]).toBeTruthy()
	end)

	H.it("AC-4 upgrade com o id cobra o custo e sobe o nível da torre aérea", function()
		local m = newPlatMatch()
		Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		m.coins[1] = 1000
		local def = Brainrots.get("Pipoquini") :: any
		local price = Upgrades.cost(def, 1) :: number
		local before = m.coins[1]
		local ok, reason = Match.upgrade(m, 1, 1)
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
		H.expect(m.towers[1].level).toBe(2)
		H.expect(m.coins[1]).toBe(before - price)
	end)

	H.it("AC-4 sell de id de outro jogador é recusado e a torre continua", function()
		local m = newPlatMatch()
		Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		local ok, reason = Match.sell(m, 2, 1)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("nao-e-dono")
		H.expect(m.towers[1]).toBeTruthy()
	end)

	H.it("AC-4 sell com id que não é número é recusado (slot-vazio)", function()
		local m = newPlatMatch()
		Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		local bad: any = "1"
		local ok, reason = Match.sell(m, 1, bad)
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("slot-vazio")
		H.expect(m.towers[1]).toBeTruthy()
	end)

	H.it("AC-4 venda devolve o reembolso de Upgrades.refund sobre o gasto", function()
		local m = newPlatMatch()
		Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		local _, _, ev = Match.sell(m, 1, 1)
		H.expect(m.coins[1]).toBe(40 + Upgrades.refund(60))
		H.expect(ev).toBeTruthy()
	end)
end)

H.describe("Placement.validate — AC-1 motivos de recusa", function()
	H.it("AC-1 ponto livre no chão é aceito (ok, sem motivo)", function()
		local ok, reason = validate(-20, 20, "ground", PLAT, {})
		H.expect(ok).toBe(true)
		H.expect(reason).toBeNil()
	end)

	H.it("AC-1 fora-do-mapa: além de cada limite (inclusive é aceito)", function()
		H.expect(reasonOf(100, 0, "ground")).toBeNil()
		H.expect(reasonOf(-100, -100, "ground")).toBeNil()
		H.expect(reasonOf(100.5, 0, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(-100.5, 0, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(0, 100.5, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(0, -100.01, "ground")).toBe("fora-do-mapa")
	end)

	H.it("AC-1 fora-do-mapa para coordenadas não finitas (NaN, ±infinito, nil, string)", function()
		H.expect(reasonOf(0 / 0, 0, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(0, 0 / 0, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(math.huge, 0, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(0, -math.huge, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf(nil, 0, "ground")).toBe("fora-do-mapa")
		H.expect(reasonOf("1", 0, "ground")).toBe("fora-do-mapa")
	end)

	H.it("AC-1 no-caminho: no próprio caminho e a 3,999 de distância", function()
		H.expect(reasonOf(0, 0, "ground")).toBe("no-caminho")
		H.expect(reasonOf(5, 3.999, "ground")).toBe("no-caminho")
		H.expect(reasonOf(5, -3.999, "ground")).toBe("no-caminho")
	end)

	H.it("AC-1 no-caminho: exatamente PathClearance (4) é aceito (limite)", function()
		H.expect(reasonOf(5, 4, "ground")).toBeNil()
		H.expect(reasonOf(5, -4, "ground")).toBeNil()
		H.expect(reasonOf(10, 4, "ground")).toBeNil()
	end)

	H.it("AC-1 no-caminho respeita PathClearance customizado (cfg)", function()
		local cfg = { PathClearance = 10, TowerSpacing = 3.5, AirRangeBonus = 0.2 }
		H.expect(reasonOf(0, 6, "ground", nil, nil, cfg)).toBe("no-caminho")
		H.expect(reasonOf(0, 10, "ground", nil, nil, cfg)).toBeNil()
		H.expect(reasonOf(0, 6, "ground")).toBeNil()
	end)

	H.it("AC-1 muito-perto: torre a menos de TowerSpacing (3,4) recusa", function()
		H.expect(reasonOf(-20, 21, "ground", nil, ONE_TOWER)).toBe("muito-perto")
		H.expect(reasonOf(-20, 23.4, "ground", nil, ONE_TOWER)).toBe("muito-perto")
		H.expect(reasonOf(-20, 20, "ground", nil, ONE_TOWER)).toBe("muito-perto")
	end)

	H.it("AC-1 muito-perto: exatamente TowerSpacing (3,5) é aceito (limite, 4 lados)", function()
		H.expect(reasonOf(-20, 23.5, "ground", nil, ONE_TOWER)).toBeNil()
		H.expect(reasonOf(-23.5, 20, "ground", nil, ONE_TOWER)).toBeNil()
		H.expect(reasonOf(-16.5, 20, "ground", nil, ONE_TOWER)).toBeNil()
		H.expect(reasonOf(-20, 16.5, "ground", nil, ONE_TOWER)).toBeNil()
	end)

	H.it("AC-1 muito-perto também vale para aérea perto de torre terrestre", function()
		local towers = { { pos = { x = -20, z = 20 } } }
		H.expect(reasonOf(-20, 22, "air", nil, towers)).toBe("muito-perto")
		H.expect(reasonOf(30, 27, "ground", nil, { { pos = { x = 30, z = 30 } } })).toBe("muito-perto")
	end)

	H.it("AC-1 lugar-alto: terrestre sobre a plataforma é recusado (inclusive a borda)", function()
		H.expect(reasonOf(30, 30, "ground")).toBe("lugar-alto")
		H.expect(reasonOf(25, 30, "ground")).toBe("lugar-alto")
		H.expect(reasonOf(35, 35, "ground")).toBe("lugar-alto")
		H.expect(reasonOf(24.9, 30, "ground")).toBeNil()
	end)

	H.it("AC-1 precisa-lugar-alto: aérea fora da plataforma é recusada", function()
		H.expect(reasonOf(-20, 20, "air")).toBe("precisa-lugar-alto")
		H.expect(reasonOf(24.9, 30, "air")).toBe("precisa-lugar-alto")
		H.expect(reasonOf(-20, 20, "air", MAP)).toBe("precisa-lugar-alto")
	end)

	H.it("AC-1 aérea em lugar alto (inclusive a borda) é aceita", function()
		H.expect(reasonOf(30, 30, "air")).toBeNil()
		H.expect(reasonOf(25, 25, "air")).toBeNil()
		H.expect(reasonOf(35, 35, "air")).toBeNil()
	end)

	H.it("AC-1 ordem: fora-do-mapa vem antes de no-caminho", function()
		H.expect(reasonOf(200, 0, "air")).toBe("fora-do-mapa")
	end)

	H.it("AC-1 ordem: no-caminho vem antes de precisa-lugar-alto", function()
		H.expect(reasonOf(0, 0, "air")).toBe("no-caminho")
	end)

	H.it("AC-1 ordem: muito-perto vem antes de lugar-alto e precisa-lugar-alto", function()
		H.expect(reasonOf(30, 27, "ground", nil, { { pos = { x = 30, z = 30 } } })).toBe("muito-perto")
		H.expect(reasonOf(-20, 21, "air", nil, ONE_TOWER)).toBe("muito-perto")
	end)

	H.it("AC-1 mapa sem plataformas: aérea é sempre precisa-lugar-alto", function()
		H.expect(reasonOf(50, 50, "air", MAP)).toBe("precisa-lugar-alto")
		H.expect(reasonOf(50, 50, "ground", MAP)).toBeNil()
	end)
end)

H.describe("Placement.heightAt — AC-2 altura calculada", function()
	H.it("AC-2 aérea no topo da plataforma pega topY (8)", function()
		H.expect(Placement.heightAt(30, 30, "air", PLAT)).toBe(8)
		H.expect(Placement.heightAt(35, 35, "air", PLAT)).toBe(8)
	end)

	H.it("AC-2 aérea fora de plataforma usa o chão (groundY = 2)", function()
		H.expect(Placement.heightAt(-20, 20, "air", PLAT)).toBe(2)
	end)

	H.it("AC-2 terrestre usa o chão, mesmo sobre a plataforma", function()
		H.expect(Placement.heightAt(30, 30, "ground", PLAT)).toBe(2)
		H.expect(Placement.heightAt(-20, 20, "ground", PLAT)).toBe(2)
	end)

	H.it("AC-2 sem groundY o chão é 0 (padrão), inclusive para aéreas fora", function()
		H.expect(Placement.heightAt(0, 50, "ground", MAP)).toBe(0)
		H.expect(Placement.heightAt(50, 50, "air", MAP)).toBe(0)
	end)

	H.it("AC-2 Match.placeAt grava y pelo mapa: aérea em lugar alto = 8", function()
		local m = newPlatMatch()
		local id = Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		H.expect(id).toBe(1)
		H.expect(m.towers[1].pos.y).toBe(8)
		H.expect(m.towers[1].pos.x).toBe(30)
		H.expect(m.towers[1].pos.z).toBe(30)
	end)

	H.it("AC-2 Match.placeAt grava y pelo mapa: terrestre no chão = groundY (2)", function()
		local m = newPlatMatch()
		local id = Match.placeAt(m, 1, -20, 20, "Tralelito", PLAT)
		H.expect(id).toBe(1)
		H.expect(m.towers[1].pos.y).toBe(2)
	end)
end)

H.describe("Config Brainrots — AC-3 placement e bônus aéreo", function()
	local all = Brainrots.list()

	local function airOf(rarity: string): number
		local n = 0
		for _, d in all do
			if d.rarity == rarity and d.placement == "air" then
				n += 1
			end
		end
		return n
	end

	H.it("AC-3 existem 14 brainrots e todos têm placement ground ou air", function()
		H.expect(#all).toBe(14)
		for _, d in all do
			local valid = d.placement == "ground" or d.placement == "air"
			H.expect(valid).toBe(true)
		end
	end)

	H.it("AC-3 pelo menos 4 brainrots são aéreos", function()
		local n = 0
		for _, d in all do
			if d.placement == "air" then
				n += 1
			end
		end
		H.expect(n >= 4).toBe(true)
	end)

	H.it("AC-3 há aéreo Épico e aéreo Lendário", function()
		H.expect(airOf("Épico") >= 1).toBe(true)
		H.expect(airOf("Lendário") >= 1).toBe(true)
	end)

	H.it("AC-3 Pipoquini (Comum) é aéreo e Tralelito não", function()
		H.expect(Brainrots.get("Pipoquini").placement).toBe("air")
		H.expect(Brainrots.get("Tralelito").placement).toBe("ground")
	end)

	H.it("AC-3 AirRangeBonus é 0,2 (+20%)", function()
		H.expect(PlacementConfig.AirRangeBonus).toBe(0.2)
	end)

	H.it("AC-3 Match.rangeOf aplica +20% para aérea (nível 1/1)", function()
		local def = Brainrots.get("Pipoquini") :: any
		local base = Upgrades.stats(def, 1, 1).range
		H.expect(Match.rangeOf(def, false, 1, 1)).toBe(base)
		H.expect(Match.rangeOf(def, true, 1, 1)).toBeCloseTo(base * 1.2, 1e-9)
	end)

	H.it("AC-3 bônus aéreo vale também em níveis altos (2/3) e para Épico", function()
		local def = Brainrots.get("Chantilina") :: any
		local base = Match.rangeOf(def, false, 2, 3)
		H.expect(Match.rangeOf(def, true, 2, 3)).toBeCloseTo(base * 1.2, 1e-9)
	end)

	H.it("AC-3 torre terrestre não ganha bônus aéreo (borda: sem bônus)", function()
		local def = Brainrots.get("Tralelito") :: any
		local base = Upgrades.stats(def, 1, 1).range
		H.expect(Match.rangeOf(def, false, 1, 1)).toBe(base)
	end)

	H.it("AC-3 torre aérea colocada tem o alcance com bônus", function()
		local m = newPlatMatch()
		Match.placeAt(m, 1, 30, 30, "Pipoquini", PLAT)
		local def = Brainrots.get("Pipoquini") :: any
		H.expect(m.towers[1].range).toBeCloseTo(Match.rangeOf(def, true, 1, 1), 1e-9)
		H.expect(m.towers[1].range > Upgrades.stats(def, 1, 1).range).toBe(true)
	end)
end)

return nil
