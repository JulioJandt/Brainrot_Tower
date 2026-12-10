--!strict
-- Missões: Capitão Bigorna (ProximityPrompt), pegar recompensa e eventos vindos de outros serviços.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Missions = require(Shared:WaitForChild("Missions")) :: any
local Daily = require(Shared:WaitForChild("Daily")) :: any
local MissionsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Missions")) :: any
local Strings = require(Shared:WaitForChild("Strings")) :: any
local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any

local MissionService = {}

local lastClaim: { [Player]: number } = {}

local function notify(player: Player, text: string)
	local remote = ReplicatedStorage.Remotes:FindFirstChild("Notify")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireClient(player, text)
	end
end

local function openClient(player: Player, payload: any)
	local remote = ReplicatedStorage.Remotes:FindFirstChild("OpenMissions")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireClient(player, payload)
	end
end

-- Soma progresso (servidor). O save fica para o autosave/saída, salvo se pedirem `saveNow`.
function MissionService.event(player: Player, event: string, qty: number?, detail: string?)
	DataService.update(player, function(profile: any)
		Daily.ensure(profile, os.time(), player.UserId)
		Missions.onEvent(profile, event, qty, detail)
	end)
end

local function handleClaim(player: Player, missionId: any)
	local now = os.clock()
	if lastClaim[player] and now - lastClaim[player] < 1 / MissionsConfig.ClaimsPerSecond then
		return
	end
	lastClaim[player] = now
	if type(missionId) ~= "string" or #missionId > 16 then
		warn(`[brainrot-td] RequestClaimMission inválido de {player.Name}`)
		return
	end
	local ok, value = false, nil :: any
	local applied = DataService.update(player, function(profile: any)
		Daily.ensure(profile, os.time(), player.UserId)
		ok, value = Missions.claim(profile, missionId)
	end)
	if not applied then
		return
	end
	if not ok then
		notify(player, Strings.ClaimFailed)
		return
	end
	-- Decisão (igual à 004/005): se o save falhar após 3 tentativas, confirma mesmo assim. O perfil
	-- em memória é consistente e sai no autosave/saída do jogador.
	local saved = DataService.save(player)
	for _ = 1, 2 do
		if saved then
			break
		end
		task.wait(1)
		saved = DataService.save(player)
	end
	if not saved then
		warn(`[brainrot-td] recompensa de missão de {player.Name} não foi salva agora; sai no autosave`)
	end
	notify(player, string.format(Strings.ClaimedOk, value))
	openClient(player, { claimed = value })
end

local function setupPrompt()
	local lobby = workspace:WaitForChild("Lobby")
	local npc = lobby:WaitForChild("CaptainHouse"):WaitForChild("CapitaoBigorna")
	local root = npc:FindFirstChild("Root") or npc.PrimaryPart
	if root == nil then
		warn("[brainrot-td] CapitaoBigorna sem Root")
		return
	end
	local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
	if prompt == nil then
		local p = Instance.new("ProximityPrompt")
		p.Name = "TalkPrompt"
		p.ActionText = Strings.TalkPrompt
		p.ObjectText = Strings.CaptainName
		p.HoldDuration = 0
		p.MaxActivationDistance = 12
		p.RequiresLineOfSight = false
		p.Parent = root
		prompt = p
	end
	local talk = prompt :: ProximityPrompt
	talk.Triggered:Connect(function(player: Player)
		MissionService.event(player, "talk", 1)
		openClient(player, { open = true })
	end)
end

function MissionService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local claimRemote = remotes:WaitForChild("RequestClaimMission") :: RemoteEvent
	claimRemote.OnServerEvent:Connect(handleClaim)
	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
	-- novo dia UTC → diárias novas (2ª passada já encontra o dia certo, sem laço)
	DataService.Changed:Connect(function(player: Player, profile: any)
		local m = profile.missions
		local day = Daily.dayOf(os.time())
		if type(m) == "table" and type(m.daily) == "table" and m.daily.day == day then
			return
		end
		task.defer(function()
			DataService.update(player, function(p: any)
				Daily.ensure(p, os.time(), player.UserId)
			end)
		end)
	end)
	task.spawn(setupPrompt)
end

return MissionService
