--!strict
-- Missões diárias (puro): 3 novas do pool a cada dia UTC; sorteio estável por dia + UserId.
local Config = require("./Config/Missions")

local Daily = {}

function Daily.dayOf(nowUtc: number): number
	return math.floor(nowUtc / Config.SecondsPerDay)
end

-- Gerador congruencial simples e determinístico (sem Random do Roblox).
local function nextRand(seed: number): number
	return (seed * 1103515245 + 12345) % 2147483648
end

-- Sorteia `count` ids distintos do pool, determinístico por (dia, userId).
function Daily.pick(day: number, userId: number): { string }
	local ids = {}
	for _, def in Config.DailyPool do
		table.insert(ids, def.id)
	end
	local seed = (day * 7919 + userId) % 2147483648
	for _ = 1, 4 do
		seed = nextRand(seed)
	end
	local picked = {}
	for i = 1, math.min(Config.DailyCount, #ids) do
		seed = nextRand(seed)
		local j = i + math.floor(seed / 65536) % (#ids - i + 1)
		ids[i], ids[j] = ids[j], ids[i]
		table.insert(picked, ids[i])
	end
	return picked
end

-- Troca de dia gera diárias novas (as antigas somem). Devolve true se renovou.
function Daily.ensure(profile: any, nowUtc: number, userId: number?): boolean
	if type(profile.missions) ~= "table" then
		profile.missions = {}
	end
	local m = profile.missions
	local day = Daily.dayOf(nowUtc)
	if type(m.daily) == "table" and m.daily.day == day and type(m.daily.list) == "table" then
		return false
	end
	local list = {}
	for _, id in Daily.pick(day, userId or 0) do
		table.insert(list, { id = id, progress = 0, claimed = false })
	end
	m.daily = { day = day, list = list }
	return true
end

return Daily
