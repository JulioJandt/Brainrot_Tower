--!strict
-- Retorno visual da partida (spec 015): barras de vida, números de dano, moedas voando,
-- aviso de onda e telas de vitória/derrota. Só lê o que o servidor publica (atributos dos modelos
-- em Workspace.MatchModels: Hp/HpMax, Killed/Reward; Workspace.Wave). Nada daqui decide regra.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Theme = require(Shared:WaitForChild("Config"):WaitForChild("Theme")) :: any
local TowersConfig = require(Shared:WaitForChild("Config"):WaitForChild("Brainrots")) :: any
local PureFeedback = require(Shared:WaitForChild("Feedback")) :: any
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit")) :: any

local WAVE_WORD = "ONDA"
local AGAIN_TEXT = "Jogar de novo"
local LOBBY_TEXT = "Lobby"
local BIG_HIT_FRACTION = 0.25 -- golpe que tira ≥ 25% da vida máxima conta como "crit" na tela

local Feedback = {}

local activeNumbers = 0
local conns: { RBXScriptConnection } = {}
local started = false

local function rgb(c: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(c.r, c.g, c.b)
end

local function popScale(obj: GuiObject, from: number, seconds: number)
	local found = obj:FindFirstChild("PopScale")
	local s: UIScale
	if found and found:IsA("UIScale") then
		s = found
	else
		s = Instance.new("UIScale")
		s.Name = "PopScale"
		s.Parent = obj
	end
	s.Scale = from
	TweenService
		:Create(s, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- Número de dano que sobe e some. Respeita o limite de números na tela.
local function damageNumber(pos: Vector3, damage: number, kind: string)
	if activeNumbers >= Theme.MaxDamageNumbers then
		return
	end
	activeNumbers += 1
	local style = PureFeedback.damageStyle(damage, kind)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos + Vector3.new(math.random(-10, 10) / 10, 2, math.random(-10, 10) / 10)
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(style.size * 4, style.size * 1.6)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = rgb(style.color)
	label.TextStrokeColor3 = Kit.themeColor("stroke")
	label.TextStrokeTransparency = 0
	label.Text = style.text
	label.Parent = gui
	local rise = if style.big then 5 else 3.5
	TweenService:Create(anchor, TweenInfo.new(0.8), { Position = anchor.Position + Vector3.new(0, rise, 0) })
		:Play()
	TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.9)
	task.delay(0.9, function()
		activeNumbers = math.max(0, activeNumbers - 1)
	end)
end

-- Barra de vida sobre o inimigo (verde → vermelho) + números de dano quando a vida cai.
local function watchEnemy(part: BasePart)
	if part:GetAttribute("Boss") == true or part:GetAttribute("OwnerId") ~= nil then
		return
	end
	local function setup()
		if part:GetAttribute("HpMax") == nil or part:FindFirstChild("HpBar") then
			return
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = "HpBar"
		gui.Size = UDim2.fromOffset(54, 9)
		gui.MaxDistance = Theme.HpBarMaxDistance
		gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 0.9, 0)
		gui.AlwaysOnTop = true
		gui.Parent = part
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Kit.themeColor("stroke")
		back.BorderSizePixel = 0
		back.Parent = gui
		local backCorner = Instance.new("UICorner")
		backCorner.CornerRadius = UDim.new(0, 4)
		backCorner.Parent = back
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Position = UDim2.fromOffset(1, 1)
		fill.Size = UDim2.new(1, -2, 1, -2)
		fill.BorderSizePixel = 0
		fill.Parent = back
		local fillCorner = Instance.new("UICorner")
		fillCorner.CornerRadius = UDim.new(0, 3)
		fillCorner.Parent = fill
		local last = (part:GetAttribute("Hp") :: number?) or (part:GetAttribute("HpMax") :: number)
		local function update()
			local max = math.max(1, (part:GetAttribute("HpMax") :: number?) or 1)
			local hp = (part:GetAttribute("Hp") :: number?) or max
			local frac = math.clamp(hp / max, 0, 1)
			fill.Size = UDim2.new(frac, -2, 1, -2)
			fill.BackgroundColor3 = rgb(PureFeedback.hpColor(frac))
			if hp < last then
				local delta = last - hp
				damageNumber(
					part.Position,
					delta,
					if delta >= max * BIG_HIT_FRACTION then "crit" else "normal"
				)
			end
			last = hp
		end
		update()
		part:GetAttributeChangedSignal("Hp"):Connect(update)
	end
	setup()
	part:GetAttributeChangedSignal("HpMax"):Connect(setup)
