--!strict
-- Roda a partida (Match.step) no Heartbeat e mantém os modelos provisórios no Workspace.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Match = require(Shared:WaitForChild("Match")) :: any
local Economy = require(Shared:WaitForChild("Economy")) :: any
local LobbyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Lobby")) :: any
local Profile = require(Shared:WaitForChild("Profile")) :: any
local Progress = require(Shared:WaitForChild("Progress")) :: any
local Stars = require(Shared:WaitForChild("Stars")) :: any
local Stages = require(Shared:WaitForChild("Stages")) :: any
local Missions = require(Shared:WaitForChild("Missions")) :: any
local Daily = require(Shared:WaitForChild("Daily")) :: any
local MatchRequest = require(Shared:WaitForChild("MatchRequest")) :: any
local StagesConfig = require(Shared:WaitForChild("Config"):WaitForChild("Stages")) :: any
local Strings = require(Shared:WaitForChild("Strings")) :: any
local EnemiesConfig = require(Shared:WaitForChild("Config"):WaitForChild("Enemies")) :: any
local AttacksConfig = require(Shared:WaitForChild("Config"):WaitForChild("Attacks")) :: any
local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any
local TeleportHelper =
	require(script.Parent.Parent:WaitForChild("Lobby"):WaitForChild("TeleportHelper")) :: any
local Lighting = game:GetService("Lighting")

local COLORS: { [string]: Color3 } = {
	Grunt = Color3.fromRGB(90, 200, 90),
	Runner = Color3.fromRGB(240, 220, 60),
	Tank = Color3.fromRGB(180, 60, 60),
}

local BrainrotsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any

local function towerColor(id: string): Color3
	local def = BrainrotsConfig[id]
	return if def then Color3.fromRGB(def.color.r, def.color.g, def.color.b) else Color3.new(1, 1, 1)
end

local MatchService = {}

local matchEnded = false
local currentMap: { mapId: string, stage: number }? = nil
local afterRequested: { [number]: boolean } = {}
local lastRequest: { [number]: number } = {} -- limite de pedidos por jogador (remotes da 016)
local REQUEST_INTERVAL = 0.1 -- 10 pedidos/s

local function allowRequest(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player.UserId] or -1) < REQUEST_INTERVAL then
		return false
	end
	lastRequest[player.UserId] = now
	return true
end

-- Iluminação própria do mapa (spec 015): ServerStorage.Maps.<mapa>.Lighting, se existir.
-- Filhos Atmosphere/ColorCorrectionEffect/BloomEffect/Sky substituem os do Lighting; os atributos
-- ClockTime/Brightness (número) e Ambient/OutdoorAmbient (Color3) da pasta são copiados.
local LIGHTING_CLASSES = { "Atmosphere", "ColorCorrectionEffect", "BloomEffect", "Sky" }
local function applyLighting(mapId: string)
	local maps = ServerStorage:FindFirstChild("Maps")
	local source = maps and maps:FindFirstChild(mapId)
	local folder = source and source:FindFirstChild("Lighting")
	if folder == nil then
		return
	end
	for _, child in folder:GetChildren() do
		for _, class in LIGHTING_CLASSES do
			if child:IsA(class) then
				for _, old in Lighting:GetChildren() do
					if old.ClassName == child.ClassName then
						old:Destroy()
					end
				end
				child:Clone().Parent = Lighting
				break
			end
		end
	end
	for _, name in { "ClockTime", "Brightness" } do
		local v = folder:GetAttribute(name)
		if type(v) == "number" then
			(Lighting :: any)[name] = v
		end
	end
	for _, name in { "Ambient", "OutdoorAmbient" } do
		local v = folder:GetAttribute(name)
		if typeof(v) == "Color3" then
			(Lighting :: any)[name] = v
		end
	end
end

