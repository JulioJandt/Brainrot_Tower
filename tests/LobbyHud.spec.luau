--!strict
local H = require("./harness")
local Profile = require("../src/shared/Profile")
local LobbyHud = require("../src/shared/LobbyHud")

H.describe("LobbyHud", function()
	H.it("AC-1/2 perfil novo", function()
		local v: any = LobbyHud.view(Profile.new())
		H.expect(v.diamonds).toBe(0)
		H.expect(v.team[1] ~= nil).toBe(true)
		H.expect(v.team[2] == nil).toBe(true)
		H.expect(v.objective ~= nil).toBe(true)
		H.expect(v.pity).toBe(50)
	end)
	H.it("AC-2 id desconhecido deixa vaga vazia", function()
		local p = Profile.new()
		p.team = { "Xis", "Tralelito" }
		local v: any = LobbyHud.view(p)
		H.expect(v.team[1] == nil).toBe(true)
		H.expect(v.team[2] ~= nil).toBe(true)
	end)
	H.it("AC-2 trilha concluída sem diárias = nil", function()
		local p = Profile.new()
		p.missions = { trail = { index = 99, progress = 0 }, daily = { day = 1, list = {} } }
		H.expect(LobbyHud.view(p).objective == nil).toBe(true)
	end)
	H.it("AC-1 trilha concluída mostra primeira diária pendente", function()
		local p = Profile.new()
		p.missions = {
			trail = { index = 99, progress = 0 },
			daily = {
				day = 1,
				list = {
					{ id = "d1", progress = 3, claimed = false },
					{ id = "d2", progress = 0, claimed = false },
				},
			},
		}
		H.expect(LobbyHud.view(p).objective).toBe("Vença 2 partidas")
	end)

	H.it("AC-1 time com 4 brainrots preenche as 4 vagas na ordem", function()
		local p = Profile.new()
		local ids = { "Tralelito", "Pipoquini", "Sapatino", "Bananeli" }
		p.team = ids
		local v: any = LobbyHud.view(p)
		for i, id in ids do
			H.expect(v.team[i] ~= nil).toBe(true)
			H.expect(v.team[i].id).toBe(id)
		end
		H.expect(#v.team).toBe(4)
	end)
	H.it("AC-1 time com 1 brainrot deixa as outras 3 vagas nil", function()
		local p = Profile.new()
		p.team = { "Tralelito" }
		local v: any = LobbyHud.view(p)
		H.expect(v.team[1] ~= nil).toBe(true)
		H.expect(v.team[2] == nil).toBe(true)
		H.expect(v.team[3] == nil).toBe(true)
		H.expect(v.team[4] == nil).toBe(true)
	end)
	H.it("AC-1 time com mais de MaxTeam ids mostra só 4 vagas", function()
		local p = Profile.new()
		p.team = { "Tralelito", "Pipoquini", "Sapatino", "Bananeli", "Gelatino" }
		local v: any = LobbyHud.view(p)
		H.expect(v.team[4] ~= nil).toBe(true)
		H.expect(v.team[5] == nil).toBe(true)
	end)
	H.it("AC-2 time vazio deixa as 4 vagas nil", function()
		local p = Profile.new()
		p.team = {}
		local v: any = LobbyHud.view(p)
		for i = 1, 4 do
			H.expect(v.team[i] == nil).toBe(true)
		end
	end)
	H.it("AC-2 todas as vagas com id desconhecido ficam nil", function()
		local p = Profile.new()
		p.team = { "Xis", "Yyy" }
		local v: any = LobbyHud.view(p)
		H.expect(v.team[1] == nil and v.team[2] == nil).toBe(true)
	end)

	H.it("AC-1 diamantes vêm do perfil", function()
		local p = Profile.new()
		p.diamonds = 120
		H.expect(LobbyHud.view(p).diamonds).toBe(120)
	end)
	H.it("AC-2 diamantes e pity inválidos caem no padrão", function()
		local p: any = Profile.new()
		p.diamonds = "abc"
		p.pity = "abc"
		local v: any = LobbyHud.view(p)
		H.expect(v.diamonds).toBe(0)
		H.expect(v.pity).toBe(50)
	end)

	H.it("AC-1 pity = giros até o Lendário garantido (50)", function()
		local cases = { { 0, 50 }, { 10, 40 }, { 49, 1 }, { 50, 0 }, { 60, 0 } }
		for _, c in cases do
			local p = Profile.new()
			p.pity = c[1]
			H.expect(LobbyHud.view(p).pity).toBe(c[2])
		end
	end)

	H.it("AC-1 cor, nome, raridade e nível vêm do Config e da coleção", function()
		local p = Profile.new()
		p.brainrots = { { id = "Pipoquini", level = 4 }, { id = "Tralelito", level = 1 } }
		p.team = { "Pipoquini" }
		local slot: any = LobbyHud.view(p).team[1]
		H.expect(slot.id).toBe("Pipoquini")
		H.expect(slot.name).toBe("Pipoquini Estoura")
		H.expect(slot.rarity).toBe("Comum")
		H.expect(slot.level).toBe(4)
		H.expect(slot.color).toEqual({ r = 255, g = 230, b = 120 })
	end)
	H.it("AC-1 nível padrão é 1 quando o brainrot não está na coleção", function()
		local p = Profile.new()
		p.team = { "Pipoquini" }
		local slot: any = LobbyHud.view(p).team[1]
		H.expect(slot.level).toBe(1)
	end)
	H.it("AC-1 cor e nome vêm do cfg injetado", function()
		local cfg = {
			Brainrots = {
				Foo = {
					id = "Foo",
					name = "Foo X",
					rarity = "Raro",
					color = { r = 1, g = 2, b = 3 },
					order = 1,
				},
			},
			Gacha = { MaxTeam = 4, PityThreshold = 50 },
			Missions = { Trail = { { id = "t1", goal = 1 } }, DailyPool = {} },
		}
		local p = Profile.new()
		p.brainrots = { { id = "Foo", level = 2 } }
		p.team = { "Foo" }
		local v: any = LobbyHud.view(p, cfg)
		H.expect(v.team[1].name).toBe("Foo X")
		H.expect(v.team[1].color).toEqual({ r = 1, g = 2, b = 3 })
		H.expect(v.team[1].level).toBe(2)
		H.expect(v.objective).toBe("Fale com o Capitão Bigorna")
	end)

	H.it("AC-1 objetivo é a missão atual da Trilha", function()
		local p = Profile.new()
		p.missions = { trail = { index = 2, progress = 0 }, daily = { day = 1, list = {} } }
		H.expect(LobbyHud.view(p).objective).toBe("Gire a máquina 1 vez")
		p.missions.trail.index = 4
		H.expect(LobbyHud.view(p).objective).toBe("Vença a fase 1-1")
	end)
	H.it("AC-1 Trilha em andamento ignora as diárias", function()
		local p = Profile.new()
		p.missions = {
			trail = { index = 2, progress = 0 },
			daily = { day = 1, list = { { id = "d2", progress = 0, claimed = false } } },
		}
		H.expect(LobbyHud.view(p).objective).toBe("Gire a máquina 1 vez")
	end)
	H.it("AC-1 diária já resgatada é pulada", function()
		local p = Profile.new()
		p.missions = {
			trail = { index = 99, progress = 0 },
			daily = {
				day = 1,
				list = {
					{ id = "d1", progress = 3, claimed = true },
					{ id = "d2", progress = 0, claimed = false },
				},
			},
		}
		H.expect(LobbyHud.view(p).objective).toBe("Vença 2 partidas")
	end)
	H.it("AC-2 diárias todas resgatadas e Trilha concluída = nil", function()
		local p = Profile.new()
		p.missions = {
			trail = { index = 99, progress = 0 },
			daily = {
				day = 1,
				list = {
					{ id = "d1", progress = 3, claimed = true },
					{ id = "d2", progress = 2, claimed = true },
				},
			},
		}
		H.expect(LobbyHud.view(p).objective == nil).toBe(true)
	end)
	H.it("AC-2 perfil sem missions usa a primeira missão da Trilha", function()
		local p = Profile.new()
		p.missions = {}
		H.expect(LobbyHud.view(p).objective).toBe("Fale com o Capitão Bigorna")
	end)
end)
