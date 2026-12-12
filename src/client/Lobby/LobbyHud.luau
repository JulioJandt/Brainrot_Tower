--!strict
-- HUD do lobby: barra do topo (💎 + objetivo), painel Meu Time e coluna de botões à esquerda.
-- Menus (Meu Time, Loja) colocam seus botões em LobbyHud.Column; cartões do time disparam OpenTeam.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local LobbyHudLogic = require(Shared:WaitForChild("LobbyHud")) :: any
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("Gacha")) :: any

local LobbyHud = {}

local FONT = Enum.Font.FredokaOne

local function round(parent: Instance, radius: number, strokeColor: Color3?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	if strokeColor then
		local s = Instance.new("UIStroke")
		s.Color = strokeColor
		s.Thickness = 3
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = parent
	end
end

local function label(parent: Instance, text: string): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = FONT
	l.Text = text
	l.Parent = parent
	return l
end

function LobbyHud.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local profileSync = remotes:WaitForChild("ProfileSync") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "LobbyHud"
	gui.ResetOnSpawn = false
	Kit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local openTeam = Instance.new("BindableEvent")
	openTeam.Name = "OpenTeam"
	openTeam.Parent = gui

	-- Barra do topo
	local diamondBox = Instance.new("Frame")
	diamondBox.Position = UDim2.fromOffset(12, 10)
	diamondBox.Size = UDim2.fromOffset(170, 48)
	diamondBox.BackgroundColor3 = Color3.fromRGB(40, 90, 200)
	diamondBox.Parent = gui
	round(diamondBox, 16, Color3.fromRGB(150, 200, 255))
	local diamondLabel = label(diamondBox, "💎 0")
	diamondLabel.Size = UDim2.new(1, -16, 1, -12)
	diamondLabel.Position = UDim2.fromOffset(8, 6)

	local objBox = Instance.new("Frame")
	objBox.AnchorPoint = Vector2.new(1, 0)
	objBox.Position = UDim2.new(1, -12, 0, 10)
	objBox.Size = UDim2.new(0.5, 0, 0, 48)
	objBox.BackgroundColor3 = Color3.fromRGB(255, 160, 40)
	objBox.Parent = gui
	round(objBox, 16, Color3.fromRGB(255, 225, 140))
	local objLabel = label(objBox, Strings.HudObjectiveNone)
	objLabel.Size = UDim2.new(1, -20, 1, -12)
	objLabel.Position = UDim2.fromOffset(10, 6)
	local objLimit = Instance.new("UITextSizeConstraint")
	objLimit.MaxTextSize = 26
	objLimit.Parent = objLabel

	-- Coluna esquerda: painel do time + botões dos menus
	local column = Instance.new("Frame")
	column.Name = "Column"
	column.Position = UDim2.fromOffset(12, 68)
	column.Size = UDim2.fromOffset(190, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.BackgroundTransparency = 1
	column.Parent = gui
	local colLayout = Instance.new("UIListLayout")
	colLayout.Padding = UDim.new(0, 8)
	colLayout.SortOrder = Enum.SortOrder.LayoutOrder
	colLayout.Parent = column

	local panel = Instance.new("Frame")
	panel.Name = "TeamPanel"
	panel.LayoutOrder = 1
	panel.Size = UDim2.fromOffset(190, 0)
	panel.Position = UDim2.fromOffset(12, 68)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromRGB(45, 30, 90)
	panel.Parent = gui
	round(panel, 16, Color3.fromRGB(190, 150, 255))
	local panelPad = Instance.new("UIPadding")
	panelPad.PaddingTop = UDim.new(0, 6)
	panelPad.PaddingBottom = UDim.new(0, 6)
	panelPad.PaddingLeft = UDim.new(0, 6)
	panelPad.PaddingRight = UDim.new(0, 6)
	panelPad.Parent = panel
	local panelLayout = Instance.new("UIListLayout")
	panelLayout.Padding = UDim.new(0, 4)
	panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
	panelLayout.Parent = panel
	local panelTitle = label(panel, Strings.HudTeamTitle)
	panelTitle.LayoutOrder = 0
	panelTitle.Size = UDim2.new(1, 0, 0, 24)

	local cards = Instance.new("Frame")
	cards.LayoutOrder = 1
	cards.BackgroundTransparency = 1
	cards.Size = UDim2.fromScale(1, 0)
	cards.AutomaticSize = Enum.AutomaticSize.Y
	cards.Parent = panel
	local cardsLayout = Instance.new("UIGridLayout")
	cardsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cardsLayout.Parent = cards

	local profile: any = nil
	local small = false
	local shownDiamonds = 0
	local pop = Instance.new("UIScale")
	pop.Parent = diamondBox
	local diamondValue = Instance.new("IntValue")
	diamondValue.Changed:Connect(function(v: number)
		diamondLabel.Text = `💎 {v}`
	end)

	local placeColumn: () -> ()
	local function applySize()
		local cam = workspace.CurrentCamera
		local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
		small = vp.X < 700 or vp.Y < 450
		column:SetAttribute("Small", small)
		column.Size = UDim2.fromOffset(if small then 60 else 190, 0)
		panel.Size = UDim2.fromOffset(if small then 160 else 190, 0)
		panel.Position = UDim2.fromOffset(12, if small then 52 else 68)
		panelTitle.Visible = not small
		cardsLayout.CellSize = if small then UDim2.fromOffset(34, 34) else UDim2.new(1, 0, 0, 40)
		cardsLayout.CellPadding = UDim2.fromOffset(4, 4)
		diamondBox.Size = UDim2.fromOffset(if small then 120 else 170, if small then 36 else 48)
		objBox.Size = UDim2.new(0.5, 0, 0, if small then 36 else 48)
		placeColumn()
	end

	function placeColumn()
		if small then
			column.AnchorPoint = Vector2.new(1, 0.5)
			column.Position = UDim2.new(1, -12, 0.5, 0)
		else
			column.AnchorPoint = Vector2.zero
			column.Position = UDim2.fromOffset(12, 68 + panel.AbsoluteSize.Y + 8)
		end
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeColumn)
	local function render()
		if profile == nil then
			return
		end
		local view = LobbyHudLogic.view(profile)
		-- diamantes: o número "pula" (Tween) quando muda
		if view.diamonds ~= shownDiamonds then
			shownDiamonds = view.diamonds
			TweenService
				:Create(diamondValue, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Value = view.diamonds })
				:Play()
			pop.Scale = 1.25
			local tween = TweenService:Create(
				pop,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
			tween:Play()
		end
		objLabel.Text = if view.objective
			then string.format(Strings.HudObjective, view.objective)
			else Strings.HudObjectiveNone

		for _, c in cards:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i = 1, GachaConfig.MaxTeam do
			local slot = view.team[i]
			local card = Instance.new("TextButton")
			card.LayoutOrder = i
			card.AutoButtonColor = true
			card.Font = FONT
			card.TextScaled = true
			card.TextColor3 = Color3.new(1, 1, 1)
			if slot then
				local rc = GachaConfig.Colors[slot.rarity]
				local color = Color3.fromRGB(rc.r, rc.g, rc.b)
				card.BackgroundColor3 = Color3.fromRGB(30, 20, 60)
				card.Text = if small
					then tostring(slot.level)
					else `{slot.name}  {Strings.Level} {slot.level}`
				round(card, 12, color)
			else
				card.BackgroundColor3 = Color3.fromRGB(70, 60, 110)
				card.Text = Strings.HudEmptySlot
				round(card, 12, Color3.fromRGB(120, 110, 160))
			end
			card.Activated:Connect(function()
				openTeam:Fire()
			end)
			card.Parent = cards
		end
	end

	local held: any = nil
	player:GetAttributeChangedSignal("SpinPending"):Connect(function()
		if player:GetAttribute("SpinPending") ~= true and held then
			profile = held
			held = nil
			render()
		end
	end)
	profileSync.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then
			return
		end
		if player:GetAttribute("SpinPending") == true then
			held = data -- não estraga a revelação do giro
		else
			profile = data
			render()
		end
	end)

	local viewportConn: RBXScriptConnection? = nil
	local function watchCamera()
		if viewportConn then
			viewportConn:Disconnect()
			viewportConn = nil
		end
		local cam = workspace.CurrentCamera
		if cam then
			viewportConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				applySize()
				render()
			end)
		end
		applySize()
		render()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	watchCamera()
end

return LobbyHud