local state: any = nil
local mapInfo: any = nil
local models: { [number]: BasePart } = {}
local towerModels: { [number]: BasePart } = {}
local towerVisuals: { [number]: Model } = {} -- modelo bonito (ServerStorage.TowerModels), se existir
local pendingAttacks: { any } = {} -- ataques do frame, enviados juntos (TowerAttacks)
local container: Folder
local kills: { [number]: number } = {} -- por UserId
local placed: { [number]: number } = {}

local function toVec(p: Vector3)
	return { x = p.X, y = p.Y, z = p.Z }
end

local function makePart(name: string, color: Color3, size: Vector3, pos: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Color = color
	part.Size = size
	part.Position = pos
	part.Parent = container
	return part
end

-- Monta o MapInfo (puro) a partir de Workspace.Map: Ground (limites), Waypoints e HighGround.
local function loadMap(): (any, { any })
	local map = workspace:WaitForChild("Map")
	local wpParts = map:WaitForChild("Waypoints"):GetChildren()
	table.sort(wpParts, function(a, b)
		return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
	end)
	local waypoints = {}
	for _, p in wpParts do
		if p:IsA("BasePart") then
			table.insert(waypoints, toVec(p.Position))
		end
	end
	local ground = map:WaitForChild("Ground") :: BasePart
	local platforms = {}
	local high = map:FindFirstChild("HighGround")
	if high then
		for _, p in high:GetChildren() do
			if p:IsA("BasePart") then
				local topY = p:GetAttribute("TopY")
				table.insert(platforms, {
					center = { x = p.Position.X, z = p.Position.Z },
					size = { x = p.Size.X, z = p.Size.Z },
					topY = if type(topY) == "number" then topY else p.Position.Y + p.Size.Y / 2,
				})
			end
		end
	end
	local info = {
		bounds = {
			minX = ground.Position.X - ground.Size.X / 2,
			maxX = ground.Position.X + ground.Size.X / 2,
			minZ = ground.Position.Z - ground.Size.Z / 2,
			maxZ = ground.Position.Z + ground.Size.Z / 2,
		},
		groundY = ground.Position.Y + ground.Size.Y / 2,
		waypoints = waypoints,
		platforms = platforms,
	}
	return info, waypoints
end

local function publishTeam(player: Player, profile: any)
	local ids = {}
	for _, id in profile.team do
		table.insert(ids, tostring(id))
	end
	-- nível da coleção de cada brainrot do time (o cliente usa no anel de alcance do fantasma)
	for _, b in profile.brainrots do
		player:SetAttribute("BrLevel_" .. tostring(b.id), b.level)
	end
	player:SetAttribute("Team", table.concat(ids, ","))
end

local function publishHud(mapState: any)
	workspace:SetAttribute("BaseHealth", mapState.baseHealth)
	workspace:SetAttribute("BaseMax", mapState.baseMax)
	workspace:SetAttribute("Wave", mapState.wave)
	workspace:SetAttribute("WaveTotal", #mapState.stage.waves)
	workspace:SetAttribute("MatchSpeed", mapState.speed)
	local count, skipV, speedV = 0, 0, 0
	for pid in mapState.coins do
		count += 1
		if mapState.skipVotes[pid] then
			skipV += 1
		end
		if mapState.speedVotes[pid] == 2 then
			speedV += 1
		end
	end
	local canSkip = mapState.status == "intermissao"
		and mapState.wave >= 1
		and mapState.wave < #mapState.stage.waves
	workspace:SetAttribute("PlayerCount", count)
	workspace:SetAttribute("SkipVotes", skipV)
	workspace:SetAttribute("SpeedVotes", speedV)
	workspace:SetAttribute("CanSkip", canSkip)
	workspace:SetAttribute("SkipBonus", Match.skipBonus(mapState))
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Coins", mapState.coins[player.UserId] or 0)
	end
end

-- Calcula (só no servidor) e grava a recompensa de cada jogador; avisa o cliente depois.
-- Só quem está na partida no fim recebe recompensa (quem saiu antes não). Se o save falhar, a
-- recompensa fica no perfil em memória e é salva no autosave/saída (há warn).
local function finish(result: string, mapId: string, stage: number)
	local remote = ReplicatedStorage:FindFirstChild("Remotes")
		and ReplicatedStorage.Remotes:FindFirstChild("MatchEnded")
	if remote == nil or not remote:IsA("RemoteEvent") then
		return
	end
	local stars = Stars.from(state.baseHealth, state.baseMax)
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			local diamonds = 0
			local victory = result == "vitoria"
			DataService.update(player, function(profile: any)
				if victory then
					diamonds = Progress.complete(profile, mapId, stage, stars)
					Profile.addDiamonds(profile, diamonds)
				end
				-- missões (spec 006); o servidor da partida é a fonte dos eventos
				Daily.ensure(profile, os.time(), player.UserId)
				local map = StagesConfig.Maps[mapId]
				Missions.onEvent(profile, "defeat_enemies", kills[player.UserId] or 0)
				Missions.onEvent(profile, "place_towers", placed[player.UserId] or 0)
				if victory then
					Missions.onEvent(profile, "win", 1)
					if map then
						Missions.onEvent(profile, "winStage", 1, MatchRequest.stageKey(map.world, stage))
					end
					if stars == 3 then
						Missions.onEvent(profile, "stars3", 1)
					end
				end
			end)
			if not DataService.save(player) then
				warn(
					`[brainrot-td] recompensa de {player.Name} não foi salva agora; sai no próximo autosave`
				)
			end
			remote:FireClient(player, {
				result = result,
				stars = if result == "vitoria" then stars else 0,
				diamonds = diamonds,
				top = Match.topTowers(state, player.UserId, 3),
			})
		end)
	end
end

function MatchService.getState(): any
	return state
end

local TOWER_BASE = Vector3.new(3, 5, 3)

local function writeTowerAttributes(part: BasePart, t: any)
	part:SetAttribute("TowerUid", t.id)
	part:SetAttribute("Air", t.air)
	part:SetAttribute("OwnerId", t.owner)
	part:SetAttribute("TowerId", t.towerId)
	part:SetAttribute("Level", t.level)
	part:SetAttribute("Range", t.range)
	part:SetAttribute("Spent", t.spent)
	part:SetAttribute("BrLevel", t.brLevel)
	part:SetAttribute("Targeting", t.targeting)
	part:SetAttribute("DamageDealt", math.floor(t.damageDealt))
end

-- Visual da melhoria: cresce um pouco, brilha e ganha uma estrela em cima.
local function applyUpgradeVisual(part: BasePart, level: number)
	local scale = 1 + 0.12 * (level - 1)
	part.Size = TOWER_BASE * scale
	local slotPos = state.towers[part:GetAttribute("TowerUid")].pos
	part.Position = Vector3.new(slotPos.x, slotPos.y + part.Size.Y / 2, slotPos.z)
	part.Material = if level > 1 then Enum.Material.Neon else Enum.Material.Plastic
	local star = part:FindFirstChild("Star")
	if star == nil then
		local gui = Instance.new("BillboardGui")
		gui.Name = "Star"
		gui.Size = UDim2.fromOffset(60, 40)
		gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 1.5, 0)
		gui.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = Color3.fromRGB(255, 220, 60)
		label.Parent = gui
		gui.Parent = part
		star = gui
	end
	local gui = star :: BillboardGui
	gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 1.5, 0)
	local label = gui:FindFirstChild("Label") :: TextLabel
	label.Text = string.rep("⭐", level - 1)
	gui.Enabled = level > 1
