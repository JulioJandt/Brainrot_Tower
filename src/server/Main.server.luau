--!strict
-- Ponto de entrada do servidor: decide o modo (lobby ou partida), cria os Remotes e inicia os Services.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes")) :: any
local ServerMode = require(Shared:WaitForChild("ServerMode")) :: any
local MatchRequest = require(Shared:WaitForChild("MatchRequest")) :: any
local Stages = require(Shared:WaitForChild("Config"):WaitForChild("Stages")) :: any

local folder = Instance.new("Folder")
folder.Name = "Remotes"
for _, name in Remotes.Events do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
end
for _, name in Remotes.Functions do
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
end
folder.Parent = ReplicatedStorage

local mode = ServerMode.detect({
	privateServerId = game.PrivateServerId,
	ownerId = game.PrivateServerOwnerId,
	forcedMode = workspace:GetAttribute("ForceMode"),
})
workspace:SetAttribute("Mode", mode)

local DataService = require(script.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any
DataService.start()

local TeleportHelper = require(script.Parent:WaitForChild("Lobby"):WaitForChild("TeleportHelper")) :: any

if mode == "lobby" then
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("CapsuleService")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("GachaService")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("MissionService")).start()
	require(script.Parent:WaitForChild("Lobby"):WaitForChild("ShopService")).start()
	-- palco do lobby (spec 015): o cliente precisa dos modelos das torres; só no lobby
	local towerModels = ServerStorage:FindFirstChild("TowerModels")
	if towerModels and ReplicatedStorage:FindFirstChild("TowerModels") == nil then
		towerModels:Clone().Parent = ReplicatedStorage
	end
else
	local config: { mapId: string, stage: number }? = nil

	local function backToLobby(player: Player)
		warn(`[brainrot-td] dados de partida inválidos para {player.Name}; voltando ao lobby`)
		TeleportHelper.toLobby({ player })
	end

	local function startMatch(mapId: string, stage: number)
		local source = ServerStorage:FindFirstChild("Maps") and ServerStorage.Maps:FindFirstChild(mapId)
		if source then
			local old = workspace:FindFirstChild("Map")
			if old then
				old:Destroy()
			end
			local copy = source:Clone()
			copy.Name = "Map"
			copy.Parent = workspace
		elseif workspace:FindFirstChild("Map") == nil then
			warn(`[brainrot-td] mapa '{mapId}' não encontrado em ServerStorage.Maps`)
			return
		else
			warn(`[brainrot-td] ServerStorage.Maps.{mapId} ausente; usando Workspace.Map`)
		end
		local lobby = workspace:FindFirstChild("Lobby")
		if lobby then
			lobby:Destroy()
		end
		config = { mapId = mapId, stage = stage }
		require(script.Parent:WaitForChild("Match"):WaitForChild("MatchService")).start(
			mapId,
			stage,
			function()
				local leaving =
					require(script.Parent:WaitForChild("Match"):WaitForChild("MatchService")).playersWithoutChoice()
				if #leaving > 0 then
					TeleportHelper.toLobby(leaving)
				end
			end
		)
		require(script.Parent:WaitForChild("Match"):WaitForChild("PlacementService")).start()
	end

	local function readData(player: Player): any
		local ok, joinData = pcall(function()
			return player:GetJoinData()
		end)
		return if ok and type(joinData) == "table" then joinData.TeleportData else nil
	end

	local function onPlayer(player: Player)
		if workspace:GetAttribute("ForceMode") == "match" then
			if config == nil then
				startMatch("praia", tonumber(workspace:GetAttribute("ForceStage")) or 1) -- teste no Studio (ForceStage opcional)
			end
			return -- vale para todos os jogadores
		end
		local data = readData(player)
		local deadline = os.clock() + 30
		while DataService.get(player) == nil and player.Parent and os.clock() < deadline do
			task.wait(0.5)
		end
		if player.Parent == nil then
			return
		end
		if config == nil then
			-- só o líder (que tem o perfil de referência) configura a partida
			local ok = type(data) == "table"
				and data.leaderId == player.UserId
				and MatchRequest.validate(data, DataService.get(player), Stages)
			if not ok then
				if type(data) ~= "table" or data.leaderId == player.UserId then
					return backToLobby(player)
				end
				-- membro chegou antes do líder: espera a configuração
				while config == nil and player.Parent and os.clock() < deadline do
					task.wait(0.5)
				end
			else
				startMatch(data.mapId, data.stage)
			end
		end
		local current = config
		if
			player.Parent
			and (
				current == nil
				or type(data) ~= "table"
				or data.mapId ~= current.mapId
				or data.stage ~= current.stage
			)
		then
			backToLobby(player)
		end
	end

	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

print(`[brainrot-td] servidor iniciado (modo {mode})`)
