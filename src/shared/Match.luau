--!strict
-- Máquina de estados da partida (pura). Avança por Match.step(dt).
local Attacks = require("./Attacks")
local AttacksConfig = require("./Config/Attacks")
local Brainrots = require("./Brainrots")
local Combat = require("./Combat")
local BrainrotsConfig = require("./Config/Brainrots")
local Economy = require("./Economy")
local Enemies = require("./Config/Enemies")
local Path = require("./Path")
local Placement = require("./Placement")
local Targeting = require("./Targeting")
local PlacementConfig = require("./Config/Placement")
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
	slowUntil: number,
	slowFactor: number,
	stunUntil: number,
	dots: { Dot },
	hidden: boolean?,
	flying: boolean?,
	armor: number?,
}
export type Dot = { key: string, dps: number, untilTime: number, owner: number, tower: number }
export type TowerState = {
	id: number, -- id numérico da torre (sequencial)
	air: boolean,
	towerId: string,
	level: number, -- nível da partida (1..MaxLevel)
	brLevel: number, -- nível da coleção (005)
	spent: number, -- moedas gastas (colocação + melhorias)
	owner: number,
	cooldown: number,
	targeting: string, -- "primeiro" | "ultimo" | "forte" | "perto" (spec 016)
	damageDealt: number,
	pos: Path.Vec,
	range: number,
}
export type AttackHit = { pos: Path.Vec }
export type Event = {
	kind: string,
	enemy: EnemyState?,
	tower: TowerState?,
	owner: number?,
	amount: number?,
	-- evento "attack" (spec 012)
	towerUid: number?,
	vfx: string?,
	level: number?,
	origin: Path.Vec?,
	hits: { AttackHit }?,
}
export type State = {
	status: string, -- "intermissao" | "onda" | "vitoria" | "derrota"
	wave: number,
	timer: number,
	elapsed: number,
	clock: number, -- tempo total em onda (base de lentidão, atordoamento e dano por segundo)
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
	speed: number, -- 1 ou 2 (votada)
	skipVotes: { [number]: boolean },
	speedVotes: { [number]: number },
	damageDealt: { [number]: number }, -- por jogador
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
		clock = 0,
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
		speed = 1,
		skipVotes = {},
		speedVotes = {},
		damageDealt = {},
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
	if Match.countOf(m, playerId, def.id) >= Match.limitOf(def) then
		return nil, "limite"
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
		targeting = "primeiro",
		damageDealt = 0,
		pos = { x = x, y = Placement.heightAt(x, z, def.placement, map), z = z },
		range = Match.rangeOf(def, air, level or 1, 1),
	}
	return id, nil
end

-- Limite de cópias do mesmo brainrot por jogador (spec 016): por id, senão pela raridade.
function Match.limitOf(def: BrainrotsConfig.BrainrotDef): number
	return PlacementConfig.LimitById[def.id]
		or PlacementConfig.Limits[def.rarity]
		or PlacementConfig.DefaultLimit
end

-- Quantas cópias deste brainrot o jogador já tem em campo.
function Match.countOf(m: State, playerId: number, towerId: string): number
	local n = 0
	for _, t in m.towers do
		if t.owner == playerId and t.towerId == towerId then
			n += 1
		end
	end
	return n
end

-- Muda o modo de alvo da torre. Só o dono; modo inválido é recusado.
function Match.setTargeting(m: State, playerId: number, id: any, mode: any): (boolean, string?)
	local t = if type(id) == "number" then m.towers[id] else nil
	if t == nil then
		return false, "slot-vazio"
	end
	if t.owner ~= playerId then
		return false, "nao-e-dono"
	end
	if type(mode) ~= "string" or not Targeting.isMode(mode) then
		return false, "modo-invalido"
	end
	t.targeting = mode
	return true, nil
end

local function playerCount(m: State): number
	local n = 0
	for _ in m.coins do
		n += 1
	end
	return n
end

local function countVotes(m: State, votes: { [number]: any }, want: any): number
	local n = 0
	for pid in m.coins do
		if votes[pid] == want then
			n += 1
		end
	end
	return n
end

-- Moedas que cada jogador ganha ao pular a espera depois da onda atual.
function Match.skipBonus(m: State): number
	return WavesConfig.SkipBonusBase + WavesConfig.SkipBonusPerWave * m.wave
end

