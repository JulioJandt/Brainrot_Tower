--!strict
-- Carrega/salva perfis (DataStore + trava de sessão). Sem acesso ao DataStore, usa memória.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Profile = require(Shared:WaitForChild("Profile")) :: any
local SessionLock = require(Shared:WaitForChild("SessionLock")) :: any
local DataConfig = require(Shared:WaitForChild("Config"):WaitForChild("Data")) :: any

local DataService = {}

local profiles: { [Player]: any } = {}
local locks: { [Player]: boolean } = {}
local changedEvent = Instance.new("BindableEvent")
DataService.Changed = changedEvent.Event :: RBXScriptSignal

local store: DataStore? = nil
local useMemory = false
local warnedMemory = false

local function keyOf(player: Player): string
	return `User_{player.UserId}`
end

local function useMemoryFallback(reason: any)
	useMemory = true
	if not warnedMemory then
		warnedMemory = true
		warn(`[brainrot-td] DataStore indisponível, usando memória (dados não serão salvos): {reason}`)
	end
end

local function getStore(): DataStore?
	if useMemory then
		return nil
	end
	if store == nil then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(DataConfig.StoreName)
		end)
		if not ok then
			useMemoryFallback(result)
			return nil
		end
		store = result
	end
	return store
end

local function isApiError(err: any): boolean
	local msg = string.lower(tostring(err))
	for _, pattern in { "api services", "publish", "not enabled", "studio access", "permission", "403" } do
		if string.find(msg, pattern, 1, true) then
			return true
		end
	end
	return false
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- UpdateAsync com retry/backoff (sem espera após a última tentativa). Devolve (ok, resultado).
-- Erro de API/permissão ativa o fallback em memória e não faz retry.
local function updateWithRetry(key: string, transform: (any) -> any, attempts: number): (boolean, any)
	local ds = getStore()
	if ds == nil then
		return false, "sem DataStore"
	end
	local lastErr: any = nil
	for attempt = 1, attempts do
		local ok, result = pcall(function()
			return ds:UpdateAsync(key, transform)
		end)
		if ok then
			return true, result
		end
		lastErr = result
		if RunService:IsStudio() and isApiError(result) then
			useMemoryFallback(result)
			return false, result
		end
		if attempt < attempts then
			task.wait(2 ^ attempt * 0.5)
		end
	end
	return false, lastErr
end

local function pushToClient(player: Player)
	local profile = profiles[player]
	if profile == nil then
		return
	end
	local remote = ReplicatedStorage:FindFirstChild("Remotes")
	local event = remote and remote:FindFirstChild("ProfileSync")
	if event and event:IsA("RemoteEvent") then
		event:FireClient(player, deepCopy(profile)) -- cópia só-leitura
	end
end

local KICK_BUSY = "Seus dados estão ocupados em outro lugar. Tente entrar de novo em alguns minutos."
local KICK_VERSION =
	"Seus dados são de uma versão mais nova do jogo. Atualize o jogo ou fale com um responsável."

-- Devolve (perfil, motivoDoKick). perfil nil = não carregou.
local function loadProfile(player: Player): (any?, string?)
	local jobId = if RunService:IsStudio() then "studio" else game.JobId
	local userIds = { player.UserId }
	local loaded: any = nil
	local acquired = false
	local versionError = false
	local hadError = false
	for attempt = 1, DataConfig.LockRetries do
		if not player.Parent then
			return nil, nil
		end
		acquired = false
		local ok, err = updateWithRetry(keyOf(player), function(old: any)
			local record: any = old or { lock = { lockedAt = 0 }, profile = Profile.new() }
			record.lock = record.lock or { lockedAt = 0 }
			local lockCopy = deepCopy(record.lock)
			if not SessionLock.tryAcquire(lockCopy, jobId, os.time()) then
				return nil -- trava de outro servidor
			end
			local mok, migrated = pcall(Profile.migrate, record.profile)
			if not mok then
				versionError = true
				warn(`[brainrot-td] perfil de {player.Name} não migrou: {migrated}`)
				return nil
			end
			record.lock = lockCopy
			record.profile = migrated
			loaded = migrated
			acquired = true
			return record, userIds
		end, DataConfig.SaveRetries)
		if useMemory then
			return Profile.new(), nil
		end
		if versionError then
			return nil, KICK_VERSION
		end
		if ok and acquired then
			locks[player] = true
			return loaded, nil
		end
		if not ok then
			hadError = true
			warn(`[brainrot-td] falha ao carregar {player.Name}: {err}`)
		end
		if attempt < DataConfig.LockRetries then
			task.wait(DataConfig.LockRetryDelay)
		end
	end
	if hadError and RunService:IsStudio() then
		useMemoryFallback("falhas persistentes no Studio")
		return Profile.new(), nil
	end
	return nil, KICK_BUSY
