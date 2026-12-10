--!strict
-- Teleporte entre servidores do mesmo place (pcall + retry). No Studio, só simula com warn.
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Lobby")) :: any

local TeleportHelper = {}

local function present(players: { Player }): { Player }
	local list = {}
	for _, p in players do
		if p.Parent ~= nil then
			table.insert(list, p)
		end
	end
	return list
end

local function notify(players: { Player }, message: string)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("Notify")
	if remote and remote:IsA("RemoteEvent") then
		for _, p in present(players) do
			remote:FireClient(p, message)
		end
	end
end

-- fn recebe só os jogadores ainda presentes. Aborta se a lista ficar vazia.
local function withRetry(label: string, players: { Player }, fn: ({ Player }) -> ()): boolean
	for attempt = 1, LobbyConfig.TeleportRetries do
		local list = present(players)
		if #list == 0 then
			return false
		end
		local ok, err = pcall(fn, list)
		if ok then
			return true
		end
		warn(`[brainrot-td] {label} falhou (tentativa {attempt}): {err}`)
		task.wait(LobbyConfig.TeleportRetryDelay)
	end
	notify(players, LobbyConfig.TeleportFailedMessage)
	return false
end

-- Leva o grupo inteiro, numa chamada só, a um servidor reservado do mesmo place.
function TeleportHelper.toMatch(players: { Player }, mapId: string, stage: number, leaderId: number): boolean
	if #present(players) == 0 then
		return false
	end
	if RunService:IsStudio() then
		local names = {}
		for _, p in present(players) do
			table.insert(names, p.Name)
		end
		warn(`[brainrot-td] (Studio) teleporte simulado: {table.concat(names, ", ")} -> {mapId} fase {stage}`)
		return true
	end
	return withRetry("teleporte para a partida", players, function(list)
		local code = TeleportService:ReserveServer(game.PlaceId)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		options:SetTeleportData({ mapId = mapId, stage = stage, leaderId = leaderId })
		TeleportService:TeleportAsync(game.PlaceId, list, options)
	end)
end

-- Volta ao lobby público do mesmo place. Se falhar, expulsa com mensagem (fallback).
function TeleportHelper.toLobby(players: { Player }): boolean
	if #present(players) == 0 then
		return false
	end
	if RunService:IsStudio() then
		warn("[brainrot-td] (Studio) retorno ao lobby simulado")
		return true
	end
	local ok = withRetry("retorno ao lobby", players, function(list)
		TeleportService:TeleportAsync(game.PlaceId, list)
	end)
	if not ok then
		for _, p in present(players) do
			p:Kick("Voltando ao lobby")
		end
	end
	return ok
end

return TeleportHelper