-- Voto para pular a espera entre ondas. Com a maioria, a próxima onda começa já e cada jogador
-- ganha o bônus. Devolve (ok, motivo, pulou).
function Match.voteSkip(m: State, playerId: number): (boolean, string?, boolean)
	if m.status ~= "intermissao" or m.wave < 1 or m.wave >= Waves.count(m.stage.waves) then
		return false, "nao-pode-pular", false
	end
	if m.coins[playerId] == nil then
		return false, "fora-da-partida", false
	end
	if m.skipVotes[playerId] then
		return false, "ja-votou", false
	end
	m.skipVotes[playerId] = true
	if countVotes(m, m.skipVotes, true) * 2 > playerCount(m) then
		local bonus = Match.skipBonus(m)
		for pid in m.coins do
			m.coins[pid] += bonus
		end
		m.timer = 0
		return true, nil, true
	end
	return true, nil, false
end

-- Jogador saiu: remove seus votos e moedas e reavalia a maioria (pular e velocidade).
function Match.removePlayer(m: State, playerId: number)
	m.coins[playerId] = nil
	m.skipVotes[playerId] = nil
	m.speedVotes[playerId] = nil
	local total = playerCount(m)
	if total == 0 then
		return
	end
	m.speed = if countVotes(m, m.speedVotes, 2) * 2 > total then 2 else 1
	if
		m.status == "intermissao"
		and m.wave >= 1
		and m.wave < Waves.count(m.stage.waves)
		and countVotes(m, m.skipVotes, true) * 2 > total
	then
		local bonus = Match.skipBonus(m)
		for pid in m.coins do
			m.coins[pid] += bonus
		end
		m.timer = 0
	end
end

-- Voto de velocidade (1 ou 2). A velocidade passa a 2 com a maioria votando 2; senão 1.
function Match.voteSpeed(m: State, playerId: number, speed: any): (boolean, string?)
	if speed ~= 1 and speed ~= 2 then
		return false, "velocidade-invalida"
	end
	if m.status == "vitoria" or m.status == "derrota" then
		return false, "partida-encerrada"
	end
	if m.coins[playerId] == nil then
		return false, "fora-da-partida"
	end
	m.speedVotes[playerId] = speed
	m.speed = if countVotes(m, m.speedVotes, 2) * 2 > playerCount(m) then 2 else 1
	return true, nil
end

-- As (até) n torres do jogador que mais causaram dano, em ordem: { {towerId, damage} }.
function Match.topTowers(m: State, playerId: number, n: number): { { towerId: string, damage: number } }
	local list: { { towerId: string, damage: number } } = {}
	for _, t in m.towers do
		if t.owner == playerId and t.damageDealt > 0 then
			table.insert(list, { towerId = t.towerId, damage = t.damageDealt })
		end
	end
	table.sort(list, function(a, b)
		return a.damage > b.damage
	end)
	while #list > n do
		table.remove(list)
	end
	return list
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

-- Velocidade atual do inimigo: atordoado para; lento anda na fração da velocidade.
function Match.effectiveSpeed(m: State, e: EnemyState): number
	if m.clock < e.stunUntil then
		return 0
	end
	if m.clock < e.slowUntil then
		return e.speed * e.slowFactor
	end
	return e.speed
end

local function isBoss(e: EnemyState): boolean
	local def = Enemies[e.id]
	return def ~= nil and def.boss == true
end

-- Lentidão não acumula (vale a mais forte); atordoamento estende. Chefões: metade da duração.
local function applyEffects(
	m: State,
	e: EnemyState,
	kit: AttacksConfig.Level,
	owner: number,
	towerUid: number
)
	local resist = if isBoss(e) then AttacksConfig.BossCCResist else 1
	local slow = kit.slow
	if slow then
		local untilTime = m.clock + slow.dur * resist
		if m.clock >= e.slowUntil or slow.factor <= e.slowFactor then
			e.slowFactor = slow.factor
			e.slowUntil = math.max(untilTime, if m.clock < e.slowUntil then e.slowUntil else 0)
		end
	end
	local stun = kit.stun
	if stun then
		e.stunUntil = math.max(e.stunUntil, m.clock + stun.dur * resist)
	end
	local dot = kit.dot
	if dot then
		-- mesma torre + mesmo ataque só renova a duração (não acumula)
		local key = `{towerUid}/{kit.vfx}`
		local untilTime = m.clock + dot.dur
		local found = false
		for _, d in e.dots do
			if d.key == key then
				d.untilTime = untilTime
				d.dps = dot.dps
				found = true
			end
		end
		if not found then
			table.insert(
				e.dots,
				{ key = key, dps = dot.dps, untilTime = untilTime, owner = owner, tower = towerUid }
			)
		end
	end
