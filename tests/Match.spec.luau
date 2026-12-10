--!strict
local H = require("./harness")
local Match = require("../src/shared/Match")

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

return nil