end

-- Modelo da torre: ServerStorage.TowerModels.<id> (PrimaryPart "Root" no pé, frente −Z; atributo
-- Flying nos aéreos). Sem modelo → nil e fica o bloco colorido. Devolve o clone já no Workspace.
local function makeVisual(towerId: string, uid: number, pos: any): Model?
	local folder = ServerStorage:FindFirstChild("TowerModels")
	local template = folder and folder:FindFirstChild(towerId)
	if template == nil or not template:IsA("Model") or template.PrimaryPart == nil then
		return nil
	end
	local model = template:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false -- o clique é do bloco invisível (TowerPanel)
		end
	end
	model:PivotTo(CFrame.new(pos.x, pos.y, pos.z))
	model:SetAttribute("TowerUid", uid) -- o TowerAnimator acha o modelo por aqui
	model:SetAttribute("BaseScale", model:GetScale()) -- a escala do upgrade é relativa a esta
	model.Parent = container
	return model
end

-- Cópias em campo de cada brainrot (Player.Placed_<id>): o cartão da hotbar mostra "3/3".
local function publishCounts(player: Player)
	if state == nil then
		return
	end
	for id in BrainrotsConfig do
		local n = Match.countOf(state, player.UserId, id)
		if player:GetAttribute("Placed_" .. id) ~= n then
			player:SetAttribute("Placed_" .. id, n)
		end
	end
