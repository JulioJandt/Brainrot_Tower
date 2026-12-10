--!strict
-- Sons e efeitos da partida. Observa o que o servidor já publica: modelos em Workspace.MatchModels
-- (torre nova, atributo Level, Sold, Killed/Reward) e o remote MatchEnded (vitória/derrota).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Sounds = require(Shared:WaitForChild("Config"):WaitForChild("Sounds")) :: any

local Effects = {}

local function playSound(id: string)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = Sounds.Volume
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 4)
end

-- Bolinhas que sobem e somem (puf, brilho).
local function burst(pos: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Size = Vector3.one * 0.8
		p.Position = pos
		p.Parent = workspace
		local target = pos
			+ Vector3.new(math.random(-30, 30) / 10, math.random(10, 40) / 10, math.random(-30, 30) / 10)
		TweenService
			:Create(p, TweenInfo.new(0.5), { Position = target, Transparency = 1, Size = Vector3.one * 0.2 })
			:Play()
		Debris:AddItem(p, 0.6)
	end
end

local function floatText(pos: Vector3, text: string)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 36)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.Text = text
	label.Parent = gui
	TweenService:Create(anchor, TweenInfo.new(0.9), { Position = pos + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1)
end

local function confetti()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Confetti"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _ = 1, 60 do
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(math.random(8, 14), math.random(8, 14))
		f.Position = UDim2.fromScale(math.random(), -0.05)
		f.BackgroundColor3 = Color3.fromHSV(math.random(), 0.8, 1)
		f.Rotation = math.random(0, 360)
		f.BorderSizePixel = 0
		f.Parent = gui
		TweenService:Create(
			f,
			TweenInfo.new(1.5 + math.random() * 1.5),
			{ Position = UDim2.fromScale(math.random(), 1.05), Rotation = math.random(0, 720) }
		):Play()
	end
	Debris:AddItem(gui, 3.5)
end

local function watchModel(part: Instance, existing: boolean)
	if not part:IsA("BasePart") then
		return
	end
	if part:GetAttribute("OwnerId") ~= nil then
		-- torre: colocada, melhorada ou vendida
		if not existing and part:GetAttribute("OwnerId") == Players.LocalPlayer.UserId then
			playSound(Sounds.Place)
		end
		part:GetAttributeChangedSignal("Level"):Connect(function()
			playSound(Sounds.Upgrade)
			burst(part.Position, Color3.fromRGB(255, 230, 90), 8)
		end)
		part:GetAttributeChangedSignal("Sold"):Connect(function()
			playSound(Sounds.Sell)
			burst(part.Position, Color3.fromRGB(240, 240, 240), 12)
		end)
	else
		local announced = false
		local function announceBoss()
			if announced or part:GetAttribute("Boss") ~= true then
				return
			end
			announced = true
			-- chefão entrou: som de alerta e brilho (o aviso na tela é do Hud)
			playSound(Sounds.BossAlert)
			burst(
				part.Position,
				Color3.fromRGB(255, 200, 60),
				if part:GetAttribute("BossWorld") == true then 30 else 14
			)
		end
		part:GetAttributeChangedSignal("Boss"):Connect(announceBoss)
		task.defer(announceBoss)
		part:GetAttributeChangedSignal("Killed"):Connect(function()
			playSound(Sounds.Kill)
			local reward = (part:GetAttribute("Reward") :: number?) or 0
			floatText(part.Position + Vector3.new(0, 2, 0), string.format(Strings.KillPopup, reward))
		end)
	end
end

function Effects.start()
	local models = workspace:WaitForChild("MatchModels")
	models.ChildAdded:Connect(function(child)
		-- atributos são gravados logo após a criação; espera um frame para ler
		task.defer(watchModel, child, false)
	end)
	for _, child in models:GetChildren() do
		watchModel(child, true)
	end
	local ended = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MatchEnded") :: RemoteEvent
	ended.OnClientEvent:Connect(function(info: any)
		if type(info) == "table" and info.result == "vitoria" then
			playSound(Sounds.Victory)
			confetti()
		else
			playSound(Sounds.Defeat)
		end
	end)
end

return Effects
