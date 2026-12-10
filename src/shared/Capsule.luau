--!strict
-- Lógica pura de uma cápsula (elevador): fila de jogadores, líder e contagem até o teleporte.
local LobbyConfig = require("./Config/Lobby")

export type Capsule = {
	players: { number },
	mapId: string?,
	stage: number?,
	timer: number?,
}
export type Event = { kind: string, players: { number }, mapId: string, stage: number }

local Capsule = {}

function Capsule.new(): Capsule
	return { players = {}, mapId = nil, stage = nil, timer = nil }
end

function Capsule.leader(c: Capsule): number?
	return c.players[1]
end

function Capsule.has(c: Capsule, uid: number): boolean
	return table.find(c.players, uid) ~= nil
end

function Capsule.join(c: Capsule, uid: number): (boolean, string?)
	if Capsule.has(c, uid) then
		return false, "ja-na-capsula"
	end
	if #c.players >= LobbyConfig.CapsuleMaxPlayers then
		return false, "capsula-cheia"
	end
	table.insert(c.players, uid)
	return true, nil
end

local function reset(c: Capsule)
	c.mapId = nil
	c.stage = nil
	c.timer = nil
end

function Capsule.leave(c: Capsule, uid: number): boolean
	local i = table.find(c.players, uid)
	if i == nil then
		return false
	end
	local wasLeader = i == 1
	table.remove(c.players, i) -- o próximo da fila vira líder (posição 1)
	if wasLeader then
		reset(c) -- cancela a contagem; o novo líder escolhe de novo
	end
	if #c.players == 0 then
		reset(c)
	end
	return true
end

-- Só o líder escolhe; (re)inicia a contagem.
function Capsule.setStage(c: Capsule, uid: number, mapId: string, stage: number): (boolean, string?)
	if Capsule.leader(c) ~= uid then
		return false, "nao-e-lider"
	end
	c.mapId = mapId
	c.stage = stage
	c.timer = LobbyConfig.CapsuleCountdown
	return true, nil
end

-- Avança a contagem. No fim emite "launch" uma única vez e esvazia a cápsula.
function Capsule.step(c: Capsule, dt: number): { Event }
	local events: { Event } = {}
	local timer = c.timer
	if timer == nil or c.mapId == nil or c.stage == nil or #c.players == 0 then
		return events
	end
	timer -= dt
	if timer > 0 then
		c.timer = timer
		return events
	end
	table.insert(
		events,
		{ kind = "launch", players = table.clone(c.players), mapId = c.mapId, stage = c.stage }
	)
	c.players = {}
	reset(c)
	return events
end

-- Para o texto acima da cápsula: (jogadores, máximo, segundos restantes ou nil).
function Capsule.status(c: Capsule): (number, number, number?)
	local t = c.timer
	return #c.players, LobbyConfig.CapsuleMaxPlayers, if t then math.max(0, math.ceil(t)) else nil
end

return Capsule
