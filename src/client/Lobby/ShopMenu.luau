--!strict
-- Loja 🛒: pacotes de diamantes (some se a política restringe itens aleatórios pagos) e gamepasses.
-- As chances da máquina aparecem na mesma tela, antes dos botões de compra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local Shop = require(Shared:WaitForChild("Shop")) :: any
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("Gacha")) :: any

local ShopMenu = {}

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = parent
end

local function newLabel(parent: Instance, text: string, height: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, height)
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.Text = text
	l.Parent = parent
	return l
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

local function percentText(p: number): string
	return string.format("%.2f%%", p)
end

function ShopMenu.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local buyRemote = remotes:WaitForChild("RequestBuyProduct") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "ShopMenu"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	Kit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local column = player:WaitForChild("PlayerGui"):WaitForChild("LobbyHud"):WaitForChild("Column") :: Frame
	local openBtn =
		newButton(column, Strings.ShopButton, UDim2.new(1, 0, 0, 56), Color3.fromRGB(230, 150, 40))
	openBtn.LayoutOrder = 3
	openBtn.Font = Enum.Font.FredokaOne
	local function fitButton()
		if column:GetAttribute("Small") == true then
			openBtn.Text = Strings.ShopButton
			openBtn.Size = UDim2.fromOffset(56, 44)
		else
			openBtn.Text = Strings.ShopButtonWide
			openBtn.Size = UDim2.new(1, 0, 0, 56)
		end
	end
	column:GetAttributeChangedSignal("Small"):Connect(fitButton)
	fitButton()

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(640, 520)
	frame.BackgroundColor3 = Color3.fromRGB(45, 25, 70)
	frame.Visible = false
	frame.Parent = gui
	corner(frame)

	local title = newLabel(frame, Strings.ShopTitle, 50)
	title.Size = UDim2.fromOffset(500, 50)
	title.Position = UDim2.fromOffset(20, 10)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local closeBtn = newButton(frame, Strings.Close, UDim2.fromOffset(50, 50), Color3.fromRGB(200, 60, 60))
	closeBtn.Position = UDim2.new(1, -62, 0, 10)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(20, 70)
	scroll.Size = UDim2.new(1, -40, 1, -90)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local function rebuild()
		for _, c in scroll:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local order = 0
		local function add(inst: GuiObject)
			order += 1
			inst.LayoutOrder = order
			inst.Parent = scroll
		end
		-- policy nil (atributo ainda não chegou) = restrito
		local restricted = player:GetAttribute("PaidRandomRestricted") ~= false
		local policy = { ArePaidRandomItemsRestricted = restricted }
		local shown = 0

		if not restricted then
			-- probabilidades antes de comprar diamantes
			local odds = Instance.new("Frame")
			odds.Size = UDim2.new(1, 0, 0, 40 + #GachaConfig.Rarities * 34)
			odds.BackgroundColor3 = Color3.fromRGB(30, 15, 50)
			corner(odds)
			local oddsLayout = Instance.new("UIListLayout")
			oddsLayout.Parent = odds
			newLabel(odds, `{Strings.Odds} · {Strings.ShopOddsNote}`, 40)
			for _, rarity in GachaConfig.Rarities do
				local row = newLabel(odds, `{rarity}: {percentText(GachaConfig.Probabilities[rarity])}`, 34)
				local c = GachaConfig.Colors[rarity]
				row.TextColor3 = Color3.fromRGB(c.r, c.g, c.b)
			end
			add(odds)
		end

		local diamondsHeader = false
		local passesHeader = false
		for _, item in Shop.visibleItems(policy) do
			if item.id ~= 0 then
				shown += 1
				if item.kind == "diamonds" and not diamondsHeader then
					diamondsHeader = true
					add(newLabel(Instance.new("Folder"), Strings.ShopDiamonds, 40))
				elseif item.kind == "pass" and not passesHeader then
					passesHeader = true
					add(newLabel(Instance.new("Folder"), Strings.ShopPasses, 40))
				end
				local text: string
				local owned = false
				if item.kind == "diamonds" then
					text = string.format(Strings.ShopPackLabel, item.diamonds)
					if item.bonus and item.bonus > 0 then
						text ..= " " .. string.format(Strings.ShopBonus, item.bonus)
					end
				else
					text = if item.key == "autoSpin" then Strings.PassAutoSpin else Strings.PassSkipAnimation
					owned = player:GetAttribute(`Pass_{item.key}`) == true
				end
				local price = if owned
					then Strings.ShopOwned
					else string.format(Strings.ShopRobux, item.robux)
				local btn = newButton(
					Instance.new("Folder"),
					`{text}   {price}`,
					UDim2.new(1, 0, 0, 64),
					if owned then Color3.fromRGB(90, 90, 100) else Color3.fromRGB(60, 170, 90)
				)
				btn.Activated:Connect(function()
					if not owned then
						buyRemote:FireServer(item.id)
					end
				end)
				add(btn)
			end
		end
		if restricted then
			add(newLabel(Instance.new("Folder"), Strings.ShopRestricted, 40))
		end
		if shown == 0 then
			add(newLabel(Instance.new("Folder"), Strings.ShopEmpty, 40))
		end
	end

	player:GetAttributeChangedSignal("PaidRandomRestricted"):Connect(rebuild)
	player:GetAttributeChangedSignal("Pass_skipAnimation"):Connect(rebuild)
	player:GetAttributeChangedSignal("Pass_autoSpin"):Connect(rebuild)

	openBtn.Activated:Connect(function()
		frame.Visible = not frame.Visible
		if frame.Visible then
			rebuild()
		end
	end)
	closeBtn.Activated:Connect(function()
		frame.Visible = false
	end)
end

return ShopMenu
