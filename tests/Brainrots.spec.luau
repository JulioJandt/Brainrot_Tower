--!strict
local H = require("./harness")
local Brainrots = require("../src/shared/Brainrots")
local Config = require("../src/shared/Config/Brainrots")
local GachaConfig = require("../src/shared/Config/Gacha")
local Profile = require("../src/shared/Profile")

H.describe("Brainrots", function()
	H.it("AC-1 14 brainrots com a distribuição por raridade", function()
		local counts: { [string]: number } = {}
		local total = 0
		for _, d in Config do
			counts[d.rarity] = (counts[d.rarity] or 0) + 1
			total += 1
			H.expect(d.damage > 0 and d.range > 0 and d.cooldown > 0 and d.cost > 0).toBe(true)
			H.expect(type(d.color.r)).toBe("number")
		end
		H.expect(total).toBe(14)
		H.expect(counts["Comum"]).toBe(5)
		H.expect(counts["Raro"]).toBe(4)
		H.expect(counts["Épico"]).toBe(2)
		H.expect(counts["Lendário"]).toBe(2)
		H.expect(counts["Secreto"]).toBe(1)
	end)

	H.it("AC-1 cada brainrot tem id, nome, raridade válida e cor completa", function()
		for id, d in Config do
			H.expect(d.id).toBe(id)
			H.expect(type(d.name) == "string" and d.name ~= "").toBe(true)
			H.expect(table.find(GachaConfig.Rarities, d.rarity) ~= nil).toBe(true)
			H.expect(type(d.color.g) == "number" and type(d.color.b) == "number").toBe(true)
			H.expect(d.color.r >= 0 and d.color.r <= 255).toBe(true)
			H.expect(d.color.g >= 0 and d.color.g <= 255).toBe(true)
			H.expect(d.color.b >= 0 and d.color.b <= 255).toBe(true)
		end
	end)

	H.it("AC-1 toda raridade tem ao menos um brainrot na pool", function()
		for _, r in GachaConfig.Rarities do
			H.expect(#Brainrots.byRarity(r) > 0).toBe(true)
		end
	end)

	H.it("AC-1 não usa os nomes dos memes originais", function()
		local banned = { "tralalero", "bombardiro", "tung", "ballerina", "patapim", "lirili" }
		for _, d in Config do
			for _, b in banned do
				H.expect(string.find(string.lower(d.name), b, 1, true)).toBeNil()
			end
		end
	end)

	H.it("AC-1 substitui os 3 nomes antigos da 001", function()
		H.expect(Config["Tralala"]).toBeNil()
		H.expect(Config["Bombardilo"]).toBeNil()
		H.expect(Config["Cappuccin"]).toBeNil()
	end)

	H.it("AC-6 stats: +10% de dano por nível acima de 1", function()
		local base = Config.Tralelito.damage
		H.expect((Brainrots.stats("Tralelito", 1) :: any).damage).toBeCloseTo(base)
		H.expect((Brainrots.stats("Tralelito", 2) :: any).damage).toBeCloseTo(base * 1.1)
		H.expect((Brainrots.stats("Tralelito", 11) :: any).damage).toBeCloseTo(base * 2)
		H.expect(Brainrots.stats("Nope", 1)).toBeNil()
	end)

	H.it("AC-6 nível máximo (25) dá +240% de dano (bônus 10% x 24 níveis)", function()
		for _, d in Brainrots.list() do
			local s = Brainrots.stats(d.id, GachaConfig.MaxLevel) :: any
			H.expect(s.damage).toBeCloseTo(d.damage * 3.4)
		end
	end)

	H.it("AC-6 nível só altera o dano; alcance, cadência e custo ficam iguais", function()
		local d = Config.Dragonelli
		local s = Brainrots.stats("Dragonelli", 5) :: any
		H.expect(s.range).toBe(d.range)
		H.expect(s.cooldown).toBe(d.cooldown)
		H.expect(s.cost).toBe(d.cost)
	end)

	H.it("AC-6 nível abaixo de 1 não reduz o dano (fica no base)", function()
		local base = Config.Tralelito.damage
		H.expect((Brainrots.stats("Tralelito", 0) :: any).damage).toBeCloseTo(base)
		H.expect((Brainrots.stats("Tralelito", -3) :: any).damage).toBeCloseTo(base)
	end)

	H.it("013 AC-7 Vaquina Saturnina (Dragonelli) tem o maior dano por segundo no nível 1", function()
		local v = Config.Dragonelli
		H.expect(v.name).toBe("Vaquina Saturnina")
		H.expect(v.rarity).toBe("Lendário")
		H.expect(v.cost).toBe(900)
		H.expect(v.damage).toBe(380)
		H.expect(v.range).toBe(30)
		H.expect(v.cooldown).toBe(1.2)
		local vDps = v.damage / v.cooldown
		for id, d in Config do
			if id ~= "Dragonelli" then
				H.expect(vDps > d.damage / d.cooldown).toBe(true)
			end
		end
	end)

	H.it("migração: ids antigos de torre viram o inicial, sem repetidos", function()
		local p = Profile.migrate({
			version = 1,
			brainrots = { { id = "Tralala", level = 3 }, { id = "Bombardilo", level = 1 } },
			team = { "Tralala", "Cappuccin" },
		})
		H.expect(#p.brainrots).toBe(1)
		H.expect(p.brainrots[1].level).toBe(3)
		H.expect(Config[p.brainrots[1].id] ~= nil).toBe(true)
		H.expect(#p.team).toBe(1)
		H.expect(p.team[1]).toBe(p.brainrots[1].id)
		H.expect(GachaConfig.MaxTeam).toBe(4)
	end)
end)

return nil
