--!strict
-- Loja: Developer Products (ProcessReceipt idempotente), gamepasses (posse em cache) e política de itens aleatórios.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Receipts = require(Shared:WaitForChild("Receipts")) :: any
local Shop = require(Shared:WaitForChild("Shop")) :: any
local ProductsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Products")) :: any
local DataService = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("DataService")) :: any

local ShopService = {}

local passCache: { [Player]: { [string]: boolean } } = {}
local policyCache: { [Player]: { ArePaidRandomItemsRestricted: boolean } } = {}
local lastBuy: { [Player]: number } = {}

local function attrName(key: string): string
	return `Pass_{key}`
end

-- Erro na consulta = jogador restrito (conservador).
local function loadPolicy(player: Player)
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local restricted = true
	if ok and type(info) == "table" then
		restricted = (info :: any).ArePaidRandomItemsRestricted ~= false
	else
		warn(`[brainrot-td] política de {player.Name} indisponível; tratando como restrito`)
	end
	policyCache[player] = { ArePaidRandomItemsRestricted = restricted }
	player:SetAttribute("PaidRandomRestricted", restricted)
end

local function setPass(player: Player, key: string, owned: boolean)
	local cache = passCache[player]
	if cache == nil then
		return
	end
	cache[key] = owned
	player:SetAttribute(attrName(key), owned) -- o Roblox é a fonte; nada disso vai para o perfil
end

local function loadPasses(player: Player)
	passCache[player] = passCache[player] or {}
	for _, pass in ProductsConfig.GamePasses do
		if pass.id == 0 then
			warn(`[brainrot-td] gamepass '{pass.key}' sem id em Config/Products; escondido`)
			setPass(player, pass.key, false)
		else
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if not ok then
				warn(`[brainrot-td] UserOwnsGamePassAsync falhou para {player.Name}: {owns}`)
			end
			if player.Parent then
				if ok and owns == true then
					setPass(player, pass.key, true)
				elseif passCache[player] and passCache[player][pass.key] == nil then
					setPass(player, pass.key, false)
				end
			end
		end
	end
end

function ShopService.hasPass(player: Player, key: string): boolean
	local cache = passCache[player]
	return cache ~= nil and cache[key] == true
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if player == nil then
		return notYet
	end
	local decision = "NotProcessedYet"
	local applied = DataService.update(player, function(profile: any)
		decision = Receipts.process(profile, info, ProductsConfig)
	end)
	if not applied or decision ~= "PurchaseGranted" then
		return notYet
	end
	-- Só confirma depois de salvar (vale também para duplicatas: o save anterior pode ter falhado).
	if DataService.save(player) ~= true then
		return notYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ShopService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local buyRemote = remotes:WaitForChild("RequestBuyProduct") :: RemoteEvent

	MarketplaceService.ProcessReceipt = function(info: any)
		local ok, result = pcall(processReceipt, info)
		if not ok then
			warn(`[brainrot-td] ProcessReceipt falhou: {result}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return result
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			if not purchased then
				return
			end
			for _, pass in ProductsConfig.GamePasses do
				if pass.id ~= 0 and pass.id == passId then
					setPass(player, pass.key, true)
				end
			end
		end
	)

	buyRemote.OnServerEvent:Connect(function(player: Player, id: any)
		local now = os.clock()
		if lastBuy[player] and now - lastBuy[player] < 1 then
			return
		end
		lastBuy[player] = now
		if type(id) ~= "number" then
			warn(`[brainrot-td] RequestBuyProduct inválido de {player.Name}`)
			return
		end
		-- política ainda não carregada = restrito
		local policy = policyCache[player]
		local item = Shop.find(policy, id)
		if item == nil then
			warn(
				`[brainrot-td] RequestBuyProduct {id} de {player.Name} recusado (restrito, id 0 ou desconhecido)`
			)
			return
		end
		if item.kind == "diamonds" then
			MarketplaceService:PromptProductPurchase(player, item.id)
		elseif not ShopService.hasPass(player, item.key) then
			MarketplaceService:PromptGamePassPurchase(player, item.id)
		end
	end)

	local function onAdded(player: Player)
		task.spawn(loadPolicy, player)
		task.spawn(loadPasses, player)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		passCache[player] = nil
		policyCache[player] = nil
		lastBuy[player] = nil
	end)

	for _, pack in ProductsConfig.DiamondPacks do
		if pack.id == 0 then
			warn(`[brainrot-td] produto '{pack.key}' sem id em Config/Products; escondido`)
		end
	end
end

return ShopService
