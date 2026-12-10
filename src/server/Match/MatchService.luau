--!strict
-- Roda a partida (Match.step) no Heartbeat e mantém os modelos provisórios no Workspace.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Match = require(Shared:WaitForChild("Match")) :: any
local LobbyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Lobby")) :: any

local COLORS: { [string]: Color3 } = {
	Grunt = Color3.fromRGB(90, 200, 90),
	Runner = Color3.fromRGB(240, 220, 60),
	Tank = Color3.fromRGB(180, 60, 60),
	Tralala = Color3.fromRGB(80, 140, 255),
	Bombardilo = Color3.fromRGB(255, 140, 40),
	Cappuccin = Color3.fromRGB(170, 110, 70),
}

local MatchService = {}

local state: any = nil
local models: { [number]: BasePart } = {}
local container: Folder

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

function MatchService.getState(): any
	return state
end

-- Chamado pelo PlacementService (já validado o formato). Devolve (ok, motivo).
function MatchService.place(player: Player, slotId: number, towerId: string): (boolean, string?)
	if state == nil then
		return false, "partida-nao-iniciada"
	end
	local ok, reason = Match.place(state, player.UserId, slotId, towerId)
	if not ok then
		warn(`[brainrot-td] colocação recusada ({player.Name}, slot {slotId}, {towerId}): {reason}`)
	end
	if ok then
		local pos = state.slots[slotId]
		makePart(
			towerId,
			COLORS[towerId] or Color3.new(1, 1, 1),
			Vector3.new(3, 5, 3),
			Vector3.new(pos.x, pos.y + 2.5, pos.z)
		)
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
function MatchService.start(onEnd: (() -> ())?)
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
	state = Match.new(waypoints, slots)
	for _, player in Players:GetPlayers() do
		Match.addPlayer(state, player.UserId)
	end
	local ended = false
	RunService.Heartbeat:Connect(function(dt)
		if ended then
			return
		end
		for _, ev in Match.step(state, dt) do
			handleEvent(ev)
			if ev.kind == "vitoria" or ev.kind == "derrota" then
				ended = true
				if onEnd then
					task.delay(LobbyConfig.ReturnToLobbyDelay, onEnd)
				end
				for uid, m in models do
					m:Destroy()
					models[uid] = nil
				end
			end
		end
		for _, e in state.enemies do
			local m = models[e.uid]
			if m then
				m.Position = Vector3.new(e.pos.x, e.pos.y + 1.5, e.pos.z)
			end
		end
	end)
end

return MatchService