end

-- Chamado pelo PlacementService (já validados o formato e os números finitos).
-- A altura é calculada aqui pelo Match; o cliente manda só x e z. Devolve (ok, motivo).
function MatchService.placeAt(
	player: Player,
	x: number,
	z: number,
	towerId: string,
	level: number?
): (boolean, string?)
	if state == nil or mapInfo == nil then
		return false, "partida-nao-iniciada"
	end
	local uid, reason = Match.placeAt(state, player.UserId, x, z, towerId, mapInfo, level)
	if uid == nil then
		warn(`[brainrot-td] colocação recusada ({player.Name}, {towerId}): {reason}`)
		return false, reason
	end
	placed[player.UserId] = (placed[player.UserId] or 0) + 1
	publishCounts(player)
	local pos = state.towers[uid].pos
	local part = makePart(towerId, towerColor(towerId), TOWER_BASE, Vector3.new(pos.x, pos.y + 2.5, pos.z))
	towerModels[uid] = part
	writeTowerAttributes(part, state.towers[uid])
	local visual = makeVisual(towerId, uid, pos)
	if visual then
		-- o bloco vira só a área de clique (invisível); o modelo é o visual
		part.Transparency = 1
		towerVisuals[uid] = visual
	end
	return true, nil
end

-- Pedido de melhoria (já validado o formato). A regra (dono, moedas, nível) é do Match.
function MatchService.upgrade(player: Player, uid: number): boolean
	if state == nil then
		return false
	end
	local ok, reason = Match.upgrade(state, player.UserId, uid)
	if not ok then
		warn(`[brainrot-td] melhoria recusada ({player.Name}, torre {uid}): {reason}`)
		return false
	end
	local part = towerModels[uid]
	local t = state.towers[uid]
	if part and t then
		writeTowerAttributes(part, t)
		applyUpgradeVisual(part, t.level)
		local visual = towerVisuals[uid]
		if visual then
			part.Transparency = 1
			visual:ScaleTo((visual:GetAttribute("BaseScale") :: number) * (1 + 0.12 * (t.level - 1)))
			visual:SetAttribute("Level", t.level)
		end
	end
	return true
end

function MatchService.sell(player: Player, uid: number): boolean
	if state == nil then
		return false
	end
	local ok, reason = Match.sell(state, player.UserId, uid)
	if not ok then
		warn(`[brainrot-td] venda recusada ({player.Name}, torre {uid}): {reason}`)
		return false
	end
	publishCounts(player)
	local part = towerModels[uid]
	towerModels[uid] = nil
	local visual = towerVisuals[uid]
	if visual then
		towerVisuals[uid] = nil
		visual:SetAttribute("Sold", true)
		Debris:AddItem(visual, 0.5)
	end
	if part then
		part:SetAttribute("Sold", true) -- o cliente mostra o "puf"
		part.Transparency = 1
		Debris:AddItem(part, 0.5)
	end
	return true
