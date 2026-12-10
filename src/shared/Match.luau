--!strict
-- Máquina de estados da partida (pura). Avança por Match.step(dt).
local Brainrots = require("./Brainrots")
local Combat = require("./Combat")
local BrainrotsConfig = require("./Config/Brainrots")
local Economy = require("./Economy")
local Enemies = require("./Config/Enemies")
local Path = require("./Path")
local Placement = require("./Placement")
local PlacementConfig = require("./Config/Placement")
local Targeting = require("./Targeting")
local Upgrades = require("./Upgrades")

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
	id: number, -- id numérico da torre (sequencial)
	air: boolean,
	towerId: string,
	level: number, -- nível da partida (1..MaxLevel)
	brLevel: number, -- nível da coleção (005)
	spent: number, -- moedas gastas (colocação + melhorias)
	owner: number,
	cooldown: number,
	pos: Path.Vec,
	range: number,
}
export type Event = { kind: string, enemy: EnemyState?, tower: TowerState?, owner: number?, amount: number? }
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
	nextTowerId: number,
	towers: { [number]: TowerState },
	enemies: { EnemyState },
	queue: { Waves.Spawn },
	queueIndex: number,
	coins: { [number]: number },
	nextUid: number,
}

local Match = {}

-- stage opcional: sem ela usa o Config/Waves fixo (multiplicadores 1).
-- Aceita Match.new(waypoints, stage?) (e o formato antigo com um 2º argumento ignorado).
function Match.new(waypoints: { Path.Vec }, second: any?, third: any?): State
	local stage: StageDef? = if type(second) == "table" and second.waves ~= nil then second else third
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
		nextTowerId = 1,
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

-- Coloca uma torre em (x, z) (spec 011). Valida pelo Placement, cobra as moedas e devolve
-- (id da torre, nil) ou (nil, motivo). A altura (y) é calculada aqui, nunca vem do cliente.
-- level opcional (padrão 1): vem do perfil, validado pelo servidor.
function Match.placeAt(
	m: State,
	playerId: number,
	x: any,
	z: any,
	towerId: any,
	map: Placement.MapInfo,
	level: number?
): (number?, string?)
	if m.status == "vitoria" or m.status == "derrota" then
		return nil, "partida-encerrada"
	end
	local def = Brainrots.get(towerId)
	if def == nil then
		return nil, "torre-desconhecida"
	end
	if type(x) ~= "number" or type(z) ~= "number" then
		return nil, "fora-do-mapa"
	end
	local ok, reason = Placement.validate({ x = x, z = z }, def.placement, map, m.towers)
	if not ok then
		return nil, reason
	end
	if not Economy.canAfford(m.coins[playerId] or 0, def.cost) then
		return nil, "sem-moedas"
	end
	m.coins[playerId] = (Economy.spend(m.coins[playerId], def.cost))
	local id = m.nextTowerId
	m.nextTowerId += 1
	local air = def.placement == "air"
	m.towers[id] = {
		id = id,
		air = air,
		towerId = towerId,
		level = 1,
		brLevel = level or 1,
		spent = def.cost,
		owner = playerId,
		cooldown = 0,
		pos = { x = x, y = Placement.heightAt(x, z, def.placement, map), z = z },
		range = Match.rangeOf(def, air, level or 1, 1),
	}
	return id, nil
end

-- Alcance final: nível da coleção + nível da partida + bônus aéreo.
function Match.rangeOf(def: BrainrotsConfig.BrainrotDef, air: boolean, brLevel: number, level: number): number
	local range = Upgrades.stats(def, brLevel, level).range
	if air then
		range *= 1 + PlacementConfig.AirRangeBonus
	end
	return range
end

-- Melhora a torre do jogador. Devolve (ok, motivo, evento "upgraded").
function Match.upgrade(m: State, playerId: number, id: any): (boolean, string?, Event?)
	if m.status == "vitoria" or m.status == "derrota" then
		return false, "partida-encerrada", nil
	end
	local t = if type(id) == "number" then m.towers[id] else nil
	if t == nil then
		return false, "slot-vazio", nil
	end
	if t.owner ~= playerId then
		return false, "nao-e-dono", nil
	end
	local def = Brainrots.get(t.towerId) :: any
	local price = Upgrades.cost(def, t.level)
	if price == nil then
		return false, "nivel-maximo", nil
	end
	if not Economy.canAfford(m.coins[playerId] or 0, price) then
		return false, "sem-moedas", nil
	end
	m.coins[playerId] = (Economy.spend(m.coins[playerId], price))
	t.level += 1
	t.spent += price
	t.range = Match.rangeOf(def, t.air, t.brLevel, t.level)
	return true, nil, { kind = "upgraded", tower = t, owner = playerId }
end

-- Vende a torre: devolve SellRefund do gasto e libera a área. Devolve (ok, motivo, evento "sold").
function Match.sell(m: State, playerId: number, id: any): (boolean, string?, Event?)
	if m.status == "vitoria" or m.status == "derrota" then
		return false, "partida-encerrada", nil
	end
	local t = if type(id) == "number" then m.towers[id] else nil
	if t == nil then
		return false, "slot-vazio", nil
	end
	if t.owner ~= playerId then
		return false, "nao-e-dono", nil
	end
	local refund = Upgrades.refund(t.spent)
	m.coins[playerId] = (m.coins[playerId] or 0) + refund
	m.towers[id] = nil
	return true, nil, { kind = "sold", tower = t, owner = playerId, amount = refund }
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
				local def = Upgrades.stats(Brainrots.get(t.towerId) :: any, t.brLevel, t.level)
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
