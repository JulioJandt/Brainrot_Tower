--!strict
-- Posicionamento livre (spec 011): fantasma verde/vermelho que segue o mouse (ou o toque),
-- círculo de alcance, lugares altos brilhando para brainrots aéreos e confirmação no celular.
-- O servidor valida tudo de novo; aqui é só feedback.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Placement = require(Shared:WaitForChild("Placement")) :: any
local Match = require(Shared:WaitForChild("Match")) :: any
local Towers = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any

local OK_COLOR = Color3.fromRGB(80, 220, 100)
local BAD_COLOR = Color3.fromRGB(230, 70, 70)
local TAP_MAX_MOVE = 10 -- px: acima disso o toque foi um arrasto (câmera)
local TAP_MAX_TIME = 0.3 -- s

local PlacementController = {}

local selectedTower = "" -- escolhido na TowerBar
local onSelect: (() -> ())? = nil

function PlacementController.select(towerId: string)
	selectedTower = towerId
	if onSelect then
		onSelect()
	end
end

local function toVec(p: Vector3)
	return { x = p.X, y = p.Y, z = p.Z }
end

-- Mesmo MapInfo que o servidor monta (só leitura, para colorir o fantasma).
local function readMap(map: Instance): any?
	local ground = map:FindFirstChild("Ground")
	local wpFolder = map:FindFirstChild("Waypoints")
	if ground == nil or not ground:IsA("BasePart") or wpFolder == nil then
		return nil
	end
	local wpParts = wpFolder:GetChildren()
	table.sort(wpParts, function(a, b)
		return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
	end)
	local waypoints = {}
	for _, p in wpParts do
		if p:IsA("BasePart") then
			table.insert(waypoints, toVec(p.Position))
		end
	end
	local platforms = {}
	local high = map:FindFirstChild("HighGround")
	if high then
		for _, p in high:GetChildren() do
			if p:IsA("BasePart") then
				local topY = p:GetAttribute("TopY")
				table.insert(platforms, {
					center = { x = p.Position.X, z = p.Position.Z },
					size = { x = p.Size.X, z = p.Size.Z },
					topY = if type(topY) == "number" then topY else p.Position.Y + p.Size.Y / 2,
				})
			end
		end
	end
	return {
		bounds = {
			minX = ground.Position.X - ground.Size.X / 2,
			maxX = ground.Position.X + ground.Size.X / 2,
			minZ = ground.Position.Z - ground.Size.Z / 2,
			maxZ = ground.Position.Z + ground.Size.Z / 2,
		},
		groundY = ground.Position.Y + ground.Size.Y / 2,
		waypoints = waypoints,
		platforms = platforms,
	}
end

