--!strict
-- HUD da partida: moedas, vida da base, onda X/Y e tela de fim (vitória/derrota).
-- Lê atributos publicados pelo servidor (Workspace.BaseHealth/Wave..., Player.Coins).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Theme = require(Shared:WaitForChild("Config"):WaitForChild("Theme")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local MatchFeedback = require(script.Parent:WaitForChild("Feedback")) :: any

local Hud = {}

local function makeLabel(parent: Instance, order: number, colorName: string): TextLabel
	local label = Kit.label(parent, "", UDim2.new(1, 0, 0, Theme.MinButtonHeight - 12))
	label.LayoutOrder = order
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = Kit.themeColor(colorName)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.CornerRadius)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = Theme.StrokeThickness
	stroke.Color = Kit.themeColor("stroke")
	stroke.Parent = label
	return label
end

-- Barra de vida do chefão no topo da tela + aviso grande quando ele entra.
-- Devolve uma função que desconecta a observação dos modelos.
local function setupBossBar(gui: ScreenGui): () -> ()
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 12)
	bar.Size = UDim2.fromOffset(460, 50)
	bar.BackgroundColor3 = Kit.themeColor("stroke")
	bar.Visible = false
	bar.Parent = gui
	local barCorner = Instance.new("UICorner")
	barCorner.Parent = bar
	local barStroke = Instance.new("UIStroke")
	barStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	barStroke.Thickness = Theme.StrokeThickness
	barStroke.Color = Kit.themeColor("stroke")
	barStroke.Parent = bar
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
	nameLabel.TextStrokeTransparency = 0.2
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
	panel.Size = UDim2.fromOffset(240, 3 * (Theme.MinButtonHeight - 12) + 12)
	panel.BackgroundTransparency = 1
	panel.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel
	local coins = makeLabel(panel, 1, "gold")
	local base = makeLabel(panel, 2, "danger")
	local wave = makeLabel(panel, 3, "primary")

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

	-- Botões de velocidade 2x e pular a espera (spec 016); o servidor decide pelos votos.
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local speedRemote = remotes:WaitForChild("RequestSpeed") :: RemoteEvent
	local skipRemote = remotes:WaitForChild("RequestSkipWave") :: RemoteEvent
	local actions = Instance.new("Frame")
	actions.AnchorPoint = Vector2.new(1, 0)
	actions.Position = UDim2.new(1, -12, 0, 12)
	actions.Size = UDim2.fromOffset(230, 2 * Theme.MinButtonHeight + 8)
	actions.BackgroundTransparency = 1
	actions.Parent = gui
	local actionsLayout = Instance.new("UIListLayout")
	actionsLayout.Padding = UDim.new(0, 8)
	actionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	actionsLayout.Parent = actions
	local speedBtn =
		Kit.button(actions, Strings.SpeedButton, "primary", UDim2.new(1, 0, 0, Theme.MinButtonHeight))
	speedBtn.LayoutOrder = 1
	local skipBtn = Kit.button(actions, "", "gold", UDim2.new(1, 0, 0, Theme.MinButtonHeight))
	skipBtn.LayoutOrder = 2
	local function votesText(votes: number): string
		local total = (workspace:GetAttribute("PlayerCount") :: number?) or 1
		return if total > 1 then ` {string.format(Strings.Votes, votes, total)}` else ""
	end
	local function refreshActions()
		local fast = ((workspace:GetAttribute("MatchSpeed") :: number?) or 1) >= 2
		speedBtn.Text = (if fast then Strings.SpeedButtonOn else Strings.SpeedButton)
			.. votesText((workspace:GetAttribute("SpeedVotes") :: number?) or 0)
		Kit.setColor(speedBtn, if fast then "success" else "primary")
		local can = workspace:GetAttribute("CanSkip") == true
		skipBtn.Visible = can
		skipBtn.Text = string.format(
			Strings.SkipButton,
			(workspace:GetAttribute("SkipBonus") :: number?) or 0
		) .. votesText((workspace:GetAttribute("SkipVotes") :: number?) or 0)
	end
	for _, name in { "MatchSpeed", "SpeedVotes", "CanSkip", "SkipBonus", "SkipVotes", "PlayerCount" } do
		workspace:GetAttributeChangedSignal(name):Connect(refreshActions)
	end
	refreshActions()
	local wantsFast = false -- o voto é do jogador: alterna entre 2x e 1x
	speedBtn.Activated:Connect(function()
		wantsFast = not wantsFast
		speedRemote:FireServer(if wantsFast then 2 else 1)
	end)
	skipBtn.Activated:Connect(function()
		skipRemote:FireServer()
	end)

	MatchFeedback.start(coins)
	local stopBossBar = setupBossBar(gui)
	remote.OnClientEvent:Connect(function(info)
		stopBossBar()
		MatchFeedback.showEnd(gui, info)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return Hud
