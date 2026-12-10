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

	remote.OnClientEvent:Connect(function(info)
		showEnd(gui, info)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return Hud