end

-- Moeda que voa do inimigo morto até o contador, que "pula" na chegada.
local function flyCoin(overlay: ScreenGui, from: Vector3, target: GuiObject)
	local camera = workspace.CurrentCamera
	if camera == nil then
		return
	end
	local screen, onScreen = camera:WorldToViewportPoint(from)
	if not onScreen then
		return
	end
	local coin = Instance.new("TextLabel")
	coin.AnchorPoint = Vector2.new(0.5, 0.5)
	coin.Position = UDim2.fromOffset(screen.X, screen.Y)
	coin.Size = UDim2.fromOffset(34, 34)
	coin.BackgroundTransparency = 1
	coin.TextScaled = true
	coin.Text = Strings.Coins
	coin.Parent = overlay
	local goal = target.AbsolutePosition + target.AbsoluteSize / 2
	local tween = TweenService:Create(
		coin,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.fromOffset(goal.X, goal.Y), Size = UDim2.fromOffset(20, 20) }
	)
	tween.Completed:Connect(function()
		coin:Destroy()
		popScale(target, 1.25, 0.25)
	end)
	tween:Play()
end

local function banner(overlay: ScreenGui, text: string)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.3)
	label.Size = UDim2.fromOffset(460, 90)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Kit.themeColor("text")
	label.TextStrokeColor3 = Kit.themeColor("stroke")
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = overlay
	popScale(label, 0.4, 0.35)
	task.delay(1.4, function()
		TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 })
			:Play()
		Debris:AddItem(label, 0.5)
	end)
end

-- Observa inimigos, mortes e ondas. coinTarget = rótulo de moedas do HUD (alvo das moedas voando).
-- Desfaz as conexões (fim da partida). Chamar start de novo depois disso é permitido.
function Feedback.stop()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	started = false
end

-- Só a primeira chamada vale (até um stop).
function Feedback.start(coinTarget: GuiObject)
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local overlay = Instance.new("ScreenGui")
	overlay.Name = "MatchFeedback"
	overlay.ResetOnSpawn = false
	overlay.IgnoreGuiInset = true
	overlay.DisplayOrder = 5
	overlay.Parent = player:WaitForChild("PlayerGui")

	local function watch(child: Instance)
		if not child:IsA("BasePart") then
			return
		end
		watchEnemy(child)
		child:GetAttributeChangedSignal("Killed"):Connect(function()
			if ((child:GetAttribute("Reward") :: number?) or 0) > 0 then
				flyCoin(overlay, child.Position, coinTarget)
			end
		end)
	end
	task.spawn(function()
		local models = workspace:WaitForChild("MatchModels")
		table.insert(
			conns,
			models.ChildAdded:Connect(function(child)
				task.defer(watch, child) -- atributos são gravados logo após a criação
			end)
		)
		for _, child in models:GetChildren() do
			watch(child)
		end
	end)

	local lastCoins = (player:GetAttribute("Coins") :: number?) or 0
	table.insert(
		conns,
		player:GetAttributeChangedSignal("Coins"):Connect(function()
			local now = (player:GetAttribute("Coins") :: number?) or 0
			if now > lastCoins then
				popScale(coinTarget, 1.15, 0.2)
			end
			lastCoins = now
		end)
	)

	local lastWave = (workspace:GetAttribute("Wave") :: number?) or 0
	table.insert(
		conns,
		workspace:GetAttributeChangedSignal("Wave"):Connect(function()
			local wave = (workspace:GetAttribute("Wave") :: number?) or 0
			if wave > lastWave and wave > 0 then
				banner(overlay, `{WAVE_WORD} {wave}`)
			end
			lastWave = wave
		end)
	)
