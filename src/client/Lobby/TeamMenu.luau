--!strict
-- "Meu Time": coleção (nível e raridade) + 4 vagas. Salvar manda o pedido ao servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("Gacha")) :: any
local BrainrotsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any

local TeamMenu = {}

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = parent
end

local function newButton(parent: Instance, text: string, size: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.Parent = parent
	corner(b)
	return b
end

-- Retrato do brainrot à esquerda do botão (ViewportFrame com o modelo); o texto fica à direita.
local function addPortrait(button: TextButton, id: string, def: any, pos: UDim2, size: UDim2)
	local models = ReplicatedStorage:FindFirstChild("TowerModels")
	local p = Kit.portrait(
		button,
		models and models:FindFirstChild(id),
		Color3.fromRGB(def.color.r, def.color.g, def.color.b)
	)
	p.Position = pos
	p.Size = size
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, size.X.Offset + 8)
	pad.Parent = button
end

local function rarityColor(rarity: string): Color3
	local c = GachaConfig.Colors[rarity]
	return Color3.fromRGB(c.r, c.g, c.b)
end

function TeamMenu.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local profileSync = remotes:WaitForChild("ProfileSync") :: RemoteEvent
	local requestTeam = remotes:WaitForChild("RequestSetTeam") :: RemoteEvent
	local profile: any = { brainrots = {}, team = {} }
	local selection: { string } = {}
	local dirty = false

	local gui = Instance.new("ScreenGui")
	gui.Name = "TeamMenu"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	Kit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local hud = player:WaitForChild("PlayerGui"):WaitForChild("LobbyHud")
	local column = hud:WaitForChild("Column") :: Frame
	local openBtn =
		newButton(column, Strings.TeamButton, UDim2.new(1, 0, 0, 56), Color3.fromRGB(60, 120, 200))
	openBtn.LayoutOrder = 2
	openBtn.Font = Enum.Font.FredokaOne
	local function fitButton()
		if column:GetAttribute("Small") == true then
			openBtn.Text = Strings.TeamIcon
			openBtn.Size = UDim2.fromOffset(56, 44)
		else
			openBtn.Text = Strings.TeamButton
			openBtn.Size = UDim2.new(1, 0, 0, 56)
		end
	end
	column:GetAttributeChangedSignal("Small"):Connect(fitButton)
	fitButton()

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(720, 480)
	frame.BackgroundColor3 = Color3.fromRGB(35, 35, 60)
	frame.Visible = false
	frame.Parent = gui
	corner(frame)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(20, 10)
	title.Size = UDim2.fromOffset(500, 50)
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = Strings.TeamTitle
	title.Parent = frame

	local closeBtn = newButton(frame, Strings.Close, UDim2.fromOffset(50, 50), Color3.fromRGB(200, 60, 60))
	closeBtn.Position = UDim2.new(1, -62, 0, 10)

	local slotsRow = Instance.new("Frame")
	slotsRow.BackgroundTransparency = 1
	slotsRow.Position = UDim2.fromOffset(20, 70)
	slotsRow.Size = UDim2.fromOffset(680, 90)
	slotsRow.Parent = frame
	local slotsLayout = Instance.new("UIListLayout")
	slotsLayout.FillDirection = Enum.FillDirection.Horizontal
	slotsLayout.Padding = UDim.new(0, 10)
	slotsLayout.Parent = slotsRow

	local grid = Instance.new("ScrollingFrame")
	grid.Position = UDim2.fromOffset(20, 170)
	grid.Size = UDim2.fromOffset(680, 220)
	grid.BackgroundColor3 = Color3.fromRGB(25, 25, 45)
	grid.CanvasSize = UDim2.new()
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.Parent = frame
	corner(grid)
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(150, 64)
	gridLayout.CellPadding = UDim2.fromOffset(8, 8)
	gridLayout.Parent = grid

	local saveBtn = newButton(frame, Strings.TeamSave, UDim2.fromOffset(300, 64), Color3.fromRGB(60, 170, 90))
	saveBtn.AnchorPoint = Vector2.new(0.5, 1)
	saveBtn.Position = UDim2.new(0.5, 0, 1, -12)

	local function levelOf(id: string): number
		for _, b in profile.brainrots do
			if b.id == id then
				return b.level
			end
		end
		return 1
	end

	local rebuild: () -> ()
	local function toggle(id: string)
		local idx = table.find(selection, id)
		if idx then
			table.remove(selection, idx)
		elseif #selection < GachaConfig.MaxTeam then
			table.insert(selection, id)
		end
		dirty = true
		rebuild()
	end

	function rebuild()
		for _, c in slotsRow:GetChildren() do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
		for _, c in grid:GetChildren() do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
		for i = 1, GachaConfig.MaxTeam do
			local id = selection[i]
			local def = if id then BrainrotsConfig[id] else nil
			local b = newButton(
				slotsRow,
				if def then `{def.name}\n{Strings.Level} {levelOf(id)}` else `#{i}\n{Strings.TeamEmptySlot}`,
				UDim2.fromOffset(160, 90),
				if def then rarityColor(def.rarity) else Color3.fromRGB(70, 70, 100)
			)
			b.LayoutOrder = i
			if def then
				addPortrait(b, id, def, UDim2.fromOffset(4, 4), UDim2.fromOffset(52, 82))
			end
			b.Activated:Connect(function()
				if id then
					toggle(id)
				end
			end)
		end
		local owned: { any } = {}
		for _, b in profile.brainrots do
			if BrainrotsConfig[b.id] then
				table.insert(owned, b)
			end
		end
		table.sort(owned, function(a, b)
			return BrainrotsConfig[a.id].order < BrainrotsConfig[b.id].order
		end)
		for i, b in owned do
			local def = BrainrotsConfig[b.id]
			local inTeam = table.find(selection, b.id) ~= nil
			local btn = newButton(
				grid,
				`{def.name}\n{def.rarity} · {Strings.Level} {b.level}`,
				UDim2.fromOffset(150, 64),
				rarityColor(def.rarity)
			)
			btn.LayoutOrder = i
			addPortrait(btn, b.id, def, UDim2.fromOffset(4, 4), UDim2.fromOffset(56, 56))
			btn.BackgroundTransparency = if inTeam then 0.5 else 0
			btn.Activated:Connect(function()
				toggle(b.id)
			end)
		end
	end

	local held: any = nil
	local function apply(data: any)
		profile = data
		if not dirty then
			selection = table.clone(profile.team)
		end
		rebuild()
	end
	player:GetAttributeChangedSignal("SpinPending"):Connect(function()
		if player:GetAttribute("SpinPending") ~= true and held then
			local data = held
			held = nil
			apply(data)
		end
	end)
	profileSync.OnClientEvent:Connect(function(data)
		if type(data) == "table" then
			if player:GetAttribute("SpinPending") == true then
				held = data -- segura a coleção até a revelação terminar
			else
				apply(data)
			end
		end
	end)
	local requestSync = remotes:WaitForChild("RequestProfileSync") :: RemoteEvent
	requestSync:FireServer()

	saveBtn.Activated:Connect(function()
		if #selection >= 1 then
			requestTeam:FireServer(table.clone(selection))
			dirty = false
		end
	end)
	local function toggleOpen()
		frame.Visible = not frame.Visible
		if frame.Visible then
			dirty = false
			selection = table.clone(profile.team)
			rebuild()
			frame.Size = UDim2.fromOffset(660, 440)
			TweenService:Create(
				frame,
				TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(720, 480) }
			):Play()
		end
	end
	openBtn.Activated:Connect(toggleOpen)
	local openEvent = hud:WaitForChild("OpenTeam") :: BindableEvent
	openEvent.Event:Connect(function()
		if not frame.Visible then
			toggleOpen()
		end
	end)
	closeBtn.Activated:Connect(function()
		frame.Visible = false
	end)
	rebuild()
end

return TeamMenu
