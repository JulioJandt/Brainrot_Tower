--!strict
-- Roda a partida (Match.step) no Heartbeat e mantém os modelos provisórios no Workspace.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Match = require(Shared:WaitForChild("Match")) :: any
local LobbyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Lobby")) :: any
local Profile = require(Shared:WaitForChild("Profile")) :: any
local Progress = require(Shared:WaitForChild("Progress")) :: any
local Stars = require(Shared:WaitForChild("Stars")) :: any
local Stages = require(Shared:WaitForChild("Stages")) :: any
local Missions = require(Shared:WaitForChild("Missions")) :: any
local Daily = require(Shared:WaitForChild("Daily")) :: any
local MatchRequest = require(Shared:WaitForChild("MatchRequest")) :: any
local StagesConfig = require(Shared:WaitForChild("Config"):WaitForChild("Stages")) :: any
local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any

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

local state: any = nil
local models: { [number]: BasePart } = {}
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

local function loadMap(): ({ any }, { [number]: any }, { [number]: Vector3 })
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
	local slots, slotPositions = {}, {}
	for _, p in map:WaitForChild("Slots"):GetChildren() do
		local id = p:GetAttribute("SlotId")
		if p:IsA("BasePart") and type(id) == "number" then
			slots[id] = toVec(p.Position)
			slotPositions[id] = p.Position
		end
	end
	return waypoints, slots, slotPositions
end

local function publishTeam(player: Player, profile: any)
	local ids = {}
	for _, id in profile.team do
		table.insert(ids, tostring(id))
	end
	player:SetAttribute("Team", table.concat(ids, ","))
end

local function publishHud(mapState: any)
	workspace:SetAttribute("BaseHealth", mapState.baseHealth)
	workspace:SetAttribute("BaseMax", mapState.baseMax)
	workspace:SetAttribute("Wave", mapState.wave)
	workspace:SetAttribute("WaveTotal", #mapState.stage.waves)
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
			remote:FireClient(
				player,
				{ result = result, stars = if result == "vitoria" then stars else 0, diamonds = diamonds }
			)
		end)
	end
end

function MatchService.getState(): any
	return state
end

-- Chamado pelo PlacementService (já validado o formato). Devolve (ok, motivo).
function MatchService.place(
	player: Player,
	slotId: number,
	towerId: string,
	level: number?
): (boolean, string?)
	if state == nil then
		return false, "partida-nao-iniciada"
	end
	local ok, reason = Match.place(state, player.UserId, slotId, towerId, level)
	if not ok then
		warn(`[brainrot-td] colocação recusada ({player.Name}, slot {slotId}, {towerId}): {reason}`)
	end
	if ok then
		placed[player.UserId] = (placed[player.UserId] or 0) + 1
		local pos = state.slots[slotId]
		makePart(towerId, towerColor(towerId), Vector3.new(3, 5, 3), Vector3.new(pos.x, pos.y + 2.5, pos.z))
	end
	return ok, reason
end

local function handleEvent(ev: any)
	if ev.kind == "spawn" then
		local e = ev.enemy
		local p = e.pos
		models[e.uid] = makePart(
			e.id,
			COLORS[e.id] or Color3.new(1, 1, 1),
			Vector3.new(2, 3, 2),
			Vector3.new(p.x, p.y + 1.5, p.z)
		)
	elseif ev.kind == "kill" or ev.kind == "leak" then
		if ev.kind == "kill" and type(ev.owner) == "number" then
			kills[ev.owner] = (kills[ev.owner] or 0) + 1
		end
		local m = models[ev.enemy.uid]
		if m then
			m:Destroy()
			models[ev.enemy.uid] = nil
		end
	elseif ev.kind == "vitoria" or ev.kind == "derrota" then
		print("[brainrot-td] partida:", ev.kind)
	end
end

-- onEnd é chamado (uma vez) ReturnToLobbyDelay s depois da vitória/derrota.
-- mapId/stageNumber já validados pelo Main.server; o mapa já foi copiado para Workspace.Map.
function MatchService.start(mapId: string, stageNumber: number, onEnd: (() -> ())?)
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
			state.coins[player.UserId] = nil
		end
	end)
	local waypoints, slots = loadMap()
	if #waypoints < 2 then
		warn("[brainrot-td] Map.Waypoints precisa de pelo menos 2 partes; partida não iniciada")
		return
	end
	local stageDef = Stages.get(mapId, stageNumber)
	if stageDef == nil then
		warn(`[brainrot-td] fase inexistente: {mapId} {stageNumber}`)
		return
	end
	state = Match.new(waypoints, slots, stageDef)
	for _, player in Players:GetPlayers() do
		Match.addPlayer(state, player.UserId)
	end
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
		for _, ev in Match.step(state, dt) do
			handleEvent(ev)
			if ev.kind == "vitoria" or ev.kind == "derrota" then
				ended = true
				changedConn:Disconnect()
				heartbeat:Disconnect()
				publishHud(state)
				finish(ev.kind, mapId, stageNumber)
				if onEnd then
					task.delay(LobbyConfig.ReturnToLobbyDelay, onEnd)
				end
				for uid, m in models do
					m:Destroy()
					models[uid] = nil
				end
			end
		end
		publishHud(state)
		for _, e in state.enemies do
			local m = models[e.uid]
			if m then
				m.Position = Vector3.new(e.pos.x, e.pos.y + 1.5, e.pos.z)
			end
		end
	end)
end

return MatchService
