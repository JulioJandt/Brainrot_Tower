--!strict
-- Menu da máquina de brainrots: botões de giro, tabela de chances, pity e revelação animada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("Gacha")) :: any
local BrainrotsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any

local GachaMenu = {}

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = parent
end

local function newLabel(parent: Instance, text: string, size: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.Text = text
	l.Parent = parent
	return l
end

local function newButton(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.Parent = parent
	corner(b)
	return b
end

local function rarityColor(rarity: string): Color3
	local c = GachaConfig.Colors[rarity]
	return Color3.fromRGB(c.r, c.g, c.b)
end

local function percentText(p: number): string
	return string.format("%.2f%%", p)
end

function GachaMenu.start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local requestSpin = remotes:WaitForChild("RequestSpin") :: RemoteEvent
	local spinResult = remotes:WaitForChild("SpinResult") :: RemoteEvent
	local profileSync = remotes:WaitForChild("ProfileSync") :: RemoteEvent
	local toggleAuto = remotes:WaitForChild("ToggleAutoSpin") :: RemoteEvent
	local profile: any = { pity = 0, diamonds = 0, passes = {} }

	local gui = Instance.new("ScreenGui")
	gui.Name = "GachaMenu"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	gui.Enabled = false
	Kit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(720, 460)
	frame.BackgroundColor3 = Color3.fromRGB(45, 25, 70)
	frame.Parent = gui
	corner(frame)

	newLabel(frame, Strings.GachaTitle, UDim2.fromOffset(560, 54), UDim2.fromOffset(20, 10)).TextXAlignment =
		Enum.TextXAlignment.Left
	local closeBtn = newButton(
		frame,
		Strings.Close,
		UDim2.fromOffset(54, 54),
		UDim2.new(1, -66, 0, 10),
		Color3.fromRGB(200, 60, 60)
	)
	local diamondsLabel = newLabel(frame, "", UDim2.fromOffset(200, 36), UDim2.fromOffset(20, 68))
	diamondsLabel.TextXAlignment = Enum.TextXAlignment.Left

	-- tabela de probabilidades (2 casas decimais)
	local odds = Instance.new("Frame")
	odds.Position = UDim2.fromOffset(20, 112)
	odds.Size = UDim2.fromOffset(300, 230)
	odds.BackgroundColor3 = Color3.fromRGB(30, 15, 50)
	odds.Parent = frame
	corner(odds)
	local oddsLayout = Instance.new("UIListLayout")
	oddsLayout.Padding = UDim.new(0, 4)
	oddsLayout.Parent = odds
	newLabel(odds, Strings.Odds, UDim2.new(1, 0, 0, 36), UDim2.new())
	for _, rarity in GachaConfig.Rarities do
		local row = newLabel(
			odds,
			`{rarity}: {percentText(GachaConfig.Probabilities[rarity])}`,
			UDim2.new(1, 0, 0, 34),
			UDim2.new()
		)
		row.TextColor3 = rarityColor(rarity)
	end

	local pityLabel = newLabel(frame, "", UDim2.fromOffset(300, 40), UDim2.fromOffset(20, 352))
	pityLabel.TextColor3 = Color3.fromRGB(255, 220, 90)

	local spin1 = newButton(
		frame,
		Strings.Spin1,
		UDim2.fromOffset(300, 64),
		UDim2.fromOffset(20, 390),
		Color3.fromRGB(60, 170, 90)
	)
	local spin10 = newButton(
		frame,
		Strings.Spin10,
		UDim2.fromOffset(340, 64),
		UDim2.fromOffset(340, 390),
		Color3.fromRGB(60, 120, 200)
	)
	local autoBtn = newButton(
		frame,
		Strings.AutoOff,
		UDim2.fromOffset(360, 44),
		UDim2.fromOffset(340, 64),
		Color3.fromRGB(200, 120, 40)
	)
	local autoOn = false
	local function refreshAuto()
		autoBtn.Visible = player:GetAttribute("Pass_autoSpin") == true
		autoBtn.Text = if autoOn then Strings.AutoOn else Strings.AutoOff
	end
	player:GetAttributeChangedSignal("Pass_autoSpin"):Connect(refreshAuto)
	refreshAuto()
	-- cabe na janela: ajusta altura
	frame.Size = UDim2.fromOffset(720, 480)

	-- área de revelação
	local stage = Instance.new("Frame")
	stage.Position = UDim2.fromOffset(340, 112)
	stage.Size = UDim2.fromOffset(360, 270)
	stage.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
	stage.ClipsDescendants = true
	stage.Parent = frame
	corner(stage)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(0, 0)
	card.Visible = false
	card.Parent = stage
	corner(card)
	local nameLabel = newLabel(card, "", UDim2.fromScale(1, 0.35), UDim2.fromScale(0, 0.1))
	local rarityLabel = newLabel(card, "", UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.45))
	local tagLabel = newLabel(card, "", UDim2.fromScale(1, 0.25), UDim2.fromScale(0, 0.7))
	tagLabel.TextColor3 = Color3.fromRGB(40, 40, 40)
	nameLabel.TextColor3 = Color3.fromRGB(20, 20, 20)
	rarityLabel.TextColor3 = Color3.fromRGB(20, 20, 20)

	local busy = false
	local rainbowToken = 0

	local function refresh()
		diamondsLabel.Text = `💎 {profile.diamonds or 0}`
		local left = GachaConfig.PityThreshold - (profile.pity or 0)
		pityLabel.Text = string.format(Strings.PityLeft, left)
	end

	local held: any = nil
	local revealing = false
	profileSync.OnClientEvent:Connect(function(data)
		if type(data) == "table" then
			if busy or revealing then
				held = data -- segura até o fim da revelação (saldo/coleção não mudam antes)
			else
				profile = data
				refresh()
			end
		end
	end)
	local function finishSpin()
		busy = false
		revealing = false
		player:SetAttribute("SpinPending", false)
		if held then
			profile = held
			held = nil
		end
		refresh()
	end
	refresh();
	(remotes:WaitForChild("RequestProfileSync") :: RemoteEvent):FireServer()

	local function playSound(rarity: string)
		local s = Instance.new("Sound")
		s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		s.Volume = 0.8
		local pitch = ({ Comum = 1, Raro = 1.2, ["Épico"] = 1.4, ["Lendário"] = 1.7, Secreto = 2 })[rarity]
		s.PlaybackSpeed = pitch or 1
		s.Parent = gui
		s:Play()
		task.delay(3, function()
			s:Destroy()
		end)
	end

	local function confetti(color: Color3, count: number)
		for _ = 1, count do
			local p = Instance.new("Frame")
			p.Size = UDim2.fromOffset(10, 10)
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Position = UDim2.fromScale(0.5, 0.5)
			p.BackgroundColor3 = color
			p.BorderSizePixel = 0
			p.Parent = stage
			local angle = math.random() * math.pi * 2
			local dist = 0.25 + math.random() * 0.3
			local tween = TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
				Position = UDim2.fromScale(0.5 + math.cos(angle) * dist, 0.5 + math.sin(angle) * dist),
				BackgroundTransparency = 1,
			})
			tween:Play()
			tween.Completed:Connect(function()
				p:Destroy()
			end)
		end
	end

	local function reveal(r: any, fast: boolean)
		local def = BrainrotsConfig[r.id]
		local color = rarityColor(r.rarity)
		rainbowToken += 1
		local token = rainbowToken
		card.BackgroundColor3 = color
		nameLabel.Text = if def then def.name else r.id
		rarityLabel.Text = `{r.rarity} · {Strings.Level} {r.level}`
		if r.isNew then
			tagLabel.Text = Strings.NewBrainrot
		elseif r.level >= GachaConfig.MaxLevel then
			tagLabel.Text = Strings.MaxLevel
		else
			tagLabel.Text = Strings.LevelUp
		end
		card.Size = UDim2.fromOffset(0, 0)
		card.Visible = true
		local special = r.rarity == "Secreto"
		if special then
			tagLabel.Text = Strings.SecretReveal
			task.spawn(function()
				local hue = 0
				while rainbowToken == token and card.Visible do
					hue = (hue + 0.02) % 1
					card.BackgroundColor3 = Color3.fromHSV(hue, 0.6, 1)
					task.wait(0.03)
				end
			end)
		end
		playSound(r.rarity)
		local grow = TweenService:Create(
			card,
			TweenInfo.new(if fast then 0.15 else 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(300, 200) }
		)
		grow:Play()
		confetti(if special then Color3.fromHSV(math.random(), 0.7, 1) else color, if special then 60 else 16)
		if special then
			task.delay(0.3, function()
				confetti(Color3.fromHSV(math.random(), 0.7, 1), 60)
			end)
		end
		task.wait(if fast then 0.4 else if special then 2.5 else 1.2)
	end

	local request: (number) -> () = function(_quantity: number) end

	spinResult.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then
			return
		end
		if data.ok ~= true then
			local text = if data.reason == "sem-diamantes"
				then Strings.NotEnoughDiamonds
				elseif data.reason == "ocupado" then Strings.SpinBusy
				else Strings.SpinBusy
			game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Brainrot TD", Text = text })
			autoOn = false
			refreshAuto()
			finishSpin()
			return
		end
		local fast = player:GetAttribute("Pass_skipAnimation") == true
		revealing = true
		for _, r in data.results do
			reveal(r, fast)
		end
		card.Visible = false
		rainbowToken += 1
		finishSpin()
		if autoOn then
			if data.auto == true then
				task.wait(0.5)
				if autoOn then
					request(10)
				end
			else
				autoOn = false
				refreshAuto()
				game:GetService("StarterGui")
					:SetCore("SendNotification", { Title = "Brainrot TD", Text = Strings.AutoStopped })
			end
		end
	end)

	request = function(quantity: number)
		if busy then
			return
		end
		busy = true
		player:SetAttribute("SpinPending", true)
		requestSpin:FireServer(quantity)
		task.delay(5, function()
			if busy and not revealing then
				finishSpin() -- segurança caso a resposta se perca
			end
		end)
	end
	local function manual(quantity: number)
		if autoOn then
			autoOn = false
			refreshAuto()
			toggleAuto:FireServer(false)
		end
		request(quantity)
	end
	spin1.Activated:Connect(function()
		manual(1)
	end)
	spin10.Activated:Connect(function()
		manual(10)
	end)
	autoBtn.Activated:Connect(function()
		if autoOn then
			autoOn = false
			refreshAuto()
			toggleAuto:FireServer(false)
		elseif not busy then
			autoOn = true
			refreshAuto()
			toggleAuto:FireServer(true)
			request(10)
		end
	end)
	closeBtn.Activated:Connect(function()
		if autoOn then
			autoOn = false
			refreshAuto()
			toggleAuto:FireServer(false)
		end
		gui.Enabled = false
	end)

	local trigger = workspace:WaitForChild("Lobby"):WaitForChild("GachaArea"):WaitForChild("MachineTrigger")
	local prompt = trigger:WaitForChild("GachaPrompt") :: ProximityPrompt
	prompt.Triggered:Connect(function(who: Player)
		if who == player then
			gui.Enabled = true
			refresh()
		end
	end)
end

return GachaMenu