end

local function saveProfile(player: Player, release: boolean)
	local profile = profiles[player]
	if profile == nil or useMemory or not locks[player] then
		return
	end
	local jobId = if RunService:IsStudio() then "studio" else game.JobId
	local userIds = { player.UserId }
	local snapshot = deepCopy(profile)
	local attempts = if release then DataConfig.ReleaseRetries else DataConfig.SaveRetries
	local ok, err = updateWithRetry(keyOf(player), function(old: any)
		local record: any = old or { lock = { lockedAt = 0 } }
		record.lock = record.lock or { lockedAt = 0 }
		if record.lock.jobId ~= jobId then
			return nil -- perdemos a trava; não sobrescrever
		end
		record.profile = deepCopy(snapshot)
		if release then
			SessionLock.release(record.lock, jobId)
		else
			record.lock.lockedAt = os.time()
		end
		return record, userIds
	end, attempts)
	if not ok then
		warn(`[brainrot-td] falha ao salvar {player.Name}: {err}`)
	end
end

-- Save imediato (com retry), mantendo a trava. Devolve true se gravou.
function DataService.save(player: Player): boolean
	local profile = profiles[player]
	if profile == nil then
		return false
	end
	if useMemory then
		return true
	end
	if not locks[player] then
		return false
	end
	local jobId = if RunService:IsStudio() then "studio" else game.JobId
	local userIds = { player.UserId }
	local snapshot = deepCopy(profile)
	local ok, err = updateWithRetry(keyOf(player), function(old: any)
		local record: any = old or { lock = { lockedAt = 0 } }
		record.lock = record.lock or { lockedAt = 0 }
		if record.lock.jobId ~= jobId then
			return nil
		end
		record.profile = deepCopy(snapshot)
		record.lock.lockedAt = os.time()
		return record, userIds
	end, DataConfig.SaveRetries)
	if not ok and not useMemory then
		warn(`[brainrot-td] save imediato de {player.Name} falhou: {err}`)
		return false
	end
	return true
end

function DataService.get(player: Player): any?
	return profiles[player]
end

-- Aplica fn ao perfil (mutação no servidor), dispara Changed e sincroniza com o cliente.
function DataService.update(player: Player, fn: (any) -> ()): boolean
	local profile = profiles[player]
	if profile == nil then
		return false
	end
	local ok, err = pcall(fn, profile)
	if not ok then
		warn(`[brainrot-td] update de {player.Name} falhou: {err}`)
		return false
	end
	changedEvent:Fire(player, profile)
	pushToClient(player)
	return true
end

local closing: { [Player]: boolean } = {}
local pending = 0

-- Salva e libera o jogador uma única vez (PlayerRemoving e BindToClose podem chamar os dois).
local function finalize(player: Player)
	if closing[player] then
		return
	end
	closing[player] = true
	pending += 1
	saveProfile(player, true)
	profiles[player] = nil
	locks[player] = nil
	closing[player] = nil
	pending -= 1
end

local function onAdded(player: Player)
	local profile, kickReason = loadProfile(player)
	if profile == nil then
		if player.Parent and kickReason then
			player:Kick(kickReason)
		end
		return
	end
	profiles[player] = profile
	if not player.Parent then
		finalize(player)
		return
	end
	changedEvent:Fire(player, profile)
	pushToClient(player)
end

function DataService.start()
	local requestEvent =
		ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestProfileSync") :: RemoteEvent
	local lastRequest: { [Player]: number } = {}
	requestEvent.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if lastRequest[player] and now - lastRequest[player] < 1 then
			return
		end
		lastRequest[player] = now
		pushToClient(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onAdded, player)
	end
	Players.PlayerRemoving:Connect(finalize)

	game:BindToClose(function()
		for player in profiles do
			task.spawn(finalize, player)
		end
		local startedAt = os.clock()
		task.wait()
		while pending > 0 and os.clock() - startedAt < DataConfig.CloseTimeout do
			task.wait(0.1)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(DataConfig.AutoSave)
			for player in profiles do
				if not closing[player] then
					task.spawn(saveProfile, player, false)
				end
			end
		end
	end)
end

return DataService