end

-- Chefão: modelo maior, coroa e atributos lidos pelo Hud/Effects (Boss, BossName, BossHealth/BossMax).
local function makeBossModel(e: any, def: any): BasePart
	local scale = def.scale or 2
	local p = e.pos
	local color = if def.worldBoss then Color3.fromRGB(170, 60, 230) else Color3.fromRGB(255, 140, 40)
	local part = makePart(e.id, color, Vector3.new(2, 3, 2) * scale, Vector3.new(p.x, p.y + 1.5 * scale, p.z))
	part.Material = Enum.Material.Neon
	part:SetAttribute("Boss", true)
	part:SetAttribute("BossWorld", def.worldBoss == true)
	part:SetAttribute("BossName", def.name)
	part:SetAttribute("BossMax", e.health)
	part:SetAttribute("BossHealth", e.health)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Crown"
	gui.Size = UDim2.fromOffset(80, 60)
	gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 2, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = Strings.BossCrown
	label.Parent = gui
	gui.Parent = part
	return part
end

local function setIfChanged(inst: Instance, name: string, value: boolean)
	if inst:GetAttribute(name) ~= value then
		inst:SetAttribute(name, value)
	end
end

local function round1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

-- Mensagem compacta de um ataque: {uid, índice do vfx, nível, ox, oy, oz, x1, y1, z1, x2, ...}
local function packAttack(ev: any): { number }?
	local index = AttacksConfig.VfxIndex[ev.vfx]
	if index == nil then
		return nil
	end
	local msg =
		{ ev.towerUid, index, ev.level, round1(ev.origin.x), round1(ev.origin.y), round1(ev.origin.z) }
	for i, h in ev.hits do
		if i > AttacksConfig.MaxNetHits then
			break
		end
		table.insert(msg, round1(h.pos.x))
		table.insert(msg, round1(h.pos.y))
		table.insert(msg, round1(h.pos.z))
	end
	return msg
end

-- Um único FireAllClients por frame com todos os ataques agregados.
local function flushAttacks()
	if #pendingAttacks == 0 then
		return
	end
	local batch = pendingAttacks
	pendingAttacks = {}
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = folder and folder:FindFirstChild("TowerAttacks")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireAllClients(batch)
	end
end

local function handleEvent(ev: any)
	if ev.kind == "attack" then
		local msg = packAttack(ev)
		if msg then
			table.insert(pendingAttacks, msg)
		end
	elseif ev.kind == "spawn" then
		local e = ev.enemy
		local p = e.pos
		local def = EnemiesConfig[e.id]
		if def and def.boss then
			models[e.uid] = makeBossModel(e, def)
		else
			models[e.uid] = makePart(
				e.id,
				COLORS[e.id] or Color3.new(1, 1, 1),
				Vector3.new(2, 3, 2),
				Vector3.new(p.x, p.y + 1.5, p.z)
			)
		end
		local spawned = models[e.uid]
		if spawned and not spawned:GetAttribute("Boss") then
			-- o cliente desenha a barra de vida e os números de dano a partir daqui
			spawned:SetAttribute("HpMax", e.health)
			spawned:SetAttribute("Hp", e.health)
		end
		if spawned then
			-- ícones e transparência no cliente (spec 016)
			if e.hidden then
				spawned:SetAttribute("Hidden", true)
			end
			if e.flying then
				spawned:SetAttribute("Flying", true)
			end
			if e.armor then
				spawned:SetAttribute("Armor", e.armor)
			end
		end
	elseif ev.kind == "kill" or ev.kind == "leak" then
		if ev.kind == "kill" and type(ev.owner) == "number" then
			kills[ev.owner] = (kills[ev.owner] or 0) + 1
		end
		local m = models[ev.enemy.uid]
		if m then
			models[ev.enemy.uid] = nil
			if ev.kind == "kill" then
				-- o cliente mostra "+💰" e toca o som; o modelo some logo depois
				m:SetAttribute("Reward", Economy.reward(ev.enemy.id))
				if m:GetAttribute("Boss") then
					m:SetAttribute("BossHealth", 0)
				end
				m:SetAttribute("Killed", true)
				m.Transparency = 1
				Debris:AddItem(m, 0.6)
			else
				m:Destroy()
			end
		end
	elseif ev.kind == "vitoria" or ev.kind == "derrota" then
		print("[brainrot-td] partida:", ev.kind)
	end
