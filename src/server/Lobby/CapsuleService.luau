--!strict
-- Cápsulas do lobby: entrada por toque, contagem, "jogar sozinho" e teleporte. Servidor valida tudo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Capsule = require(Shared:WaitForChild("Capsule")) :: any
local MatchRequest = require(Shared:WaitForChild("MatchRequest")) :: any
local LobbyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Lobby")) :: any
local Stages = require(Shared:WaitForChild("Config"):WaitForChild("Stages")) :: any
local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any
local TeleportHelper = require(script.Parent:WaitForChild("TeleportHelper")) :: any

local CapsuleService = {}

type Entry = { logic: any, part: BasePart }
local capsules: { [number]: Entry } = {}
local inCapsule: { [number]: number } = {} -- userId -> capsuleId
local touchDebounce: { [number]: number } = {}
local requestLog: { [number]: { number } } = {}
local teleporting: { [number]: boolean } = {}

local function allowed(player: Player): boolean
	local now = os.clock()
	local log = requestLog[player.UserId] or {}
	local kept = {}
	for _, t in log do
		if now - t < 1 then
			table.insert(kept, t)
		end
	end
	requestLog[player.UserId] = kept
	if #kept >= LobbyConfig.RequestsPerSecond then
		return false
	end
	table.insert(kept, now)
	return true
end

local function refreshView(id: number)
	local entry = capsules[id]
	local count, max, secs = Capsule.status(entry.logic)
	local text = `{count}/{max}`
	if secs ~= nil then
		text ..= ` · {secs} s`
	end
	entry.part:SetAttribute("Status", text)
	entry.part:SetAttribute("LeaderId", Capsule.leader(entry.logic))
end

local function leave(player: Player)
	local id = inCapsule[player.UserId]
	if id == nil then
		return
	end
	inCapsule[player.UserId] = nil
	Capsule.leave(capsules[id].logic, player.UserId)
	player:SetAttribute("CapsuleId", nil)
	refreshView(id)
end

local function validate(player: Player, mapId: any, stage: any): boolean
	if type(mapId) ~= "string" or type(stage) ~= "number" then
		return false
	end
	local ok, reason =
		MatchRequest.validate({ mapId = mapId, stage = stage }, DataService.get(player), Stages)
	if not ok then
		warn(`[brainrot-td] pedido de fase recusado ({player.Name}): {reason}`)
	end
	return ok
end

local function launch(userIds: { number }, mapId: string, stage: number, leaderId: number)
	local list: { Player } = {}
	for _, uid in userIds do
		local p = Players:GetPlayerByUserId(uid)
		if p then
			inCapsule[uid] = nil
			p:SetAttribute("CapsuleId", nil)
			teleporting[uid] = true
			table.insert(list, p)
		end
	end
	task.spawn(function()
		if not TeleportHelper.toMatch(list, mapId, stage, leaderId) then
			for _, p in list do
				teleporting[p.UserId] = nil
			end
		end
	end)
end

local function onTouched(id: number, hit: BasePart)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if player == nil or inCapsule[player.UserId] or teleporting[player.UserId] then
		return
	end
	local now = os.clock()
	if now - (touchDebounce[player.UserId] or 0) < LobbyConfig.TouchDebounce then
		return
	end
	touchDebounce[player.UserId] = now
	if DataService.get(player) == nil then
		return
	end
	local ok = Capsule.join(capsules[id].logic, player.UserId)
	if ok then
		inCapsule[player.UserId] = id
		player:SetAttribute("CapsuleId", id)
		refreshView(id)
	end
end

local function setup()
	local lobby = workspace:WaitForChild("Lobby")
	local folder = lobby:WaitForChild("Portal"):WaitForChild("Capsules")
	for _, part in folder:GetChildren() do
		local id = part:GetAttribute("CapsuleId")
		if part:IsA("BasePart") and type(id) == "number" then
			capsules[id] = { logic = Capsule.new(), part = part }
			part.CanTouch = true
			part.Touched:Connect(function(hit)
				onTouched(id, hit)
			end)
			refreshView(id)
		end
	end
end

function CapsuleService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	setup()

	local soloRemote = remotes:WaitForChild("RequestPlaySolo") :: RemoteEvent
	local stageRemote = remotes:WaitForChild("RequestCapsuleStage") :: RemoteEvent
	local leaveRemote = remotes:WaitForChild("LeaveCapsule") :: RemoteEvent

	soloRemote.OnServerEvent:Connect(function(player, mapId, stage)
		if not allowed(player) or teleporting[player.UserId] or not validate(player, mapId, stage) then
			return
		end
		leave(player)
		launch({ player.UserId }, mapId :: string, stage :: number, player.UserId)
	end)

	stageRemote.OnServerEvent:Connect(function(player, mapId, stage)
		local id = inCapsule[player.UserId]
		if not allowed(player) or id == nil or not validate(player, mapId, stage) then
			return
		end
		local ok = Capsule.setStage(capsules[id].logic, player.UserId, mapId :: string, stage :: number)
		if ok then
			refreshView(id)
		end
	end)

	leaveRemote.OnServerEvent:Connect(function(player)
		if allowed(player) then
			leave(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		leave(player)
		touchDebounce[player.UserId] = nil
		requestLog[player.UserId] = nil
		teleporting[player.UserId] = nil
	end)

	RunService.Heartbeat:Connect(function(dt)
		for id, entry in capsules do
			-- quem se afastou da cápsula sai dela
			local radius = math.max(entry.part.Size.X, entry.part.Size.Z) / 2 + 3
			for _, uid in table.clone(entry.logic.players) do
				local player = Players:GetPlayerByUserId(uid)
				local root = player
					and player.Character
					and player.Character:FindFirstChild("HumanoidRootPart")
				if player and root and root:IsA("BasePart") then
					local d = root.Position - entry.part.Position
					if Vector3.new(d.X, 0, d.Z).Magnitude > radius then
						leave(player)
					end
				end
			end
			local before = select(3, Capsule.status(entry.logic))
			for _, ev in Capsule.step(entry.logic, dt) do
				if ev.kind == "launch" then
					launch(ev.players, ev.mapId, ev.stage, ev.players[1])
				end
			end
			if before ~= select(3, Capsule.status(entry.logic)) then
				refreshView(id)
			end
		end
	end)
end

return CapsuleService
