--!strict
local H = require("./harness")
local Daily = require("../src/shared/Daily")
local Profile = require("../src/shared/Profile")
local Config = require("../src/shared/Config/Missions")

local function poolIds(): { [string]: boolean }
	local set = {}
	for _, def in Config.DailyPool do
		set[def.id] = true
	end
	return set
end

H.describe("Daily (spec 006)", function()
	H.it("AC-4 dia UTC é floor(t/86400)", function()
		H.expect(Daily.dayOf(0)).toBe(0)
		H.expect(Daily.dayOf(86399)).toBe(0)
		H.expect(Daily.dayOf(86400)).toBe(1)
		H.expect(Daily.dayOf(172800)).toBe(2)
	end)

	H.it("AC-4 virada do dia UTC (86399 → 86400) gera 3 missões novas", function()
		local p: any = Profile.new()
		H.expect(Daily.ensure(p, 86399, 1001)).toBe(true)
		H.expect(p.missions.daily.day).toBe(0)
		local antes = p.missions.daily.list
		H.expect(#antes).toBe(3)
		H.expect(Daily.ensure(p, 86400, 1001)).toBe(true)
		H.expect(p.missions.daily.day).toBe(1)
		H.expect(#p.missions.daily.list).toBe(3)
		-- a lista é uma nova tabela (as diárias anteriores somem)
		H.expect(p.missions.daily.list ~= antes).toBe(true)
	end)

	H.it("AC-4 no mesmo dia, ensure não renova (devolve false) e mantém progresso", function()
		local p: any = Profile.new()
		Daily.ensure(p, 100000, 7)
		p.missions.daily.list[1].progress = 2
		local lista = p.missions.daily.list
		H.expect(Daily.ensure(p, 100001, 7)).toBe(false)
		H.expect(p.missions.daily.list).toBe(lista)
		H.expect(p.missions.daily.list[1].progress).toBe(2)
	end)

	H.it("AC-4 no mesmo dia e mesmo userId, as 3 missões são as mesmas", function()
		local a = Daily.pick(5000, 42)
		local b = Daily.pick(5000, 42)
		H.expect(#a).toBe(3)
		H.expect(a[1]).toBe(b[1])
		H.expect(a[2]).toBe(b[2])
		H.expect(a[3]).toBe(b[3])
	end)

	H.it("AC-4 mesmo dia com instantes diferentes do mesmo dia dá as mesmas missões", function()
		local p1: any = Profile.new()
		local p2: any = Profile.new()
		Daily.ensure(p1, 86400, 9)
		Daily.ensure(p2, 86400 + 86399, 9)
		H.expect(p1.missions.daily.list).toEqual(p2.missions.daily.list)
	end)

	H.it("AC-4 userIds diferentes podem sortear diárias diferentes (sorteio depende do UserId)", function()
		local diferentes = false
		for uid = 1, 30 do
			local a = Daily.pick(5000, 1)
			local b = Daily.pick(5000, uid + 1)
			if a[1] ~= b[1] or a[2] ~= b[2] or a[3] ~= b[3] then
				diferentes = true
				break
			end
		end
		H.expect(diferentes).toBe(true)
	end)

	H.it(
		"AC-4 as 3 diárias de um sorteio são distintas e vêm do pool (dias e userIds variados)",
		function()
			local ids = poolIds()
			for day = 0, 40 do
				for uid = 1, 5 do
					local list = Daily.pick(day, uid)
					H.expect(#list).toBe(3)
					H.expect(list[1] ~= list[2]).toBe(true)
					H.expect(list[1] ~= list[3]).toBe(true)
					H.expect(list[2] ~= list[3]).toBe(true)
					for _, id in list do
						H.expect(ids[id]).toBe(true)
					end
				end
			end
		end
	)

	H.it("AC-4 userId ausente (nil) não quebra e é determinístico", function()
		local p: any = Profile.new()
		H.expect(Daily.ensure(p, 0)).toBe(true)
		H.expect(#p.missions.daily.list).toBe(3)
		local p2: any = Profile.new()
		Daily.ensure(p2, 0, 0)
		H.expect(p.missions.daily.list).toEqual(p2.missions.daily.list)
	end)

	H.it("AC-4 cada diária nova começa com progresso 0 e não paga", function()
		local p: any = Profile.new()
		Daily.ensure(p, 200000, 3)
		for _, entry in p.missions.daily.list do
			H.expect(entry.progress).toBe(0)
			H.expect(entry.claimed).toBe(false)
		end
	end)

	H.it("AC-4 o pool de diárias paga de 20 a 40 💎 cada", function()
		for _, def in Config.DailyPool do
			H.expect(def.reward >= 20).toBe(true)
			H.expect(def.reward <= 40).toBe(true)
		end
	end)

	H.it("AC-4 o sorteio cobre o pool (ao longo de dias, todas as diárias aparecem)", function()
		local vistos: { [string]: boolean } = {}
		for day = 0, 200 do
			for _, id in Daily.pick(day, 77) do
				vistos[id] = true
			end
		end
		for id in poolIds() do
			H.expect(vistos[id]).toBe(true)
		end
	end)
end)
