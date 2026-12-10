--!strict
-- Esquema, padrão, migração e diamantes do perfil do jogador (puro).
local DataConfig = require("./Config/Data")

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
	}
	for key, value in default :: any do
		local check = checks[key]
		if data[key] == nil or (check ~= nil and not check(data[key])) then
			data[key] = value
		end
	end
	data.version = Profile.VERSION
	return data :: Profile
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
