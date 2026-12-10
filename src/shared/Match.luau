--!strict
-- Máquina de estados da partida (pura). Avança por Match.step(dt).
local Brainrots = require("./Brainrots")
local Combat = require("./Combat")
local Economy = require("./Economy")
local Enemies = require("./Config/Enemies")
local Path = require("./Path")
local Targeting = require("./Targeting")

local Waves = require("./Waves")
local WavesConfig = require("./Config/Waves")

export type StageDef = { waves: { { WavesConfig.Group } }, healthMult: number, speedMult: number }
export type EnemyState = {
	uid: number,
	id: string,
	health: number,
	distance: number,
	speed: number,
	pos: Path.Vec,
}
export type TowerState = {
	slotId: number,
	towerId: string,
	level: number,
	owner: number,
	cooldown: number,
	pos: Path.Vec,
	range: number,
}
export type Event = { kind: string, enemy: EnemyState?, tower: TowerState?, owner: number? }
export type State = {
	status: string, -- "intermissao" | "onda" | "vitoria" | "derrota"
	wave: number,
	timer: number,
	elapsed: number,
	baseHealth: number,
	baseMax: number,
	stage: StageDef,
	waypoints: { Path.Vec },
	pathLength: number,
	slots: { [number]: Path.Vec },
	towers: { [number]: TowerState },
	enemies: { EnemyState },
	queue: { Waves.Spawn },
	queueIndex: number,
	coins: { [number]: number },
	nextUid: number,
}

local Match = {}

-- stage opcional: sem ela usa o Config/Waves fixo (multiplicadores 1).
function Match.new(waypoints: { Path.Vec }, slots: { [number]: Path.Vec }, stage: StageDef?): State
	return {
		status = "intermissao",
		wave = 0,
		timer = WavesConfig.IntermissionTime,
		elapsed = 0,
		baseHealth = WavesConfig.BaseHealth,
		baseMax = WavesConfig.BaseHealth,
		stage = stage or { waves = WavesConfig.List, healthMult = 1, speedMult = 1 },
		waypoints = waypoints,
		pathLength = Path.length(waypoints),
		slots = slots,
		towers = {},
		enemies = {},
		queue = {},
		queueIndex = 1,
		coins = {},
		nextUid = 1,
	}
end

function Match.addPlayer(m: State, playerId: number)
	if m.coins[playerId] == nil then
		m.coins[playerId] = WavesConfig.StartCoins
	end
end

-- Validação pura do pedido de colocação (AC-7). Devolve (ok, motivo).
function Match.canPlace(m: State, playerId: number, slotId: any, towerId: any): (boolean, string?)
	if type(slotId) ~= "number" or m.slots[slotId] == nil then
		return false, "slot-inexistente"
	end
	if type(towerId) ~= "string" or Brainrots.get(towerId) == nil then
		return false, "torre-desconhecida"
	end
	if m.towers[slotId] ~= nil then
		return false, "slot-ocupado"
	end
	if not Economy.canAfford(m.coins[playerId] or 0, (Brainrots.get(towerId) :: any).cost) then
		return false, "sem-moedas"
	end
	return true, nil
end

-- level opcional (padrão 1): vem do perfil, validado pelo servidor.
function Match.place(
	m: State,
	playerId: number,
	slotId: any,
	towerId: any,
	level: number?
): (boolean, string?)
	local ok, reason = Match.canPlace(m, playerId, slotId, towerId)
	if not ok then
		return false, reason
	end
	local def = Brainrots.get(towerId) :: any
	m.coins[playerId] = (Economy.spend(m.coins[playerId], def.cost))
	m.towers[slotId] = {
		slotId = slotId,
		towerId = towerId,
		level = level or 1,
		owner = playerId,
		cooldown = 0,
		pos = m.slots[slotId],
		range = def.range,
	}
	return true, nil
end

local function startWave(m: State)
	m.wave += 1
	m.status = "onda"
	m.queue = Waves.build(m.wave, m.stage.waves)
	m.queueIndex = 1
	m.elapsed = 0
end

-- Avança a partida. Devolve eventos: spawn, kill (owner), leak, shot, wave-start, vitoria, derrota.
function Match.step(m: State, dt: number): { Event }
	local events: { Event } = {}
	if m.status == "vitoria" or m.status == "derrota" then
		return events
	end

	if m.status == "intermissao" then
		m.timer -= dt
		if m.timer <= 0 then
			startWave(m)
			table.insert(events, { kind = "wave-start" })
		end
		return events
	end

	-- onda em andamento
	m.elapsed += dt
	while m.queueIndex <= #m.queue and m.queue[m.queueIndex].time <= m.elapsed do
		local s = m.queue[m.queueIndex]
		m.queueIndex += 1
		local def = Enemies[s.enemy]
		local e: EnemyState = {
			uid = m.nextUid,
			id = s.enemy,
			health = def.health * m.stage.healthMult,
			distance = 0,
			speed = def.speed * m.stage.speedMult,
			pos = Path.positionAt(m.waypoints, 0),
		}
		m.nextUid += 1
		table.insert(m.enemies, e)
		table.insert(events, { kind = "spawn", enemy = e })
	end

	-- movimento e chegada ao fim
	local alive: { EnemyState } = {}
	for _, e in m.enemies do
		e.distance += e.speed * dt
		if e.distance >= m.pathLength then
			local newBase = Combat.applyDamage(m.baseHealth, Enemies[e.id].baseDamage)
			m.baseHealth = newBase
			table.insert(events, { kind = "leak", enemy = e })
		else
			e.pos = Path.positionAt(m.waypoints, e.distance)
			table.insert(alive, e)
		end
	end
	m.enemies = alive

	-- torres atacam
	for _, t in m.towers do
		t.cooldown -= dt
		if t.cooldown <= 0 then
			local target = Targeting.pick(t, m.enemies)
			if target then
				local def = Brainrots.stats(t.towerId, t.level) :: Brainrots.Stats
				t.cooldown = def.cooldown
				local newHealth, died = Combat.applyDamage(target.health, def.damage)
				target.health = newHealth
				table.insert(events, { kind = "shot", tower = t, enemy = target })
				if died then
					m.coins[t.owner] = (m.coins[t.owner] or 0) + Economy.reward(target.id)
					table.insert(events, { kind = "kill", enemy = target, owner = t.owner })
				end
			else
				t.cooldown = 0
			end
		end
	end
	local survivors: { EnemyState } = {}
	for _, e in m.enemies do
		if e.health > 0 then
			table.insert(survivors, e)
		end
	end
	m.enemies = survivors

	if m.baseHealth <= 0 then
		m.status = "derrota"
		table.insert(events, { kind = "derrota" })
	elseif m.queueIndex > #m.queue and #m.enemies == 0 then
		if m.wave >= Waves.count(m.stage.waves) then
			m.status = "vitoria"
			table.insert(events, { kind = "vitoria" })
		else
			m.status = "intermissao"
			m.timer = WavesConfig.IntermissionTime
		end
	end
	return events
end

return Match
