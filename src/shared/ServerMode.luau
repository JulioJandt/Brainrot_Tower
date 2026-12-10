--!strict
-- Decide se este servidor é lobby ou partida (puro).
export type Info = { privateServerId: string?, ownerId: number?, forcedMode: string? }

local ServerMode = {}

function ServerMode.detect(info: Info): string
	local forced = info.forcedMode
	if forced == "lobby" or forced == "match" then
		return forced
	end
	local id = info.privateServerId
	if type(id) == "string" and id ~= "" and (info.ownerId or 0) == 0 then
		return "match"
	end
	return "lobby"
end

return ServerMode
