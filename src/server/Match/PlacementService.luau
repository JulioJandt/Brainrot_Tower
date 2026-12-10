--!strict
-- Valida RequestPlaceTower (tipos + rate limit) e delega a regra ao MatchService/Match.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UpgradesConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Upgrades")) :: any
local MatchService = require(script.Parent:WaitForChild("MatchService")) :: any

local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any

local MAX_PER_SECOND = 5

local function isFinite(n: any): boolean
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local PlacementService = {}

function PlacementService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestPlaceTower") :: RemoteEvent
	local history: { [Player]: { number } } = {}

	remote.OnServerEvent:Connect(function(player: Player, x: any, z: any, towerId: any)
		local now = os.clock()
		local list = history[player] or {}
		history[player] = list
		for i = #list, 1, -1 do
			if now - list[i] > 1 then
				table.remove(list, i)
			end
		end
		if #list >= MAX_PER_SECOND then
			return
		end
		table.insert(list, now)
		if not isFinite(x) or not isFinite(z) or type(towerId) ~= "string" then
			warn(`[brainrot-td] RequestPlaceTower com tipos inválidos de {player.Name}`)
			return
		end
		-- o brainrot precisa estar no "Meu Time" do jogador (perfil no servidor)
		local profile = DataService.get(player)
		if profile == nil or type(profile.team) ~= "table" or table.find(profile.team, towerId) == nil then
			warn(`[brainrot-td] {player.Name} tentou colocar {towerId} fora do time`)
			return
		end
		local level = 1
		for _, b in profile.brainrots do
			if b.id == towerId then
				level = b.level
			end
		end
		MatchService.placeAt(player, x, z, towerId, level)
	end)

	-- melhorar / vender (spec 009): mesmo limite de pedidos por jogador
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local upHistory: { [Player]: { number } } = {}
	local function allowed(player: Player): boolean
		local now = os.clock()
		local list = upHistory[player] or {}
		upHistory[player] = list
		for i = #list, 1, -1 do
			if now - list[i] > 1 then
				table.remove(list, i)
			end
		end
		if #list >= UpgradesConfig.MaxRequestsPerSecond then
			return false
		end
		table.insert(list, now)
		return true
	end
	local upgradeRemote = remotes:WaitForChild("RequestUpgradeTower") :: RemoteEvent
	upgradeRemote.OnServerEvent:Connect(function(player: Player, uid: any)
		if not allowed(player) or type(uid) ~= "number" then
			return
		end
		MatchService.upgrade(player, uid)
	end)
	local sellRemote = remotes:WaitForChild("RequestSellTower") :: RemoteEvent
	sellRemote.OnServerEvent:Connect(function(player: Player, uid: any)
		if not allowed(player) or type(uid) ~= "number" then
			return
		end
		MatchService.sell(player, uid)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		history[player] = nil
		upHistory[player] = nil
	end)
end

return PlacementService
