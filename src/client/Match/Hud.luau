--!strict
-- HUD da partida: moedas, vida da base, onda X/Y e tela de fim (vitória/derrota).
-- Lê atributos publicados pelo servidor (Workspace.BaseHealth/Wave..., Player.Coins).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any

local Hud = {}

local function makeLabel(parent: Instance, order: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, 44)
	label.BackgroundColor3 = color
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = parent
	local corner = Instance.new("UICorner")
	corner.Parent = label
	return label
end

local function showEnd(gui: ScreenGui, info: any)
	local won = type(info) == "table" and info.result == "vitoria"
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(420, 300)
	frame.BackgroundColor3 = if won then Color3.fromRGB(60, 160, 90) else Color3.fromRGB(170, 70, 70)
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = frame

	local function line(text: string, height: number)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(0.9, 0, 0, height)
		l.BackgroundTransparency = 1
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextScaled = true
		l.Font = Enum.Font.GothamBlack
		l.Text = text
		l.Parent = frame
	end
	line(if won then Strings.Victory else Strings.Defeat, 80)
	if won then
		local stars = math.clamp(info.stars or 0, 0, 3)
		line(string.rep(Strings.Star, stars) .. string.rep(Strings.NoStar, 3 - stars), 70)
		line(`{Strings.DiamondsEarned} +{info.diamonds or 0}`, 60)
	end
	line(Strings.ReturningToLobby, 28)
end

-- Barra de vida do chefão no topo da tela + aviso grande quando ele entra.
-- Devolve uma função que desconecta a observação dos modelos.
local function setupBossBar(gui: ScreenGui): () -> ()
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 12)
	bar.Size = UDim2.fromOffset(460, 50)
	bar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	bar.Visible = false
	bar.Parent = gui
	local barCorner = Instance.new("UICorner")
	barCorner.Parent = bar
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(230, 60, 60)
	fill.Parent = bar
	local fillCorner = Instance.new("UICorner")
	fillCorner.Parent = fill
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.fromScale(1, 1)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.GothamBlack
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.ZIndex = 2
	nameLabel.Parent = bar
	local warning = Instance.new("TextLabel")
	warning.AnchorPoint = Vector2.new(0.5, 0.5)
	warning.Position = UDim2.fromScale(0.5, 0.3)
	warning.BackgroundTransparency = 1
	warning.TextScaled = true
	warning.Font = Enum.Font.GothamBlack
	warning.TextColor3 = Color3.fromRGB(255, 220, 60)
	warning.TextStrokeTransparency = 0
	warning.Visible = false
	warning.Parent = gui

	local warningToken = 0
	local conn: RBXScriptConnection? = nil

	local function track(part: Instance)
		if not part:IsA("BasePart") or part:GetAttribute("Boss") ~= true then
			return
		end
		local world = part:GetAttribute("BossWorld") == true
		bar.Visible = true
		bar.Size = if world then UDim2.fromOffset(600, 60) else UDim2.fromOffset(460, 50)
		fill.BackgroundColor3 = if world then Color3.fromRGB(170, 60, 230) else Color3.fromRGB(230, 60, 60)
		nameLabel.Text = `{Strings.BossCrown} {part:GetAttribute("BossName") or ""}`
		local function update()
			local max = math.max(1, (part:GetAttribute("BossMax") :: number?) or 1)
			local hp = (part:GetAttribute("BossHealth") :: number?) or max
			fill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
			if hp <= 0 then
				bar.Visible = false
			end
		end
		update()
		part:GetAttributeChangedSignal("BossHealth"):Connect(update)
		part.Destroying:Connect(function()
			bar.Visible = false
		end)
		warning.Text = if world then Strings.WorldBossWarning else Strings.BossWarning
		warning.Size = if world then UDim2.fromOffset(760, 110) else UDim2.fromOffset(520, 80)
		warning.Visible = true
		warningToken += 1
		local mine = warningToken
		task.delay(2.5, function()
			if mine == warningToken then
				warning.Visible = false
			end
		end)
	end

	-- Há uma partida por servidor: a pasta MatchModels nasce uma única vez.
	task.spawn(function()
		local models = workspace:WaitForChild("MatchModels")
		conn = models.ChildAdded:Connect(function(child)
			-- atributos são gravados logo após a criação; espera um frame para ler
			task.defer(track, child)
		end)
		for _, child in models:GetChildren() do
			track(child)
		end
	end)
	return function()
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end
end

function Hud.start()
	local player = Players.LocalPlayer
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MatchEnded") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "MatchHud"
	gui.ResetOnSpawn = false
	local panel = Instance.new("Frame")
	panel.Position = UDim2.fromOffset(12, 12)
	panel.Size = UDim2.fromOffset(240, 160)
	panel.BackgroundTransparency = 1
	panel.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel
	local coins = makeLabel(panel, 1, Color3.fromRGB(200, 150, 20))
	local base = makeLabel(panel, 2, Color3.fromRGB(190, 50, 70))
	local wave = makeLabel(panel, 3, Color3.fromRGB(50, 110, 200))

	local function refresh()
		coins.Text = `{Strings.Coins} {player:GetAttribute("Coins") or 0}`
		base.Text = `{Strings.BaseHealth} {workspace:GetAttribute("BaseHealth") or 0}/{workspace:GetAttribute(
			"BaseMax"
		) or 0}`
		wave.Text =
			`{Strings.Wave} {workspace:GetAttribute("Wave") or 0}/{workspace:GetAttribute("WaveTotal") or 0}`
	end
	player:GetAttributeChangedSignal("Coins"):Connect(refresh)
	for _, name in { "BaseHealth", "BaseMax", "Wave", "WaveTotal" } do
		workspace:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()

	local stopBossBar = setupBossBar(gui)
	remote.OnClientEvent:Connect(function(info)
		stopBossBar()
		showEnd(gui, info)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return Hud
