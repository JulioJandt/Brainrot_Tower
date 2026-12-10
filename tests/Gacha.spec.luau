--!strict
local H = require("./harness")
local Brainrots = require("../src/shared/Brainrots")
local Config = require("../src/shared/Config/Gacha")
local Gacha = require("../src/shared/Gacha")
local Profile = require("../src/shared/Profile")

-- rng determinístico (xorshift32)
local function newRng(seed: number)
	local state = bit32.bor(seed, 1)
	return {
		NextNumber = function(_self: any): number
			state = bit32.bxor(state, bit32.lshift(state, 13))
			state = bit32.bxor(state, bit32.rshift(state, 17))
			state = bit32.bxor(state, bit32.lshift(state, 5))
			return state / 4294967296
		end,
	}
end

-- rng que sempre devolve o mesmo valor em [0,1)
local function constRng(v: number)
	return {
		NextNumber = function(_self: any): number
			return v
		end,
	}
end

local function rarityOf(id: string): string
	return (Brainrots.get(id) :: any).rarity
end

H.describe("Gacha", function()
	H.it("AC-2 probabilidades são as da spec e somam 100", function()
		local p = Config.Probabilities
		H.expect(p["Comum"]).toBe(60)
		H.expect(p["Raro"]).toBe(30)
		H.expect(p["Épico"]).toBe(9)
		H.expect(p["Lendário"]).toBe(0.99)
		H.expect(p["Secreto"]).toBe(0.01)
		local sum = 0
		for _, r in Config.Rarities do
			sum += p[r]
		end
		H.expect(sum).toBeCloseTo(100, 0.0001)
	end)

	H.it("AC-2 roll escolhe raridade e depois brainrot da raridade (bordas do rng)", function()
		-- x = 0 → Comum, primeiro da pool (Tralelito)
		local id, pity = Gacha.roll(constRng(0), 0)
		H.expect(id).toBe("Tralelito")
		H.expect(pity).toBe(1)
		-- 0.5 → Comum
		H.expect(rarityOf((Gacha.roll(constRng(0.5), 0)))).toBe("Comum")
		-- 0.995 → Lendário (acumulado 99 a 99.99)
		H.expect(rarityOf((Gacha.roll(constRng(0.995), 0)))).toBe("Lendário")
		-- quase 1 → Secreto (único, Arcobaleno), zera pity
		local sid, spity = Gacha.roll(constRng(0.999999), 0)
		H.expect(sid).toBe("Arcobaleno")
		H.expect(spity).toBe(0)
	end)

	H.it("AC-2 pity 48 não força; pity 49 força Lendário ou Secreto", function()
		local _, p48 = Gacha.roll(constRng(0.5), 48)
		H.expect(p48).toBe(49)
		H.expect(rarityOf((Gacha.roll(constRng(0.5), 48)))).toBe("Comum")
		-- com pity 49, x = 0.5 já cai em Lendário (top = 0.99 / 0.01)
		local lid, lpity = Gacha.roll(constRng(0.5), 49)
		H.expect(rarityOf(lid)).toBe("Lendário")
		H.expect(lpity).toBe(0)
		-- com pity 49, x = 0.999 cai em Secreto e zera
		local sid, spity = Gacha.roll(constRng(0.999), 49)
		H.expect(rarityOf(sid)).toBe("Secreto")
		H.expect(spity).toBe(0)
	end)

	H.it("AC-2 pity 49 garante Lendário ou melhor e zera (200 rolagens)", function()
		local rng = newRng(7)
		for _ = 1, 200 do
			local id, pity = Gacha.roll(rng, 49)
			local r = rarityOf(id)
			H.expect(r == "Lendário" or r == "Secreto").toBe(true)
			H.expect(pity).toBe(0)
		end
	end)

	H.it("AC-2 Secreto zera o pity no spin", function()
		local p = Profile.new()
		p.diamonds = 50
		p.pity = 20
		local ok, results = Gacha.spin(p, 1, constRng(0.999999))
		H.expect(ok).toBe(true)
		H.expect(results[1].rarity).toBe("Secreto")
		H.expect(p.pity).toBe(0)
	end)

	H.it("AC-3 1 milhão de giros respeita as probabilidades", function()
		local rng = newRng(12345)
		local counts: { [string]: number } = {}
		local n = 1000000
		for _ = 1, n do
			local id = Gacha.roll(rng, 0)
			local r = rarityOf(id)
			counts[r] = (counts[r] or 0) + 1
		end
		for _, r in Config.Rarities do
			local pct = (counts[r] or 0) / n * 100
			H.expect(math.abs(pct - Config.Probabilities[r]) < 0.5).toBe(true)
		end
		H.expect((counts["Secreto"] or 0) >= 1 and (counts["Secreto"] or 0) <= 300).toBe(true)
	end)

	H.it("AC-4 só aceita 1 ou 10 e cobra 50 e 450", function()
		local p = Profile.new()
		p.diamonds = 1000
		local ok, results = Gacha.spin(p, 1, newRng(3))
		H.expect(ok).toBe(true)
		H.expect(#results).toBe(1)
		H.expect(p.diamonds).toBe(950)
		ok, results = Gacha.spin(p, 10, newRng(4))
		H.expect(ok).toBe(true)
		H.expect(#results).toBe(10)
		H.expect(p.diamonds).toBe(500)
		for _, q in { 0, 2, 5, 11, -1, 1.5 } do
			local before = p.diamonds
			local bad, reason = Gacha.spin(p, q, newRng(5))
			H.expect(bad).toBe(false)
			H.expect(reason).toBe("quantidade-invalida")
			H.expect(p.diamonds).toBe(before)
		end
		local anyQ: any = "10"
		H.expect((Gacha.spin(p, anyQ, newRng(5)))).toBe(false)
		local nilQ: any = nil
		H.expect((Gacha.spin(p, nilQ, newRng(5)))).toBe(false)
		H.expect(p.diamonds).toBe(500)
	end)

	H.it("AC-4 saldo exato: 50 paga 1 giro e 450 paga 10 giros", function()
		local p = Profile.new()
		p.diamonds = 50
		local ok, results = Gacha.spin(p, 1, newRng(10))
		H.expect(ok).toBe(true)
		H.expect(#results).toBe(1)
		H.expect(p.diamonds).toBe(0)
		local again, reason = Gacha.spin(p, 1, newRng(10))
		H.expect(again).toBe(false)
		H.expect(reason).toBe("sem-diamantes")

		p.diamonds = 450
		ok, results = Gacha.spin(p, 10, newRng(11))
		H.expect(ok).toBe(true)
		H.expect(#results).toBe(10)
		H.expect(p.diamonds).toBe(0)
	end)

	H.it("AC-4 sem saldo recusa e não muda nada (1 giro com 49, 10 giros com 449)", function()
		local p = Profile.new()
		p.diamonds = 49
		local ok, reason = Gacha.spin(p, 1, newRng(3))
		H.expect(ok).toBe(false)
		H.expect(reason).toBe("sem-diamantes")
		H.expect(p.diamonds).toBe(49)
		H.expect(#p.brainrots).toBe(1)
		H.expect(p.pity).toBe(0)
		p.diamonds = 449
		H.expect((Gacha.spin(p, 10, newRng(3)))).toBe(false)
		H.expect(p.diamonds).toBe(449)
		H.expect(#p.brainrots).toBe(1)
		H.expect(p.brainrots[1].level).toBe(1)
	end)

	H.it("AC-4 repetido sobe +1 de nível e novo entra em nível 1", function()
		local p = Profile.new()
		p.diamonds = 100000
		local rng = newRng(99)
		local sawNew, sawUp = false, false
		for _ = 1, 300 do
			local before: { [string]: number } = {}
			for _, b in p.brainrots do
				before[b.id] = b.level
			end
			local ok, results = Gacha.spin(p, 1, rng)
			H.expect(ok).toBe(true)
			local r = results[1]
			H.expect(Brainrots.get(r.id) ~= nil).toBe(true)
			if before[r.id] == nil then
				sawNew = true
				H.expect(r.isNew).toBe(true)
				H.expect(r.level).toBe(1)
			else
				sawUp = true
				H.expect(r.isNew).toBe(false)
				H.expect(r.level).toBe(math.min(before[r.id] + 1, Config.MaxLevel))
			end
		end
		H.expect(sawNew and sawUp).toBe(true)
		for _, b in p.brainrots do
			H.expect(b.level >= 1 and b.level <= Config.MaxLevel).toBe(true)
		end
	end)

	H.it("AC-4 duplicata no MaxLevel não passa de 25", function()
		-- caso direto: rng 0 rola Tralelito, que já está no máximo
		local p = Profile.new()
		p.diamonds = 10000
		p.brainrots = { { id = "Tralelito", level = Config.MaxLevel } }
		local ok, results = Gacha.spin(p, 10, constRng(0))
		H.expect(ok).toBe(true)
		H.expect(results[1].id).toBe("Tralelito")
		H.expect(results[1].isNew).toBe(false)
		H.expect(results[1].level).toBe(Config.MaxLevel)
		H.expect(p.brainrots[1].level).toBe(Config.MaxLevel)
		H.expect(#p.brainrots).toBe(1)

		-- coleção completa no máximo: nenhum nível passa de 25
		local full = Profile.new()
		full.diamonds = 100000
		full.brainrots = {}
		for _, d in Brainrots.list() do
			table.insert(full.brainrots, { id = d.id, level = Config.MaxLevel })
		end
		ok, results = Gacha.spin(full, 10, newRng(8))
		H.expect(ok).toBe(true)
		for _, r in results do
			H.expect(r.level).toBe(Config.MaxLevel)
			H.expect(r.isNew).toBe(false)
		end
		for _, b in full.brainrots do
			H.expect(b.level).toBe(Config.MaxLevel)
		end
		H.expect(#full.brainrots).toBe(14)
	end)

	H.it("AC-2 pity avança e Lendário garantido em até 50 giros", function()
		local p = Profile.new()
		p.diamonds = 1000000
		local rng = newRng(2024)
		local sinceLegend = 0
		for _ = 1, 2000 do
			local _, results = Gacha.spin(p, 1, rng)
			local r = results[1].rarity
			if r == "Lendário" or r == "Secreto" then
				sinceLegend = 0
				H.expect(p.pity).toBe(0)
			else
				sinceLegend += 1
			end
			H.expect(sinceLegend < Config.PityThreshold).toBe(true)
		end
	end)
end)

return nil