end

-- Soma o dano realmente causado (vida perdida) à torre e ao jogador (spec 016).
local function record(m: State, playerId: number, towerUid: number?, amount: number)
	if amount <= 0 then
		return
	end
	m.damageDealt[playerId] = (m.damageDealt[playerId] or 0) + amount
	local t = if towerUid then m.towers[towerUid] else nil
	if t then
		t.damageDealt += amount
	end
end

local function startWave(m: State)
	m.wave += 1
	table.clear(m.skipVotes)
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
	m.clock += dt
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
			slowUntil = 0,
			slowFactor = 1,
			stunUntil = 0,
			dots = {},
			hidden = def.hidden,
			flying = def.flying,
			armor = def.armor,
		}
		m.nextUid += 1
		table.insert(m.enemies, e)
		table.insert(events, { kind = "spawn", enemy = e })
	end

	-- movimento e chegada ao fim
	local alive: { EnemyState } = {}
	for _, e in m.enemies do
		e.distance += Match.effectiveSpeed(m, e) * dt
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

	-- dano por segundo (pode matar e dá a recompensa ao dono do efeito)
	for _, e in m.enemies do
		if #e.dots > 0 then
			local keep: { Dot } = {}
			for _, d in e.dots do
				if e.health > 0 then
					local active = math.max(0, math.min(dt, d.untilTime - (m.clock - dt)))
					local before = e.health
					local newHealth, died = Combat.applyDamage(e.health, d.dps * active)
					e.health = newHealth
					record(m, d.owner, d.tower, before - newHealth)
					if died then
						m.coins[d.owner] = (m.coins[d.owner] or 0) + Economy.reward(e.id)
						table.insert(events, { kind = "kill", enemy = e, owner = d.owner })
					end
				end
				if d.untilTime > m.clock then
					table.insert(keep, d)
				end
			end
			e.dots = keep
		end
	end

	-- torres atacam
	for _, t in m.towers do
		t.cooldown -= dt
		if t.cooldown <= 0 then
			local stats = Upgrades.stats(Brainrots.get(t.towerId) :: any, t.brLevel, t.level)
			local kit = Attacks.kit(t.towerId, t.level)
			local def = Brainrots.get(t.towerId) :: any
			local strikes = (kit.hits or 1) * (kit.pulses or 1)
			local hits = Attacks.resolve({
				pos = t.pos,
				range = t.range,
				damage = stats.damage,
				mode = t.targeting,
				level = t.level,
				detectLevel = def.detectLevel,
				hitsAir = t.air or def.hitsAir == true,
			}, m.enemies, kit)
			if #hits > 0 then
				t.cooldown += stats.cooldown
				table.insert(events, { kind = "shot", tower = t, enemy = hits[1].enemy })
				local positions: { AttackHit } = {}
				for _, h in hits do
					local e = h.enemy
					table.insert(positions, { pos = { x = e.pos.x, y = e.pos.y, z = e.pos.z } })
					if e.health > 0 then
						local before = e.health
						local newHealth, died =
							Combat.applyDamage(e.health, Combat.mitigate(h.damage, e.armor, strikes))
						e.health = newHealth
						record(m, t.owner, t.id, before - newHealth)
						applyEffects(m, e, kit, t.owner, t.id)
						if died then
							m.coins[t.owner] = (m.coins[t.owner] or 0) + Economy.reward(e.id)
							table.insert(events, { kind = "kill", enemy = e, owner = t.owner })
						end
					end
				end
				table.insert(events, {
					kind = "attack",
					towerUid = t.id,
					tower = t,
					vfx = kit.vfx,
					level = t.level,
					origin = { x = t.pos.x, y = t.pos.y, z = t.pos.z },
					hits = positions,
				})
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
		m.speed = 1
		table.insert(events, { kind = "derrota" })
	elseif m.queueIndex > #m.queue and #m.enemies == 0 then
		if m.wave >= Waves.count(m.stage.waves) then
			m.status = "vitoria"
			m.speed = 1
			table.insert(events, { kind = "vitoria" })
		else
			m.status = "intermissao"
			m.timer = WavesConfig.IntermissionTime
		end
	end
	return events
end

return Match
