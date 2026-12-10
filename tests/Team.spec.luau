--!strict
local H = require("./harness")
local Profile = require("../src/shared/Profile")
local Team = require("../src/shared/Team")

-- perfil com o inicial (Tralelito) + 4 comuns = 5 brainrots do jogador
local function profile()
	local p = Profile.new()
	for _, id in { "Pipoquini", "Sapatino", "Bananeli", "Gelatino" } do
		table.insert(p.brainrots, { id = id, level = 1 })
	end
	return p
end

H.describe("Team", function()
	H.it("AC-5 aceita 1 brainrot do jogador e guarda na ordem dada", function()
		local p = profile()
		H.expect((Team.set(p, { "Pipoquini" }))).toBe(true)
		H.expect(#p.team).toBe(1)
		H.expect(p.team[1]).toBe("Pipoquini")
		H.expect((Team.set(p, { "Sapatino", "Pipoquini" }))).toBe(true)
		H.expect(p.team).toEqual({ "Sapatino", "Pipoquini" })
	end)

	H.it("AC-5 aceita exatamente 4 brainrots do jogador", function()
		local p = profile()
		H.expect((Team.set(p, { "Tralelito", "Pipoquini", "Sapatino", "Bananeli" }))).toBe(true)
		H.expect(#p.team).toBe(4)
	end)

	H.it("AC-5 recusa vazio (0 brainrots) e deixa o time intacto", function()
		local p = profile()
		local snapshot = table.clone(p.team)
		H.expect((Team.set(p, {}))).toBe(false)
		H.expect(p.team).toEqual(snapshot)
	end)

	H.it("AC-5 recusa 5 brainrots e deixa o time intacto", function()
		local p = profile()
		local snapshot = table.clone(p.team)
		H.expect((Team.set(p, { "Tralelito", "Pipoquini", "Sapatino", "Bananeli", "Gelatino" }))).toBe(false)
		H.expect(p.team).toEqual(snapshot)
	end)

	H.it("AC-5 recusa repetido", function()
		local p = profile()
		local snapshot = table.clone(p.team)
		H.expect((Team.set(p, { "Pipoquini", "Pipoquini" }))).toBe(false)
		H.expect((Team.set(p, { "Pipoquini", "Sapatino", "Pipoquini" }))).toBe(false)
		H.expect(p.team).toEqual(snapshot)
	end)

	H.it("AC-5 recusa brainrot que o jogador não tem (real do Config e inexistente)", function()
		local p = profile()
		local snapshot = table.clone(p.team)
		-- Dragonelli existe no Config, mas o jogador não tem
		H.expect((Team.set(p, { "Dragonelli" }))).toBe(false)
		-- mistura: 1 válido + 1 não possuído → recusa tudo
		H.expect((Team.set(p, { "Pipoquini", "Dragonelli" }))).toBe(false)
		H.expect((Team.set(p, { "Dragonelli", "Inexistente" }))).toBe(false)
		H.expect(p.team).toEqual(snapshot)
	end)

	H.it("AC-5 recusa formato ruim", function()
		local p = profile()
		local snapshot = table.clone(p.team)
		local bad: any = "x"
		H.expect((Team.set(p, bad))).toBe(false)
		H.expect((Team.set(p, { 1 }))).toBe(false)
		H.expect((Team.set(p, nil))).toBe(false)
		H.expect(p.team).toEqual(snapshot)
	end)
end)

return nil
