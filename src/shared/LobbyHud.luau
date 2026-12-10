--!strict
-- Dados do HUD do lobby (puro): diamantes, time de 4 vagas, objetivo e giros até o pity.
local BrainrotsConfig = require("./Config/Brainrots")
local GachaConfig = require("./Config/Gacha")
local MissionsConfig = require("./Config/Missions")
local Strings = require("./Strings")

export type Slot = {
	id: string,
	name: string,
	rarity: string,
	color: { r: number, g: number, b: number },
	level: number,
}
export type View = { diamonds: number, team: { Slot? }, objective: string?, pity: number }

local LobbyHud = {}

local function levelOf(profile: any, id: string): number
	if type(profile.brainrots) == "table" then
		for _, b in profile.brainrots do
			if type(b) == "table" and b.id == id and type(b.level) == "number" then
				return b.level
			end
		end
	end
	return 1
end

local function textOf(mission: any): string
	local template: string = Strings.MissionText[mission.id] or mission.id
	if string.find(template, "%%d") then
		return string.format(template, mission.goal)
	end
	return template
end

-- cfg opcional: { Brainrots, Gacha, Missions } (padrão = Config do jogo).
function LobbyHud.view(profile: any, cfg: any?): View
	local config: any = cfg or {}
	local brainrots: any = config.Brainrots or BrainrotsConfig
	local gacha: any = config.Gacha or GachaConfig
	local missions: any = config.Missions or MissionsConfig
	local p: any = if type(profile) == "table" then profile else {}

	local team: { Slot? } = {}
	local maxTeam: number = gacha.MaxTeam
	local ids: any = if type(p.team) == "table" then p.team else {}
	for i = 1, maxTeam do
		local id: any = ids[i]
		local def: any = if type(id) == "string" then brainrots[id] else nil
		if def then
			team[i] = {
				id = id,
				name = def.name,
				rarity = def.rarity,
				color = def.color,
				level = levelOf(p, id),
			}
		end
	end

	local m: any = if type(p.missions) == "table" then p.missions else {}
	local objective: string? = nil
	local trail: any = if type(m.trail) == "table" then m.trail else {}
	local index: number = if type(trail.index) == "number" then trail.index else 1
	local current: any = missions.Trail[index]
	if current then
		objective = textOf(current)
	else
		local daily: any = if type(m.daily) == "table" and type(m.daily.list) == "table"
			then m.daily.list
			else {}
		for _, entry in daily do
			if type(entry) == "table" and entry.claimed ~= true then
				for _, def in missions.DailyPool do
					local progress: any = entry.progress
					if def.id == entry.id and (type(progress) ~= "number" or progress < def.goal) then
						objective = textOf(def)
						break
					end
				end
				if objective then
					break
				end
			end
		end
	end

	local pityNow: number = if type(p.pity) == "number" then p.pity else 0
	return {
		diamonds = if type(p.diamonds) == "number" then p.diamonds else 0,
		team = team,
		objective = objective,
		pity = math.max(0, gacha.PityThreshold - pityNow),
	}
end

return LobbyHud