function PlacementController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestPlaceTower") :: RemoteEvent
	local player = Players.LocalPlayer

	local ghost = Instance.new("Part")
	ghost.Name = "PlacementGhost"
	ghost.Anchored = true
	ghost.CanCollide = false
	ghost.CanQuery = false
	ghost.CanTouch = false
	ghost.Size = Vector3.new(3, 5, 3)
	ghost.Transparency = 0.45
	local ring = Instance.new("Part")
	ring.Name = "PlacementRange"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.8
	ring.Parent = ghost

	-- botões de confirmação (celular)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PlacementConfirm"
	gui.ResetOnSpawn = false
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.fromScale(0.5, 0.8)
	box.Size = UDim2.fromOffset(300, 60)
	box.BackgroundTransparency = 1
	box.Visible = false
	box.Parent = gui
	local boxLayout = Instance.new("UIListLayout")
	boxLayout.FillDirection = Enum.FillDirection.Horizontal
	boxLayout.Padding = UDim.new(0, 10)
	boxLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	boxLayout.Parent = box
	local function makeButton(text: string, color: Color3): TextButton
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(145, 60)
		b.BackgroundColor3 = color
		b.TextColor3 = Color3.new(1, 1, 1)
		b.TextScaled = true
		b.Font = Enum.Font.GothamBold
		b.Text = text
		b.Parent = box
		local corner = Instance.new("UICorner")
		corner.Parent = b
		return b
	end
	local confirmBtn = makeButton(Strings.PlaceConfirm, Color3.fromRGB(60, 170, 80))
	local cancelBtn = makeButton(Strings.PlaceCancel, Color3.fromRGB(180, 70, 70))
	gui.Parent = player:WaitForChild("PlayerGui")

	local mapInfo: any = nil
	local pending: Vector3? = nil -- ponto escolhido por toque, esperando confirmação
	local lastOk = false
	local highlights: { Highlight } = {}

	local mapInstance: Instance? = nil
	local touchStart: { input: InputObject, pos: Vector2, time: number }? = nil

	local function currentMap(): any
		local map = workspace:FindFirstChild("Map")
		if map == nil then
			mapInfo = nil
			mapInstance = nil
			return nil
		end
		if mapInfo == nil or map ~= mapInstance then
			mapInstance = map
			mapInfo = readMap(map)
		end
		return mapInfo
	end

	local function clearHighlights()
		for _, h in highlights do
			h:Destroy()
		end
		table.clear(highlights)
	end

	local function refreshHighlights()
		clearHighlights()
		local def = Towers[selectedTower]
		local map = workspace:FindFirstChild("Map")
		local high = map and map:FindFirstChild("HighGround")
		if def == nil or def.placement ~= "air" or high == nil then
			return
		end
		for _, p in high:GetChildren() do
			if p:IsA("BasePart") then
				local h = Instance.new("Highlight")
				h.FillColor = Color3.fromRGB(255, 220, 60)
				h.OutlineColor = Color3.fromRGB(255, 255, 255)
				h.FillTransparency = 0.4
				h.Parent = p
				table.insert(highlights, h)
			end
		end
	end

	local function hideGhost()
		ghost.Parent = nil
		box.Visible = false
		pending = nil
	end

	onSelect = function()
		hideGhost() -- trocar de torre (ou nenhuma) esconde o fantasma antigo
		refreshHighlights()
	end

	-- Esc / botão direito: desmarca a torre e some com o fantasma.
	local function cancel()
		selectedTower = ""
		hideGhost()
		clearHighlights()
	end

	-- Ponto no chão/lugar alto sob a posição da tela; nil se não houver.
	local function pick(screen: Vector2): Vector3?
		local camera = workspace.CurrentCamera
		local map = workspace:FindFirstChild("Map")
		if camera == nil or map == nil then
			return nil
		end
		local targets = {}
		for _, name in { "Ground", "HighGround" } do
			local inst = map:FindFirstChild(name)
			if inst then
				table.insert(targets, inst)
			end
		end
		if #targets == 0 then
			return nil
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = targets
		local ray = camera:ViewportPointToRay(screen.X, screen.Y)
		local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		return if result then result.Position else nil
	end

	-- Clique em torre já colocada: quem trata é o TowerPanel.
	local function hitsOwnTower(screen: Vector2): boolean
		local camera = workspace.CurrentCamera
		local models = workspace:FindFirstChild("MatchModels")
		if camera == nil or models == nil then
			return false
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { models }
		local ray = camera:ViewportPointToRay(screen.X, screen.Y)
		local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		local hit = result and result.Instance
		return hit ~= nil and hit:GetAttribute("OwnerId") == player.UserId and not hit:GetAttribute("Sold")
	end

	-- Posiciona o fantasma em (x, z) e pinta de verde/vermelho.
	local function showGhost(point: Vector3)
		local def = Towers[selectedTower]
		local map = currentMap()
		if def == nil or map == nil then
			hideGhost()
			return
		end
		local towers = {}
		local models = workspace:FindFirstChild("MatchModels")
		if models then
			for _, m in models:GetChildren() do
				if m:IsA("BasePart") and m:GetAttribute("TowerUid") ~= nil and not m:GetAttribute("Sold") then
					table.insert(towers, { pos = { x = m.Position.X, z = m.Position.Z } })
				end
			end
		end
		local ok = Placement.validate({ x = point.X, z = point.Z }, def.placement, map, towers)
		lastOk = ok
		local y = Placement.heightAt(point.X, point.Z, def.placement, map)
		local air = def.placement == "air"
		local brLevel = (player:GetAttribute("BrLevel_" .. selectedTower) :: number?) or 1
		local range = Match.rangeOf(def, air, brLevel, 1) -- mesmo valor que o servidor usa
		local color = if ok then OK_COLOR else BAD_COLOR
		ghost.Color = color
		ghost.Position = Vector3.new(point.X, y + ghost.Size.Y / 2, point.Z)
		ring.Color = color
		ring.Size = Vector3.new(0.2, range * 2, range * 2)
		ring.CFrame = CFrame.new(point.X, y + 0.15, point.Z) * CFrame.Angles(0, 0, math.rad(90))
		ghost.Parent = workspace
	end

	local function place(point: Vector3)
		if selectedTower ~= "" then
			remote:FireServer(point.X, point.Z, selectedTower)
		end
	end

	confirmBtn.Activated:Connect(function()
		local point = pending
		if point and lastOk then
			place(point)
		end
		hideGhost()
	end)
	cancelBtn.Activated:Connect(hideGhost)

	-- mouse: o fantasma segue o cursor
	RunService.RenderStepped:Connect(function()
		for _, h in highlights do
			h.FillTransparency = 0.45 + 0.2 * math.sin(os.clock() * 4)
		end
		if pending ~= nil or selectedTower == "" or workspace:FindFirstChild("MatchModels") == nil then
			return
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			local point = pick(UserInputService:GetMouseLocation())
			if point then
				showGhost(point)
			else
				ghost.Parent = nil
			end
		end
	end)

	-- Tenta posicionar o fantasma por toque (tap curto já validado).
	local function tapAt(screen: Vector2)
		if selectedTower == "" or hitsOwnTower(screen) then
			return
		end
		local point = pick(screen)
		if point == nil then
			return
		end
		pending = point
		showGhost(point)
		box.Visible = true
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		-- Esc e botão direito cancelam (mesmo sobre a interface)
		if input.KeyCode == Enum.KeyCode.Escape or input.UserInputType == Enum.UserInputType.MouseButton2 then
			cancel()
			return
		end
		if processed or selectedTower == "" then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			-- só vira "posicionar" se for um tap curto (ver InputEnded); arrastar move a câmera
			touchStart = {
				input = input,
				pos = Vector2.new(input.Position.X, input.Position.Y),
				time = os.clock(),
			}
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			local screen = UserInputService:GetMouseLocation()
			if hitsOwnTower(screen) then
				return
			end
			local point = pick(screen)
			if point then
				place(point)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		local start = touchStart
		if start == nil or start.input ~= input then
			return
		end
		touchStart = nil
		local endPos = Vector2.new(input.Position.X, input.Position.Y)
		if (endPos - start.pos).Magnitude < TAP_MAX_MOVE and os.clock() - start.time < TAP_MAX_TIME then
			tapAt(endPos)
		end
	end)

	local ended = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MatchEnded") :: RemoteEvent
	ended.OnClientEvent:Connect(function()
		mapInfo = nil
		mapInstance = nil
		cancel()
	end)
end

return PlacementController
