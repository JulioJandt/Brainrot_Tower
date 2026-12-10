--!strict
local H = require("./harness")
local Profile = require("../src/shared/Profile")
local DataConfig = require("../src/shared/Config/Data")

H.describe("Profile", function()
	H.it(
		"AC-1 Profile.new cria o perfil padrão (version, diamantes, brainrot inicial, fase, pity)",
		function()
			local p = Profile.new()
			H.expect(p.version).toBe(1)
			H.expect(p.diamonds).toBe(0)
			H.expect(#p.brainrots).toBe(1)
			H.expect(p.brainrots[1].id).toBe(DataConfig.StarterBrainrot)
			H.expect(p.brainrots[1].level).toBe(1)
			H.expect(p.team[1]).toBe(DataConfig.StarterBrainrot)
			H.expect(#p.team).toBe(1)
			H.expect(p.pity).toBe(0)
		end
	)

	H.it("AC-1 Profile.new libera só a fase 1-1", function()
		local p = Profile.new()
		H.expect(p.stages[DataConfig.StarterStage]).toBe(true)
		H.expect(p.stages["1-1"]).toBe(true)
		local count = 0
		for _ in p.stages do
			count += 1
		end
		H.expect(count).toBe(1)
	end)

	H.it("AC-1 Profile.new devolve tabelas independentes a cada chamada", function()
		local a = Profile.new()
		local b = Profile.new()
		a.diamonds = 99
		table.insert(a.team, "X")
		H.expect(b.diamonds).toBe(0)
		H.expect(#b.team).toBe(1)
	end)

	H.it("AC-2 Profile.migrate preenche campos faltantes sem apagar os existentes", function()
		local p = Profile.migrate({ version = 1, diamonds = 42, pity = 7 })
		H.expect(p.diamonds).toBe(42)
		H.expect(p.pity).toBe(7)
		H.expect(p.brainrots[1].id).toBe(DataConfig.StarterBrainrot)
		H.expect(p.team[1]).toBe(DataConfig.StarterBrainrot)
		H.expect(p.stages["1-1"]).toBe(true)
		H.expect(p.version).toBe(1)
	end)

	H.it("AC-2 Profile.migrate de perfil antigo sem version assume versão atual", function()
		local p = Profile.migrate({ diamonds = 5 })
		H.expect(p.version).toBe(Profile.VERSION)
		H.expect(p.diamonds).toBe(5)
		H.expect(#p.brainrots).toBe(1)
	end)

	H.it("AC-2 Profile.migrate mantém brainrots e fases existentes", function()
		local p = Profile.migrate({
			version = 1,
			brainrots = { { id = "Bombardino", level = 3 } },
			stages = { ["1-1"] = true, ["1-2"] = true },
		})
		H.expect(#p.brainrots).toBe(1)
		H.expect(p.brainrots[1].id).toBe("Bombardino")
		H.expect(p.brainrots[1].level).toBe(3)
		H.expect(p.stages["1-2"]).toBe(true)
	end)

	H.it("AC-2 Profile.migrate com version maior que a atual gera erro", function()
		H.expect(function()
			Profile.migrate({ version = Profile.VERSION + 1, diamonds = 1 })
		end).toThrow()
	end)

	H.it("AC-2 Profile.migrate aceita a versão atual sem erro (borda)", function()
		local ok = pcall(Profile.migrate, { version = Profile.VERSION })
		H.expect(ok).toBe(true)
	end)

	H.it("AC-3 addDiamonds soma valor inteiro positivo", function()
		local p = Profile.new()
		local balance, ok = Profile.addDiamonds(p, 10)
		H.expect(ok).toBe(true)
		H.expect(balance).toBe(10)
		H.expect(p.diamonds).toBe(10)
	end)

	H.it("AC-3 addDiamonds recusa zero, negativo, fracionário, NaN e infinito", function()
		local p = Profile.new()
		p.diamonds = 5
		for _, v in { 0, -1, -0.5, 1.5, 0 / 0, math.huge } do
			local balance, ok = Profile.addDiamonds(p, v)
			H.expect(ok).toBe(false)
			H.expect(balance).toBe(5)
		end
		H.expect(p.diamonds).toBe(5)
	end)

	H.it("AC-3 addDiamonds recusa valor não numérico", function()
		local p = Profile.new()
		local _, ok = Profile.addDiamonds(p, "10" :: any)
		H.expect(ok).toBe(false)
		H.expect(p.diamonds).toBe(0)
	end)

	H.it("AC-3 spendDiamonds debita quando há saldo, incluindo saldo exato", function()
		local p = Profile.new()
		p.diamonds = 10
		local balance, ok = Profile.spendDiamonds(p, 4)
		H.expect(ok).toBe(true)
		H.expect(balance).toBe(6)
		balance, ok = Profile.spendDiamonds(p, 6)
		H.expect(ok).toBe(true)
		H.expect(balance).toBe(0)
	end)

	H.it("AC-3 spendDiamonds recusa valor maior que o saldo (saldo nunca negativo)", function()
		local p = Profile.new()
		p.diamonds = 3
		local balance, ok = Profile.spendDiamonds(p, 4)
		H.expect(ok).toBe(false)
		H.expect(balance).toBe(3)
		H.expect(p.diamonds).toBe(3)
	end)

	H.it("AC-3 spendDiamonds recusa zero, negativo e fracionário", function()
		local p = Profile.new()
		p.diamonds = 10
		for _, v in { 0, -5, 2.5, 0 / 0 } do
			local balance, ok = Profile.spendDiamonds(p, v)
			H.expect(ok).toBe(false)
			H.expect(balance).toBe(10)
		end
		H.expect(p.diamonds).toBe(10)
	end)

	H.it("AC-3 spendDiamonds com saldo zero recusa qualquer valor", function()
		local p = Profile.new()
		local _, ok = Profile.spendDiamonds(p, 1)
		H.expect(ok).toBe(false)
		H.expect(p.diamonds).toBe(0)
	end)
end)

return nil
