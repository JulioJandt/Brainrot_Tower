--!strict
-- "Meu Time": 1 a MaxTeam brainrots do jogador, sem repetidos (puro).
local Config = require("./Config/Gacha")
local Profile = require("./Profile")

local Team = {}

-- Devolve (ok, motivo). Recusado = perfil intacto.
function Team.set(profile: Profile.Profile, ids: any): (boolean, string?)
	if type(ids) ~= "table" then
		return false, "formato-invalido"
	end
	local count = 0
	for _ in ids do
		count += 1
	end
	if count < 1 or count > Config.MaxTeam or #ids ~= count then
		return false, "tamanho-invalido"
	end
	local owned: { [string]: boolean } = {}
	for _, b in profile.brainrots do
		owned[b.id] = true
	end
	local seen: { [string]: boolean } = {}
	for _, id in ids do
		if type(id) ~= "string" then
			return false, "formato-invalido"
		end
		if not owned[id] then
			return false, "nao-possui"
		end
		if seen[id] then
			return false, "repetido"
		end
		seen[id] = true
	end
	local team: { string } = {}
	for _, id in ids do
		table.insert(team, id)
	end
	profile.team = team
	return true, nil
end

return Team
