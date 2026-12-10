--!strict
-- Missões (puro): Trilha do Iniciante em sequência + diárias. Estado em profile.missions.
-- missions = { trail = { index, progress }, daily = { day, list = { {id, progress, claimed} } } }
local Config = require("./Config/Missions")
local Profile = require("./Profile")

export type Mission =
	{ id: string, type: string, goal: number, reward: number, stage: string?, area: string? }

local Missions = {}

local function stateOf(profile: any): any
	if type(profile.missions) ~= "table" then
		profile.missions = {}
	end
	local m = profile.missions
	if type(m.trail) ~= "table" then
		m.trail = { index = 1, progress = 0 }
	end
	if type(m.trail.index) ~= "number" then
		m.trail.index = 1
	end
	if type(m.trail.progress) ~= "number" then
		m.trail.progress = 0
	end
	if type(m.daily) ~= "table" then
		m.daily = { day = -1, list = {} }
	end
	if type(m.daily.list) ~= "table" then
		m.daily.list = {}
	end
	return m
end

local dailyDefs: { [string]: any } = {}
for _, def in Config.DailyPool do
	dailyDefs[def.id] = def
end

-- Missão atual da trilha (nil depois da última).
function Missions.currentTrail(profile: any): Mission?
	return Config.Trail[stateOf(profile).trail.index]
end

function Missions.trailProgress(profile: any): number
	return stateOf(profile).trail.progress
end

-- Lista de ativas: { mission, progress, claimed, kind } (trilha atual primeiro, depois diárias).
function Missions.active(profile: any): { any }
	local m = stateOf(profile)
	local list = {}
	local cur = Config.Trail[m.trail.index]
	if cur then
		table.insert(list, { mission = cur, progress = m.trail.progress, claimed = false, kind = "trail" })
	end
	for _, entry in m.daily.list do
		local def = dailyDefs[entry.id]
		if def then
			table.insert(
				list,
				{ mission = def, progress = entry.progress, claimed = entry.claimed == true, kind = "daily" }
			)
		end
	end
	return list
end

-- Soma qtd às missões ativas do mesmo tipo. detail = chave da fase (só para winStage).
function Missions.onEvent(profile: any, event: string, qty: number?, detail: string?)
	if qty == nil and (event == "defeat_enemies" or event == "place_towers") then
		return -- contagem ausente da partida não vale +1
	end
	local n = qty or 1
	if type(n) ~= "number" or n <= 0 or n % 1 ~= 0 then
		return
	end
	local m = stateOf(profile)
	local cur = Config.Trail[m.trail.index]
	if cur and cur.type == event and (cur.stage == nil or cur.stage == detail) then
		m.trail.progress = math.min(cur.goal, m.trail.progress + n)
	end
	for _, entry in m.daily.list do
		local def = dailyDefs[entry.id]
		if def and def.type == event and not entry.claimed then
			entry.progress = math.min(def.goal, entry.progress + n)
		end
	end
end

-- Devolve (ok, motivoOuDiamantes).
function Missions.claim(profile: any, missionId: any): (boolean, any)
	if type(missionId) ~= "string" then
		return false, "id-invalido"
	end
	local m = stateOf(profile)
	local cur = Config.Trail[m.trail.index]
	if cur and cur.id == missionId then
		if m.trail.progress < cur.goal then
			return false, "incompleta"
		end
		Profile.addDiamonds(profile, cur.reward)
		m.trail.index += 1
		m.trail.progress = 0
		return true, cur.reward
	end
	for _, entry in m.daily.list do
		if entry.id == missionId then
			local def = dailyDefs[entry.id]
			if def == nil then
				return false, "inexistente"
			end
			if entry.claimed then
				return false, "ja-pega"
			end
			if entry.progress < def.goal then
				return false, "incompleta"
			end
			entry.claimed = true
			Profile.addDiamonds(profile, def.reward)
			return true, def.reward
		end
	end
	return false, "inexistente"
end

function Missions.hasClaimable(profile: any): boolean
	for _, a in Missions.active(profile) do
		if not a.claimed and a.progress >= a.mission.goal then
			return true
		end
	end
	return false
end

return Missions
