--!strict
-- Esquema, padrão, migração e diamantes do perfil do jogador (puro).
local BrainrotsConfig = require("./Config/Brainrots")
local DataConfig = require("./Config/Data")
local GachaConfig = require("./Config/Gacha")

export type Brainrot = { id: string, level: number }
export type Profile = {
	version: number,
	diamonds: number,
	brainrots: { Brainrot },
	team: { string },
	stages: { [string]: boolean },
	stars: { [string]: number },
	missions: { [string]: any },
	pity: number,
	purchases: { string },
}

local Profile = {}
Profile.VERSION = 1

function Profile.new(): Profile
	local id = DataConfig.StarterBrainrot
	return {
		version = Profile.VERSION,
		diamonds = 0,
		brainrots = { { id = id, level = 1 } },
		team = { id },
		stages = { [DataConfig.StarterStage] = true },
		stars = {},
		missions = {},
		pity = 0,
		purchases = {},
	}
end

-- Preenche campos faltantes sem apagar os existentes. Versão futura → erro.
function Profile.migrate(data: any): Profile
	if type(data) ~= "table" then
		return Profile.new()
	end
	local version = data.version
	if type(version) == "number" and version > Profile.VERSION then
		error(`versão de perfil {version} é maior que a suportada ({Profile.VERSION})`)
	end
	local default = Profile.new()
	local function isCount(v: any): boolean
		return type(v) == "number" and v >= 0 and v % 1 == 0
	end
	local function isTable(v: any): boolean
		return type(v) == "table"
	end
	local checks: { [string]: (any) -> boolean } = {
		diamonds = isCount,
		pity = isCount,
		brainrots = isTable,
		team = isTable,
		stages = isTable,
		stars = isTable,
		missions = isTable,
		purchases = isTable,
	}
	for key, value in default :: any do
		local check = checks[key]
		if data[key] == nil or (check ~= nil and not check(data[key])) then
			data[key] = value
		end
	end
	data.version = Profile.VERSION
	Profile.fixBrainrots(data)
	return data :: Profile
end

-- Ids que não existem em Config/Brainrots (ex.: torres antigas) viram o inicial; une repetidos.
function Profile.fixBrainrots(data: any)
	local starter = DataConfig.StarterBrainrot
	local byId: { [string]: any } = {}
	local fixed: { Brainrot } = {}
	for _, b in data.brainrots do
		local id: any = if type(b) == "table" then b.id else nil
		local level: number = if type(b) == "table" and type(b.level) == "number"
			then math.floor(b.level)
			else 1
		level = math.clamp(level, 1, GachaConfig.MaxLevel)
		if type(id) ~= "string" or BrainrotsConfig[id] == nil then
			id = starter
		end
		local existing = byId[id]
		if existing then
			existing.level = math.max(existing.level, level)
		else
			local entry = { id = id, level = level }
			byId[id] = entry
			table.insert(fixed, entry)
		end
	end
	if #fixed == 0 then
		local entry = { id = starter, level = 1 }
		byId[starter] = entry
		table.insert(fixed, entry)
	end
	data.brainrots = fixed
	local team: { string } = {}
	local inTeam: { [string]: boolean } = {}
	local oldTeam: any = data.team
	for _, id: any in oldTeam do
		if type(id) == "string" and BrainrotsConfig[id] == nil then
			id = starter -- id antigo
		end
		if type(id) == "string" and byId[id] ~= nil and not inTeam[id] and #team < GachaConfig.MaxTeam then
			inTeam[id] = true
			table.insert(team, id)
		end
	end
	if #team == 0 then
		table.insert(team, fixed[1].id)
	end
	data.team = team
end

local function validAmount(n: any): boolean
	return type(n) == "number" and n > 0 and n % 1 == 0 and n < 2 ^ 53
end

-- Devolve (novoSaldo, ok).
function Profile.addDiamonds(profile: Profile, n: number): (number, boolean)
	if not validAmount(n) then
		return profile.diamonds, false
	end
	profile.diamonds += n
	return profile.diamonds, true
end

function Profile.spendDiamonds(profile: Profile, n: number): (number, boolean)
	if not validAmount(n) or n > profile.diamonds then
		return profile.diamonds, false
	end
	profile.diamonds -= n
	return profile.diamonds, true
end

return Profile