end

local AFTER_COOLDOWN = 3 -- s antes de liberar outro pedido se o teleporte falhar
local afterConnected = false

-- Depois do fim: o jogador escolhe "Jogar de novo" (mesma fase, só ele) ou "Lobby".
-- Conecta uma única vez; o flag só é limpo (após cooldown) se o teleporte falhar.
local function connectAfterMatch()
	if afterConnected then
		return
	end
	afterConnected = true
	local after = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestAfterMatch") :: RemoteEvent
	after.OnServerEvent:Connect(function(player: Player, action: any)
		local cm = currentMap
		if not matchEnded or cm == nil or afterRequested[player.UserId] then
			return
		end
		if typeof(action) ~= "string" or (action ~= "replay" and action ~= "lobby") then
			return
		end
		afterRequested[player.UserId] = true
		local ok = if action == "replay"
			then TeleportHelper.toMatch({ player }, cm.mapId, cm.stage, player.UserId)
			else TeleportHelper.toLobby({ player })
		if not ok then
			task.delay(AFTER_COOLDOWN, function()
				afterRequested[player.UserId] = nil
			end)
		end
	end)
end

-- Jogadores que ainda não pediram "Jogar de novo"/"Lobby" (o retorno automático só leva estes).
function MatchService.playersWithoutChoice(): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		if not afterRequested[p.UserId] then
			table.insert(list, p)
		end
	end
	return list
end