end

-- Tela de fim: estrelas uma a uma, diamantes contando, botões "Jogar de novo" e "Lobby".
function Feedback.showEnd(gui: ScreenGui, info: any)
	Feedback.stop()
	local won = type(info) == "table" and info.result == "vitoria"
	local afterMatch =
		ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestAfterMatch") :: RemoteEvent

	local frame = Kit.panel(gui, UDim2.fromOffset(440, 470))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.BackgroundColor3 = if won then Kit.themeColor("success") else Kit.themeColor("danger")
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = frame
	popScale(frame, 0.6, 0.4)

	local function line(text: string, height: number, order: number): TextLabel
		local l = Kit.label(frame, text, UDim2.new(0.9, 0, 0, height))
		l.LayoutOrder = order
		return l
	end
	line(if won then Strings.Victory else Strings.Defeat, 70, 1)

	if won then
		local starsRow = Instance.new("Frame")
		starsRow.LayoutOrder = 2
		starsRow.Size = UDim2.new(0.9, 0, 0, 70)
		starsRow.BackgroundTransparency = 1
		starsRow:SetAttribute("KitSkip", true)
		starsRow.Parent = frame
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rowLayout.Padding = UDim.new(0, 10)
		rowLayout.Parent = starsRow
		local earned = math.clamp((info.stars :: number?) or 0, 0, 3)
		for i = 1, 3 do
			local star = Kit.label(starsRow, Strings.NoStar, UDim2.fromOffset(70, 70))
			star.LayoutOrder = i
			if i <= earned then
				task.delay(0.5 * i, function()
					if star.Parent then
						star.Text = Strings.Star
						popScale(star, 0.2, 0.35)
					end
				end)
			end
		end
		local diamonds = line(`{Strings.DiamondsEarned} +0`, 50, 3)
		local total = math.max(0, (info.diamonds :: number?) or 0)
		task.delay(0.5 * earned + 0.4, function()
			local steps = 20
			for step = 1, steps do
				if diamonds.Parent == nil then
					return
				end
				diamonds.Text = `{Strings.DiamondsEarned} +{math.floor(total * step / steps)}`
				task.wait(0.04)
			end
		end)
	end
	-- as 3 torres que mais causaram dano (spec 016)
	local top = if type(info) == "table" and type(info.top) == "table" then info.top else {}
	if #top > 0 then
		line(Strings.TopDamageTitle, 28, 3)
		for i, entry in top do
			if i > 3 then
				break
			end
			local def = TowersConfig[entry.towerId]
			line(
				string.format(
					Strings.TopDamageLine,
					if def then def.name else tostring(entry.towerId),
					math.floor(entry.damage)
				),
				24,
				3
			)
		end
	end

	local buttons = Instance.new("Frame")
	buttons.LayoutOrder = 4
	buttons.Size = UDim2.new(0.9, 0, 0, Theme.MinButtonHeight)
	buttons.BackgroundTransparency = 1
	buttons:SetAttribute("KitSkip", true)
	buttons.Parent = frame
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bl.Padding = UDim.new(0, 10)
	bl.Parent = buttons
	local again = Kit.button(buttons, AGAIN_TEXT, "gold", UDim2.new(0.5, -5, 1, 0))
	local lobby = Kit.button(buttons, LOBBY_TEXT, "primary", UDim2.new(0.5, -5, 1, 0))
	local function choose(action: string)
		again.Active = false
		lobby.Active = false
		Kit.setColor(again, "disabled")
		Kit.setColor(lobby, "disabled")
		afterMatch:FireServer(action)
	end
	again.Activated:Connect(function()
		choose("replay")
	end)
	lobby.Activated:Connect(function()
		choose("lobby")
	end)
	line(Strings.ReturningToLobby, 26, 5)
end

return Feedback
