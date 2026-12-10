--!strict
-- Máquina de brainrots e "Meu Time". O servidor sorteia, cobra e salva ANTES de avisar o cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gacha = require(Shared:WaitForChild("Gacha")) :: any
local Team = require(Shared:WaitForChild("Team")) :: any
local Missions = require(Shared:WaitForChild("Missions")) :: any
local AutoSpin = require(Shared:WaitForChild("AutoSpin")) :: any
local ProductsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Products")) :: any
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("Gacha")) :: any
local Strings = require(Shared:WaitForChild("Strings")) :: any
local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any

local GachaService = {}

local lastSpin: { [Player]: number } = {}
local lastTeam: { [Player]: number } = {}
local spinning: { [Player]: boolean } = {}
local lastAuto: { [Player]: number } = {}
local autoState: { [Player]: { stop: boolean, lastResults: { any }? } } = {}

local function notify(player: Player, text: string)
	local remote = ReplicatedStorage.Remotes:FindFirstChild("Notify")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireClient(player, text)
	end
end

-- Passes ficam em atributos do jogador (ShopService); o servidor confere antes de aceitar AUTO.
local function handleSpin(player: Player, quantity: any, result: RemoteEvent)
	local now = os.clock()
	if spinning[player] or (lastSpin[player] and now - lastSpin[player] < GachaConfig.SpinCooldown) then
		result:FireClient(player, { ok = false, reason = "ocupado" })
		return
	end
	if type(quantity) ~= "number" or GachaConfig.SpinPrices[quantity] == nil then
		warn(`[brainrot-td] RequestSpin inválido de {player.Name}`)
		return
	end
	if
		autoState[player]
		and (quantity ~= ProductsConfig.AutoSpinQuantity or player:GetAttribute("Pass_autoSpin") ~= true)
	then
		autoState[player] = nil
	end
	spinning[player] = true
	lastSpin[player] = now
	local rng = Random.new()
	local ok, outcome = false, nil :: any
	local applied = DataService.update(player, function(profile: any)
		ok, outcome = Gacha.spin(profile, quantity, rng)
		if ok then
			Missions.onEvent(profile, "spin", quantity)
		end
	end)
	if not applied then
		spinning[player] = nil
		return
	end
	if not ok then
		spinning[player] = nil
		autoState[player] = nil
		result:FireClient(player, { ok = false, reason = outcome })
		return
	end
	-- Decisão (igual à 004): se o save falhar após 3 tentativas, revela mesmo assim. O perfil em
	-- memória é consistente e sai no autosave/saída do jogador.
	local saved = DataService.save(player)
	for _ = 1, 2 do
		if saved then
			break
		end
		task.wait(1)
		saved = DataService.save(player)
	end
	if not saved then
		warn(`[brainrot-td] giro de {player.Name} não foi salvo agora; sai no próximo autosave`)
	end
	local profile = DataService.get(player)
	spinning[player] = nil
	local auto = autoState[player]
	local autoContinue = false
	local autoReason: string? = nil
	if auto then
		auto.lastResults = outcome
		autoContinue, autoReason = AutoSpin.next(auto, profile)
		if not autoContinue then
			autoState[player] = nil
		end
	end
	result:FireClient(player, {
		ok = true,
		results = outcome,
		pity = if profile then profile.pity else 0,
		auto = autoContinue,
		autoStop = autoReason,
	})
end

local function handleTeam(player: Player, ids: any)
	local now = os.clock()
	if lastTeam[player] and now - lastTeam[player] < 0.5 then
		return
	end
	lastTeam[player] = now
	if type(ids) ~= "table" then
		warn(`[brainrot-td] RequestSetTeam inválido de {player.Name}`)
		return
	end
	local copy: { any } = {}
	for i = 1, GachaConfig.MaxTeam + 1 do
		copy[i] = ids[i]
	end
	local ok = false
	DataService.update(player, function(profile: any)
		ok = Team.set(profile, copy)
		if ok then
			Missions.onEvent(profile, "setTeam", 1)
		end
	end)
	if ok then
		DataService.save(player)
		notify(player, Strings.TeamSaved)
	else
		notify(player, Strings.TeamInvalid)
	end
end

function GachaService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local spinRemote = remotes:WaitForChild("RequestSpin") :: RemoteEvent
	local resultRemote = remotes:WaitForChild("SpinResult") :: RemoteEvent
	local teamRemote = remotes:WaitForChild("RequestSetTeam") :: RemoteEvent
	spinRemote.OnServerEvent:Connect(function(player: Player, quantity: any)
		handleSpin(player, quantity, resultRemote)
	end)
	teamRemote.OnServerEvent:Connect(handleTeam)
	local autoRemote = remotes:WaitForChild("ToggleAutoSpin") :: RemoteEvent
	autoRemote.OnServerEvent:Connect(function(player: Player, on: any)
		local now = os.clock()
		if lastAuto[player] and now - lastAuto[player] < 1 then
			return
		end
		lastAuto[player] = now
		if on == true and player:GetAttribute("Pass_autoSpin") == true then
			autoState[player] = { stop = false }
		else
			autoState[player] = nil
			if on == true then
				notify(player, Strings.AutoNeedPass)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSpin[player] = nil
		lastTeam[player] = nil
		autoState[player] = nil
		lastAuto[player] = nil
		spinning[player] = nil
	end)

	local lobby = workspace:WaitForChild("Lobby")
	local trigger = lobby:WaitForChild("GachaArea"):WaitForChild("MachineTrigger")
	if trigger:FindFirstChild("GachaPrompt") == nil then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "GachaPrompt"
		prompt.ActionText = Strings.OpenMachine
		prompt.ObjectText = Strings.GachaTitle
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = trigger
	end
end

return GachaService