-- onEnd é chamado (uma vez) ReturnToLobbyDelay s depois da vitória/derrota.
-- mapId/stageNumber já validados pelo Main.server; o mapa já foi copiado para Workspace.Map.
function MatchService.start(mapId: string, stageNumber: number, onEnd: (() -> ())?)
	currentMap = { mapId = mapId, stage = stageNumber }
	applyLighting(mapId)
	-- Modelos visuais para o cliente (torres nos retratos, inimigos no mundo); só neste modo.
	for _, name in { "TowerModels", "EnemyModels" } do
		local src = ServerStorage:FindFirstChild(name)
		if src and ReplicatedStorage:FindFirstChild(name) == nil then
			src:Clone().Parent = ReplicatedStorage
		end
	end
	connectAfterMatch()
	container = Instance.new("Folder")
	container.Name = "MatchModels"
	container.Parent = workspace
	Players.PlayerAdded:Connect(function(player)
		if state then
			Match.addPlayer(state, player.UserId)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if state then
			Match.removePlayer(state, player.UserId)
			lastRequest[player.UserId] = nil
		end
	end)
	local info, waypoints = loadMap()
	mapInfo = info
	if #waypoints < 2 then
		warn("[brainrot-td] Map.Waypoints precisa de pelo menos 2 partes; partida não iniciada")
		return
	end
	local stageDef = Stages.get(mapId, stageNumber)
	if stageDef == nil then
		warn(`[brainrot-td] fase inexistente: {mapId} {stageNumber}`)
		return
	end
	state = Match.new(waypoints, stageDef)
	for _, player in Players:GetPlayers() do
		Match.addPlayer(state, player.UserId)
	end
	-- Remotes da spec 016: o servidor valida tudo (dono, modo, intervalo, velocidade).
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local targetRemote = remotesFolder:WaitForChild("RequestSetTargeting") :: RemoteEvent
	local remoteConns: { RBXScriptConnection } = {}
	table.insert(
		remoteConns,
		targetRemote.OnServerEvent:Connect(function(player: Player, uid: any, mode: any)
			if
				state == nil
				or type(uid) ~= "number"
				or type(mode) ~= "string"
				or not allowRequest(player)
			then
				return
			end
			local ok = Match.setTargeting(state, player.UserId, uid, mode)
			if not ok then
				return
			end
			local part = towerModels[uid]
			local t = state.towers[uid]
			if part and t then
				part:SetAttribute("Targeting", t.targeting)
			end
		end)
	)
	local skipRemote = remotesFolder:WaitForChild("RequestSkipWave") :: RemoteEvent
	table.insert(
		remoteConns,
		skipRemote.OnServerEvent:Connect(function(player: Player)
			if state ~= nil and allowRequest(player) then
				Match.voteSkip(state, player.UserId)
				publishHud(state)
			end
		end)
	)
	local speedRemote = remotesFolder:WaitForChild("RequestSpeed") :: RemoteEvent
	table.insert(
		remoteConns,
		speedRemote.OnServerEvent:Connect(function(player: Player, n: any)
			if state ~= nil and type(n) == "number" and allowRequest(player) then
				Match.voteSpeed(state, player.UserId, n)
				publishHud(state)
			end
		end)
	)
	local changedConn = DataService.Changed:Connect(publishTeam)
	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		if profile then
			publishTeam(player, profile)
		end
	end
	local ended = false
	local heartbeat: RBXScriptConnection
	heartbeat = RunService.Heartbeat:Connect(function(dt)
		if ended then
			return
		end
		for _, ev in Match.step(state, dt * state.speed) do
			handleEvent(ev)
			if ev.kind == "vitoria" or ev.kind == "derrota" then
				ended = true
				matchEnded = true
				changedConn:Disconnect()
				for _, c in remoteConns do
					c:Disconnect()
				end
				heartbeat:Disconnect()
				publishHud(state)
				finish(ev.kind, mapId, stageNumber)
				if onEnd then
					task.delay(LobbyConfig.ReturnToLobbyDelay, onEnd)
				end
				table.clear(towerModels)
				for uid, v in towerVisuals do
					v:Destroy()
					towerVisuals[uid] = nil
				end
				for uid, m in models do
					m:Destroy()
					models[uid] = nil
				end
			end
		end
		flushAttacks()
		publishHud(state)
		for uid, part in towerModels do
			local t = state.towers[uid]
			if t then
				local dealt = math.floor(t.damageDealt)
				if part:GetAttribute("DamageDealt") ~= dealt then
					part:SetAttribute("DamageDealt", dealt)
				end
			end
		end
		for _, e in state.enemies do
			local m = models[e.uid]
			if m then
				local lift = if e.flying then ((EnemiesConfig[e.id] :: any).flyHeight or 0) else 0
				m.Position = Vector3.new(e.pos.x, e.pos.y + m.Size.Y / 2 + lift, e.pos.z)
				-- estados para o cliente (só mudam quando o valor muda)
				setIfChanged(m, "Slowed", state.clock < e.slowUntil and e.stunUntil <= state.clock)
				setIfChanged(m, "Stunned", state.clock < e.stunUntil)
				setIfChanged(m, "Burning", #e.dots > 0)
				local hp = math.max(0, math.ceil(e.health))
				local sent = m:GetAttribute("Hp")
				local max = m:GetAttribute("HpMax")
				-- replica em passos de 1% da vida máxima (e sempre ao zerar)
				if type(sent) == "number" and type(max) == "number" and sent ~= hp then
					if hp == 0 or math.abs(sent - hp) >= max * 0.01 then
						m:SetAttribute("Hp", hp)
					end
				end
				if m:GetAttribute("Boss") then
					m:SetAttribute("BossHealth", math.max(0, e.health))
				end
			end
		end
	end)
end

return MatchService
